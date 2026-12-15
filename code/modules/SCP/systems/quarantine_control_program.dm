/datum/computer_file/program/quarantine_control
	filename = "quarantine_control"
	filedesc = "Quarantine Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "List active infections from the disease subsystem, administer cures, and declare or lift area quarantines."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_MEDICAL
	tgui_id = "QuarantineControl"

/datum/computer_file/program/quarantine_control/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/infections = list()
	for(var/datum/disease/D in SSdisease.active_diseases)
		if(QDELETED(D))
			continue
		var/mob/carrier = D.affected_mob
		infections += list(list(
			"ref" = "\ref[D]",
			"name" = carrier ? carrier.name : "Unknown",
			"ckey" = carrier ? carrier.ckey : null,
			"pathogen_class" = D.pathogen_class,
			"phase" = D.get_phase_name(),
			"stage" = D.stage,
			"max_stages" = D.max_stages,
		))
	data["infections"] = infections
	data["total"] = length(infections)
	var/list/zones = list()
	if(contagion_tracker)
		for(var/list/zone in contagion_tracker.quarantine_zones)
			var/area/A = zone["area"]
			zones += list(list("name" = A ? A.name : "Unknown Area", "reason" = zone["reason"]))
	data["quarantine_zones"] = zones
	var/area/my_area
	if(ishuman(user))
		my_area = get_area(user)
	data["here_name"] = my_area ? my_area.name : "Unknown"
	data["here_quarantined"] = (my_area && contagion_tracker) ? contagion_tracker.is_quarantined(my_area) : FALSE
	return data

/datum/computer_file/program/quarantine_control/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_MEDICAL in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Medical access."))
		return TRUE
	if(!contagion_tracker)
		return TRUE
	switch(action)
		if("cure")
			var/datum/disease/D = locate(params["ref"])
			if(istype(D) && D.affected_mob)
				D.Cure()
				. = TRUE
		if("declare")
			var/area/A = get_area(H)
			if(A)
				contagion_tracker.declare_quarantine(A, "Medical quarantine")
				. = TRUE
		if("lift")
			var/area/A = get_area(H)
			if(A)
				contagion_tracker.lift_quarantine(A)
				. = TRUE
		if("purge_all")
			for(var/datum/disease/D in SSdisease.active_diseases)
				if(!QDELETED(D) && D.affected_mob)
					D.Cure()
			. = TRUE
	return TRUE
