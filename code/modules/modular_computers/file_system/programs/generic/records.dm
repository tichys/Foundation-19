/datum/computer_file/program/records
	filename = "crewrecords"
	filedesc = "Crew Records"
	extended_desc = "This program allows access to the crew's various records."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "archive"
	size = 14
	requires_ntnet = TRUE
	available_on_ntnet = TRUE
	nanomodule_path = /datum/nano_module/records
	usage_flags = PROGRAM_ALL

/datum/nano_module/records
	name = "Crew Records"
	var/datum/computer_file/report/crew_record/active_record
	var/message = null

/datum/nano_module/records/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Records", name)
		ui.open()

/datum/nano_module/records/tgui_data(mob/user)
	var/list/data = host.initial_data()
	var/list/user_access = get_record_access(user)

	data["message"] = message
	data["active"] = !!active_record
	if(active_record)
		send_rsc(user, active_record.photo_front, "front_[active_record.uid].png")
		send_rsc(user, active_record.photo_side, "side_[active_record.uid].png")
		data["pic_edit"] = check_access(user, ACCESS_ADMIN_LVL2) || check_access(user, ACCESS_SECURITY_LVL2)
		data += active_record.generate_nano_data(user_access)
	else
		var/list/all_records = list()

		for(var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
			all_records.Add(list(list(
				"name" = R.get_name(),
				"rank" = R.get_job(),
				"class" = R.get_class(),
				"id" = R.uid
			)))
		data["all_records"] = all_records
		data["creation"] = check_access(user, ACCESS_ADMIN_LVL2)
		data["dnasearch"] = check_access(user, ACCESS_MEDICAL_LVL2) || check_access(user, ACCESS_SECURITY_LVL2)
		data["fingersearch"] = check_access(user, ACCESS_SECURITY_LVL2)

	return data


/datum/nano_module/records/proc/get_record_access(mob/user)
	var/list/user_access = using_access || user.GetAccess()
	var/obj/item/modular_computer/computer = nano_host()
	if(istype(computer) && computer.computer_emagged)			//this function can be called without a computer, in which case this would runtime if we don't check
		user_access = user_access.Copy()
		user_access |= ACCESS_SYNDICATE

	return user_access

/datum/nano_module/records/proc/edit_field(mob/user, field_ID)
	var/datum/computer_file/report/crew_record/R = active_record
	if(!R)
		return
	var/datum/report_field/F = R.field_from_ID(field_ID)
	if(!F)
		return
	if(!F.verify_access_edit(get_record_access(user)))
		to_chat(user, SPAN_NOTICE("\The [nano_host()] flashes an \"Access Denied\" warning."))
		return
	F.ask_value(user)

/datum/nano_module/records/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return 1
	if(action == "clear_active")
		active_record = null
		return 1
	if(action == "clear_message")
		message = null
		return 1
	if(action == "set_active")
		var/ID = text2num(params["set_active"])
		for(var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
			if(R.uid == ID)
				active_record = R
				break
		return 1
	if(action == "new_record")
		if(!check_access(usr, ACCESS_ADMIN_LVL2))
			to_chat(usr, "Access Denied.")
			return
		active_record = new/datum/computer_file/report/crew_record()
		GLOB.all_crew_records.Add(active_record)
		return 1
	if(action == "print_active")
		if(!active_record)
			return
		print_text(active_record.record_to_html(get_record_access(usr)), usr)
		return 1
	if(action == "search")
		var/field_name = params["search"]
		var/search = sanitize(params["value"] || input("Enter the value for search for.") as null|text)
		if(!search)
			return
		for(var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
			var/datum/report_field/field = R.field_from_name(field_name)
			if(field && findtext(lowertext(field.get_value()), lowertext(search)))
				active_record = R
				break
		if(!active_record)
			message = "Unable to find record containing '[search]'"
		return 1

	var/datum/computer_file/report/crew_record/R = active_record
	if(!istype(R))
		return 1
	if(action == "edit_photo_front")
		var/photo = get_photo(usr)
		if(photo && active_record)
			active_record.photo_front = photo
		return 1
	if(action == "edit_photo_side")
		var/photo = get_photo(usr)
		if(photo && active_record)
			active_record.photo_side = photo
		return 1
	if(action == "edit_field")
		edit_field(usr, text2num(params["edit_field"]))
		return 1

/datum/nano_module/records/proc/get_photo(mob/user)
	if(istype(user.get_active_hand(), /obj/item/photo))
		var/obj/item/photo/photo = user.get_active_hand()
		return photo.img
	if(istype(user, /mob/living/silicon))
		var/mob/living/silicon/tempAI = usr
		var/obj/item/photo/selection = tempAI.GetPicture()
		if (selection)
			return selection.img
