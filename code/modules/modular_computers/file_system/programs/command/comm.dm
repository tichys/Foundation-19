#define STATE_DEFAULT	1
#define STATE_MESSAGELIST	2
#define STATE_VIEWMESSAGE	3
#define STATE_STATUSDISPLAY	4
#define STATE_ALERT_LEVEL	5

#define CROSSCOMMS_COOLDOWN (2 MINUTES)

/datum/computer_file/program/comm
	filename = "comm"
	filedesc = "Command and Communications Program"
	program_icon_state = "comm"
	program_key_state = "med_key"
	program_menu_icon = "flag"
	nanomodule_path = /datum/nano_module/program/comm
	extended_desc = "Used to command and control. Can relay long-range communications. Available on consoles, laptops, and command tablets."
	required_access = ACCESS_ADMIN_LVL2
	requires_ntnet = TRUE
	size = 12
	usage_flags = PROGRAM_CONSOLE | PROGRAM_LAPTOP | PROGRAM_TABLET
	network_destination = "long-range communication array"
	var/datum/comm_message_listener/message_core = new

/datum/computer_file/program/comm/clone()
	var/datum/computer_file/program/comm/temp = ..()
	temp.message_core.messages = null
	temp.message_core.messages = message_core.messages.Copy()
	return temp

/datum/nano_module/program/comm
	name = "Command and Communications Program"
	available_to_ai = TRUE
	var/current_status = STATE_DEFAULT
	var/msg_line1 = ""
	var/msg_line2 = ""
	var/centcomm_message_cooldown = 0
	var/announcment_cooldown = 0
	var/datum/announcement/priority/crew_announcement = new
	var/current_viewing_message_id = 0
	var/current_viewing_message = null

/datum/nano_module/program/comm/New()
	..()
	crew_announcement.newscast = 1

/datum/nano_module/program/comm/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CommConsole", name)
		ui.open()

/datum/nano_module/program/comm/tgui_data(mob/user)
	var/list/data = host.initial_data()

	if(program)
		data["net_comms"] = !!program.get_signal(NTNET_COMMUNICATION)
		data["net_syscont"] = !!program.get_signal(NTNET_SYSTEMCONTROL)
		if(program.computer)
			data["emagged"] = program.computer.computer_emagged
			data["have_printer"] =  program.computer.nano_printer
		else
			data["have_printer"] = 0
	else
		data["emagged"] = 0
		data["net_comms"] = 1
		data["net_syscont"] = 1
		data["have_printer"] = 0

	data["message_line1"] = msg_line1
	data["message_line2"] = msg_line2
	data["state"] = current_status
	data["isAI"] = issilicon(usr)
	data["authenticated"] = is_authenticated(user)
	data["boss_short"] = GLOB.using_map.boss_short

	var/decl/security_state/security_state = decls_repository.get_decl(GLOB.using_map.security_state)
	data["current_security_level_ref"] = security_state.current_security_level.uid
	data["current_security_level_title"] = security_state.current_security_level.name

	data["cannot_change_security_level"] = !security_state.can_change_security_level()
	var/list/security_levels = list()
	for(var/decl/security_level/security_level in security_state.standard_security_levels)
		var/list/security_setup = list()
		security_setup["title"] = security_level.name
		security_setup["desc"] = security_level.description
		security_setup["ref"] = security_level.uid
		security_levels[++security_levels.len] = security_setup
	data["security_levels"] = security_levels

	var/datum/comm_message_listener/l = obtain_message_listener()
	data["messages"] = l.messages
	data["message_deletion_allowed"] = l != global_message_listener
	data["message_current_id"] = current_viewing_message_id
	if(current_viewing_message)
		data["message_current"] = current_viewing_message

	// Comms integrity panel: per-channel capacity for the relay board.
	if(SScomms_integrity)
		var/list/channel_states = list()
		for(var/ch_name in SScomms_integrity.channels)
			var/datum/comms_channel_state/CS = SScomms_integrity.channels[ch_name]
			channel_states += list(list(
				"name" = ch_name,
				"integrity" = CS.integrity,
				"degraded" = CS.degraded,
				"rebooting" = (ch_name in SScomms_integrity.rebooting),
			))
		data["comms_channels"] = channel_states
		data["comms_hazard_active"] = !!SScomms_integrity.hazard_source
	data["is_comms_officer"] = is_authenticated(user)

	data["cross_enabled"] = LAZYLEN(config.cross_servers)

	var/list/processed_evac_options = list()
	if(!isnull(evacuation_controller))
		for (var/datum/evacuation_option/EO in evacuation_controller.available_evac_options())
			if(EO.abandon_ship)
				continue
			var/list/option = list()
			option["option_text"] = EO.option_text
			option["option_target"] = EO.option_target
			option["needs_syscontrol"] = EO.needs_syscontrol
			option["silicon_allowed"] = EO.silicon_allowed
			processed_evac_options[++processed_evac_options.len] = option
	data["evac_options"] = processed_evac_options

	return data

/datum/nano_module/program/comm/proc/is_authenticated(mob/user)
	if(program)
		return program.program_has_access(user)
	return 1

/datum/nano_module/program/comm/proc/obtain_message_listener()
	if(program)
		var/datum/computer_file/program/comm/P = program
		return P.message_core
	return global_message_listener

/datum/nano_module/program/comm/proc/send_offsite_message(target, datum/offsite/O)
	if(!is_relay_online())
		to_chat(usr, SPAN_WARNING("Radio antenna not responding. Unable to transmit message."))
		return
	if(centcomm_message_cooldown)
		to_chat(usr, SPAN_WARNING("Supercapacitors recharging. Please stand by."))
		SStgui.update_uis(src)
		return
	var/input = sanitize(tgui_input_text(usr, "Please type a message to transmit to [target] via encrypted radio frequency. Abuse may lead to termination of duty. Transmission does not guarantee a response. There is a 30 second delay before you may send another message; be clear, full and concise.", "?? Emergency Message"))
	if(!input || !can_still_topic())
		return
	to_chat(usr, SPAN_NOTICE("Message transmitted."))
	log_say("[key_name(usr)] has made an announcement to [target]: [input]")

	message_offsite(input, usr, O)

	// Auto-acknowledge: the offsite dispatches a reply after a short delay.
	// Replies land in the console inbox (comm_message_listener) so the
	// officer reads them in-console.
	var/datum/offsite/offsite_datum = O
	var/reply_text = offsite_datum.generate_auto_reply(input)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(post_comm_message), "RE: [target] transmission", reply_text), rand(45 SECONDS, 2 MINUTES))

	centcomm_message_cooldown = 1
	spawn(30 SECOND)//30 second cooldown
		centcomm_message_cooldown = 0


/datum/nano_module/program/comm/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/ntn_comm = program ? !!program.get_signal(NTNET_COMMUNICATION) : 1
	var/ntn_cont = program ? !!program.get_signal(NTNET_SYSTEMCONTROL) : 1
	var/datum/comm_message_listener/l = obtain_message_listener()
	switch(action)
		if("sw_menu")
			. = TRUE
			current_status = text2num(params["target"])
		if("reboot_channel")
			. = TRUE
			if(is_authenticated(usr) && SScomms_integrity)
				SScomms_integrity.reboot_channel(params["channel"], usr)
		if("cut_hazard")
			. = TRUE
			if(is_authenticated(usr) && SScomms_integrity)
				SScomms_integrity.cut_035_hazard(usr)
		if("announce")
			. = TRUE
			if(is_authenticated(usr) && !issilicon(usr) && ntn_comm)
				if(usr)
					var/obj/item/card/id/id_card = usr.GetIdCard()
					crew_announcement.announcer = GetNameAndAssignmentFromId(id_card)
				else
					crew_announcement.announcer = "Unknown"
				if(announcment_cooldown)
					to_chat(usr, "Please allow at least one minute to pass between announcements")
					return TRUE
				var/input = tgui_input_text(usr, "Please write a message to announce to the [station_name()].", "Priority Announcement")
				if(!input || !can_still_topic())
					return TRUE
				var/affected_zlevels = GetConnectedZlevels(get_host_z())
				crew_announcement.Announce(input, zlevels = affected_zlevels)
				announcment_cooldown = 1
				spawn(600)
					announcment_cooldown = 0
		if("message")
			. = TRUE
			if(params["target"] == "emagged")
				if(program)
					var/datum/offsite/targetOffsite = SSoffsites.offsites[SSoffsites.default_antag_offsite]
					if(is_authenticated(usr) && program.computer.computer_emagged && !issilicon(usr) && ntn_comm && targetOffsite)
						send_offsite_message("\[ABNORMAL ROUTING COORDINATES\]", targetOffsite)
			else if(params["target"] == "regular")
				var/datum/offsite/targetOffsite = SSoffsites.offsites[SSoffsites.default_offsite]
				if(is_authenticated(usr) && !issilicon(usr) && ntn_comm && targetOffsite)
					send_offsite_message(targetOffsite.name, targetOffsite)
		if("evac")
			. = TRUE
			if(is_authenticated(usr))
				var/datum/evacuation_option/selected_evac_option = evacuation_controller.evacuation_options[params["target"]]
				if (isnull(selected_evac_option) || !istype(selected_evac_option))
					return
				if (!selected_evac_option.silicon_allowed && issilicon(usr))
					return
				if (selected_evac_option.needs_syscontrol && !ntn_cont)
					return
				var/confirm = alert("Are you sure you want to [selected_evac_option.option_desc]?", name, "No", "Yes")
				if (confirm == "Yes" && can_still_topic())
					evacuation_controller.handle_evac_option(selected_evac_option.option_target, usr)
		if("line1")
			. = TRUE
			if(is_authenticated(usr) && ntn_cont)
				var/linput = reject_bad_text(sanitize(params["value"], 40), 40)
				if(can_still_topic())
					msg_line1 = linput
		if("line2")
			. = TRUE
			if(is_authenticated(usr) && ntn_cont)
				var/linput = reject_bad_text(sanitize(params["value"], 40), 40)
				if(can_still_topic())
					msg_line2 = linput
		if("setstatus")
			. = TRUE
			if(is_authenticated(usr) && ntn_cont)
				switch(params["target"])
					if("line1")
						var/linput = reject_bad_text(sanitize(input("Line 1", "Enter Message Text", msg_line1) as text|null, 40), 40)
						if(can_still_topic())
							msg_line1 = linput
					if("line2")
						var/linput = reject_bad_text(sanitize(input("Line 2", "Enter Message Text", msg_line2) as text|null, 40), 40)
						if(can_still_topic())
							msg_line2 = linput
					if("message")
						post_status("message", msg_line1, msg_line2)
					if("image")
						post_status("image", params["image"])
					else
						post_status(params["target"])
		if("setalert")
			. = TRUE
			// Silicons (AICs) may change the alert level without a swipe;
			// humans authenticate through their ID as usual.
			if(is_authenticated(usr) && ntn_cont && ntn_comm)
				var/decl/security_state/security_state = decls_repository.get_decl(GLOB.using_map.security_state)
				var/decl/security_level/target_level = decls_repository.get_decl_by_id(params["target"])
				if((target_level in security_state.standard_security_levels) && security_state.can_switch_to(target_level))
					var/confirm = alert("Are you sure you want to change the alert level to [target_level.name]?", name, "No", "Yes")
					if(confirm == "Yes" && can_still_topic())
						if(security_state.set_security_level(target_level))
							SSstatistics.add_field(target_level.type,1)
			else
				to_chat(usr, "You press the button, but a red light flashes and nothing happens.")

			current_status = STATE_DEFAULT
		if("viewmessage")
			. = TRUE
			if(is_authenticated(usr) && ntn_comm)
				current_viewing_message_id = text2num(params["target"])
				for(var/list/m in l.messages)
					if(m["id"] == current_viewing_message_id)
						current_viewing_message = m
				current_status = STATE_VIEWMESSAGE
		if("delmessage")
			. = TRUE
			if(is_authenticated(usr) && ntn_comm && l != global_message_listener)
				l.Remove(current_viewing_message)
			current_status = STATE_MESSAGELIST
		if("printmessage")
			. = TRUE
			if(is_authenticated(usr) && ntn_comm)
				if(!current_viewing_message)
					to_chat(usr, SPAN_WARNING("No message is selected. View a message before printing it."))
					return
				if(!program.computer.nano_printer)
					to_chat(usr, SPAN_WARNING("Missing Hardware: Your computer does not have required hardware to complete this operation."))
					return
				if(!program.computer.nano_printer.print_text(current_viewing_message["contents"],current_viewing_message["title"]))
					to_chat(usr, SPAN_NOTICE("Hardware Error: Printer was unable to print the selected file."))
		if("unbolt_doors")
			GLOB.using_map.unbolt_saferooms()
			to_chat(usr, SPAN_NOTICE("The console beeps, confirming the signal was sent to have the saferooms unbolted."))
		if("bolt_doors")
			GLOB.using_map.bolt_saferooms()
			to_chat(usr, SPAN_NOTICE("The console beeps, confirming the signal was sent to have the saferooms bolted."))
		if("toggle_alert_border")
			. = TRUE
			if(is_authenticated(usr) && ntn_comm)
				post_status("toggle_alert_border")
		if("cross_comms")
			. = TRUE
			if(is_authenticated(usr))
				if(GLOB.last_cross_comms_message_time + CROSSCOMMS_COOLDOWN > world.time)
					to_chat(usr, SPAN_WARNING("A message was sent too recently! Wait for [round((GLOB.last_cross_comms_message_time + CROSSCOMMS_COOLDOWN - world.time) / 10)] seconds before trying again!"))
					return TRUE
				var/list/payload = list()
				var/network_name = config.cross_comms_network
				if(network_name)
					payload["network"] = network_name
				payload["message_sender_ckey"] = usr.ckey

				var/destination = input(usr, "Pick destination.", "Priority Announcement") in (config.cross_servers + "all")
				if(!destination || !can_still_topic())
					return TRUE

				var/message = sanitize(input(usr, "Please write a message to announce to the destination.", "Priority Announcement") as null|message, encode = FALSE, extra = FALSE)
				if(!message || !can_still_topic())
					return TRUE

				if(GLOB.last_cross_comms_message_time + CROSSCOMMS_COOLDOWN > world.time)
					to_chat(usr, SPAN_WARNING("A message was sent too recently! Wait for [round((GLOB.last_cross_comms_message_time + CROSSCOMMS_COOLDOWN - world.time) / 10)] seconds before trying again!"))
					return TRUE

				send2otherserver(station_name(), message, "Comms_Console", destination == "all" ? null : list(destination), additional_data = payload)
				command_announcement.Announce(message, "Outgoing message to allied station")
				GLOB.last_cross_comms_message_time = world.time

#undef STATE_DEFAULT
#undef STATE_MESSAGELIST
#undef STATE_VIEWMESSAGE
#undef STATE_STATUSDISPLAY
#undef STATE_ALERT_LEVEL

/*
General message handling stuff
*/
var/list/comm_message_listeners = list() //We first have to initialize list then we can use it.
var/datum/comm_message_listener/global_message_listener = new //May be used by admins
var/last_message_id = 0

/proc/get_comm_message_id()
	last_message_id = last_message_id + 1
	return last_message_id

/proc/post_comm_message(message_title, message_text)
	var/list/message = list()
	message["id"] = get_comm_message_id()
	message["title"] = message_title
	message["contents"] = message_text

	for (var/datum/comm_message_listener/l in comm_message_listeners)
		l.Add(message)

/datum/comm_message_listener
	var/list/messages

/datum/comm_message_listener/New()
	..()
	messages = list()
	comm_message_listeners.Add(src)

/datum/comm_message_listener/proc/Add(list/message)
	messages[++messages.len] = message

/datum/comm_message_listener/proc/Remove(list/message)
	messages -= list(message)

/proc/post_status(command, data1, data2)

	var/datum/radio_frequency/frequency = radio_controller.return_frequency(1435)

	if(!frequency) return

	var/datum/signal/status_signal = new
	status_signal.transmission_method = 1
	status_signal.data["command"] = command

	switch(command)
		if("message")
			status_signal.data["msg1"] = data1
			status_signal.data["msg2"] = data2
			log_admin("STATUS: [key_name(usr)] set status screen message with: [data1] [data2]")
		if("image")
			status_signal.data["picture_state"] = data1
		if("toggle_alert_border")
			status_signal.data["toggle_alert_border"] = TRUE
	frequency.post_signal(signal = status_signal)

/proc/cancel_call_proc(mob/user)
	if (!evacuation_controller)
		return

	if(evacuation_controller.cancel_evacuation())
		log_and_message_staff("has cancelled the evacuation.", user)

	return


/proc/is_relay_online()
	for(var/obj/machinery/bluespacerelay/M in SSmachines.machinery)
		if(M.stat == 0)
			return 1
	return 0

/proc/call_shuttle_proc(mob/user, emergency)
	if (!evacuation_controller)
		return

	if(isnull(emergency))
		emergency = 1

	if(!GLOB.universe.OnShuttleCall(usr))
		to_chat(user, SPAN_NOTICE("Cannot establish a bluespace connection."))
		return

	if(GLOB.deathsquad.deployed)
		to_chat(user, "[GLOB.using_map.boss_short] will not allow an evacuation to take place. Consider all contracts terminated.")
		return

	if(evacuation_controller.deny)
		to_chat(user, "An evacuation cannot be called at this time. Please try again later.")
		return

	if(evacuation_controller.is_on_cooldown()) // Ten minute grace period to let the game get going without lolmetagaming. -- TLE
		to_chat(user, evacuation_controller.get_cooldown_message())

	if(evacuation_controller.is_evacuating())
		to_chat(user, "An evacuation is already underway.")
		return

	if(evacuation_controller.call_evacuation(user, _emergency_evac = emergency))
		log_and_message_staff("[user? key_name(user) : "Autotransfer"] has called the shuttle.")

/proc/init_autotransfer()

	if (!evacuation_controller)
		return

	. = evacuation_controller.call_evacuation(null, _emergency_evac = FALSE, autotransfer = TRUE)
	if(.)
		//delay events in case of an autotransfer
		var/delay = evacuation_controller.evac_arrival_time - world.time + (2 MINUTES)
		SSevent.delay_events(EVENT_LEVEL_MODERATE, delay)
		SSevent.delay_events(EVENT_LEVEL_MAJOR, delay)
