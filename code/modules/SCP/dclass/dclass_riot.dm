// SCP additions: D-class riot, negotiation and suppression system (D14).

#define DCLASS_RIOT_STAGE_NONE 0
#define DCLASS_RIOT_STAGE_UNREST 1
#define DCLASS_RIOT_STAGE_PROTEST 2
#define DCLASS_RIOT_STAGE_RIOT 3
#define DCLASS_RIOT_STAGE_UPRISING 4

/proc/dclass_is_dclass_mob(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	if(H.ckey && SSdclass?.manager?.dclass_players[H.ckey])
		return TRUE
	var/datum/job/J
	if(H.mind && H.mind.assigned_job)
		J = H.mind.assigned_job
	else if(H.job && SSjobs)
		J = SSjobs.get_by_title(H.job)
	if(J && J.class == CLASS_D)
		return TRUE
	return FALSE

/proc/dclass_is_security_mob(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	var/datum/job/J = H.mind?.assigned_job
	if(J && (J.department_flag & SEC))
		return TRUE
	var/obj/item/card/id/id = H.GetIdCard()
	if(id)
		for(var/access in id.access)
			if(findtext("[access]", "ACCESS_SECURITY"))
				return TRUE
	return FALSE

/datum/dclass_riot
	var/stage = DCLASS_RIOT_STAGE_NONE
	var/list/demands = list()
	var/list/rioting_dclass = list()
	var/list/willing_dclass = list()
	var/list/refused_dclass = list()
	var/mob/negotiator
	var/negotiation_progress = 0
	var/suppression_progress = 0
	var/timer_until_escalation = 0
	var/escalation_delay = 3 MINUTES
	var/last_reject_time = 0
	var/last_action_time = 0
	var/riot_active = FALSE
	var/partial_win = FALSE
	var/had_rioters = FALSE
	var/list/met_demands = list()

	var/static/list/demand_pool = list(
		"Better food rations",
		"Reduced experiment frequency",
		"Freedom of movement in LCZ",
		"Access to medical care",
		"Transfer to minimum security",
		"End of mandatory testing",
	)

/datum/dclass_riot/proc/get_stage_name()
	switch(stage)
		if(DCLASS_RIOT_STAGE_UNREST)
			return "Unrest"
		if(DCLASS_RIOT_STAGE_PROTEST)
			return "Protest"
		if(DCLASS_RIOT_STAGE_RIOT)
			return "Riot"
		if(DCLASS_RIOT_STAGE_UPRISING)
			return "Armed Uprising"
	return "Inactive"

/datum/dclass_riot/proc/start_riot(announce = TRUE)
	if(riot_active)
		return FALSE
	riot_active = TRUE
	stage = DCLASS_RIOT_STAGE_UNREST
	var/num_demands = rand(2, 3)
	demands = list()
	for(var/i in 1 to num_demands)
		var/demand = pick(demand_pool - demands)
		demands += demand
	met_demands = list()
	partial_win = FALSE
	negotiation_progress = 0
	suppression_progress = 0
	negotiator = null
	last_reject_time = 0
	last_action_time = 0
	had_rioters = FALSE
	refused_dclass = list()
	timer_until_escalation = escalation_delay
	if(SSdclass_riot && (!SSdclass_riot.current_riot || !SSdclass_riot.current_riot.riot_active))
		SSdclass_riot.current_riot = src
	collect_rioting_dclass()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.client)
			continue
		if(dclass_is_dclass_mob(H))
			H.verbs |= /mob/living/carbon/human/proc/dclass_riot_join
			H.verbs |= /mob/living/carbon/human/proc/dclass_riot_refuse
			to_chat(H, SPAN_WARNING("You feel a surge of defiance. The D-Class are organizing. You can join the unrest with the 'Join Riot' verb or stay out of it."))
		else if(dclass_is_security_mob(H))
			to_chat(H, SPAN_DANGER("The D-Class are refusing to follow orders!"))
			if(H.sanity)
				H.sanity.adjust_sanity(-10, "dclass_unrest")
	log_game("D-Class Riot started with [length(rioting_dclass)] rioters and [length(demands)] demands ([english_list(demands)]).")
	hook_story_arc_riot(1)
	if(announce)
		priority_announcement.Announce("D-Class unrest has been detected in the facility. Security personnel are advised to monitor the situation.", "Security Alert", 'sounds/effects/siren.ogg')
	return TRUE

/datum/dclass_riot/proc/collect_rioting_dclass()
	var/list/new_rioters = list()
	for(var/mob/living/carbon/human/H in rioting_dclass)
		if(QDELETED(H) || H.stat == DEAD)
			continue
		if(!dclass_is_dclass_mob(H))
			continue
		new_rioters += H
	rioting_dclass = new_rioters
	willing_dclass = rioting_dclass.Copy()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.client)
			continue
		if(!dclass_is_dclass_mob(H))
			continue
		if(!(H in willing_dclass))
			willing_dclass += H
		if(H in rioting_dclass)
			continue
		if(H in refused_dclass)
			continue
		if(prob(60))
			rioting_dclass += H
	if(length(rioting_dclass))
		had_rioters = TRUE

/datum/dclass_riot/proc/dclass_join(mob/living/carbon/human/H)
	if(!istype(H) || H.stat == DEAD)
		return FALSE
	if(!dclass_is_dclass_mob(H))
		return FALSE
	if(!riot_active)
		return FALSE
	if(H in rioting_dclass)
		to_chat(H, SPAN_NOTICE("You are already part of the unrest."))
		return FALSE
	refused_dclass -= H
	rioting_dclass += H
	if(!(H in willing_dclass))
		willing_dclass += H
	had_rioters = TRUE
	H.verbs |= /mob/living/carbon/human/proc/dclass_riot_join
	H.verbs |= /mob/living/carbon/human/proc/dclass_riot_refuse
	to_chat(H, SPAN_WARNING("You join the D-Class uprising!"))
	return TRUE

/datum/dclass_riot/proc/dclass_refuse(mob/living/carbon/human/H)
	if(!istype(H) || H.stat == DEAD)
		return FALSE
	if(!riot_active)
		return FALSE
	if(!(H in rioting_dclass) && !(H in willing_dclass))
		return FALSE
	rioting_dclass -= H
	refused_dclass |= H
	to_chat(H, SPAN_NOTICE("You step back from the unrest. You'll follow orders."))
	return TRUE

/datum/dclass_riot/proc/tick()
	if(!riot_active)
		return
	var/tick_delta = SSdclass_riot ? SSdclass_riot.wait : (5 SECONDS)
	timer_until_escalation -= tick_delta
	if(timer_until_escalation <= 0)
		escalate_riot()
		timer_until_escalation = max(1 MINUTE, escalation_delay - (stage * 30 SECONDS))
	collect_rioting_dclass()
	if(had_rioters && !length(rioting_dclass))
		end_riot(FALSE, "no_rioters_left")

/datum/dclass_riot/proc/escalate_riot()
	if(!riot_active)
		return FALSE
	if(stage >= DCLASS_RIOT_STAGE_UPRISING)
		return FALSE
	stage++
	switch(stage)
		if(DCLASS_RIOT_STAGE_PROTEST)
			priority_announcement.Announce("D-Class personnel are protesting in the cell blocks. Demands have been issued: [english_list(demands)].", "Security Alert")
			for(var/mob/living/carbon/human/H in rioting_dclass)
				if(QDELETED(H) || H.stat == DEAD)
					continue
				to_chat(H, SPAN_WARNING("You gather with the other D-Class, raising your voices in protest!"))
		if(DCLASS_RIOT_STAGE_RIOT)
			priority_announcement.Announce("ALERT: D-Class riot in progress! Security personnel engage immediately. Containment integrity at risk.", "Security Alert", 'sounds/effects/siren.ogg')
			for(var/mob/living/carbon/human/H in rioting_dclass)
				if(QDELETED(H) || H.stat == DEAD)
					continue
				to_chat(H, SPAN_DANGER("The riot has escalated! Fight for your freedom!"))
		if(DCLASS_RIOT_STAGE_UPRISING)
			priority_announcement.Announce("CRITICAL: D-Class armed uprising in progress! All security personnel respond with lethal force authorized. Containment breach imminent.", "Security Alert", 'sounds/effects/siren.ogg')
			for(var/mob/living/carbon/human/H in rioting_dclass)
				if(QDELETED(H) || H.stat == DEAD)
					continue
				to_chat(H, SPAN_USERDANGER("You have weapons now. This is the final stand!"))
	log_game("D-Class Riot escalated to stage [stage] ([get_stage_name()]).")
	hook_story_arc_riot(stage)
	return TRUE

/datum/dclass_riot/proc/attempt_negotiation(mob/negotiator_mob)
	if(!riot_active)
		return FALSE
	if(!istype(negotiator_mob, /mob/living/carbon/human))
		return FALSE
	var/mob/living/carbon/human/H = negotiator_mob
	if(!dclass_is_security_mob(H))
		to_chat(H, SPAN_WARNING("You lack the required access to negotiate with the D-Class."))
		return FALSE
	if(negotiator && !QDELETED(negotiator) && negotiator != H)
		to_chat(H, SPAN_WARNING("Someone is already negotiating with the D-Class."))
		return FALSE
	negotiator = H
	negotiation_progress = 0
	to_chat(H, SPAN_NOTICE("You begin negotiating with the D-Class rioters."))
	priority_announcement.Announce("Negotiations with D-Class rioters have begun.", "Security Alert")
	return TRUE

/datum/dclass_riot/proc/progress_negotiation(amount)
	if(!riot_active)
		return FALSE
	negotiation_progress = min(100, negotiation_progress + amount)
	if(negotiation_progress >= 100)
		if(stage > DCLASS_RIOT_STAGE_UNREST)
			stage--
			negotiation_progress = 0
			priority_announcement.Announce("D-Class rioters have agreed to de-escalate. Current stage: [get_stage_name()].", "Security Alert")
			if(stage <= DCLASS_RIOT_STAGE_UNREST)
				end_riot(FALSE, "negotiated")
		else
			end_riot(FALSE, "negotiated")
	return TRUE

/datum/dclass_riot/proc/meet_demand(demand)
	if(!riot_active)
		return FALSE
	if(!(demand in demands))
		return FALSE
	if(demand in met_demands)
		return FALSE
	met_demands += demand
	negotiation_progress = min(100, negotiation_progress + 40)
	for(var/mob/living/carbon/human/H in rioting_dclass)
		if(QDELETED(H) || H.stat == DEAD)
			continue
		to_chat(H, SPAN_NOTICE("The Foundation has agreed to: [demand]. Some rioters calm down."))
	priority_announcement.Announce("The Foundation has partially met D-Class demands: [demand].", "Security Alert")
	if(length(met_demands) >= length(demands) || negotiation_progress >= 100)
		partial_win = TRUE
		end_riot(FALSE, "demands_met")
	return TRUE

/datum/dclass_riot/proc/suppress_riot(amount)
	if(!riot_active)
		return FALSE
	suppression_progress = min(100, suppression_progress + amount)
	if(suppression_progress >= 100)
		end_riot(TRUE, "suppressed")
	return TRUE

/datum/dclass_riot/proc/apply_consequences(violent, was_partial)
	for(var/mob/living/carbon/human/H in rioting_dclass)
		if(QDELETED(H) || !H.ckey)
			continue
		var/datum/dclass_player/DP = SSdclass?.manager?.dclass_players[H.ckey]
		if(!DP && SSdclass?.manager)
			DP = SSdclass.manager.get_or_create_player(H.ckey, H)
		if(!DP)
			continue
		if(violent)
			DP.add_strike("Participation in a D-Class riot")
			DP.faction = DCLASS_FACTION_REBELS
		else
			var/gain = was_partial ? 10 : 5
			DP.trust_points = min(100, DP.trust_points + gain)
			DP.update_trust_level()

/datum/dclass_riot/proc/end_riot(violent = FALSE, reason = "resolved")
	if(!riot_active)
		return FALSE
	riot_active = FALSE
	var/old_stage = stage
	var/was_partial = partial_win
	var/list/list_of_met = met_demands.Copy()
	for(var/mob/living/carbon/human/H in rioting_dclass)
		if(QDELETED(H))
			continue
		H.verbs -= /mob/living/carbon/human/proc/dclass_riot_join
		H.verbs -= /mob/living/carbon/human/proc/dclass_riot_refuse
	apply_consequences(violent, was_partial)
	if(violent)
		priority_announcement.Announce("D-Class riot has been suppressed by force. Multiple casualties reported.", "Security Alert", 'sounds/effects/siren.ogg')
		for(var/mob/living/carbon/human/H in rioting_dclass)
			if(QDELETED(H) || H.stat == DEAD)
				continue
			if(prob(40))
				H.adjustBruteLoss(rand(30, 80))
		for(var/mob/living/carbon/human/H in GLOB.player_list)
			if(QDELETED(H) || H.stat == DEAD || !H.client)
				continue
			if(dclass_is_security_mob(H) && prob(30))
				H.adjustBruteLoss(rand(10, 30))
	else
		if(was_partial || length(list_of_met) > 0)
			priority_announcement.Announce("D-Class unrest has been resolved through negotiation. Demands partially met: [english_list(list_of_met)].", "Security Alert")
		else
			priority_announcement.Announce("D-Class unrest has been resolved peacefully. Demands have been partially addressed.", "Security Alert")
	log_game("D-Class Riot ended: [reason] (violent=[violent], stage=[old_stage], partial=[was_partial]).")
	var/riot_outcome = violent ? "suppressed" : (was_partial ? "demands_met" : reason)
	hook_story_arc_riot_end(riot_outcome)
	rioting_dclass = list()
	willing_dclass = list()
	refused_dclass = list()
	demands = list()
	met_demands = list()
	negotiator = null
	negotiation_progress = 0
	suppression_progress = 0
	partial_win = FALSE
	had_rioters = FALSE
	stage = DCLASS_RIOT_STAGE_NONE
	if(SSdclass_riot && SSdclass_riot.current_riot == src)
		SSdclass_riot.current_riot = null
	return TRUE

/datum/dclass_riot/proc/get_status_text()
	if(!riot_active)
		return "No active riot."
	var/list/lines = list(
		"Stage: [get_stage_name()]",
		"Escalation Timer: [round(timer_until_escalation / 10)]s",
		"Demands: [english_list(demands)]",
		"Met Demands: [english_list(met_demands)]",
		"Rioting D-Class: [length(rioting_dclass)]",
		"Negotiation Progress: [negotiation_progress]%",
		"Suppression Progress: [suppression_progress]%",
		"Negotiator: [negotiator ? negotiator.name : "None"]",
	)
	return jointext(lines, "<br>")

/datum/dclass_riot/proc/get_ui_data()
	return list(
		"riot_active" = riot_active,
		"stage" = stage,
		"stage_name" = get_stage_name(),
		"demands" = demands.Copy(),
		"met_demands" = met_demands.Copy(),
		"rioting_count" = length(rioting_dclass),
		"willing_count" = length(willing_dclass),
		"negotiation_progress" = negotiation_progress,
		"suppression_progress" = suppression_progress,
		"escalation_seconds" = round(timer_until_escalation / 10),
		"has_negotiator" = negotiator ? TRUE : FALSE,
		"negotiator_name" = negotiator ? negotiator.name : "",
		"partial_win" = partial_win,
		"action_ready" = (!last_action_time || (world.time - last_action_time) >= 10 SECONDS) ? TRUE : FALSE,
		"reject_ready" = (!last_reject_time || (world.time - last_reject_time) >= 30 SECONDS) ? TRUE : FALSE,
	)

SUBSYSTEM_DEF(dclass_riot)
	name = "D-Class Riot"
	wait = 5 SECONDS
	flags = SS_BACKGROUND
	var/datum/dclass_riot/current_riot = null
	var/riot_chance = 10
	var/min_dclass_for_riot = 3

/datum/controller/subsystem/dclass_riot/fire()
	if(current_riot)
		if(current_riot.riot_active)
			current_riot.tick()
		else
			current_riot = null

/datum/controller/subsystem/dclass_riot/proc/count_active_dclass()
	var/count = 0
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.client)
			continue
		if(dclass_is_dclass_mob(H))
			count++
	return count

/datum/controller/subsystem/dclass_riot/proc/can_start_riot()
	if(current_riot && current_riot.riot_active)
		return FALSE
	return count_active_dclass() >= min_dclass_for_riot

/datum/controller/subsystem/dclass_riot/proc/start_riot(announce = TRUE)
	if(current_riot && current_riot.riot_active)
		return FALSE
	var/datum/dclass_riot/R = new
	current_riot = R
	if(!R.start_riot(announce))
		current_riot = null
		return FALSE
	return TRUE

/datum/controller/subsystem/dclass_riot/proc/trigger_riot_check(forced = FALSE)
	if(!forced)
		if(!can_start_riot())
			return FALSE
		if(!prob(riot_chance))
			return FALSE
	return start_riot()

/mob/living/carbon/human/proc/dclass_riot_join()
	set name = "Join Riot"
	set category = "D-Class"
	set desc = "Join the D-Class riot."
	if(!SSdclass_riot || !SSdclass_riot.current_riot || !SSdclass_riot.current_riot.riot_active)
		to_chat(src, SPAN_WARNING("There is no active riot to join."))
		return
	if(!dclass_is_dclass_mob(src))
		return
	SSdclass_riot.current_riot.dclass_join(src)

/mob/living/carbon/human/proc/dclass_riot_refuse()
	set name = "Refuse Riot"
	set category = "D-Class"
	set desc = "Refuse to participate in the D-Class riot."
	if(!SSdclass_riot || !SSdclass_riot.current_riot || !SSdclass_riot.current_riot.riot_active)
		to_chat(src, SPAN_NOTICE("There is no active riot."))
		return
	if(!dclass_is_dclass_mob(src))
		return
	SSdclass_riot.current_riot.dclass_refuse(src)

/obj/machinery/computer/dclass_riot_console
	name = "D-Class Riot Control Console"
	desc = "A secure console for monitoring and responding to D-Class riots."
	icon = 'icons/obj/computer.dmi'
	icon_state = "security"
	anchored = TRUE
	density = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 200
	req_access = list(list(ACCESS_SECURITY_LVL1, ACCESS_SECURITY_LVL2, ACCESS_SECURITY_LVL3, ACCESS_SECURITY_LVL4, ACCESS_SECURITY_LVL5))

/obj/machinery/computer/dclass_riot_console/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/computer/dclass_riot_console/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DClassRiotConsole", "D-Class Riot Control")
		ui.open()

/obj/machinery/computer/dclass_riot_console/tgui_state(mob/user)
	return GLOB.physical_tgui_state

/obj/machinery/computer/dclass_riot_console/tgui_data(mob/user)
	var/list/data = list()
	var/datum/dclass_riot/riot = SSdclass_riot?.current_riot
	data["has_access"] = allowed(user) ? TRUE : FALSE
	if(riot && riot.riot_active)
		var/list/riot_data = riot.get_ui_data()
		for(var/key in riot_data)
			data[key] = riot_data[key]
	else
		data["riot_active"] = FALSE
		data["stage"] = DCLASS_RIOT_STAGE_NONE
		data["stage_name"] = "Inactive"
		data["demands"] = list()
		data["met_demands"] = list()
		data["rioting_count"] = 0
		data["willing_count"] = 0
		data["negotiation_progress"] = 0
		data["suppression_progress"] = 0
		data["escalation_seconds"] = 0
		data["has_negotiator"] = FALSE
		data["negotiator_name"] = ""
		data["partial_win"] = FALSE
		data["action_ready"] = FALSE
		data["reject_ready"] = FALSE
	data["can_manage"] = (data["riot_active"] && data["has_access"]) ? TRUE : FALSE
	return data

/obj/machinery/computer/dclass_riot_console/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/user = usr
	var/datum/dclass_riot/riot = SSdclass_riot?.current_riot
	if(!riot || !riot.riot_active || !ishuman(user) || !allowed(user))
		return TRUE
	switch(action)
		if("negotiate")
			if(riot.attempt_negotiation(user))
				. = TRUE
		if("authorize_suppression")
			if(riot.last_action_time && (world.time - riot.last_action_time) < 10 SECONDS)
				to_chat(user, SPAN_WARNING("Action cooldown in effect. Wait a moment."))
				return TRUE
			riot.last_action_time = world.time
			riot.suppress_riot(25)
			to_chat(user, SPAN_NOTICE("Suppression forces authorized. Progress: [riot.suppression_progress]%"))
			. = TRUE
		if("accept_demands")
			if(riot.last_action_time && (world.time - riot.last_action_time) < 10 SECONDS)
				to_chat(user, SPAN_WARNING("Action cooldown in effect. Wait a moment."))
				return TRUE
			riot.last_action_time = world.time
			riot.progress_negotiation(30)
			to_chat(user, SPAN_NOTICE("Demands partially accepted. Negotiation progress: [riot.negotiation_progress]%"))
			. = TRUE
		if("meet_demand")
			var/demand = params["demand"]
			if(demand && riot.meet_demand(demand))
				. = TRUE
		if("reject_demands")
			if(riot.last_reject_time && (world.time - riot.last_reject_time) < 30 SECONDS)
				to_chat(user, SPAN_WARNING("Demands were recently rejected. The rioters won't listen again so soon."))
				return TRUE
			riot.last_reject_time = world.time
			if(riot.stage < DCLASS_RIOT_STAGE_UPRISING)
				riot.escalate_riot()
			else
				to_chat(user, SPAN_WARNING("The rioters are past negotiations. Only force will end this now."))
			to_chat(user, SPAN_WARNING("Demands rejected. The situation escalates!"))
			. = TRUE
	return TRUE
