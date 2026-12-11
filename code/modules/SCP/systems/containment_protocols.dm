SUBSYSTEM_DEF(containment_protocols)
	name = "Containment Protocols"
	flags = SS_NO_FIRE

	var/list/custom_protocols = list()
	var/list/default_protocols = list()
	var/list/protocol_log = list()
	var/total_customized = 0

/datum/controller/subsystem/containment_protocols/Initialize()
	default_protocols = list(
		"076" = list("protocol" = "Armed Containment", "notes" = "Maintain armed guard. Trigger sealed door protocol on breach.", "severity" = 3),
		"079" = list("protocol" = "Network Isolation", "notes" = "Disable external network access. EMP on breach.", "severity" = 2),
		"096" = list("protocol" = "Visual Containment", "notes" = "No facial observation. Soundproofed cell.", "severity" = 4),
		"106" = list("protocol" = "Partial Containment", "notes" = "Lure protocol available. Femur breaker on standby.", "severity" = 4),
		"049" = list("protocol" = "Biological Containment", "notes" = "Level 4 biosecurity. Full body suits required.", "severity" = 3),
		"035" = list("protocol" = "Psychological Containment", "notes" = "Rotating personnel. 30 min max exposure.", "severity" = 3),
		"682" = list("protocol" = "Acid Bath Protocol", "notes" = "Continuous acid immersion. Adaptation monitoring.", "severity" = 5),
		"939" = list("protocol" = "Acoustic Containment", "notes" = "Sound-dampened cell. No verbal communication near cell.", "severity" = 3),
		"457" = list("protocol" = "Fire Suppression Protocol", "notes" = "Halon system active. No combustibles within 10m.", "severity" = 3),
		"080" = list("protocol" = "Photonic Containment", "notes" = "High-intensity lighting. Shadow suppression systems.", "severity" = 2),
	)
	return ..()

/datum/controller/subsystem/containment_protocols/proc/get_protocol(scp_id)
	if(custom_protocols[scp_id])
		return custom_protocols[scp_id]
	if(default_protocols[scp_id])
		return default_protocols[scp_id]
	return list("protocol" = "Standard Containment", "notes" = "No special protocol defined.", "severity" = 1)

/datum/controller/subsystem/containment_protocols/proc/customize_protocol(scp_id, protocol_name, notes, severity, mob/living/carbon/human/editor)
	if(!scp_id || !ishuman(editor))
		return FALSE
	custom_protocols[scp_id] = list(
		"protocol" = protocol_name,
		"notes" = notes,
		"severity" = severity,
		"edited_by" = editor.real_name,
		"last_edited" = time2text(world.time, "hh:mm:ss"),
	)
	total_customized++
	protocol_log += list(list(
		"scp_id" = scp_id,
		"protocol" = protocol_name,
		"editor" = editor.real_name,
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	if(length(protocol_log) > 200)
		protocol_log.Cut(1, 50)
	to_chat(editor, SPAN_NOTICE("Protocol for SCP-[scp_id] updated: [protocol_name]."))
	return TRUE

/datum/controller/subsystem/containment_protocols/proc/reset_protocol(scp_id)
	if(custom_protocols[scp_id])
		custom_protocols -= scp_id
		return TRUE
	return FALSE

/datum/computer_file/program/containment_protocols
	filename = "containment_protocols"
	filedesc = "Containment Protocols"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Review and customize per-SCP containment procedures and severity."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_SCIENCE_LVL1
	tgui_id = "ContainmentProtocols"

/datum/computer_file/program/containment_protocols/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/protocols = list()
	for(var/atom/A in GLOB.SCP_list)
		if(!A.SCP || !A.SCP.designation)
			continue
		var/desg = A.SCP.designation
		var/list/p = SScontainment_protocols.get_protocol(desg)
		protocols += list(list(
			"scp_id" = desg,
			"protocol" = p["protocol"],
			"notes" = p["notes"],
			"severity" = p["severity"],
			"is_custom" = !!SScontainment_protocols.custom_protocols[desg],
		))
	data["protocols"] = protocols
	return data

/datum/computer_file/program/containment_protocols/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SCIENCE_LVL1 in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Science access."))
		return TRUE
	var/scp_id = params["scp_id"]
	if(!scp_id)
		return TRUE
	switch(action)
		if("customize")
			var/list/cur = SScontainment_protocols.get_protocol(scp_id)
			var/new_protocol = input(H, "Protocol name:", "Containment Protocol", cur["protocol"]) as text|null
			if(isnull(new_protocol))
				return TRUE
			var/new_notes = input(H, "Protocol notes:", "Containment Protocol", cur["notes"]) as message|null
			if(isnull(new_notes))
				return TRUE
			var/new_severity = input(H, "Severity (1-5):", "Containment Protocol", cur["severity"]) as num|null
			if(isnull(new_severity))
				return TRUE
			SScontainment_protocols.customize_protocol(scp_id, new_protocol, new_notes, clamp(round(new_severity), 1, 5), H)
			. = TRUE
		if("reset")
			SScontainment_protocols.reset_protocol(scp_id)
			to_chat(H, SPAN_NOTICE("Protocol for SCP-[scp_id] reset to default."))
			. = TRUE
	return TRUE
