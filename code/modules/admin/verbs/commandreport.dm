// Command report broadcasting (daedalusdock system): admins compose a report
// with a selectable sender identity, an announcer sound, and a toggle for
// whether the crew hears the contents or just an "incoming message" notice.

/// Preset sender names for command reports.
#define COMMAND_PRESET_DEFAULT "Foundation North American Command"
#define COMMAND_PRESET_SITE "Site-53 Command"
#define COMMAND_PRESET_O5 "O5 Council"
#define COMMAND_PRESET_ETA "Emergency Tactical Advisory"
#define COMMAND_PRESET_INSURGENCY "Chaos Insurgency"
#define COMMAND_PRESET_MTF "Mobile Task Force Epsilon-11"
#define COMMAND_PRESET_CUSTOM "Custom Sender Name"

/client/proc/cmd_admin_create_centcom_report()
	set category = "Special Verbs"
	set name = "Create Command Report"

	if(!holder)
		to_chat(src, "Only administrators may use this command.")
		return
	if(!client_command_report_menu || QDELETED(client_command_report_menu))
		client_command_report_menu = new /datum/command_report_menu(src)
	else
		client_command_report_menu.tgui_interact(mob)

/client/var/datum/command_report_menu/client_command_report_menu

/datum/command_report_menu
	/// The admin using the UI.
	var/client/ui_user
	/// Sender name that will accompany the report.
	var/command_name = COMMAND_PRESET_DEFAULT
	/// TRUE when a custom sender name is being typed.
	var/custom_name = FALSE
	/// The body of the report.
	var/report_content
	/// Whether the crew hears the report body, or only a "message arrived" notice.
	var/announce_contents = TRUE
	/// The ANNOUNCER_* key played alongside the announcement.
	var/played_sound = ANNOUNCER_CENTCOM
	/// Preset sender names offered in the dropdown.
	var/list/preset_names = list(
		COMMAND_PRESET_DEFAULT,
		COMMAND_PRESET_SITE,
		COMMAND_PRESET_O5,
		COMMAND_PRESET_ETA,
		COMMAND_PRESET_INSURGENCY,
		COMMAND_PRESET_MTF,
		COMMAND_PRESET_CUSTOM,
	)

/datum/command_report_menu/New(client/user)
	ui_user = user
	if(GLOB.command_name && !(GLOB.command_name in preset_names))
		preset_names.Insert(1, GLOB.command_name)
		command_name = GLOB.command_name
	tgui_interact(user.mob)

/datum/command_report_menu/tgui_state(mob/user)
	return GLOB.admin_tgui_state // admin only

/datum/command_report_menu/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CommandReport", "Create Command Report", 340, 520)
		ui.open()

/datum/command_report_menu/tgui_data(mob/user)
	var/list/data = list()
	data["command_name"] = command_name
	data["custom_name"] = custom_name
	data["report_content"] = report_content
	data["announce_contents"] = announce_contents
	data["played_sound"] = played_sound
	return data

/datum/command_report_menu/tgui_static_data(mob/user)
	var/list/data = list()
	data["command_name_presets"] = preset_names
	var/announcer_list = list(ANNOUNCER_DEFAULT) + GLOB.announcer_keys
	data["announcer_sounds"] = announcer_list
	return data

/datum/command_report_menu/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("update_command_name")
			if(params["updated_name"] == COMMAND_PRESET_CUSTOM)
				custom_name = TRUE
			else if(params["updated_name"] in preset_names)
				custom_name = FALSE
			command_name = params["updated_name"]
		if("update_report_contents")
			report_content = params["updated_contents"]
		if("set_report_sound")
			played_sound = params["picked_sound"]
		if("toggle_announce")
			announce_contents = !announce_contents
		if("submit_report")
			if(!command_name)
				to_chat(ui_user.mob, SPAN_WARNING("You can't send a report with no sender name."))
				return
			if(!report_content)
				to_chat(ui_user.mob, SPAN_WARNING("You can't send a report with no contents."))
				return
			send_announcement()
			ui.close()

	return TRUE

/// Sends the composed report: swaps the global command identity, announces
/// (optionally), prints to communication consoles, restores the identity.
/datum/command_report_menu/proc/send_announcement()
	var/original_command_name = GLOB.command_name
	change_command_name(command_name)

	var/report_sound = played_sound
	if(played_sound == ANNOUNCER_DEFAULT)
		report_sound = GLOB.centcom_announcer.get_rand_report_sound()

	if(announce_contents)
		priority_announce(report_content, "[command_name()] Transmission", report_sound, do_not_modify = TRUE)
	else
		priority_announce("A report has been downloaded and printed out at all communication consoles.", "Incoming Classified Message", report_sound, do_not_modify = TRUE)

	print_command_report(report_content, "[announce_contents ? "" : "Classified "][command_name] Update", FALSE)

	change_command_name(original_command_name)

	log_admin("[key_name(ui_user)] has created a command report: \"[report_content]\", sent from \"[command_name]\" with the sound \"[played_sound]\".")
	message_staff("[key_name_admin(ui_user)] has created a command report, sent from \"[command_name]\".", 1)

#undef COMMAND_PRESET_DEFAULT
#undef COMMAND_PRESET_SITE
#undef COMMAND_PRESET_O5
#undef COMMAND_PRESET_ETA
#undef COMMAND_PRESET_INSURGENCY
#undef COMMAND_PRESET_MTF
#undef COMMAND_PRESET_CUSTOM
