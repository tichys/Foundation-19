/datum/computer_file/program/hvac_control
	filename = "hvac_control"
	filedesc = "HVAC Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Monitor zone air quality, contamination, and filter integrity, and trigger purges or emergency ventilation."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ENGINE
	tgui_id = "HvacControl"

/datum/computer_file/program/hvac_control/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/zones = list()
	var/air_total = 0
	var/cont_total = 0
	var/count = 0
	if(SSzone_ventilation)
		for(var/list/Z in SSzone_ventilation.ventilation_zones)
			zones += list(list(
				"name" = Z["name"],
				"zone" = Z["zone"],
				"air_quality" = round(Z["air_quality"]),
				"contamination" = round(Z["contamination"]),
				"filter_integrity" = round(Z["filter_integrity"]),
				"purge_active" = Z["purge_active"],
				"emergency_vent" = Z["emergency_vent"],
			))
			air_total += Z["air_quality"]
			cont_total += Z["contamination"]
			count++
	data["zones"] = zones
	data["overall_air"] = count ? round(air_total / count) : 100
	data["overall_contamination"] = count ? round(cont_total / count) : 0
	return data

/datum/computer_file/program/hvac_control/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ENGINE in id_card.access) || (ACCESS_ATMOSPHERICS in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Engineering or Atmospherics access."))
		return TRUE
	if(!SSzone_ventilation)
		return TRUE
	var/zone_id = text2num(params["zone"])
	switch(action)
		if("start_purge")
			SSzone_ventilation.start_purge(zone_id)
			. = TRUE
		if("emergency_vent")
			SSzone_ventilation.emergency_vent(zone_id)
			. = TRUE
		if("replace_filter")
			SSzone_ventilation.replace_filter(zone_id, 25)
			. = TRUE
	return TRUE
