//STRIKE TEAMS
//MTF dispatch via tgui (formerly input/alert spam). Select a task force,
//optionally a reason, dispatch; joiners are equipped per the selected MTF.

var/global/send_emergency_team = 0 // Used for automagic response teams
								   // 'admin_emergency_team' for admin-spawned response teams

/// The task force currently being dispatched (datum/mtf_task_force).
var/global/datum/mtf_task_force/dispatched_mtf

/client/proc/response_team()
	set name = "Dispatch Mobile Task Force"
	set category = "Special Verbs"
	set desc = "Send an MTF squad"

	if(!holder)
		to_chat(usr, SPAN_DANGER("Only administrators may use this command."))
		return
	if(GAME_STATE < RUNLEVEL_GAME)
		to_chat(usr, SPAN_DANGER("The game hasn't started yet!"))
		return
	if(send_emergency_team)
		to_chat(usr, SPAN_DANGER("[GLOB.using_map.boss_name] is already currently dispatching an MTF!"))
		return

	if(!mtf_dispatch_menu || QDELETED(mtf_dispatch_menu))
		mtf_dispatch_menu = new /datum/mtf_dispatch_menu(src)
	else
		mtf_dispatch_menu.tgui_interact(mob)

/client/var/datum/mtf_dispatch_menu/mtf_dispatch_menu

/datum/mtf_dispatch_menu
	/// The admin using the UI.
	var/client/ui_user
	/// Selected task force typepath (key of GLOB.mtf_task_forces).
	var/selected_mtf = /datum/mtf_task_force/epsilon_11
	/// Reason for dispatch, shown in the announcement.
	var/reason = ""

/datum/mtf_dispatch_menu/New(client/user)
	ui_user = user
	tgui_interact(user.mob)

/datum/mtf_dispatch_menu/tgui_state(mob/user)
	return GLOB.admin_tgui_state // admin only

/datum/mtf_dispatch_menu/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MtfDispatch", "Dispatch Mobile Task Force", 420, 560)
		ui.open()

/datum/mtf_dispatch_menu/tgui_static_data(mob/user)
	var/list/data = list()
	data["task_forces"] = list()
	for(var/type in GLOB.mtf_task_forces)
		var/datum/mtf_task_force/mtf = GLOB.mtf_task_forces[type]
		data["task_forces"] += list(list(
			"id" = "[type]",
			"name" = mtf.name,
			"description" = mtf.description,
		))
	return data

/datum/mtf_dispatch_menu/tgui_data(mob/user)
	var/list/data = list()
	data["selected_mtf"] = "[selected_mtf]"
	data["reason"] = reason
	data["already_dispatching"] = send_emergency_team
	// Task-force list rides REGULAR data, not static data: static data only
	// rides the open() payload, which the 516 window-pool race reliably
	// drops, leaving the list empty until a manual refresh.
	data["task_forces"] = list()
	for(var/type in GLOB.mtf_task_forces)
		var/datum/mtf_task_force/mtf = GLOB.mtf_task_forces[type]
		data["task_forces"] += list(list(
			"id" = "[type]",
			"name" = mtf.name,
			"description" = mtf.description,
		))
	return data

/datum/mtf_dispatch_menu/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("select_mtf")
			var/type = text2path(params["mtf"])
			if(type in GLOB.mtf_task_forces)
				selected_mtf = type
			return TRUE
		if("update_reason")
			reason = params["reason"]
			return TRUE
		if("dispatch")
			if(send_emergency_team)
				to_chat(ui_user.mob, SPAN_DANGER("[GLOB.using_map.boss_name] is already currently dispatching an MTF!"))
				return TRUE
			var/datum/mtf_task_force/mtf = GLOB.mtf_task_forces[selected_mtf]
			if(!mtf)
				return TRUE
			// Reconsider prompt when security level is below severe.
			var/decl/security_state/security_state = decls_repository.get_decl(GLOB.using_map.security_state)
			if(security_state.current_security_level_is_lower_than(security_state.severe_security_level))
				if(alert(ui_user.mob, "Current security level lower than [security_state.severe_security_level.name]. Do you still want to dispatch a response team?", , "Yes", "No") != "Yes")
					return TRUE
			if(send_emergency_team) // someone beat us to it while we thought
				to_chat(ui_user.mob, SPAN_DANGER("Looks like someone beat you to it!"))
				return TRUE
			if(reason)
				message_staff("[key_name_admin(ui_user)] is dispatching [mtf.announce_text] for the reason: [reason]", 1)
			else
				message_staff("[key_name_admin(ui_user)] is dispatching [mtf.announce_text].", 1)
			log_admin("[key_name(ui_user)] dispatched [mtf.name] via MTF dispatch UI.")
			ui.close()
			trigger_armed_response_team(reason, mtf)
			return TRUE

	return TRUE

/client/verb/JoinResponseTeam()

	set name = "Join MTF Squad"
	set category = "IC"

	if(!MayRespawn(1))
		to_chat(usr, SPAN_WARNING("You cannot join the response team at this time."))
		return

	if(isghost(usr) || isnewplayer(usr))
		if(!send_emergency_team)
			to_chat(usr, "No MTF is currently being sent.")
			return
		if(jobban_isbanned(usr, MODE_ERT) || jobban_isbanned(usr, "Security Officer"))
			to_chat(usr, SPAN_DANGER("You are jobbanned from the MTF!"))
			return
		if(GLOB.ert.current_antagonists.len >= GLOB.ert.hard_cap)
			to_chat(usr, "The MTF is already full!")
			return
		GLOB.ert.create_default(usr)
	else
		to_chat(usr, "You need to be an observer or new player to use this.")

/proc/trigger_armed_response_team(reason = "", datum/mtf_task_force/mtf)
	if(send_emergency_team)
		return

	if(!mtf)
		mtf = GLOB.mtf_task_forces[/datum/mtf_task_force/epsilon_11]
	dispatched_mtf = mtf

	command_announcement.Announce("It would appear that [mtf.announce_text] was requested for [station_name()]. We will prepare and send one as soon as possible.[reason ? " Stated reason: \"[reason]\"." : ""]", "[GLOB.using_map.boss_name]")

	GLOB.ert.reason = reason //Set it even if it's blank to clear a reason from a previous ERT
	reset_mtf_squad(mtf, reason)

	send_emergency_team = 1

	sleep(600 * 5)
	send_emergency_team = 0 // Can no longer join the ERT.
	dispatched_mtf = null
