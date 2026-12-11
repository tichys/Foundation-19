/datum/computer_file/program/hcz_gas
	filename = "hcz_gas"
	filedesc = "HCZ Gas Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Release or halt gas agents in the Heavy Containment Zone for containment of SCP-008, SCP-457, and biological breaches."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ADMIN_LVL3
	tgui_id = "HczGasControl"

/datum/computer_file/program/hcz_gas/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["gases"] = list(
		list("id" = HCZ_GAS_SLEEPING, "name" = "Sleeping Agent"),
		list("id" = HCZ_GAS_SUPPRESSANT, "name" = "Fire Suppressant"),
		list("id" = HCZ_GAS_NEUROTOXIN, "name" = "Neurotoxin"),
		list("id" = HCZ_GAS_MEMETIC_SCRUBBER, "name" = "Memetic Scrubber"),
		list("id" = HCZ_GAS_AMNESTIC_VAPOR, "name" = "Class-A Amnestic Vapor"),
	)
	data["gas_type"] = SShcz_gas ? SShcz_gas.gas_type : 0
	data["gas_name"] = SShcz_gas ? SShcz_gas.get_gas_name(SShcz_gas.gas_type) : "None"
	data["active"] = SShcz_gas ? SShcz_gas.gas_active : FALSE
	data["remaining"] = SShcz_gas ? SShcz_gas.gas_remaining : 0
	data["max_gas"] = SShcz_gas ? SShcz_gas.max_gas : 300
	data["on_cooldown"] = SShcz_gas ? (SShcz_gas.vent_cooldown > world.time) : FALSE
	return data

/datum/computer_file/program/hcz_gas/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ADMIN_LVL3 in id_card.access) || (ACCESS_SECURITY_LVL2 in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Command or Security access."))
		return TRUE
	if(!SShcz_gas)
		return TRUE
	switch(action)
		if("select_gas")
			if(!SShcz_gas.gas_active)
				var/new_type = text2num(params["gas"])
				if(new_type >= HCZ_GAS_NONE && new_type <= HCZ_GAS_AMNESTIC_VAPOR)
					SShcz_gas.gas_type = new_type
			. = TRUE
		if("release")
			SShcz_gas.release_gas(SShcz_gas.gas_type, H)
			. = TRUE
		if("stop")
			SShcz_gas.stop_gas()
			. = TRUE
	return TRUE
