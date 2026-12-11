/datum/computer_file/program/access_decrypter
	filename = "scp_accrypt"
	filedesc = "SCiPnet Access Decrypter"
	program_icon_state = "hostile"
	program_key_state = "security_key"
	program_menu_icon = "key"
	extended_desc = "This highly advanced script can very slowly decrypt operational codes used in almost any network. These codes can be downloaded to an ID card to expand the available access. The system administrator will probably notice this."
	size = 34
	requires_ntnet = TRUE
	available_on_ntnet = FALSE
	available_on_syndinet = TRUE
	nanomodule_path = /datum/nano_module/program/access_decrypter/
	var/message = ""
	var/running = FALSE
	var/progress = 0
	var/target_progress = 300
	var/datum/access/target_access = null
	var/list/restricted_access_codes = list(ACCESS_CHANGE_IDS) // access codes that are not hackable due to balance reasons
	var/list/skill_restricted_access_codes_master = list(ACCESS_NETWORK)
	var/operator_skill = 0

/datum/computer_file/program/access_decrypter/kill_program(forced)
	reset()
	..(forced)

/datum/computer_file/program/access_decrypter/proc/reset()
	running = FALSE
	message = ""
	progress = 0

/datum/computer_file/program/access_decrypter/process_tick()
	. = ..()
	if(!running)
		return
	var/obj/item/stock_parts/computer/processor_unit/CPU = computer.processor_unit
	var/obj/item/stock_parts/computer/card_slot/RFID = computer.card_slot
	if(!istype(CPU) || !CPU.check_functionality() || !istype(RFID) || !RFID.check_functionality())
		message = "A fatal hardware error has been detected. Operation aborted."
		running = FALSE
		return
	if(!istype(RFID.stored_card))
		message = "RFID card has been removed from the device. Operation aborted."
		running = FALSE
		return

	progress += get_speed()

	if(progress >= target_progress)
		if(prob(20 * max(SKILL_TRAINED - operator_skill, 0))) // Oops
			var/list/valid_access_values = get_all_station_access()
			valid_access_values -= restricted_access_codes
			valid_access_values -= RFID.stored_card.access
			if(operator_skill < SKILL_MASTER) // Don't want to randomly assign an access that we wouldn't be able to decrypt normally
				valid_access_values -= skill_restricted_access_codes_master
			if(length(valid_access_values))
				target_access = get_access_by_id(pick(valid_access_values))
		if(!target_access)
			message = "Decryption failed: no valid key codes could be extracted."
			running = FALSE
			progress = 0
			return
		RFID.stored_card.access |= target_access.id
		if(ntnet_global.intrusion_detection_enabled && !prob(get_sneak_chance()))
			ntnet_global.add_log("IDS WARNING - Unauthorised access to primary keycode database from device: [computer.network_card.get_network_tag()]  - downloaded access codes for: [target_access.desc].")
			ntnet_global.intrusion_detection_alarm = 1
		message = "Successfully decrypted and saved operational key codes. Downloaded access codes for: [target_access.desc]."
		target_access = null
		running = FALSE
		progress = 0

/datum/computer_file/program/access_decrypter/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return 1
	operator_skill = usr.get_skill_value(SKILL_COMPUTER)
	if(action == "PRG_reset")
		reset()
		return 1
	if(action == "PRG_execute")
		if(running)
			return 1
		var/obj/item/stock_parts/computer/processor_unit/CPU = computer.processor_unit
		var/obj/item/stock_parts/computer/card_slot/RFID = computer.card_slot
		if(!istype(CPU) || !CPU.check_functionality() || !istype(RFID) || !RFID.check_functionality())
			message = "A fatal hardware error has been detected."
			return TRUE
		if(!istype(RFID.stored_card))
			message = "RFID card is not present in the device. Operation aborted."
			return TRUE

		var/access = params["PRG_execute"]
		var/obj/item/card/id/id_card = RFID.stored_card
		if(access in id_card.access)
			return 1
		if(access in restricted_access_codes)
			return 1
		if((access in skill_restricted_access_codes_master) && operator_skill < SKILL_MASTER)
			return 1
		target_access = get_access_by_id(access)
		if(!target_access)
			return 1

		message = ""
		progress = 0
		running = TRUE

		if(ntnet_global.intrusion_detection_enabled && !prob(get_sneak_chance()))
			ntnet_global.add_log("IDS WARNING - Unauthorised access attempt to primary keycode database from device: [computer.network_card.get_network_tag()]")
			ntnet_global.intrusion_detection_alarm = 1
		return 1

/datum/computer_file/program/access_decrypter/proc/get_sneak_chance()
	return max(operator_skill - SKILL_TRAINED, 0) * 30

/datum/computer_file/program/access_decrypter/proc/get_speed()
	var/skill_speed_modifier = 1 + (operator_skill - SKILL_TRAINED)/(SKILL_MAX - SKILL_MIN)
	var/obj/item/stock_parts/computer/processor_unit/CPU = computer.processor_unit
	return CPU?.processing_power * skill_speed_modifier

/datum/nano_module/program/access_decrypter
	name = "SCiPnet Access Decrypter"

/datum/nano_module/program/access_decrypter/tgui_interact(mob/user, datum/tgui/ui)
	if(!ntnet_global)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if (!ui)
		ui = new(user, src, "AccessDecrypter", name)
		ui.open()

// Act calls from the frontend land on this nano module (the UI's src_object),
// not on the program datum. Forward unhandled actions to the program, which
// owns the PRG_* handlers.
/datum/nano_module/program/access_decrypter/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/datum/computer_file/program/access_decrypter/PRG = program
	if(!istype(PRG))
		return FALSE
	return PRG.tgui_act(action, params, ui, state)

/datum/nano_module/program/access_decrypter/tgui_data(mob/user)
	if(!ntnet_global)
		return list()
	var/datum/computer_file/program/access_decrypter/PRG = program
	var/list/data = list()
	if(!istype(PRG))
		return data
	if(ismob(user))
		PRG.operator_skill = user.get_skill_value(SKILL_COMPUTER)
	data = PRG.get_header_data()

	var/obj/item/stock_parts/computer/card_slot/RFID = PRG.computer.card_slot
	var/obj/item/card/id/id_card = istype(RFID) ? RFID.stored_card : null
	data["running"] = PRG.running ? 1 : 0
	data["card_name"] = istype(id_card) ? (id_card.registered_name || id_card.name) : null
	data["message"] = PRG.message
	if(PRG.running)
		data["running"] = 1
		data["rate"] = PRG.get_speed()
		data["progress"] = PRG.target_progress ? round((PRG.progress / PRG.target_progress) * 100) : 0

		var/percentage = (PRG.progress / PRG.target_progress) * 100
		var/list/strings[0]
		for(var/j, j<10, j++)
			var/string = ""
			for(var/i, i<20, i++)
				string = "[string][prob(percentage)]"
			strings.Add(string)
		data["dos_strings"] = strings
	else if(istype(id_card))
		var/list/regions = list()
		for(var/i = ACCESS_REGION_MIN; i <= ACCESS_REGION_MAX; i++)
			var/list/accesses = list()
			for(var/access in get_region_accesses(i))
				if (get_access_desc(access))
					accesses.Add(list(list(
						"desc" = get_access_desc(access),
						"ref" = access,
						"allowed" = (access in id_card.access) ? 1 : 0,
						"blocked" = ((access in PRG.restricted_access_codes) || ((access in PRG.skill_restricted_access_codes_master) && PRG.operator_skill < SKILL_MASTER)) ? 1 : 0)))

			regions.Add(list(list(
				"name" = get_region_accesses_name(i),
				"accesses" = accesses)))
		data["regions"] = regions

	return data
