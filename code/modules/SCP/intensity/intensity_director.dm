
#define INTENSITY_CALM 1
#define INTENSITY_TENSION 2
#define INTENSITY_ESCALATION 3
#define INTENSITY_CRISIS 4
#define INTENSITY_CATASTROPHE 5
#define INTENSITY_GRACE_MINUTES 30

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
	var/riot_contribution = 0
	var/time_contribution = 0

	var/total_casualties_this_round = 0
	var/last_dead_players = 0
	var/round_start_time = 0

	var/last_event_time = 0
	var/next_scheduled_event_time = 0
	var/event_cooldown = 4 MINUTES
	var/last_catastrophe_time = 0
	var/catastrophe_cooldown = 15 MINUTES

	var/enabled = TRUE
	var/tier_forced = FALSE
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
	if(!SSticker || !SSticker.HasRoundStarted())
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
	casualty_contribution = min(dead_players * 4, 20)

	security_contribution = 0
	var/decl/security_state/security_state = decls_repository.get_decl(GLOB.using_map.security_state)
	// Security levels are ordered green->delta in all_security_levels; use index.
	var/current_index = security_state.all_security_levels.Find(security_state.current_security_level.type) - 1
	security_contribution = clamp(current_index * 3, 0, 10)

	riot_contribution = 0
	if(SSdclass_riot?.current_riot?.riot_active)
		riot_contribution = min(SSdclass_riot.current_riot.stage * 2, 8)

	var/round_minutes = (world.time - round_start_time) / (1 MINUTES)
	var/time_pressure_multiplier = policy ? policy.time_pressure_multiplier : 1
	time_contribution = clamp((round_minutes - INTENSITY_GRACE_MINUTES) * 0.8 * time_pressure_multiplier, 0, 80)

	intensity_score = clamp(breach_contribution + casualty_contribution + security_contribution + riot_contribution + time_contribution, 0, 100)

/datum/controller/subsystem/intensity_director/proc/apply_anti_frustration()
	// Casualty massacre damping: if over a third dead, don't pile more events.
	if(get_active_breach_count() >= 3)
		next_scheduled_event_time = max(next_scheduled_event_time, world.time + 5 MINUTES)

/datum/controller/subsystem/intensity_director/proc/check_tier_transitions()
	if(tier_forced)
		return
	var/round_minutes = (world.time - round_start_time) / (1 MINUTES)
	if(round_minutes < INTENSITY_GRACE_MINUTES)
		if(intensity_tier != INTENSITY_CALM)
			last_intensity_tier = intensity_tier
			intensity_tier = INTENSITY_CALM
			announce_tier()
		return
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
			msg = "Site activity has returned to baseline and is now calm. All personnel resume standard operations."
		if(INTENSITY_TENSION)
			msg = "Increased anomalous activity detected, tense conditions. Remain alert."
		if(INTENSITY_ESCALATION)
			msg = "Site conditions have escalated rapidly! any security personnel are to increase security measures."
		if(INTENSITY_CRISIS)
			msg = "Site emergency conditions are now active. All site personnel should follow emergency protocols and ensure callouts are reported for dangerous situations."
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

	var/fired = trigger_tier_event()
	last_event_time = world.time
	var/mult = policy ? policy.event_cooldown_multiplier : 1
	if(!fired)
		next_scheduled_event_time = world.time + 1 MINUTE
		return
	next_scheduled_event_time = world.time + max(45 SECONDS, event_cooldown * (6 - intensity_tier) * 0.5 * mult)

/datum/controller/subsystem/intensity_director/proc/trigger_tier_event(forced = FALSE)
	var/list/options = policy ? policy.get_event_options(intensity_tier) : null
	if(!length(options))
		options = default_event_options(intensity_tier)
	if(!forced && scp_lowpop_suppression_active())
		var/list/filtered = list()
		for(var/choice in options)
			if(choice in list("single_breach", "multi_warning", "stress_escalation", "agitation", "catastrophe", "dclass_riot"))
				continue
			filtered += choice
		options = filtered
	var/list/remaining = options.Copy()
	while(length(remaining))
		var/choice = pick(remaining)
		remaining -= choice
		if(execute_event(choice, forced))
			log_game("Intensity Director: triggered event '[choice]' at tier [get_tier_label()] (score [intensity_score]).")
			return TRUE
	return FALSE

/datum/controller/subsystem/intensity_director/proc/get_tier_event_options()
	var/list/options = policy ? policy.get_event_options(intensity_tier) : null
	if(!length(options))
		options = default_event_options(intensity_tier)
	return options

/datum/controller/subsystem/intensity_director/proc/force_tier_event(choice = null)
	var/fired
	if(choice)
		fired = execute_event(choice, TRUE)
	else
		fired = trigger_tier_event(TRUE)
	if(fired)
		last_event_time = world.time
	return fired

/datum/controller/subsystem/intensity_director/proc/set_tier_by_label(choice)
	if(!choice)
		return FALSE
	if(choice == "Auto")
		enabled = TRUE
		tier_forced = FALSE
		return TRUE
	enabled = TRUE
	tier_forced = TRUE
	switch(choice)
		if("Calm")
			intensity_tier = INTENSITY_CALM
		if("Tension")
			intensity_tier = INTENSITY_TENSION
		if("Escalation")
			intensity_tier = INTENSITY_ESCALATION
		if("Crisis")
			intensity_tier = INTENSITY_CRISIS
		if("Catastrophe")
			intensity_tier = INTENSITY_CATASTROPHE
	last_event_time = 0
	next_scheduled_event_time = 0
	announce_tier()
	return TRUE

/datum/controller/subsystem/intensity_director/proc/default_event_options(tier)
	switch(tier)
		if(INTENSITY_TENSION)
			return list("flicker", "false_alarm", "agitation", "dclass_riot")
		if(INTENSITY_ESCALATION)
			return list("power_fluctuation", "stress_escalation", "single_breach", "anomaly", "fauna", "anomalous_item", "dclass_riot")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "lockdown_drill", "anomaly", "fauna", "anomalous_item", "stress_escalation", "single_breach")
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

/datum/controller/subsystem/intensity_director/proc/execute_event(choice, forced = FALSE)
	var/desg
	switch(choice)
		if("calm")
			trigger_calm_event()
			return TRUE
		if("catastrophe")
			return trigger_catastrophe_event(forced)
		if("flicker")
			priority_announcement.Announce("Minor power fluctuation detected in containment systems. Engineering notified.", "Automated Systems")
			flick_lights_random_zone()
			return TRUE
		if("false_alarm")
			minor_announcement.Announce("Automated containment alarm triggered... sensor error confirmed. Resetting.", "Containment Systems")
			flick_lights_random_zone()
			return TRUE
		if("agitation")
			desg = pick_random_contained_scp(forced)
			if(!desg)
				return FALSE
			var/atom/agitated_atom = get_scp_atom(desg)
			if(isliving(agitated_atom))
				var/mob/living/agitated_mob = agitated_atom
				agitated_mob.scp_set_agitated(2 MINUTES)
			minor_announcement.Announce("Behavioral sensors report elevated activity from SCP-[desg]. Monitoring escalated.", "Research Advisory")
			return TRUE
		if("power_fluctuation")
			priority_announcement.Announce("Power grid instability in containment sectors. Lights may flicker.", "Engineering")
			flick_lights_random_zone()
			return TRUE
		if("stress_escalation")
			desg = pick_random_contained_scp(forced)
			if(!desg)
				return FALSE
			var/drain_amount = round(12 * (policy ? policy.containment_drain_multiplier : 1))
			if(SScontainment_integrity)
				SScontainment_integrity.damage_scp(desg, drain_amount)
			else
				var/atom/stressed_atom = get_scp_atom(desg)
				if(istype(stressed_atom, /mob/living/scp))
					var/mob/living/scp/stressed_scp = stressed_atom
					stressed_scp.reduce_containment_integrity(drain_amount)
			priority_announcement.Announce("SCP-[desg] containment stress rising. All personnel clear the containment chamber.", "Containment Command")
			return TRUE
		if("single_breach")
			desg = pick_random_contained_scp(forced)
			if(!desg)
				return FALSE
			var/atom/breaching_atom = get_scp_atom(desg)
			if(maybe_breach(breaching_atom, forced))
				priority_announcement.Announce("WARNING: SCP-[desg] has breached containment. Security to containment wing immediately.", "Containment Command")
			else
				if(SScontainment_integrity)
					SScontainment_integrity.damage_scp(desg, 15)
				priority_announcement.Announce("WARNING: SCP-[desg] containment integrity compromised but holding. Security to containment chamber.", "Containment Command")
			return TRUE
		if("multi_warning")
			priority_announcement.Announce("MULTIPLE containment integrity warnings active. Full security response authorized.", "Containment Command")
			if(SScontainment_integrity)
				SScontainment_integrity.damage_random_scp(round(8 * (policy ? policy.containment_drain_multiplier : 1)))
			flick_lights_random_zone()
			return TRUE
		if("lockdown_drill")
			priority_announcement.Announce("Site lockdown drill initiated. All personnel to emergency stations.", "Site Director")
			flick_lights_random_zone()
			return TRUE
		if("dclass_riot")
			if(SSdclass_riot && SSdclass_riot.trigger_riot_check(TRUE))
				return TRUE
			return FALSE
		if("anomaly")
			return spawn_random_anomaly()
		if("fauna")
			return spawn_fauna_near_personnel()
		if("anomalous_item")
			return spawn_anomalous_item_near_personnel()
	return FALSE

/datum/controller/subsystem/intensity_director/proc/get_safe_event_turf(atom/center, max_range = 4)
	if(!center)
		return null
	for(var/i in 1 to 15)
		var/turf/T = get_random_turf_in_range(center, max_range, 1)
		if(!T || T.density)
			continue
		var/blocked = FALSE
		for(var/atom/movable/AM in T)
			if(AM.density)
				blocked = TRUE
				break
		if(!blocked)
			return T
	var/turf/base = get_turf(center)
	if(base && !base.density)
		return base
	return null

/datum/controller/subsystem/intensity_director/proc/spawn_fauna_near_personnel()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD && H.client && H.z)
			candidates += H
	if(!length(candidates))
		return FALSE
	var/mob/living/carbon/human/H = pick(candidates)
	var/turf/spawn_turf = get_safe_event_turf(H, 4)
	if(!spawn_turf)
		return FALSE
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
	var/turf/spawn_turf = get_safe_event_turf(H, 4)
	if(!spawn_turf)
		return FALSE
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
	var/turf/spawn_turf = get_safe_event_turf(H, 4)
	if(!spawn_turf)
		return FALSE
	var/anom_type = pick(/obj/effect/anomaly/grav, /obj/effect/anomaly/bluespace, /obj/effect/anomaly/flux, /obj/effect/anomaly/pyroclastic, /obj/effect/anomaly/hallucination)
	new anom_type(spawn_turf)
	priority_announcement.Announce("A localized anomaly has manifested near personnel. Containment teams respond with neutralizers.", "Anomaly Detection")
	return TRUE

/datum/controller/subsystem/intensity_director/proc/trigger_catastrophe_event(forced = FALSE)
	last_catastrophe_time = world.time
	priority_announcement.Announce(
		"CASCADING CONTAINMENT FAILURE DETECTED. ALL PERSONNEL: ARMED RESPONSE IS AUTHORIZED. THIS IS NOT A DRILL.",
		"OMEGA PROTOCOL",
		'sounds/effects/siren.ogg'
	)
	for(var/i in 1 to 2)
		var/desg = pick_random_contained_scp(forced)
		if(!desg)
			break
		maybe_breach(get_scp_atom(desg), forced)
	spawn_random_anomaly()
	if(SScontainment_integrity)
		SScontainment_integrity.damage_random_scp(20)
	return TRUE

// ---- Helpers ----

/datum/controller/subsystem/intensity_director/proc/flick_lights_random_zone()
	// Simple ambient: find a random powered APC area and flick its lights.
	var/obj/machinery/apc/target_apc
	var/list/apcs = list()
	for(var/obj/machinery/apc/A in SSmachines.machinery)
		if(A.operating)
			apcs += A
	if(length(apcs))
		target_apc = pick(apcs)
		target_apc.energy_fail(10 SECONDS)

/datum/controller/subsystem/intensity_director/proc/pick_random_contained_scp(forced = FALSE)
	var/list/contained = list()
	if(SSscp_persistence?.manager)
		for(var/desg in SSscp_persistence.manager.scp_instances)
			var/datum/scp_instance/instance = SSscp_persistence.manager.scp_instances[desg]
			if(instance && instance.containment_status == "contained")
				var/atom/SCP_atom = get_scp_atom(desg)
				if(!SCP_atom || QDELETED(SCP_atom) || !SCP_atom.SCP)
					continue
				if(!SCP_atom.SCP.is_alertable_containment())
					continue
				if(!forced && !scp_can_autonomously_breach(SCP_atom))
					continue
				contained |= desg
	if(!length(contained))
		for(var/atom/A in GLOB.SCP_list)
			if(QDELETED(A) || !A.SCP || !A.SCP.designation)
				continue
			if(!A.SCP.is_alertable_containment())
				continue
			if(istype(A, /mob/living/scp))
				var/mob/living/scp/S = A
				if(S.breached)
					continue
			if(!forced && !scp_can_autonomously_breach(A))
				continue
			contained |= A.SCP.designation
	return length(contained) ? pick(contained) : null

/datum/controller/subsystem/intensity_director/proc/get_scp_atom(desg)
	if(!desg)
		return null
	var/datum/scp/S = find_scp_by_designation(desg)
	return S ? S.parent : null

/datum/controller/subsystem/intensity_director/proc/find_breach_turf(atom/A, min_distance = 4, max_distance = 20)
	if(!A)
		return null
	var/area/starting_area = get_area(A)
	var/datum/containment_zone/starting_zone = starting_area ? starting_area.get_containment_zone() : null
	for(var/i in 1 to 25)
		var/turf/T = get_random_turf_in_range(A, max_distance, min_distance)
		if(!T || T.density)
			continue
		var/area/T_area = get_area(T)
		var/datum/containment_zone/T_zone = T_area ? T_area.get_containment_zone() : null
		if(starting_zone && T_zone == starting_zone)
			continue
		var/blocked = FALSE
		for(var/atom/movable/AM in T)
			if(AM.density && AM != A)
				blocked = TRUE
				break
		if(blocked)
			continue
		return T
	return null

/datum/controller/subsystem/intensity_director/proc/maybe_breach(atom/A, forced = FALSE)
	if(!A || QDELETED(A) || !A.SCP)
		return FALSE
	if(!A.SCP.is_alertable_containment())
		return FALSE
	if(!forced && !scp_can_autonomously_breach(A, forced))
		return FALSE
	var/designation = A.SCP.designation
	if(istype(A, /mob/living/scp))
		var/mob/living/scp/S = A
		if(!S.breached)
			S.breach_containment(forced)
		if(S.breached)
			var/turf/destination = find_breach_turf(A)
			if(destination)
				S.forceMove(destination)
		return S.breached
	var/datum/scp_research/research = A.SCP.research || (GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null)
	if(research && research.containment_status == SCP_BREACHED)
		return TRUE
	if(research)
		research.set_containment_status(SCP_BREACHED)
	else
		hook_scp_breach(designation, A)
	if(istype(A, /atom/movable))
		var/atom/movable/AM = A
		var/turf/destination = find_breach_turf(A)
		if(destination && !AM.anchored)
			AM.forceMove(destination)
	return TRUE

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
	if(choice == "Auto")
		SS.enabled = TRUE
		SS.tier_forced = FALSE
		to_chat(usr, "Intensity director returned to automatic control.")
		return
	SS.enabled = TRUE
	SS.tier_forced = TRUE
	switch(choice)
		if("Calm")
			SS.intensity_tier = INTENSITY_CALM
		if("Tension")
			SS.intensity_tier = INTENSITY_TENSION
		if("Escalation")
			SS.intensity_tier = INTENSITY_ESCALATION
		if("Crisis")
			SS.intensity_tier = INTENSITY_CRISIS
		if("Catastrophe")
			SS.intensity_tier = INTENSITY_CATASTROPHE
	SS.last_event_time = 0
	SS.next_scheduled_event_time = 0
	to_chat(usr, "Intensity tier forced to [choice]. Automatic tier changes disabled.")
	SS.announce_tier()

/client/proc/force_storyteller_event()
	set name = "Force Storyteller Event"
	set category = "Admin"
	set desc = "Trigger a storyteller event appropriate to the current intensity tier."
	if(!check_rights(R_ADMIN))
		return
	var/datum/controller/subsystem/intensity_director/SS = SSintensity_director
	if(!SS)
		to_chat(usr, SPAN_WARNING("Intensity director is unavailable."))
		return
	var/list/options = SS.policy ? SS.policy.get_event_options(SS.intensity_tier) : null
	if(!length(options))
		options = SS.default_event_options(SS.intensity_tier)
	if(!length(options))
		to_chat(usr, SPAN_WARNING("No storyteller events are available at this tier."))
		return
	var/choice = tgui_input_list(usr, "Choose a storyteller event ([SS.get_tier_label()]):", "Force Storyteller Event", options)
	if(!choice)
		return
	if(SS.execute_event(choice, TRUE))
		SS.last_event_time = world.time
		log_and_message_staff("STORYTELLER: [usr.ckey] forced event [choice] at intensity tier [SS.get_tier_label()].")
		to_chat(usr, SPAN_NOTICE("Triggered storyteller event: [choice]."))
	else
		to_chat(usr, SPAN_WARNING("Event [choice] had no valid target."))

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
	if(SSfoundation_events)
		SSfoundation_events.apply_policy(SSintensity_director.policy)
	log_and_message_staff("STORYTELLER: [usr.ckey] set the intensity policy to [choice].")
	to_chat(usr, SPAN_NOTICE("Storyteller policy set to [choice]."))

/datum/controller/subsystem/intensity_director/proc/on_roundstart()
	round_start_time = world.time
	last_dead_players = 0
	total_casualties_this_round = 0
	last_event_time = 0
	next_scheduled_event_time = world.time + event_cooldown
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
