/datum/computer_file/program/facility_pa
	filename = "facility_pa"
	filedesc = "Facility PA"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Compose zone-scoped public address announcements or trigger canned emergency pages."
	size = 3
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ADMIN_LVL1
	tgui_id = "FacilityPA"

	var/selected_zone_tag = SCP_ZONE_LCZ

/datum/computer_file/program/facility_pa/proc/get_zone_name(tag)
	switch(tag)
		if(SCP_ZONE_LCZ)
			return "Light Containment Zone"
		if(SCP_ZONE_HCZ)
			return "Heavy Containment Zone"
		if(SCP_ZONE_EZ)
			return "Entrance Zone"
		if(SCP_ZONE_SURFACE)
			return "Surface"
	return "Facility-Wide"

/datum/computer_file/program/facility_pa/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["zones"] = list(
		list("tag" = SCP_ZONE_LCZ, "name" = "Light Containment Zone"),
		list("tag" = SCP_ZONE_HCZ, "name" = "Heavy Containment Zone"),
		list("tag" = SCP_ZONE_EZ, "name" = "Entrance Zone"),
		list("tag" = SCP_ZONE_SURFACE, "name" = "Surface"),
	)
	data["selected"] = selected_zone_tag
	data["cooldown"] = SSfacility_pa ? max(0, round((SSfacility_pa.announcement_cooldown - world.time) / 10)) : 0
	data["last_announcement"] = SSfacility_pa ? SSfacility_pa.last_announcement : ""
	data["count"] = SSfacility_pa ? SSfacility_pa.announcement_count : 0
	data["presets"] = list(
		list("id" = "containment_breach", "name" = "Containment Breach"),
		list("id" = "biohazard", "name" = "Biohazard"),
		list("id" = "power_failure", "name" = "Power Failure"),
		list("id" = "dclass_incident", "name" = "D-Class Incident"),
		list("id" = "evacuation", "name" = "Evacuation"),
	)
	return data

/datum/computer_file/program/facility_pa/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ADMIN_LVL1 in id_card.access) || (ACCESS_COM_COMMS in id_card.access) || (ACCESS_SECURITY in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Command or Security access."))
		return TRUE
	if(!SSfacility_pa)
		return TRUE
	switch(action)
		if("select_zone")
			var/zt = params["zone"]
			if(zt in list(SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_EZ, SCP_ZONE_SURFACE))
				selected_zone_tag = zt
			. = TRUE
		if("compose")
			if(world.time < SSfacility_pa.announcement_cooldown)
				to_chat(H, SPAN_WARNING("PA system recharging."))
				return TRUE
			var/message = input(H, "Enter PA announcement:", "Facility PA") as text|null
			if(!message)
				return TRUE
			SSfacility_pa.broadcast_pa_message(message, H, get_zone_name(selected_zone_tag), selected_zone_tag)
			. = TRUE
		if("emergency")
			SSfacility_pa.broadcast_emergency(params["type"], H)
			. = TRUE
	return TRUE
