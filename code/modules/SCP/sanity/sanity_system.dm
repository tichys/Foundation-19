

#define SANITY_SCAN_INTERVAL 3

// Core sanity datum, attached to humans on init.
// (State/trauma/insanity defines are in sanity_defines.dm.)
/datum/sanity
	var/mob/living/carbon/human/owner
	var/sanity_level = 100
	var/max_sanity = 100
	var/min_sanity = 0

	var/current_sanity_state = SANITY_NEUTRAL
	var/previous_sanity_state = SANITY_NEUTRAL

	var/sanity_recovery_rate = 0.5
	var/last_sanity_change = 0

	// Trauma system: type -> severity (0..100). Higher severity = slower recovery.
	var/list/traumas = list()
	var/list/trauma_resistances = list()

	// Per-stressor resistance (1.0 = normal). Isolation is the one grinding
	// tracker left; LCZ staff train against it (apply_job_resistances).
	var/isolation_resist_factor = 1.0

	// Hallucination pressure (0..100); feeds into F19 hallucinations when high.
	var/hallucination_level = 0
	var/hallucination_cooldown = 0

	// Insanity: 0..100, unlocks effects at thresholds.
	var/insanity_level = 0
	var/list/active_insanity_effects = list()

	// SCP exposure tracking
	var/list/scp_exposures = list()
	var/list/scp_observation_cooldowns = list()
	var/scp_exposure_multiplier = 1.0
	var/list/seen_creatures = list()
	var/max_seen_creatures = 30

	// Social isolation 0..100
	var/social_isolation = 0

	// Mechanical teeth: skill debuff datum + panic/collapse cooldowns.
	// The skill suppression is a persistent buff datum that is added on
	// DISTRESSED+ and removed when the state recovers, so the skill UI
	// and all skill_check() calls read the reduced values everywhere.
	var/datum/skill_buff/sanity/skill_debuff
	var/datum/sanity_episode/episode
	var/episode_cooldown = 0
	var/mob/living/carbon/human/paranoia_target

	// Medication: reagent name -> remaining effect ticks
	var/list/active_medications = list()

	// Vice cooldowns: vice_key -> ready world.time
	var/list/vice_cooldowns = list()

	// Stats
	var/total_sanity_lost = 0
	var/total_sanity_gained = 0
	var/sanity_breakdowns = 0

	// Cached view(7) for the environmental scan; rebuilt every SANITY_SCAN_INTERVAL ticks.
	var/scan_ticks = 0
	var/list/visible_cache

/datum/sanity/New(mob/living/carbon/human/H)
	. = ..()
	owner = H
	trauma_resistances = list(
		TRAUMA_SCP_EXPOSURE = 1.0,
		TRAUMA_VIOLENCE = 1.0,
		TRAUMA_DEATH = 1.0,
		TRAUMA_ISOLATION = 1.0,
		TRAUMA_PSYCHOLOGICAL = 1.0,
		TRAUMA_PHYSICAL = 1.0
	)
	// Job-based resistance: people trained for this site weather the
	// horrors better. Multipliers on incoming trauma (lower = tougher).
	apply_job_resistances()
	// Witness-death hook: any mob dying anywhere the owner can see.
	// Global signal via SSdcs (COMSIG_GLOB_MOB_DEATH args: mob, gibbed).
	if(H)
		RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(handle_mob_death))
		// Vice hooks: creature comforts mend the mind. Eating, drinking,
		// and smoking each grant a small sanity lift (cooldown per vice).
		RegisterSignal(H, COMSIG_REAGENT_INGESTED, PROC_REF(handle_vice_ingested))
		RegisterSignal(H, COMSIG_SMOKED_SMOKABLE, PROC_REF(handle_vice_smoked))

/// Job-based trauma resistances: what you do on this site shapes what
/// breaks you. Multiplier applied to incoming trauma severity (0.5 =
/// half trauma, 1.0 = normal, >1 = worse). Every trauma type scales by
/// the same factor; per-type overrides can go in the switch below.
/datum/sanity/proc/apply_job_resistances()
	var/role = owner?.mind?.assigned_role
	if(!role)
		return

	// Guard-heavy / dangerous-site jobs see this stuff routinely.
	var/static/list/hardened_jobs = list(
		"Security Guard", "Senior Security Guard", "Heavy Containment Security Guard",
		"Light Containment Security Guard", "Entrance Zone Security Guard",
		"Mobile Task Force Operative", "Epsilon-11 Operative", "Recontainment Specialist",
	)
	// Medical staff get partial hardening -- they chose the site but not the combat.
	var/static/list/medical_jobs = list(
		"Medical Doctor", "Senior Doctor", "Medical Director", "Assistant Medical Director",
		"Surgeon", "Psychiatrist", "Counselor", "Paramedic", "Emergency Medical Technician",
	)
	// Site leadership signed up for the nightmare.
	var/static/list/command_jobs = list(
		"Site Director", "Security Chief", "Research Director",
		"Medical Director", "Assistant Medical Director",
	)
	// D-Classes have nothing left to lose and nerves of desperation.
	var/static/list/dclass_jobs = list(
		"Class D",
	)
	// Administrative/support roles: normal people in an abnormal place.
	// (No entry = default 1.0.)

	var/resist_factor
	if(role in command_jobs)
		resist_factor = 0.6
	else if(role in hardened_jobs)
		resist_factor = 0.65
	else if(role in medical_jobs)
		resist_factor = 0.8
	else if(role in dclass_jobs)
		resist_factor = 0.85

	if(resist_factor && resist_factor != 1.0)
		for(var/trauma_type in trauma_resistances)
			trauma_resistances[trauma_type] = resist_factor

	// Zone hardening: LCZ staff patrol the bright containment blocks where
	// isolation cells and dark corridors are routine, so they train to
	// endure solitude better than their trauma resistances alone suggest.
	// (Darkness no longer drains sanity at all; isolation only builds the
	// tracker, and LCZ staff build it slower.)
	var/datum/job/J = owner?.mind?.assigned_job || (owner?.mind?.assigned_role && SSjobs.get_by_title(owner.mind.assigned_role))
	if(J && (J.department_flag & LCZ))
		isolation_resist_factor = 0.6

/datum/sanity/proc/handle_mob_death(datum/source, mob/dead_mob, gibbed) // signal handler
	if(!owner || owner.stat == DEAD)
		return
	if(dead_mob == owner)
		return
	// Only witnessing counts: view distance of the owner.
	if(!(dead_mob in view(7, owner)))
		return
	if(!ishuman(dead_mob) && !istype(dead_mob, /mob/living/carbon))
		return
	var/severity
	if(ishuman(dead_mob))
		severity = gibbed ? 25 : 15
	else
		severity = gibbed ? 8 : 5
	on_witness_death(severity)
	scp_mood_add(MOOD_CATEGORY_DEATH_WITNESS, gibbed ? /datum/mood_event/witnessed_gruesome_death : /datum/mood_event/witnessed_death)

/datum/sanity/Destroy()
	UnregisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH)
	// Mob vars may already be nulled mid-destroy; harmless either way.
	UnregisterSignal(owner, COMSIG_REAGENT_INGESTED)
	UnregisterSignal(owner, COMSIG_SMOKED_SMOKABLE)
	remove_skill_debuff()
	QDEL_NULL(episode)
	paranoia_target = null
	visible_cache = null
	owner = null
	return ..()

// ---------------------------------------------------------------------------
// Vice system: small comfort rituals that restore sanity.
// Each vice has its own cooldown so huffing cigarettes / chain-drinking
// isn't a sanity fountain, but a break room visit genuinely helps.

#define SANITY_VICE_COOLDOWN	(45 SECONDS)
#define SANITY_VICE_EATING		2	// a bite of food settles you
#define SANITY_VICE_DRINKING	3	// a warm drink soothes
#define SANITY_VICE_SMOKING		3	// a drag steadies the nerves
#define SANITY_VICE_ALCOHOL		5	// liquor dulls it all (worth it)
/datum/sanity/proc/handle_vice_ingested(datum/source, reagent_type)
	if(!owner || owner.stat == DEAD)
		return
	var/datum/reagent/R = reagent_type
	var/boost = 0
	var/vice_key
	if(istype(R, /datum/reagent/nutriment))
		// Eating something -- any food counts.
		boost = SANITY_VICE_EATING
		vice_key = "eating"
	else if(istype(R, /datum/reagent/drink))
		boost = SANITY_VICE_DRINKING
		vice_key = "drinking"
	else if(istype(R, /datum/reagent/ethanol))
		// Alcohol: better relief, but repeated heavy drinking starts to
		// cost (liver doesn't care about your feelings).
		boost = SANITY_VICE_ALCOHOL
		vice_key = "drinking"
	if(!boost)
		return
	apply_vice(vice_key, boost, reagent_type)

/datum/sanity/proc/handle_vice_smoked(datum/source, obj/item/clothing/mask/smokable/smokable, amount)
	if(!owner || owner.stat == DEAD)
		return
	apply_vice("smoking", SANITY_VICE_SMOKING, "smoking")

/datum/sanity/proc/apply_vice(vice_key, boost, source)
	if(world.time < (vice_cooldowns[vice_key] || 0))
		return
	vice_cooldowns[vice_key] = world.time + SANITY_VICE_COOLDOWN
	adjust_sanity(boost, source)

// Called from the owner's Life() in human_life.dm.
/datum/sanity/proc/process_sanity()
	if(!owner)
		return
	if(owner.stat == DEAD)
		if(episode)
			end_episode()
		return
	scan_ticks++
	if(scan_ticks >= SANITY_SCAN_INTERVAL || !visible_cache)
		scan_ticks = 0
		visible_cache = view(7, owner)
	var/list/visible = visible_cache
	update_isolation(visible)
	update_seen_creatures(visible)
	update_environmental_factors(visible)
	update_sanity()
	check_sanity_state_change()
	update_recovery()
	update_hallucinations()
	update_insanity_effects()
	apply_behavioral_effects()
	update_episode()

// Social isolation tracking: humans near other humans count as social
// contact, sustained solitude builds isolation. D-Class locked alone in
// cells, hermit researchers, lost explorers -- all naturally covered by
// this shared Life-tick path (no per-job special-casing needed).
/datum/sanity/proc/update_isolation(list/visible)
	// Playable SCPs live alone by nature of their containment; isolation
	// would be a meaningless constant drain on them.
	if(owner.SCP)
		social_isolation = 0
		return
	if(!visible)
		visible = view(7, owner)
	var/nearby_humans = 0
	var/nearby_therapists = 0
	for(var/mob/living/carbon/human/H in visible)
		if(H == owner || H.stat == DEAD)
			continue
		nearby_humans++
		if(H.mind && (H.mind.assigned_role == "Psychiatrist" || H.mind.assigned_role == "Counselor"))
			nearby_therapists++
	if(nearby_humans)
		on_social_contact(1 + nearby_humans)
	else
		// ~10 ticks alone (20s) to climb 1 point, capped at 100.
		// Zone staff (LCZ) resist the climb -- patrols of empty corridors
		// are their day job.
		social_isolation = clamp(social_isolation + 0.1 * isolation_resist_factor, 0, 100)
		// D-Class in isolation cells get flagged for the behavior console.
		if(social_isolation >= 60 && owner.mind && owner.mind.assigned_role == "Class D")
			SSdclass_behavior.record_incident(owner.ckey, "isolation_report", 0.1)
	// Surface isolation (and its relief) as a mood imprint.
	if(nearby_humans)
		scp_mood_clear(MOOD_CATEGORY_ISOLATION)
	else if(social_isolation >= 50)
		scp_mood_add(MOOD_CATEGORY_ISOLATION, /datum/mood_event/isolated)
	// Talking things out with a professional: passive therapy aura. Each
	// nearby psychiatrist/counselor recovers an extra 0.25 sanity/tick
	// and slowly coaxes down SCP-exposure trauma.
	if(nearby_therapists)
		adjust_sanity(0.25 * nearby_therapists, "therapy")
		hallucination_level = max(0, hallucination_level - 0.5 * nearby_therapists)
		scp_mood_add(MOOD_CATEGORY_THERAPY, /datum/mood_event/therapy)

/datum/sanity/proc/update_environmental_factors(list/visible)
	if(owner.SCP)
		return
	if(owner && HAS_TRAIT(owner, TRAIT_DESENSITIZED))
		return
	if(!visible)
		visible = view(7, owner)
	var/list/seen_designations = list()
	for(var/atom/scp_atom in visible)
		if(scp_atom == owner)
			continue
		if(scp_atom.SCP)
			var/desg = scp_atom.SCP.designation || "unknown"
			seen_designations[desg] = (seen_designations[desg] || 0) + 1
	var/breach_pressure = 0
	for(var/desg in seen_designations)
		var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(desg)
		if(research && research.containment_status == SCP_BREACHED)
			scp_exposures[desg] = (scp_exposures[desg] || 0) + 1
			hallucination_level = clamp(hallucination_level + 0.3 * scp_exposure_multiplier, 0, 100)
			scp_mood_add(MOOD_CATEGORY_BREACH, /datum/mood_event/containment_breach)
			breach_pressure += 0.4 * scp_exposure_multiplier
			if(scp_exposures[desg] > 30)
				add_trauma(TRAUMA_SCP_EXPOSURE, 2)
				scp_exposures[desg] = 0
	if(breach_pressure > 0)
		if(GLOB.scp_research_director && GLOB.scp_research_director.tech_tree)
			breach_pressure *= max(0, 1 - GLOB.scp_research_director.get_sanity_resist_total())
		if(breach_pressure > 0)
			adjust_sanity(-min(breach_pressure, 1.0), "breach_exposure")
	if(SSweather)
		var/datum/weather/ambient = SSweather.get_weather_for_z(owner.z)
		if(ambient)
			var/dread = ambient.ambient_dread()
			if(dread > 0)
				if(GLOB.scp_research_director && GLOB.scp_research_director.tech_tree)
					dread *= max(0, 1 - GLOB.scp_research_director.get_sanity_resist_total())
				if(dread > 0)
					hallucination_level = clamp(hallucination_level + dread, 0, 100)
					adjust_sanity(-dread, "weather")

/datum/sanity/proc/update_seen_creatures(list/visible)
	if(!owner)
		return
	if(!visible)
		visible = view(7, owner)
	for(var/mob/M in visible)
		if(M == owner)
			continue
		if(!ishuman(M) && !M.SCP)
			continue
		var/key = REF(M)
		if(key in seen_creatures)
			continue
		var/mob/living/L = M
		var/icon/flat = getFlatIcon(L)
		if(!flat)
			continue
		seen_creatures[key] = list("icon" = flat, "name" = L.real_name || L.name)
		if(length(seen_creatures) > max_seen_creatures)
			for(var/old_key in seen_creatures)
				seen_creatures -= old_key
				break

/datum/sanity/proc/update_sanity()
	// Sanity only falls from traumatic EVENTS (witnessed deaths, SCP
	// exposure, cognitohazards, SCP-specific horror) -- all of which apply
	// their damage immediately via adjust_sanity() at the moment it happens.
	// Between traumas, sanity simply recovers at sanity_recovery_rate.
	// Ambient grinds (darkness, isolation, lingering near SCPs, old
	// traumas) no longer tick sanity down; they only keep recovery throttled
	// via the trackers below and drive hallucination pressure.
	var/sanity_change = sanity_recovery_rate

	// Fresh traumas slow recovery: severity 100 halves it. They stop
	// hurting on their own once they've been processed by therapy or time.
	var/trauma_throttle = 0
	for(var/trauma_type in traumas)
		var/severity = traumas[trauma_type]
		var/resist = trauma_resistances[trauma_type] || 1.0
		trauma_throttle += (severity / 100) * 0.5 * resist
		// Time heals: traumas fade slowly on their own now that they no
		// longer drain sanity per-tick. ~1 point per 20 seconds.
		var/trauma_loss = min(severity, 0.1)
		traumas[trauma_type] = max(0, severity - trauma_loss)
		insanity_level = max(0, insanity_level - trauma_loss * 0.3)
		if(traumas[trauma_type] == 0)
			traumas -= trauma_type
	sanity_change = max(sanity_change - min(trauma_throttle, sanity_change * 0.9), 0)

	// Medications speed recovery.
	for(var/med in active_medications)
		sanity_change += 1.0
		active_medications[med]--
		if(active_medications[med] <= 0)
			active_medications -= med

	// Mood colours the mind's baseline: a lifted mood mends faster, a grim
	// one erodes. This is the payoff that ties the SCP mood events above to
	// real sanity movement, matching the shared mood HUD the player sees.
	if(owner.mood_datum)
		switch(owner.mood_datum.mood_level)
			if(MOOD_LEVEL_HAPPY1 to MOOD_LEVEL_HAPPY4)
				sanity_change += 0.4
			if(MOOD_LEVEL_SAD4 to MOOD_LEVEL_SAD2)
				sanity_change -= 0.5
			if(MOOD_LEVEL_SAD1)
				sanity_change -= 0.2

	sanity_change = max(sanity_change, 0)
	if(sanity_change > 0 && GLOB.scp_research_director)
		var/recovery_bonus = clamp(GLOB.scp_research_director.get_tech_effect("sanity_recovery"), 0, 1)
		if(recovery_bonus > 0)
			sanity_change *= (1 + recovery_bonus)
	adjust_sanity(sanity_change)

/datum/sanity/proc/update_recovery()
	if(!owner || owner.stat == DEAD)
		return
	var/decay = 0
	if(sanity_level >= 85)
		decay = 3
	else if(sanity_level >= 65)
		decay = 1
	if(decay > 0)
		insanity_level = max(0, insanity_level - decay)
		hallucination_level = max(0, hallucination_level - decay)

/datum/sanity/proc/adjust_sanity(amount, source)
	if(amount < 0 && owner && HAS_TRAIT(owner, TRAIT_DESENSITIZED))
		return
	if(amount < 0 && owner && HAS_TRAIT(owner, TRAIT_INSANE))
		amount *= 2
	var/old = sanity_level
	sanity_level = clamp(sanity_level + amount, min_sanity, max_sanity)
	if(sanity_level < old)
		total_sanity_lost += (old - sanity_level)
	else if(sanity_level > old)
		total_sanity_gained += (sanity_level - old)

// --- Bridge to the shared /datum/mood system (see code/modules/mood). ---
// Sanity horror events also leave a visible, HUD-backed mood imprint, and
// the resulting mood_level feeds back into san recovery in update_sanity().
/datum/sanity/proc/scp_mood_add(category, type)
	if(!owner || !owner.mood_datum)
		return
	owner.mood_datum.add_mood_event(category, type)

/datum/sanity/proc/scp_mood_clear(category)
	if(!owner || !owner.mood_datum)
		return
	owner.mood_datum.clear_mood_event(category)

/datum/sanity/proc/add_trauma(trauma_type, severity)
	if(owner && HAS_TRAIT(owner, TRAIT_DESENSITIZED))
		return
	if(owner && HAS_TRAIT(owner, TRAIT_INSANE))
		severity *= 1.5
	var/effective = severity * (trauma_resistances[trauma_type] || 1.0)
	traumas[trauma_type] = clamp((traumas[trauma_type] || 0) + effective, 0, 100)
	insanity_level = clamp(insanity_level + effective * 0.3, 0, 100)

/datum/sanity/proc/remove_trauma(trauma_type, amount)
	if(traumas[trauma_type])
		var/removed = min(traumas[trauma_type], amount)
		traumas[trauma_type] = max(0, traumas[trauma_type] - amount)
		if(traumas[trauma_type] == 0)
			traumas -= trauma_type
		insanity_level = clamp(insanity_level - removed * 0.3, 0, 100)

// Public entry points used by SCP interactions and events.
/datum/sanity/proc/on_scp_exposure(designation, severity = 10)
	if(owner && HAS_TRAIT(owner, TRAIT_DESENSITIZED))
		return
	// Site tech tree (Cognitive branch) reduces SCP exposure severity.
	if(GLOB.scp_research_director)
		severity = round(severity * (1 - GLOB.scp_research_director.get_sanity_resist_total()), 1)
		if(severity <= 0)
			return
	// A contained anomaly examined through its window is part of the daily
	// routine: token impact. The same anomaly loose in the halls is the
	// real thing: full impact.
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(designation)
	if(research && research.containment_status != SCP_BREACHED)
		severity = max(1, round(severity * 0.1, 1))
	add_trauma(TRAUMA_SCP_EXPOSURE, severity)
	hallucination_level = clamp(hallucination_level + severity, 0, 100)
	adjust_sanity(-severity * scp_exposure_multiplier)

/datum/sanity/proc/on_scp_observed(designation, severity = 10)
	if(!owner || owner.SCP)
		return
	if(owner && HAS_TRAIT(owner, TRAIT_DESENSITIZED))
		return
	if(!designation)
		designation = "unknown"
	if(world.time < (scp_observation_cooldowns[designation] || 0))
		return
	scp_observation_cooldowns[designation] = world.time + 60 SECONDS
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(designation)
	if(research && research.containment_status == SCP_BREACHED)
		on_scp_exposure(designation, severity)
	else
		adjust_sanity(-max(0.5, round(severity * 0.1, 1)), "scp_observation")

/datum/sanity/proc/on_witness_death(severity = 15)
	add_trauma(TRAUMA_DEATH, severity)
	adjust_sanity(-severity)

/datum/sanity/proc/on_violence_witnessed(severity = 8)
	add_trauma(TRAUMA_VIOLENCE, severity)
	adjust_sanity(-severity)

/datum/sanity/proc/on_prolonged_isolation(ticks)
	social_isolation = clamp(ticks / 10, 0, 100)

/datum/sanity/proc/on_social_contact(amount = 2)
	social_isolation = max(0, social_isolation - amount)

/datum/sanity/proc/apply_medication(med_name, ticks)
	active_medications[med_name] = max(active_medications[med_name] || 0, ticks)
	// Amnestics and mood stabilizers also clear some trauma.
	var/relief = max(1, round(ticks / 5))
	for(var/trauma_type in traumas.Copy())
		var/amount = (trauma_type == TRAUMA_PSYCHOLOGICAL) ? relief : relief * 0.5
		remove_trauma(trauma_type, amount)
	insanity_level = max(0, insanity_level - relief)
	hallucination_level = max(0, hallucination_level - relief)

/datum/sanity/proc/update_hallucinations()
	// High hallucination pressure bleeds into F19's native hallucination system
	// only while sanity is actually low.
	if(sanity_level < 65 && hallucination_level > 40 && world.time > hallucination_cooldown)
		if(owner.stat == CONSCIOUS)
			owner.adjust_hallucination(20 SECONDS, hallucination_level / 10)
			if(owner.client && prob(35))
				spawn_crew_apparition(owner, pick(list("watcher", "walker", "chatter")), rand(20, 35) SECONDS)
			hallucination_cooldown = world.time + 30 SECONDS

/datum/sanity/proc/update_insanity_effects()
	active_insanity_effects.Cut()
	if(insanity_level >= 30)
		active_insanity_effects += INSANITY_PARANOIA
	if(insanity_level >= 50)
		active_insanity_effects += INSANITY_ANXIETY
	if(insanity_level >= 70)
		active_insanity_effects += pick(INSANITY_AGGRESSION, INSANITY_DEPRESSION, INSANITY_DISSOCIATION)
	if(insanity_level >= 90)
		active_insanity_effects += INSANITY_DELUSIONS

/datum/sanity/proc/check_sanity_state_change()
	previous_sanity_state = current_sanity_state
	switch(sanity_level)
		if(85 to 100)
			current_sanity_state = SANITY_GOOD
		if(65 to 84)
			current_sanity_state = SANITY_NEUTRAL
		if(45 to 64)
			current_sanity_state = SANITY_STRESSED
		if(30 to 44)
			current_sanity_state = SANITY_DISTRESSED
		if(15 to 29)
			current_sanity_state = SANITY_PANIC
		if(5 to 14)
			current_sanity_state = SANITY_INSANE
		else
			current_sanity_state = SANITY_CATASTROPHIC
	if(current_sanity_state == SANITY_CATASTROPHIC && previous_sanity_state != SANITY_CATASTROPHIC)
		sanity_breakdowns++
	// Research web: surviving full insanity and recovering is an insight trigger.
	if(previous_sanity_state in list(SANITY_INSANE, SANITY_CATASTROPHIC))
		if(!(current_sanity_state in list(SANITY_INSANE, SANITY_CATASTROPHIC)) && GLOB.scp_research_director)
			GLOB.scp_research_director.observe_event("cognitohazard_inoculation", null, owner)

/datum/sanity/proc/apply_behavioral_effects()
	if(INSANITY_AGGRESSION in active_insanity_effects)
		if(prob(1) && owner.stat == CONSCIOUS)
			owner.visible_message(SPAN_WARNING("[owner] lashes out at nothing!"))
	if(INSANITY_DISSOCIATION in active_insanity_effects)
		if(prob(0.5))
			owner.adjust_dizzy(10 SECONDS)
	if(current_sanity_state == SANITY_PANIC || current_sanity_state == SANITY_INSANE || current_sanity_state == SANITY_CATASTROPHIC)
		owner.hallucination_duration = max(owner.hallucination_duration, 5)

	update_skill_suppression()

// ---------------------------------------------------------------------------
// Mechanical teeth

// Skill suppression: one skill_buff datum whose debuff depth scales with
// how far the owner has descended. Reads naturally through every
// skill_check()/get_skill_value() in the codebase (surgery, tgui-skill
// gates, do_skilled delays...).
/datum/sanity/proc/skill_debuff_amount()
	switch(current_sanity_state)
		if(SANITY_GOOD, SANITY_NEUTRAL)
			return 0
		if(SANITY_STRESSED)
			return 0
		if(SANITY_DISTRESSED)
			return -1
		if(SANITY_PANIC)
			return -2
		if(SANITY_INSANE)
			return -3
		else // CATASTROPHIC
			return -4

/datum/sanity/proc/update_skill_suppression()
	var/depth = skill_debuff_amount()
	if(depth == 0)
		remove_skill_debuff()
		return
	if(skill_debuff && !QDELETED(skill_debuff))
		if(skill_debuff.buffs && skill_debuff.buffs[SKILL_MEDICAL] == depth)
			return // already correct
		skill_debuff.recalculate(sanity_debuff_list(depth))
		return
	// Apply a fresh one. limit = 1 prevents stacking duplicates.
	skill_debuff = owner.buff_skill(sanity_debuff_list(depth), 0, /datum/skill_buff/sanity)
	if(!skill_debuff) // skillset missing or clamp made it a no-op
		skill_debuff = null

/datum/sanity/proc/remove_skill_debuff()
	if(skill_debuff && !QDELETED(skill_debuff))
		skill_debuff.remove()
	skill_debuff = null

// Suppress EVERY skill equally -- fear doesn't pick what it eats.
/datum/sanity/proc/sanity_debuff_list(depth)
	var/list/debuffs = list()
	for(var/decl/hierarchy/skill/S in GLOB.skills)
		debuffs[S.type] = depth
	return debuffs

/datum/skill_buff/sanity
	limit = 1

// Episode engine: descending into PANIC/INSANE/CATASTROPHIC starts a timed
// episode that escalates through build/climax/fade phases. This supersedes
// the old fixed panic/collapse pulses; the mechanical symptoms (stamina,
// blur, stutter, weaken, hallucinations) live in the episode subclasses.

/datum/sanity/proc/update_episode()
	if(episode)
		if(!QDELETED(episode) && (current_sanity_state in list(SANITY_PANIC, SANITY_INSANE, SANITY_CATASTROPHIC)))
			episode.tick()
			if(world.time >= episode.ends_at)
				end_episode()
		else
			end_episode()
		return
	if(world.time < episode_cooldown)
		return
	var/episode_type = get_episode_for_state()
	if(episode_type)
		start_episode(episode_type)

/datum/sanity/proc/get_episode_for_state()
	switch(current_sanity_state)
		if(SANITY_PANIC)
			return /datum/sanity_episode/panic_attack
		if(SANITY_INSANE)
			return pick(/datum/sanity_episode/psychotic_break, /datum/sanity_episode/dissociative, /datum/sanity_episode/flashback)
		if(SANITY_CATASTROPHIC)
			return pick(/datum/sanity_episode/catatonic, /datum/sanity_episode/dissociative, /datum/sanity_episode/flashback, /datum/sanity_episode/psychotic_break)
	return null

/datum/sanity/proc/start_episode(episode_type)
	episode = new episode_type(src)
	episode.start()
	episode_cooldown = world.time + episode.duration + 30 SECONDS

/datum/sanity/proc/end_episode()
	if(!episode)
		return
	episode.on_end()
	QDEL_NULL(episode)
	paranoia_target = null

/datum/sanity_episode
	var/datum/sanity/sanity
	var/mob/living/carbon/human/owner
	var/started_at
	var/duration = 30 SECONDS
	var/ends_at
	var/next_symptom = 0
	var/symptom_interval = 5 SECONDS
	var/phase = "build"

/datum/sanity_episode/New(datum/sanity/S)
	sanity = S
	owner = S ? S.owner : null

/datum/sanity_episode/Destroy()
	sanity = null
	owner = null
	return ..()

/datum/sanity_episode/proc/start()
	started_at = world.time
	ends_at = world.time + duration
	next_symptom = world.time + symptom_interval
	on_start()

/datum/sanity_episode/proc/tick()
	if(!owner || owner.stat == DEAD)
		return
	var/progress = ends_at > started_at ? clamp(round((world.time - started_at) / (ends_at - started_at) * 100), 0, 100) : 100
	if(progress < 35)
		phase = "build"
	else if(progress < 75)
		phase = "climax"
	else
		phase = "fade"
	if(world.time >= next_symptom)
		next_symptom = world.time + symptom_interval
		on_symptom(phase)

/datum/sanity_episode/proc/on_start()
	return

/datum/sanity_episode/proc/on_symptom(episode_phase)
	return

/datum/sanity_episode/proc/on_end()
	return

/datum/sanity_episode/panic_attack
	duration = 30 SECONDS
	symptom_interval = 5 SECONDS

/datum/sanity_episode/panic_attack/on_start()
	if(!owner)
		return
	owner.adjust_hallucination(10 SECONDS, 15)
	to_chat(owner, SPAN_USERDANGER("Your pulse thunders in your ears. The edges of the room seem to darken and shift."))

/datum/sanity_episode/panic_attack/on_symptom(episode_phase)
	if(!owner)
		return
	owner.adjust_hallucination(5 SECONDS, 10)
	switch(episode_phase)
		if("build")
			owner.adjust_eye_blur(3 SECONDS)
			if(prob(40))
				owner.do_unique_hallucination(list(pick(
					/datum/hallucination/whisper,
					/datum/hallucination/sound/spooky,
				)))
		if("climax")
			owner.adjust_eye_blur(5 SECONDS)
			owner.do_unique_hallucination(list(pick(
				/datum/hallucination/whisper,
				/datum/hallucination/talking,
				/datum/hallucination/sound/danger,
				/datum/hallucination/sound/spooky,
				/datum/hallucination/peripheral_figure,
			)))
			to_chat(owner, SPAN_USERDANGER(pick(
				"You can't breathe -- everything is closing in!",
				"Your pulse thunders in your ears.",
				"Whispers crawl at the edge of your hearing.",
				"Something moves in the corner of your eye.",
			)))
		if("fade")
			owner.adjust_eye_blur(2 SECONDS)
			if(prob(30))
				owner.do_unique_hallucination(list(pick(
					/datum/hallucination/whisper,
					/datum/hallucination/sound/spooky,
				)))

/datum/sanity_episode/panic_attack/on_end()
	if(owner)
		to_chat(owner, SPAN_NOTICE("The whispers fade and your heart begins to slow, leaving you shaken but steady."))

/datum/sanity_episode/psychotic_break
	duration = 40 SECONDS
	symptom_interval = 5 SECONDS

/datum/sanity_episode/psychotic_break/on_start()
	if(!owner)
		return
	pick_paranoia_target()
	sanity.hallucination_level = clamp(sanity.hallucination_level + 15, 0, 100)
	owner.adjust_hallucination(20 SECONDS, 45)
	to_chat(owner, SPAN_USERDANGER("Something in your mind gives way. You can no longer trust what you see."))

/datum/sanity_episode/psychotic_break/proc/pick_paranoia_target()
	if(!owner || !sanity)
		return
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in oview(owner, 7))
		if(H != owner && H.stat != DEAD)
			candidates += H
	if(length(candidates))
		sanity.paranoia_target = pick(candidates)

/datum/sanity_episode/psychotic_break/on_symptom(episode_phase)
	if(!owner || !sanity)
		return
	owner.adjust_hallucination(10 SECONDS, 20)
	if(prob(35))
		owner.do_unique_hallucination(list(/datum/hallucination/peripheral_figure))
	if(sanity.paranoia_target && !QDELETED(sanity.paranoia_target))
		var/mob/living/carbon/human/target = sanity.paranoia_target
		to_chat(owner, SPAN_WARNING(pick(
			"[target] keeps glancing at you. Why?",
			"Do you see how [target] watches you? They know.",
			"[target] is planning something. You can feel it.",
			"[target] is not who they say they are.",
			"Don't turn your back on [target].",
			"[target] means you harm. You are certain of it.",
		)))

/datum/sanity_episode/psychotic_break/on_end()
	if(owner)
		to_chat(owner, SPAN_NOTICE("The waking nightmare recedes. The faces around you resolve into people again."))

/datum/sanity_episode/catatonic
	duration = 30 SECONDS
	symptom_interval = 6 SECONDS

/datum/sanity_episode/catatonic/on_start()
	if(!owner)
		return
	sanity.hallucination_level = clamp(sanity.hallucination_level + 20, 0, 100)
	owner.adjust_hallucination(25 SECONDS, 55)
	to_chat(owner, SPAN_USERDANGER("The world fractures at the edges of your vision. Sounds bend, and every shadow seems to move on its own."))

/datum/sanity_episode/catatonic/on_symptom(episode_phase)
	if(!owner)
		return
	owner.adjust_hallucination(10 SECONDS, 20)
	switch(episode_phase)
		if("build")
			if(prob(45))
				owner.do_unique_hallucination(list(pick(
					/datum/hallucination/whisper,
					/datum/hallucination/sound/spooky,
					/datum/hallucination/peripheral_figure,
				)))
		if("climax")
			owner.do_unique_hallucination(list(pick(
				/datum/hallucination/peripheral_figure,
				/datum/hallucination/whisper,
				/datum/hallucination/apparition,
				/datum/hallucination/talking,
				/datum/hallucination/sound/danger,
			)))
		if("fade")
			if(prob(30))
				owner.do_unique_hallucination(list(pick(
					/datum/hallucination/whisper,
					/datum/hallucination/sound/spooky,
				)))

/datum/sanity_episode/catatonic/on_end()
	if(owner)
		to_chat(owner, SPAN_NOTICE("The shapes and voices slowly resolve back into the ordinary world. You are left trembling, but lucid."))

/datum/sanity_episode/dissociative
	duration = 45 SECONDS
	symptom_interval = 5 SECONDS

/datum/sanity_episode/dissociative/on_start()
	if(!owner)
		return
	sanity.hallucination_level = clamp(sanity.hallucination_level + 20, 0, 100)
	owner.adjust_hallucination(20 SECONDS, 30)
	owner.adjust_dizzy(10 SECONDS)
	owner.adjust_eye_blur(4 SECONDS)
	to_chat(owner, SPAN_USERDANGER("You feel yourself slipping away. Your hands don't look like yours anymore. Nothing feels real."))

/datum/sanity_episode/dissociative/on_symptom(episode_phase)
	if(!owner)
		return
	owner.adjust_hallucination(8 SECONDS, 15)
	switch(episode_phase)
		if("build")
			if(prob(20))
				var/step_dir = pick(NORTH, SOUTH, EAST, WEST)
				owner.Move(get_step(owner, step_dir), step_dir)
			if(prob(15))
				to_chat(owner, SPAN_WARNING(pick(
					"Where are you? What is this place?",
					"Your hands... are those your hands?",
					"You can't feel your legs. Are they still there?")))
		if("climax")
			owner.adjust_dizzy(3 SECONDS)
			if(prob(35))
				var/step_dir = pick(NORTH, SOUTH, EAST, WEST)
				owner.Move(get_step(owner, step_dir), step_dir)
			if(prob(20))
				owner.do_unique_hallucination(list(pick(
					/datum/hallucination/peripheral_figure,
					/datum/hallucination/whisper)))
			if(prob(15))
				to_chat(owner, SPAN_WARNING(pick(
					"Someone else is in your body. Moving it.",
					"Nothing is real. None of this is real.",
					"You are watching yourself from very far away.")))
		if("fade")
			owner.adjust_eye_blur(2 SECONDS)
			if(prob(15))
				to_chat(owner, SPAN_WARNING("The world feels thin and far away."))

/datum/sanity_episode/dissociative/on_end()
	if(owner)
		to_chat(owner, SPAN_NOTICE("Reality snaps back into focus. You are back, and you are yourself again."))

/datum/sanity_episode/flashback
	duration = 30 SECONDS
	symptom_interval = 4 SECONDS

/datum/sanity_episode/flashback/on_start()
	if(!owner)
		return
	sanity.hallucination_level = clamp(sanity.hallucination_level + 25, 0, 100)
	sanity.insanity_level = clamp(sanity.insanity_level + 10, 0, 100)
	owner.adjust_hallucination(25 SECONDS, 45)
	shake_camera(owner, 8, 4)
	if(prob(60))
		owner.emote("scream")
	to_chat(owner, SPAN_USERDANGER("The memories come flooding back! You are there again!"))
	to_chat(owner, SPAN_DANGER(pick(
		"You relive the moment of your SCP exposure...",
		"The containment breach plays out before your eyes again...",
		"You couldn't save them. You couldn't save any of them...",
		"You are back in the dark. Something is breathing in the dark with you.")))

/datum/sanity_episode/flashback/on_symptom(episode_phase)
	if(!owner)
		return
	owner.adjust_hallucination(8 SECONDS, 15)
	switch(episode_phase)
		if("build")
			if(prob(25))
				shake_camera(owner, 3, 2)
			if(prob(20))
				to_chat(owner, SPAN_DANGER(pick(
					"You smell it again. Copper and rot.",
					"Your hands are shaking. Just like before.",
					"The sound of footsteps. Heavy. Getting closer.")))
		if("climax")
			shake_camera(owner, 4, 3)
			if(prob(25))
				owner.emote("scream")
			if(prob(30))
				owner.do_unique_hallucination(list(pick(
					/datum/hallucination/apparition,
					/datum/hallucination/peripheral_figure,
					/datum/hallucination/whisper)))
			if(prob(25))
				to_chat(owner, SPAN_DANGER(pick(
					"You hear the alarm. The containment alarm. It is happening again.",
					"Blood on the floor. On your hands. On the walls.",
					"You see them die, over and over.")))
		if("fade")
			owner.adjust_eye_blur(2 SECONDS)
			if(prob(20))
				to_chat(owner, SPAN_DANGER("The vision starts to blur and pull apart at the edges."))

/datum/sanity_episode/flashback/on_end()
	if(owner)
		to_chat(owner, SPAN_NOTICE("The visions fade, but the memories remain."))
	if(sanity)
		sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 5)

/datum/sanity/proc/get_data()
	return list(
		"sanity_level" = round(sanity_level),
		"state" = current_sanity_state,
		"insanity" = round(insanity_level),
		"traumas" = traumas.Copy(),
		"hallucination" = round(hallucination_level),
		"episode" = episode ? "[episode.type]" : null,
		"paranoia_target" = paranoia_target ? paranoia_target.real_name : null
	)

// ---------------------------------------------------------------------------
// Hooks into human Life.
// (The /mob/living/carbon/human/var/datum/sanity/sanity declaration lives in
// human_defines.dm so files loaded before this one can reference .sanity.)

/mob/living/carbon/human/New()
	sanity = new /datum/sanity(src)
	return ..()


// SCP proximity/interaction exposure entry points.
/mob/living/carbon/human/proc/adjust_sanity(amount, source)
	if(sanity)
		sanity.adjust_sanity(amount, source)

/mob/living/carbon/human/proc/traumatize(trauma_type, severity)
	if(sanity)
		sanity.add_trauma(trauma_type, severity)
