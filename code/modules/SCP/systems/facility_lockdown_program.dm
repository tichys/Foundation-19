/datum/computer_file/program/facility_lockdown
	filename = "facility_lockdown"
	filedesc = "Facility Lockdown"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Initiate or lift a partial or full facility lockdown, securing zone bulkheads and escalating to code red."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ADMIN_LVL3
	tgui_id = "FacilityLockdown"

/datum/computer_file/program/facility_lockdown/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["state"] = "none"
	data["reason"] = ""
	data["duration"] = 0
	if(SSfacility_lockdown)
		data["state"] = SSfacility_lockdown.lockdown_state
		data["reason"] = SSfacility_lockdown.lockdown_reason
		if(SSfacility_lockdown.lockdown_start_time)
			data["duration"] = round((world.time - SSfacility_lockdown.lockdown_start_time) / 10)
	return data

/datum/computer_file/program/facility_lockdown/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ADMIN_LVL3 in id_card.access) || (ACCESS_SECURITY_LVL2 in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Command or Security access."))
		return TRUE
	if(!SSfacility_lockdown)
		return TRUE
	var/reason = params["reason"]
	if(!reason)
		reason = "Command directive"
	switch(action)
		if("partial")
			SSfacility_lockdown.initiate_lockdown("partial", reason, H)
			. = TRUE
		if("full")
			SSfacility_lockdown.initiate_lockdown("full", reason, H)
			. = TRUE
		if("lift")
			SSfacility_lockdown.lift_lockdown(H)
			. = TRUE
	return TRUE
