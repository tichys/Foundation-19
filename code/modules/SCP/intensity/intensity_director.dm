
#define INTENSITY_CALM 1
#define INTENSITY_TENSION 2
#define INTENSITY_ESCALATION 3
#define INTENSITY_CRISIS 4
#define INTENSITY_CATASTROPHE 5

SUBSYSTEM_DEF(intensity_director)
	name = "Intensity Director"
	wait = 30 SECONDS
	flags = SS_BACKGROUND

	var/intensity_score = 0
	var/intensity_tier = INTENSITY_CALM
	var/last_intensity_tier = INTENSITY_CALM

	var/breach_contribution = 0
	var/casualty_contribution = 0
	var/security_contribution = 0
	var/time_contribution = 0

	var/total_casualties_this_round = 0
	var/last_dead_players = 0
	var/round_start_time = 0

	var/last_event_time = 0
	var/next_scheduled_event_time = 0
	var/event_cooldown = 3 MINUTES
	var/last_catastrophe_time = 0
	var/catastrophe_cooldown = 15 MINUTES

	var/enabled = TRUE
	var/difficulty_vote_started = FALSE
	var/datum/storyteller_policy/policy

/datum/controller/subsystem/intensity_director/Initialize()
	round_start_time = world.time
	policy = new /datum/storyteller_policy
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(on_roundstart)))
	return ..()

/datum/controller/subsystem/intensity_director/fire()
	if(!enabled)
		return
	recalculate_intensity_score()
	if(policy)
		intensity_score = policy.modify_intensity(intensity_score)
	apply_anti_frustration()
	check_tier_transitions()
	maybe_schedule_event()

/datum/controller/subsystem/intensity_director/proc/get_active_breach_count()
	var/breaches = 0
	if(SSscp_persistence?.manager)
		for(var/desg in SSscp_persistence.manager.scp_instances)
			var/datum/scp_instance/instance = SSscp_persistence.manager.scp_instances[desg]
			if(instance && instance.containment_status == "breached")
				breaches++
	// Fall back to research tracker live states.
	if(!breaches && GLOB.scp_research_tracker)
		breaches = length(GLOB.scp_research_tracker.get_active_breaches())
	return breaches

/datum/controller/subsystem/intensity_director/proc/recalculate_intensity_score()
	var/breaches = get_active_breach_count()
	breach_contribution = min(breaches * 13, 40)

	var/dead_players = 0
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client)
			continue
		if(H.stat == DEAD)
			dead_players++
	total_casualties_this_round = dead_players
	if(dead_players > last_dead_players)
		var/new_deaths = dead_players - last_dead_players
		if(SSfacility_morale)
			SSfacility_morale.add_morale_modifier("casualty_[world.time]", -3 * new_deaths, "all", 8 MINUTES, 0)
	last_dead_players = dead_players
	if(dead_players > last_dead_players)
		var/new_deaths = dead_players - last_dead_players
		if(SSfacility_morale)
			SSfacility_morale.add_morale_modifier("casualty_[world.time]", -3 * new_deaths, "all", 8 MINUTES, 0)
	last_dead_players = dead_players
	casualty_contribution = min(dead_players * 4, 20)

	security_contribution = 0
	var/decl/security_state/security_state = decls_repository.get_decl(GLOB.using_map.security_state)
	// Security levels are ordered green->delta in all_security_levels; use index.
	var/current_index = security_state.all_security_levels.Find(security_state.current_security_level.type) - 1
	security_contribution = clamp(current_index * 3, 0, 10)

	var/round_minutes = (world.time - round_start_time) / (1 MINUTES)
	if(round_minutes < 10)
		time_contribution = 0
	else if(round_minutes < 20)
		time_contribution = 2
	else if(round_minutes < 40)
		time_contribution = 5
	else
		time_contribution = 8

	intensity_score = clamp(breach_contribution + casualty_contribution + security_contribution + time_contribution, 0, 100)

/datum/controller/subsystem/intensity_director/proc/apply_anti_frustration()
	// New-round mercy: early rounds stay calm regardless of score spikes.
	var/round_minutes = (world.time - round_start_time) / (1 MINUTES)
	if(round_minutes < 5 && intensity_tier > INTENSITY_TENSION)
		intensity_score = min(intensity_score, 20)
	// Casualty massacre damping: if over a third dead, don't pile more events.
	if(get_active_breach_count() >= 3)
		next_scheduled_event_time = max(next_scheduled_event_time, world.time + 5 MINUTES)

/datum/controller/subsystem/intensity_director/proc/check_tier_transitions()
	var/new_tier = INTENSITY_CALM
	switch(intensity_score)
		if(0 to 19) new_tier = INTENSITY_CALM
		if(20 to 39) new_tier = INTENSITY_TENSION
		if(40 to 59) new_tier = INTENSITY_ESCALATION
		if(60 to 79) new_tier = INTENSITY_CRISIS
		else new_tier = INTENSITY_CATASTROPHE

	if(new_tier != intensity_tier)
		last_intensity_tier = intensity_tier
		intensity_tier = new_tier
		announce_tier()

/datum/controller/subsystem/intensity_director/proc/announce_tier()
	var/msg
	switch(intensity_tier)
		if(INTENSITY_CALM)
			msg = "Site activity has returned to baseline. All personnel resume standard operations."
		if(INTENSITY_TENSION)
			msg = "Increased anomalous activity detected. Remain alert."
		if(INTENSITY_ESCALATION)
			msg = "Site conditions escalating. Security personnel to heightened readiness."
		if(INTENSITY_CRISIS)
			msg = "Site emergency conditions. All personnel follow emergency protocols."
		if(INTENSITY_CATASTROPHE)
			msg = "SITE-WIDE CATASTROPHIC EVENT IN PROGRESS. THIS IS NOT A DRILL."
	minor_announcement.Announce("[msg] Current threat level: [get_difficulty_label()].", "Site Activity Monitor")

/datum/controller/subsystem/intensity_director/proc/maybe_schedule_event()
	if(world.time < next_scheduled_event_time)
		return
	if(world.time < last_event_time + event_cooldown)
		return
	// Catastrophe gating.
	if(intensity_tier == INTENSITY_CATASTROPHE && world.time < last_catastrophe_time + catastrophe_cooldown)
		return

	trigger_tier_event()
	last_event_time = world.time
	var/mult = policy ? policy.event_cooldown_multiplier : 1
	next_scheduled_event_time = world.time + event_cooldown * (6 - intensity_tier) * 0.5 * mult

/datum/controller/subsystem/intensity_director/proc/trigger_tier_event()
	var/list/options = policy ? policy.get_event_options(intensity_tier) : null
	if(!length(options))
		options = default_event_options(intensity_tier)
	execute_event(pick(options))

/datum/controller/subsystem/intensity_director/proc/default_event_options(tier)
	switch(tier)
		if(INTENSITY_TENSION)
			return list("flicker", "false_alarm", "agitation")
		if(INTENSITY_ESCALATION)
			return list("power_fluctuation", "stress_escalation", "single_breach", "anomaly", "fauna", "anomalous_item")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "lockdown_drill", "anomaly", "fauna")
		if(INTENSITY_CATASTROPHE)
			return list("catastrophe")
	return list("calm")

// ---- Event implementations (F19-native) ----

/datum/controller/subsystem/intensity_director/proc/trigger_calm_event()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD && H.client && H.mind && H.ckey)
			candidates += H
	if(length(candidates))
		var/mob/living/carbon/human/H = pick(candidates)
		if(!SSengagement)
			log_game("Intensity Director: unable to award calm-period XP; engagement subsystem is unavailable.")
			return
		var/datum/engagement_data/E = SSengagement.get_player(H.ckey)
		if(!E)
			log_game("Intensity Director: unable to award calm-period XP to [H.ckey]; no engagement record was returned.")
			return
		var/xp = E.award_xp(25, "calm_period")
		SSengagement.save_data()
		to_chat(H, SPAN_NOTICE("You find a quiet moment at Site-53. <b>+[xp] XP</b>"))
	else if(SSfacility_pa)
		SSfacility_pa.broadcast_pa_message(SSfacility_pa.get_random_quote(), null, "Facility-Wide", null)
	else
		priority_announcement.Announce("Facility systems nominal. Scheduled maintenance proceeding.", "Automated Systems")

/datum/controller/subsystem/intensity_director/proc/execute_event(choice)
	var/desg
	switch(choice)
		if("calm")
			trigger_calm_event()
		if("catastrophe")
			trigger_catastrophe_event()
		if("flicker")
			priority_announcement.Announce("Minor power fluctuation detected in containment systems. Engineering notified.", "Automated Systems")
			flick_lights_random_zone()
		if("false_alarm")
			minor_announcement.Announce("Automated containment alarm triggered... sensor error confirmed. Resetting.", "Containment Systems")
		if("agitation")
			desg = pick_random_contained_scp()
			if(desg)
				var/atom/agitated_atom = get_scp_atom(desg)
				if(isliving(agitated_atom))
					var/mob/living/agitated_mob = agitated_atom
					agitated_mob.scp_set_agitated(2 MINUTES)
				minor_announcement.Announce("Behavioral sensors report elevated activity from SCP-[desg]. Monitoring escalated.", "Research Advisory")
		if("power_fluctuation")
			priority_announcement.Announce("Power grid instability in containment sectors. Backup generators priming.", "Engineering")
			flick_lights_random_zone()
		if("stress_escalation")
			desg = pick_random_contained_scp()
			if(desg)
				var/atom/stressed_atom = get_scp_atom(desg)
				if(istype(stressed_atom, /mob/living/scp))
					var/mob/living/scp/stressed_scp = stressed_atom
					stressed_scp.reduce_containment_integrity(round(12 * (policy ? policy.containment_drain_multiplier : 1)))
				priority_announcement.Announce("SCP-[desg] containment stress rising. All personnel clear the containment wing.", "Containment Command")
		if("single_breach")
			desg = pick_random_contained_scp()
			if(desg)
				var/atom/breaching_atom = get_scp_atom(desg)
				if(maybe_breach(breaching_atom))
					priority_announcement.Announce("WARNING: SCP-[desg] has breached containment. Security to containment wing immediately.", "Containment Command")
				else
					priority_announcement.Announce("WARNING: SCP-[desg] containment integrity compromised but holding. Security to containment wing.", "Containment Command")
		if("multi_warning")
			priority_announcement.Announce("MULTIPLE containment integrity warnings active. Full security response authorized.", "Containment Command")
		if("lockdown_drill")
			priority_announcement.Announce("Site lockdown drill initiated. All personnel to emergency stations.", "Site Director")
		if("anomaly")
			spawn_random_anomaly()
		if("fauna")
			spawn_fauna_near_personnel()
		if("anomalous_item")
			spawn_anomalous_item_near_personnel()

/datum/controller/subsystem/intensity_director/proc/spawn_fauna_near_personnel()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD && H.client && H.z)
			candidates += H
	if(!length(candidates))
		return FALSE
	var/mob/living/carbon/human/H = pick(candidates)
	var/turf/T = get_turf(H)
	if(!T)
		return FALSE
	var/turf/spawn_turf = get_step(T, pick(GLOB.alldirs)) || T
	spawn_anomalous_fauna(spawn_turf, rand(1, 2))
	priority_announcement.Announce("Anomalous fauna have manifested near personnel. Armed response advised.", "Anomaly Detection")
	return TRUE

/datum/controller/subsystem/intensity_director/proc/spawn_anomalous_item_near_personnel()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD && H.client && H.z)
			candidates += H
	if(!length(candidates))
		return FALSE
	var/mob/living/carbon/human/H = pick(candidates)
	var/turf/T = get_turf(H)
	if(!T)
		return FALSE
	var/turf/spawn_turf = get_step(T, pick(GLOB.alldirs)) || T
	spawn_anomalous_item(spawn_turf)
	priority_announcement.Announce("An anomalous object has manifested near personnel. Research Division advised.", "Anomaly Detection")
	return TRUE

/datum/controller/subsystem/intensity_director/proc/spawn_random_anomaly()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD && H.client && H.z)
			candidates += H
	if(!length(candidates))
		return FALSE
	var/mob/living/carbon/human/H = pick(candidates)
	var/turf/T = get_turf(H)
	if(!T)
		return FALSE
	var/anom_type = pick(/obj/effect/anomaly/grav, /obj/effect/anomaly/bluespace, /obj/effect/anomaly/flux, /obj/effect/anomaly/pyroclastic, /obj/effect/anomaly/hallucination)
	new anom_type(T)
	priority_announcement.Announce("A localized anomaly has manifested near personnel. Containment teams respond with neutralizers.", "Anomaly Detection")
	return TRUE

/datum/controller/subsystem/intensity_director/proc/trigger_catastrophe_event()
	last_catastrophe_time = world.time
	priority_announcement.Announce(
		"CASCADING CONTAINMENT FAILURE DETECTED. ALL PERSONNEL: ARMED RESPONSE IS AUTHORIZED. THIS IS NOT A DRILL.",
		"OMEGA PROTOCOL",
		'sounds/effects/siren.ogg'
	)
	for(var/i in 1 to 2)
		var/desg = pick_random_contained_scp()
		if(!desg)
			break
		maybe_breach(get_scp_atom(desg))

// ---- Helpers ----

/datum/controller/subsystem/intensity_director/proc/flick_lights_random_zone()
	// Simple ambient: find a random powered APC area and flick its lights.
	var/obj/machinery/power/apc/target_apc
	var/list/apcs = list()
	for(var/obj/machinery/power/apc/A in SSmachines.machinery)
		if(A.operating)
			apcs += A
	if(length(apcs))
		target_apc = pick(apcs)
		target_apc.energy_fail(10 SECONDS)

/datum/controller/subsystem/intensity_director/proc/pick_random_contained_scp()
	var/list/contained = list()
	if(SSscp_persistence?.manager)
		for(var/desg in SSscp_persistence.manager.scp_instances)
			var/datum/scp_instance/instance = SSscp_persistence.manager.scp_instances[desg]
			if(instance && instance.containment_status == "contained")
				var/datum/scp/SCPD = find_scp_by_designation(desg)
				if(SCPD && SCPD.classification == SCP_SAFE)
					continue
				contained += desg
	if(!length(contained))
		for(var/atom/A in GLOB.SCP_list)
			if(QDELETED(A) || !A.SCP || !A.SCP.designation)
				continue
			if(A.SCP.classification == SCP_SAFE)
				continue
			if(istype(A, /mob/living/scp))
				var/mob/living/scp/S = A
				if(S.breached)
					continue
			contained += A.SCP.designation
	return length(contained) ? pick(contained) : null

/datum/controller/subsystem/intensity_director/proc/get_scp_atom(desg)
	if(!desg)
		return null
	var/datum/scp/S = find_scp_by_designation(desg)
	return S ? S.parent : null

/datum/controller/subsystem/intensity_director/proc/maybe_breach(atom/A)
	if(istype(A, /mob/living/scp))
		var/mob/living/scp/S = A
		if(!S.breached && S.attempt_containment_breach())
			return S.breached
		return S.breached
	return FALSE

// Admin verb to override the director.
/client/proc/set_intensity_tier()
	set name = "Set Intensity Tier"
	set category = "Admin"
	set desc = "Force the intensity director to a specific tier."
	if(!check_rights(R_ADMIN))
		return
	var/choice = tgui_input_list(usr, "Set intensity tier:", "Intensity Director", list("Calm", "Tension", "Escalation", "Crisis", "Catastrophe", "Auto"))
	if(!choice)
		return
	var/datum/controller/subsystem/intensity_director/SS = SSintensity_director
	switch(choice)
		if("Calm")
			SS.enabled = FALSE
			SS.intensity_tier = INTENSITY_CALM
		if("Tension")
			SS.enabled = FALSE
			SS.intensity_tier = INTENSITY_TENSION
		if("Escalation")
			SS.enabled = FALSE
			SS.intensity_tier = INTENSITY_ESCALATION
		if("Crisis")
			SS.enabled = FALSE
			SS.intensity_tier = INTENSITY_CRISIS
		if("Catastrophe")
			SS.enabled = FALSE
			SS.intensity_tier = INTENSITY_CATASTROPHE
		if("Auto")
			SS.enabled = TRUE
			to_chat(usr, "Intensity director returned to automatic control.")
			return
	to_chat(usr, "Intensity tier forced to [choice]. Auto mode disabled.")
	SS.announce_tier()

/client/proc/set_storyteller_policy()
	set name = "Set Storyteller Policy"
	set category = "Admin"
	set desc = "Swap the intensity director's event policy."
	if(!check_rights(R_ADMIN))
		return
	var/list/policies = list("Standard", "Calm", "Chaotic", "Siege", "Research")
	var/choice = tgui_input_list(usr, "Select storyteller policy:", "Storyteller Policy", policies)
	if(!choice)
		return
	var/policy_type
	switch(choice)
		if("Standard")
			policy_type = /datum/storyteller_policy
		if("Calm")
			policy_type = /datum/storyteller_policy/calm
		if("Chaotic")
			policy_type = /datum/storyteller_policy/chaotic
		if("Siege")
			policy_type = /datum/storyteller_policy/siege
		if("Research")
			policy_type = /datum/storyteller_policy/research
	if(!policy_type)
		return
	SSintensity_director.policy = new policy_type()
	SSintensity_director.enabled = TRUE
	log_and_message_staff("STORYTELLER: [usr.ckey] set the intensity policy to [choice].")
	to_chat(usr, SPAN_NOTICE("Storyteller policy set to [choice]."))

/datum/controller/subsystem/intensity_director/proc/on_roundstart()
	if(!difficulty_vote_started)
		addtimer(CALLBACK(src, PROC_REF(begin_difficulty_vote)), 1 MINUTES)

/datum/controller/subsystem/intensity_director/proc/begin_difficulty_vote()
	if(difficulty_vote_started)
		return FALSE
	if(!enabled || !length(GLOB.clients) || !SSvote || SSvote.current_vote)
		return FALSE
	if(!SSvote.initiate_vote(/datum/vote/difficulty, "the site", null, FALSE))
		return FALSE
	difficulty_vote_started = TRUE
	for(var/client/voter in GLOB.clients)
		if(voter.mob)
			SSvote.tgui_interact(voter.mob)
	return TRUE

/datum/controller/subsystem/intensity_director/proc/get_difficulty_label()
	if(istype(policy, /datum/storyteller_policy/calm))
		return "Containment"
	if(istype(policy, /datum/storyteller_policy/chaotic))
		return "Elevated"
	if(istype(policy, /datum/storyteller_policy/siege))
		return "Crisis"
	if(istype(policy, /datum/storyteller_policy/research))
		return "Research"
	return "Standard"

/datum/controller/subsystem/intensity_director/proc/get_tier_label()
	switch(intensity_tier)
		if(INTENSITY_CALM)
			return "Calm"
		if(INTENSITY_TENSION)
			return "Tension"
		if(INTENSITY_ESCALATION)
			return "Escalation"
		if(INTENSITY_CRISIS)
			return "Crisis"
		if(INTENSITY_CATASTROPHE)
			return "Catastrophe"
	return "Unknown"

/mob/verb/site_threat_level()
	set name = "Site Threat Level"
	set category = "IC"
	set desc = "Report the current site threat level and intensity."
	if(!SSintensity_director)
		return
	to_chat(src, SPAN_NOTICE("Site threat level: <b>[SSintensity_director.get_difficulty_label()]</b>. Current intensity: <b>[SSintensity_director.get_tier_label()]</b>."))
