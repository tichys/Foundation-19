var/list/tickets = list()
var/list/ticket_panels = list()

/datum/ticket
	var/datum/client_lite/owner
	var/list/assigned_admins = list()
	var/status = TICKET_OPEN
	var/list/msgs = list()
	var/datum/client_lite/closed_by
	var/id
	var/opened_time
	var/timeout = FALSE

/datum/ticket/New(datum/client_lite/owner)
	src.owner = owner
	tickets |= src
	id = tickets.len
	opened_time = world.time
	addtimer(CALLBACK(src, PROC_REF(timeoutcheck)), 5 MINUTES)

/datum/ticket/proc/timeoutcheck()
	if(status == TICKET_OPEN)
		timeout = TRUE
		close()

/datum/ticket/proc/close(datum/client_lite/closed_by)
	if(status == TICKET_CLOSED)
		return

	if(status == TICKET_ASSIGNED && !((closed_by.ckey in assigned_admin_ckeys()) || owner.ckey == closed_by.ckey) && alert(client_by_ckey(closed_by.ckey), "You are not assigned to this ticket. Are you sure you want to close it?",  "Close ticket?" , "Yes" , "No") != "Yes")
		return

	if(timeout == FALSE)
		var/client/real_client = client_by_ckey(closed_by.ckey)
		if(status == TICKET_ASSIGNED && (!real_client || !check_rights(R_ADMIN|R_MOD, FALSE, real_client))) // non-admins can only close a ticket if no admin has taken it
			return

	src.status = TICKET_CLOSED

	if(timeout == TRUE)
		to_chat(client_by_ckey(src.owner.ckey), SPAN_NOTICE("<b>Your ticket has timed out. Please adminhelp again if your issue is not resolved.</b>"))
	else
		src.closed_by = closed_by
		to_chat(client_by_ckey(src.owner.ckey), SPAN_NOTICE("<b>Your ticket has been closed by [closed_by.key].</b>"))
		message_staff(SPAN_NOTICE("<b>[src.owner.key_name(0)]</b>'s ticket has been closed by <b>[closed_by.key]</b>."))
		send2adminirc("[src.owner.key_name(0)]'s ticket has been closed by [closed_by.key].")

	update_ticket_panels()

	return 1

/datum/ticket/proc/take(datum/client_lite/assigned_admin)
	if(status == TICKET_CLOSED)
		return

	if(assigned_admin.ckey == owner.ckey)
		return

	if(status == TICKET_ASSIGNED && ((assigned_admin.ckey in assigned_admin_ckeys()) || alert(client_by_ckey(assigned_admin.ckey), "This ticket is already assigned. Do you want to add yourself to the ticket?",  "Join ticket?" , "Yes" , "No") != "Yes"))
		return

	assigned_admins |= assigned_admin
	src.status = TICKET_ASSIGNED

	message_staff(SPAN_NOTICE("<b>[assigned_admin.key]</b> has assigned themself to <b>[src.owner.key_name(0)]'s</b> ticket."))
	send2adminirc("[assigned_admin.key] has assigned themself to [src.owner.key_name(0)]'s ticket.")
	to_chat(client_by_ckey(src.owner.ckey), SPAN_NOTICE("<b>[assigned_admin.key] has added themself to your ticket and should respond shortly. Thanks for your patience!</b>"))

	update_ticket_panels()

	return 1

/datum/ticket/proc/assigned_admin_ckeys()
	. = list()

	for(var/datum/client_lite/assigned_admin in assigned_admins)
		. |= assigned_admin.ckey

/datum/ticket/proc/assigned_admin_keys()
	. = list()

	for(var/datum/client_lite/assigned_admin in assigned_admins)
		. |= assigned_admin.key

/proc/get_open_ticket_by_client(datum/client_lite/owner)
	for(var/datum/ticket/ticket in tickets)
		if(ticket.owner.ckey == owner.ckey && (ticket.status == TICKET_OPEN || ticket.status == TICKET_ASSIGNED))
			return ticket // there should only be one open ticket by a client at a time, so no need to keep looking

/datum/ticket/proc/is_active()
	if(status != TICKET_ASSIGNED)
		return 0

	for(var/datum/client_lite/admin in assigned_admins)
		var/client/admin_client = client_by_ckey(admin.ckey)
		if(admin_client && !admin_client.is_afk())
			return 1

	return 0

/datum/ticket_msg
	var/msg_from
	var/msg_to
	var/msg
	var/time_stamp

/datum/ticket_msg/New(msg_from, msg_to, msg)
	src.msg_from = msg_from
	src.msg_to = msg_to
	src.msg = msg
	src.time_stamp = time_stamp()


GLOBAL_DATUM_INIT(ticket_tgui_state, /datum/tgui_state/ticket_state, new)

/datum/tgui_state/ticket_state/can_use_tgui_topic(src_object, mob/user)
	if(user.client)
		return UI_INTERACTIVE
	return UI_CLOSE

/datum/ticket_panel
	var/datum/ticket/open_ticket = null

/datum/ticket_panel/tgui_state(mob/user)
	return GLOB.ticket_tgui_state

/datum/ticket_panel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "TicketPanel", "Ticket Manager", 1024, 768)
		ui.open()

/datum/ticket_panel/tgui_data(mob/user)
	var/client/C = user.client
	if(!C)
		return list()
	var/is_admin = check_rights(R_ADMIN|R_MOD, FALSE, C)
	var/list/data = list()
	data["is_admin"] = is_admin
	var/list/ticket_list = list()
	for(var/id = tickets.len, id >= 1, id--)
		var/datum/ticket/ticket = tickets[id]
		if(!ticket)
			continue
		var/owner_ckey = ticket.owner ? ticket.owner.ckey : null
		if(!(is_admin || owner_ckey == C.ckey))
			continue
		var/client/owner_client = owner_ckey ? client_by_ckey(owner_ckey) : null
		var/status = "Unknown"
		switch(ticket.status)
			if(TICKET_OPEN)
				status = "Opened [round((world.time - ticket.opened_time) / (1 MINUTE))] minute\s ago, unassigned"
			if(TICKET_ASSIGNED)
				status = "Assigned to [english_list(ticket.assigned_admin_keys(), "no one")]"
			if(TICKET_CLOSED)
				if(ticket.timeout)
					status = "Closed by timeout"
				else
					status = "Closed by [ticket.closed_by ? ticket.closed_by.key : "Unknown"]"
		ticket_list += list(list(
			"id" = id,
			"ref" = "\ref[ticket]",
			"owner" = ticket.owner ? ticket.owner.key_name(0) : "Unknown",
			"connected" = owner_client ? TRUE : FALSE,
			"status" = status,
			"state" = ticket.status,
			"open" = (ticket.status != TICKET_CLOSED),
			"is_selected" = (open_ticket == ticket),
			"can_take" = is_admin && ticket.status != TICKET_CLOSED,
			"take_label" = (ticket.status == TICKET_OPEN) ? "TAKE" : "JOIN",
			"can_close" = (ticket.status != TICKET_CLOSED && (is_admin || ticket.status == TICKET_OPEN))
		))
	data["tickets"] = ticket_list
	if(open_ticket)
		var/list/msgs = list()
		for(var/datum/ticket_msg/msg in open_ticket.msgs)
			if(!msg)
				continue
			var/msg_text = msg.msg || ""
			msgs += list(list(
				"from" = msg.msg_from,
				"to" = msg.msg_to ? msg.msg_to : "Adminhelp",
				"time" = msg.time_stamp,
				"msg" = C.holder ? generate_ahelp_key_words(user, msg_text) : msg_text
			))
		data["open"] = list("id" = open_ticket.id, "messages" = msgs)
	else
		data["open"] = null
	return data

/datum/ticket_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/client/C = usr.client
	if(!C)
		return TRUE
	if(action == "unview")
		open_ticket = null
		return TRUE
	var/datum/ticket/ticket = params["ref"] ? locate(params["ref"]) : null
	if(!ticket)
		return TRUE
	var/is_admin = check_rights(R_ADMIN|R_MOD, FALSE, C)
	if(!is_admin && ticket.owner.ckey != C.ckey)
		return TRUE
	switch(action)
		if("view")
			open_ticket = ticket
		if("take")
			if(is_admin)
				ticket.take(client_repository.get_lite_client(C))
		if("close")
			ticket.close(client_repository.get_lite_client(C))
		if("pm")
			ticket.take(client_repository.get_lite_client(C))
			if(is_admin && ticket.owner.ckey != C.ckey)
				C.cmd_admin_pm(client_by_ckey(ticket.owner.ckey), ticket = ticket)
			else if(ticket.status == TICKET_ASSIGNED)
				var/admin_found = 0
				for(var/datum/client_lite/admin in ticket.assigned_admins)
					var/client/admin_client = client_by_ckey(admin.ckey)
					if(admin_client)
						admin_found = 1
						C.cmd_admin_pm(admin_client, ticket = ticket)
						break
				if(!admin_found)
					to_chat(usr, SPAN_WARNING("Error: Private-Message: Client not found. They may have lost connection, so please be patient!"))
			else
				C.adminhelp(input(usr, "", "adminhelp \"text\"") as text)
	SStgui.update_uis(src)
	return TRUE

/client/verb/view_tickets()
	set name = "View Tickets"
	set category = "Admin"
	if(!mob)
		return
	var/datum/ticket_panel/ticket_panel = ticket_panels[src]
	if(!ticket_panel)
		ticket_panel = new()
		ticket_panels[src] = ticket_panel
	ticket_panel.tgui_interact(mob)

/proc/update_ticket_panels()
	for(var/client/C in ticket_panels)
		var/datum/ticket_panel/ticket_panel = ticket_panels[C]
		if(ticket_panel)
			SStgui.update_uis(ticket_panel)

