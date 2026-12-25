// MTF tactical squad layer: squad state, formations, objectives, protocols and leader orders (D22).

#define MTF_SQUAD_STATUS_STAGING "staging"
#define MTF_SQUAD_STATUS_ACTIVE "active"
#define MTF_SQUAD_STATUS_ENGAGED "engaged"
#define MTF_SQUAD_STATUS_EXTRACTED "extracted"

GLOBAL_LIST_INIT(mtf_formations, list(
	"wedge" = list(
		list(0, 0), list(1, 1), list(1, -1), list(2, 2), list(2, -2),
		list(3, 3), list(3, -3), list(4, 4), list(4, -4), list(5, 5), list(5, -5), list(6, 6),
	),
	"line" = list(
		list(0, 0), list(1, 0), list(-1, 0), list(2, 0), list(-2, 0),
		list(3, 0), list(-3, 0), list(4, 0), list(-4, 0), list(5, 0), list(-5, 0), list(6, 0),
	),
	"column" = list(
		list(0, 0), list(0, 1), list(0, -1), list(0, 2), list(0, -2),
		list(0, 3), list(0, -3), list(0, 4), list(0, -4), list(0, 5), list(0, -5), list(0, 6),
	),
	"spread" = list(
		list(0, 0), list(2, 2), list(-2, 2), list(2, -2), list(-2, -2),
		list(3, 0), list(-3, 0), list(0, 3), list(0, -3), list(4, 4), list(-4, 4), list(4, -4),
	),
))

GLOBAL_LIST_INIT(mtf_objectives, list(
	"recontain" = "Recontain target anomaly",
	"eliminate" = "Neutralize target threat",
	"protect" = "Protect designated asset or personnel",
	"secure" = "Secure and hold the area",
	"extract" = "Extract squad or target",
	"hold" = "Hold position and await orders",
))

GLOBAL_LIST_INIT(mtf_engagement_protocols, list(
	"standard" = "Standard rules of engagement",
	"lethal" = "Lethal force authorized",
	"nonlethal" = "Non-lethal force preferred",
	"hold_fire" = "Hold fire unless fired upon",
	"cautious" = "Cautious advance; prioritize containment",
))

/datum/mtf_squad
	var/datum/mtf_task_force/task_force
	var/name = "MTF Squad"
	var/reason = ""
	var/datum/mind/leader
	var/list/datum/mind/members = list()
	var/formation = "wedge"
	var/objective = "recontain"
	var/target_scp = null
	var/engagement_protocol = "standard"
	var/list/required_gear = list()
	var/status = MTF_SQUAD_STATUS_STAGING
	var/created_time = 0
	var/deployed_time = 0
	var/engaged_time = 0
	var/extracted_time = 0

/datum/mtf_squad/New(datum/mtf_task_force/mtf = null, squad_reason = "")
	..()
	created_time = world.time
	task_force = mtf
	if(mtf)
		name = "[mtf.name] Squad"
	reason = squad_reason || ""
	if(!(formation in GLOB.mtf_formations))
		formation = "wedge"
	if(!(objective in GLOB.mtf_objectives))
		objective = "recontain"
	if(!(engagement_protocol in GLOB.mtf_engagement_protocols))
		engagement_protocol = "standard"

/datum/mtf_squad/proc/get_leader_mob()
	if(!leader)
		return null
	var/mob/living/carbon/human/H = leader.current
	return H

/datum/mtf_squad/proc/is_member(datum/mind/M)
	return M && (M in members)

/datum/mtf_squad/proc/give_status_verb(datum/mind/M)
	var/mob/living/carbon/human/H = M?.current
	if(!istype(H))
		return
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_status

/datum/mtf_squad/proc/remove_status_verb(datum/mind/M)
	var/mob/living/carbon/human/H = M?.current
	if(!istype(H))
		return
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_status

/datum/mtf_squad/proc/give_leader_verbs(datum/mind/M)
	var/mob/living/carbon/human/H = M?.current
	if(!istype(H))
		return
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_status
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_set_formation
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_set_objective
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_set_protocol
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_order_engage
	H.verbs |= /mob/living/carbon/human/proc/mtf_squad_order_extract

/datum/mtf_squad/proc/remove_leader_verbs(datum/mind/M)
	var/mob/living/carbon/human/H = M?.current
	if(!istype(H))
		return
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_status
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_set_formation
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_set_objective
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_set_protocol
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_order_engage
	H.verbs -= /mob/living/carbon/human/proc/mtf_squad_order_extract

/datum/mtf_squad/proc/add_member(datum/mind/M, is_leader = FALSE)
	if(!M)
		return FALSE
	if(M in members)
		return FALSE
	if(is_leader || !leader)
		if(leader && leader != M)
			remove_leader_verbs(leader)
			give_status_verb(leader)
		var/list/new_order = list(M)
		for(var/datum/mind/other in members)
			if(other != M)
				new_order += other
		members = new_order
		leader = M
		give_leader_verbs(M)
	else
		members += M
		give_status_verb(M)
	if(status == MTF_SQUAD_STATUS_STAGING)
		notify_deploy()
	send_directive_to(M)
	log_game("MTF Squad: [M.current ? M.current.real_name : M.key] joined [name] (leader=[M == leader]).")
	return TRUE

/datum/mtf_squad/proc/remove_member(datum/mind/M)
	if(!(M in members))
		return FALSE
	members -= M
	remove_leader_verbs(M)
	if(M == leader)
		leader = length(members) ? members[1] : null
		if(leader)
			give_leader_verbs(leader)
			broadcast_directives()
	return TRUE

/datum/mtf_squad/proc/clear_squad()
	for(var/datum/mind/M in members)
		remove_leader_verbs(M)
	members = list()
	leader = null
	forced_gear_cleanup()
	return TRUE

/datum/mtf_squad/proc/forced_gear_cleanup()
	required_gear = list()

/datum/mtf_squad/proc/gear_label(gear)
	if(ispath(gear))
		var/obj/item/I = gear
		return initial(I.name) || "[gear]"
	return "[gear]"

/datum/mtf_squad/proc/format_gear_list()
	var/list/labels = list()
	for(var/gear in required_gear)
		labels += gear_label(gear)
	if(!length(labels))
		return "none"
	return jointext(labels, ", ")

/datum/mtf_squad/proc/get_formation_offset(datum/mind/M)
	var/index = members.Find(M)
	if(!index || index < 1)
		return list(0, 0)
	var/list/pattern = GLOB.mtf_formations[formation]
	if(!islist(pattern) || !length(pattern))
		pattern = GLOB.mtf_formations["wedge"]
	if(!islist(pattern) || !length(pattern))
		return list(0, 0)
	if(index > length(pattern))
		index = ((index - 1) % length(pattern)) + 1
	return pattern[index]

/datum/mtf_squad/proc/get_formation_turf(datum/mind/M)
	var/mob/living/carbon/human/leader_mob = get_leader_mob()
	if(!istype(leader_mob))
		return null
	var/turf/leader_turf = get_turf(leader_mob)
	if(!leader_turf)
		return null
	var/list/offset = get_formation_offset(M)
	var/tx = clamp(leader_turf.x + offset[1], 1, world.maxx)
	var/ty = clamp(leader_turf.y + offset[2], 1, world.maxy)
	return locate(tx, ty, leader_turf.z)

/datum/mtf_squad/proc/format_directive_for(datum/mind/M)
	var/objective_label = GLOB.mtf_objectives[objective] || objective
	var/protocol_label = GLOB.mtf_engagement_protocols[engagement_protocol] || engagement_protocol
	var/list/offset = get_formation_offset(M)
	var/list/lines = list(
		"Squad: [name]",
		"Status: [status]",
		"Objective: [objective_label][target_scp ? " - target SCP-[target_scp]" : ""]",
		"Engagement protocol: [protocol_label]",
		"Formation: [formation] - slot offset ([offset[1]], [offset[2]])",
		"Required gear: [format_gear_list()]",
	)
	if(leader == M)
		lines += "You are the squad leader."
	else if(leader && leader.current)
		lines += "Squad leader: [leader.current.name]"
	return jointext(lines, "<br>")

/datum/mtf_squad/proc/send_directive_to(datum/mind/M)
	var/mob/living/carbon/human/H = M?.current
	if(!H || QDELETED(H))
		return
	to_chat(H, SPAN_NOTICE("<b>MTF SQUAD DIRECTIVE - [name]</b><br>[format_directive_for(M)]"))

/datum/mtf_squad/proc/broadcast_directives()
	for(var/datum/mind/M in members.Copy())
		send_directive_to(M)

/datum/mtf_squad/proc/broadcast_message(message, danger = FALSE)
	for(var/datum/mind/M in members.Copy())
		var/mob/living/carbon/human/H = M?.current
		if(!H || QDELETED(H))
			continue
		if(danger)
			to_chat(H, SPAN_WARNING(message))
		else
			to_chat(H, SPAN_NOTICE(message))

/datum/mtf_squad/proc/notify_deploy()
	if(status == MTF_SQUAD_STATUS_STAGING)
		status = MTF_SQUAD_STATUS_ACTIVE
		deployed_time = world.time
	var/target_text = target_scp ? " (SCP-[target_scp])" : ""
	broadcast_message("MTF squad [name] is deploying. Objective: [objective][target_text].")
	log_game("MTF Squad deployed: [name] (leader=[leader ? leader.key : "none"]).")
	return TRUE

/datum/mtf_squad/proc/notify_engage()
	status = MTF_SQUAD_STATUS_ENGAGED
	engaged_time = world.time
	var/target_text = target_scp ? " - SCP-[target_scp]" : ""
	broadcast_message("MTF squad [name] is engaging. Objective: [objective][target_text].", TRUE)
	log_game("MTF Squad engaged: [name] (objective=[objective], target=[target_scp || "none"]).")
	return TRUE

/datum/mtf_squad/proc/notify_extract()
	status = MTF_SQUAD_STATUS_EXTRACTED
	extracted_time = world.time
	broadcast_message("MTF squad [name] is extracting. Regroup and disengage.", TRUE)
	log_game("MTF Squad extracted: [name].")
	return TRUE

/datum/mtf_squad/proc/set_formation(new_formation)
	if(!(new_formation in GLOB.mtf_formations))
		return FALSE
	formation = new_formation
	broadcast_directives()
	log_game("MTF Squad [name] formation set to [formation].")
	return TRUE

/datum/mtf_squad/proc/set_objective(new_objective, new_target = null)
	if(!(new_objective in GLOB.mtf_objectives))
		return FALSE
	objective = new_objective
	target_scp = new_target ? "[new_target]" : null
	broadcast_directives()
	log_game("MTF Squad [name] objective set to [objective] (target=[target_scp || "none"]).")
	return TRUE

/datum/mtf_squad/proc/set_engagement_protocol(new_protocol)
	if(!(new_protocol in GLOB.mtf_engagement_protocols))
		return FALSE
	engagement_protocol = new_protocol
	broadcast_directives()
	log_game("MTF Squad [name] engagement protocol set to [engagement_protocol].")
	return TRUE

/datum/mtf_squad/proc/set_required_gear(list/gear)
	if(islist(gear))
		required_gear = gear.Copy()
	else
		required_gear = list()
	broadcast_directives()
	log_game("MTF Squad [name] required gear updated ([format_gear_list()]).")
	return TRUE

/datum/mtf_squad/proc/get_status_text()
	var/leader_name = (leader && leader.current) ? leader.current.name : "None"
	var/objective_label = GLOB.mtf_objectives[objective] || objective
	var/protocol_label = GLOB.mtf_engagement_protocols[engagement_protocol] || engagement_protocol
	var/list/lines = list(
		"<b>MTF Squad:</b> [name]",
		"<b>Status:</b> [status]",
		"<b>Members:</b> [length(members)]",
		"<b>Leader:</b> [leader_name]",
		"<b>Objective:</b> [objective_label][target_scp ? " - SCP-[target_scp]" : ""]",
		"<b>Engagement protocol:</b> [protocol_label]",
		"<b>Formation:</b> [formation]",
		"<b>Required gear:</b> [format_gear_list()]",
		"<b>Reason:</b> [reason]",
	)
	return jointext(lines, "<br>")

/datum/mtf_squad/proc/get_ui_data()
	var/list/member_data = list()
	for(var/datum/mind/M in members)
		var/list/offset = get_formation_offset(M)
		member_data += list(list(
			"name" = M.current ? M.current.name : M.key,
			"ckey" = M.key,
			"leader" = (M == leader) ? TRUE : FALSE,
			"formation_x" = offset[1],
			"formation_y" = offset[2],
		))
	var/list/gear_names = list()
	for(var/gear in required_gear)
		gear_names += gear_label(gear)
	return list(
		"name" = name,
		"task_force" = task_force ? task_force.name : "Unknown",
		"reason" = reason,
		"status" = status,
		"leader_ckey" = leader ? leader.key : null,
		"objective" = objective,
		"target_scp" = target_scp,
		"engagement_protocol" = engagement_protocol,
		"formation" = formation,
		"required_gear" = gear_names,
		"members" = member_data,
		"created_time" = created_time,
		"deployed_time" = deployed_time,
		"engaged_time" = engaged_time,
		"extracted_time" = extracted_time,
	)

/proc/reset_mtf_squad(datum/mtf_task_force/mtf, squad_reason = "")
	if(!GLOB.ert)
		return null
	if(GLOB.ert.squad)
		GLOB.ert.squad.clear_squad()
	var/datum/mtf_squad/squad = new /datum/mtf_squad(mtf, squad_reason)
	GLOB.ert.squad = squad
	log_game("MTF Tactical: squad created for [mtf ? mtf.name : "Unknown MTF"].")
	return squad

/proc/get_active_mtf_squad()
	return GLOB.ert ? GLOB.ert.squad : null

/proc/mtf_squad_for_member(mob/living/carbon/human/H)
	if(!istype(H) || !H.mind || !GLOB.ert || !GLOB.ert.squad)
		return null
	if(H.mind in GLOB.ert.squad.members)
		return GLOB.ert.squad
	return null

/proc/mtf_squad_for_leader(mob/living/carbon/human/H)
	var/datum/mtf_squad/S = mtf_squad_for_member(H)
	if(S && S.leader == H.mind)
		return S
	return null

/mob/living/carbon/human/proc/mtf_squad_status()
	set name = "View MTF Squad"
	set category = "MTF"
	set desc = "View your MTF squad composition, formation, objective and directives."
	var/datum/mtf_squad/S = mtf_squad_for_member(src)
	if(!S)
		to_chat(src, SPAN_WARNING("You are not part of an active MTF squad."))
		return
	to_chat(src, SPAN_NOTICE(S.get_status_text()))

/mob/living/carbon/human/proc/mtf_squad_set_formation()
	set name = "Set Squad Formation"
	set category = "MTF"
	set desc = "Set the formation used by your MTF squad."
	var/datum/mtf_squad/S = mtf_squad_for_leader(src)
	if(!S)
		to_chat(src, SPAN_WARNING("Only the MTF squad leader can set formation."))
		return
	var/list/choices = list()
	for(var/key in GLOB.mtf_formations)
		choices += key
	var/choice = tgui_input_list(src, "Select squad formation", "MTF Squad", choices)
	if(!choice)
		return
	if(S.set_formation(choice))
		to_chat(src, SPAN_NOTICE("Squad formation set to [choice]."))

/mob/living/carbon/human/proc/mtf_squad_set_objective()
	set name = "Set Squad Objective"
	set category = "MTF"
	set desc = "Set the objective and optional target SCP for your MTF squad."
	var/datum/mtf_squad/S = mtf_squad_for_leader(src)
	if(!S)
		to_chat(src, SPAN_WARNING("Only the MTF squad leader can set the objective."))
		return
	var/list/choices = list()
	for(var/key in GLOB.mtf_objectives)
		choices += key
	var/choice = tgui_input_list(src, "Select squad objective", "MTF Squad", choices)
	if(!choice)
		return
	var/new_target = null
	if(choice in list("recontain", "eliminate", "protect", "secure"))
		var/target_input = input(src, "Target SCP designation (leave blank for none):", "MTF Squad Objective", S.target_scp || "") as text|null
		if(isnull(target_input))
			return
		target_input = trim(target_input)
		if(length(target_input))
			new_target = target_input
	if(S.set_objective(choice, new_target))
		to_chat(src, SPAN_NOTICE("Squad objective set to [choice][new_target ? " (SCP-[new_target])" : ""]."))

/mob/living/carbon/human/proc/mtf_squad_set_protocol()
	set name = "Set Engagement Protocol"
	set category = "MTF"
	set desc = "Set the rules of engagement for your MTF squad."
	var/datum/mtf_squad/S = mtf_squad_for_leader(src)
	if(!S)
		to_chat(src, SPAN_WARNING("Only the MTF squad leader can set the engagement protocol."))
		return
	var/list/choices = list()
	for(var/key in GLOB.mtf_engagement_protocols)
		choices += key
	var/choice = tgui_input_list(src, "Select engagement protocol", "MTF Squad", choices)
	if(!choice)
		return
	if(S.set_engagement_protocol(choice))
		to_chat(src, SPAN_NOTICE("Squad engagement protocol set to [choice]."))

/mob/living/carbon/human/proc/mtf_squad_order_engage()
	set name = "Order Squad Engage"
	set category = "MTF"
	set desc = "Order your MTF squad to engage the current objective."
	var/datum/mtf_squad/S = mtf_squad_for_leader(src)
	if(!S)
		to_chat(src, SPAN_WARNING("Only the MTF squad leader can order the squad to engage."))
		return
	S.notify_engage()
	to_chat(src, SPAN_NOTICE("Squad ordered to engage."))

/mob/living/carbon/human/proc/mtf_squad_order_extract()
	set name = "Order Squad Extract"
	set category = "MTF"
	set desc = "Order your MTF squad to extract and regroup."
	var/datum/mtf_squad/S = mtf_squad_for_leader(src)
	if(!S)
		to_chat(src, SPAN_WARNING("Only the MTF squad leader can order extraction."))
		return
	S.notify_extract()
	to_chat(src, SPAN_NOTICE("Squad ordered to extract."))
