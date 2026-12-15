var/CMinutes = null
var/savefile/Banlist


/proc/CheckBan(ckey, id, address)
	if(!Banlist)		// if Banlist cannot be located for some reason
		LoadBans()		// try to load the bans
		if(!Banlist)	// uh oh, can't find bans!
			return 0	// ABORT ABORT ABORT

	. = list()
	var/appeal
	if(config && config.banappeals)
		appeal = "\nFor more information on your ban, or to appeal, head to <a href='[config.banappeals]'>[config.banappeals]</a>"
	Banlist.cd = "/base"
	if( "[ckey][id]" in Banlist.dir )
		Banlist.cd = "[ckey][id]"
		if (Banlist["temp"])
			if (!GetExp(Banlist["minutes"]))
				ClearTempbans()
				return 0
			else
				.["desc"] = "\nReason: [Banlist["reason"]]\nExpires: [GetExp(Banlist["minutes"])]\nBy: [Banlist["bannedby"]][appeal]"
		else
			Banlist.cd	= "/base/[ckey][id]"
			.["desc"]	= "\nReason: [Banlist["reason"]]\nExpires: <B>PERMENANT</B>\nBy: [Banlist["bannedby"]][appeal]"
		.["reason"]	= "ckey/id"
		return .
	else
		for (var/A in Banlist.dir)
			Banlist.cd = "/base/[A]"
			var/matches
			if( ckey == Banlist["key"] )
				matches += "ckey"
			if( id == Banlist["id"] )
				if(matches)
					matches += "/"
				matches += "id"
			if( address == Banlist["ip"] )
				if(matches)
					matches += "/"
				matches += "ip"

			if(matches)
				if(Banlist["temp"])
					if (!GetExp(Banlist["minutes"]))
						ClearTempbans()
						return 0
					else
						.["desc"] = "\nReason: [Banlist["reason"]]\nExpires: [GetExp(Banlist["minutes"])]\nBy: [Banlist["bannedby"]][appeal]"
				else
					.["desc"] = "\nReason: [Banlist["reason"]]\nExpires: <B>PERMENANT</B>\nBy: [Banlist["bannedby"]][appeal]"
				.["reason"] = matches
				return .
	return 0

/proc/UpdateTime() //No idea why i made this a proc.
	CMinutes = (world.realtime / 10) / 60
	return 1

/hook/startup/proc/loadBans()
	return LoadBans()

/proc/LoadBans()

	Banlist = new("data/banlist.bdb")
	log_admin("Loading Banlist")

	if (!length(Banlist.dir)) log_admin("Banlist is empty.")

	if (!list_find(Banlist.dir, "base"))
		log_admin("Banlist missing base dir.")
		Banlist.dir.Add("base")
		Banlist.cd = "/base"
	else if (list_find(Banlist.dir, "base"))
		Banlist.cd = "/base"

	ClearTempbans()
	return 1

/proc/ClearTempbans()
	UpdateTime()

	Banlist.cd = "/base"
	for (var/A in Banlist.dir)
		Banlist.cd = "/base/[A]"
		if (!Banlist["key"] || !Banlist["id"])
			RemoveBan(A)
			log_admin("Invalid Ban.")
			message_staff("Invalid Ban.")
			continue

		if (!Banlist["temp"]) continue
		if (CMinutes >= Banlist["minutes"]) RemoveBan(A)

	return 1


/proc/AddBan(ckey, computerid, reason, bannedby, temp, minutes, address)

	var/bantimestamp

	if (temp)
		UpdateTime()
		bantimestamp = CMinutes + minutes

	Banlist.cd = "/base"
	if (list_find(Banlist.dir, "[ckey][computerid]"))
		to_chat(usr, SPAN_WARNING("Ban already exists."))
		return 0
	else if (!ckey)
		to_chat(usr, SPAN_WARNING("Ckey does not exist."))
		return 0
	else
		Banlist.dir.Add("[ckey][computerid]")
		Banlist.cd = "/base/[ckey][computerid]"
		to_save(Banlist["key"], ckey)
		to_save(Banlist["id"], computerid)
		to_save(Banlist["ip"], address)
		to_save(Banlist["reason"], reason)
		to_save(Banlist["bannedby"], bannedby)
		to_save(Banlist["temp"], temp)
		if (temp)
			to_save(Banlist["minutes"], bantimestamp)
	return 1

/proc/RemoveBan(foldername)
	var/key
	var/id

	Banlist.cd = "/base/[foldername]"
	from_save(Banlist["key"], key)
	from_save(Banlist["id"], id)
	Banlist.cd = "/base"

	if (!Banlist.dir.Remove(foldername)) return 0

	if(!usr)
		log_admin("Ban Expired: [key]")
		message_staff("Ban Expired: [key]")
	else
		ban_unban_log_save("[key_name_admin(usr)] unbanned [key]")
		log_admin("[key_name_admin(usr)] unbanned [key]")
		message_staff("[key_name_admin(usr)] unbanned: [key]")
		SSstatistics.add_field("ban_unban",1)
		usr.client.holder.DB_ban_unban( ckey(key), BANTYPE_ANY_FULLBAN)
	for (var/A in Banlist.dir)
		Banlist.cd = "/base/[A]"
		if (key == Banlist["key"] /*|| id == Banlist["id"]*/)
			Banlist.cd = "/base"
			Banlist.dir.Remove(A)
			continue

	return 1

/proc/GetExp(minutes as num)
	UpdateTime()
	var/exp = minutes - CMinutes
	if (exp <= 0)
		return 0
	else
		var/timeleftstring
		if (exp >= 1440) //1440 = 1 day in minutes
			timeleftstring = "[round(exp / 1440, 0.1)] Days"
		else if (exp >= 60) //60 = 1 hour in minutes
			timeleftstring = "[round(exp / 60, 0.1)] Hours"
		else
			timeleftstring = "[exp] Minutes"
		return timeleftstring

/datum/admins/proc/unbanpanel()
	new /datum/admin_unban_panel(usr)

//////////////////////////////////// DEBUG ////////////////////////////////////

/proc/CreateBans()

	UpdateTime()

	var/i
	var/last

	for(i=0, i<1001, i++)
		var/a = pick(1,0)
		var/b = pick(1,0)
		if(b)
			Banlist.cd = "/base"
			Banlist.dir.Add("trash[i]trashid[i]")
			Banlist.cd = "/base/trash[i]trashid[i]"
			to_save(Banlist["key"], "trash[i]")
		else
			Banlist.cd = "/base"
			Banlist.dir.Add("[last]trashid[i]")
			Banlist.cd = "/base/[last]trashid[i]"
			to_save(Banlist["key"], last)
		to_save(Banlist["id"], "trashid[i]")
		to_save(Banlist["reason"], "Trashban[i].")
		to_save(Banlist["temp"], a)
		to_save(Banlist["minutes"], CMinutes + rand(1,2000))
		to_save(Banlist["bannedby"], "trashmin")
		last = "trash[i]"

	Banlist.cd = "/base"

/proc/ClearAllBans()
	Banlist.cd = "/base"
	for (var/A in Banlist.dir)
		RemoveBan(A)

/client/proc/cmd_admin_do_ban(mob/M)
	if(!check_rights(R_BAN|R_MOD))  return

	if(!ismob(M)) return

	if(M.client && M.client.holder?.rights & R_MOD)
		to_chat(usr, SPAN_WARNING("You can't ban mods and admins!"))
		return	//mods+ cannot be banned. Even if they could, the ban doesn't affect them anyway

	if(!M.ckey)
		to_chat(usr, SPAN_DANGER("<B>Warning: Mob ckey for [M.name] not found.</b>"))
		return
	var/mins = input(usr,"How long (in minutes)? \n 180 = 3 hours \n 1440 = 1 day \n 4320 = 3 days \n 10080 = 7 days \n 43800 = 1 Month","Ban time",1440) as num|null
	if(!mins)
		return
	if(mins >= 525600)
		mins = 525599
	var/reason = input(usr,"Reason? \n\nPress 'OK' to finalize the ban.","reason","Griefer") as message|null
	if(!reason)
		return
	AddBan(M.ckey, M.computer_id, reason, key, TRUE, mins, M.lastKnownIP)

/datum/admin_unban_panel/New(mob/user)
	tgui_interact(user)

/datum/admin_unban_panel/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/admin_unban_panel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AdminUnbanPanel", "Unban Panel", 800, 600)
		ui.open()

/datum/admin_unban_panel/tgui_data(mob/user)
	var/list/data = list()
	var/list/bans = list()
	if(Banlist)
		Banlist.cd = "/base"
		for(var/A in Banlist.dir)
			Banlist.cd = "/base/[A]"
			var/expiry
			if(Banlist["temp"])
				expiry = GetExp(Banlist["minutes"])
				if(!expiry)
					expiry = "Removal Pending"
			else
				expiry = "Permaban"
			bans += list(list(
				"folder" = A,
				"key" = Banlist["key"],
				"id" = Banlist["id"],
				"ip" = Banlist["ip"],
				"reason" = Banlist["reason"],
				"by" = Banlist["bannedby"],
				"expiry" = expiry
			))
		Banlist.cd = "/base"
	data["bans"] = bans
	return data

/datum/admin_unban_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!check_rights(R_BAN))
		return TRUE
	if(!Banlist)
		return TRUE
	var/folder = params["folder"]
	if(!folder)
		return TRUE
	if(action == "unban")
		Banlist.cd = "/base/[folder]"
		var/key = Banlist["key"]
		if(alert(usr, "Are you sure you want to unban [key]?", "Confirmation", "Yes", "No") == "Yes")
			if(!RemoveBan(folder))
				to_chat(usr, "This ban has already been lifted / does not exist.")
			SStgui.update_uis(src)
		return TRUE
	if(action == "edit")
		UpdateTime()
		Banlist.cd = "/base/[folder]"
		var/reason2 = Banlist["reason"]
		var/temp = Banlist["temp"]
		var/minutes = Banlist["minutes"]
		var/banned_key = Banlist["key"]
		Banlist.cd = "/base"
		var/duration
		var/reason
		switch(alert(usr, "Temporary Ban?", "Edit Ban", "Yes", "No", "Cancel"))
			if("Yes")
				temp = 1
				var/mins = 0
				if(minutes > CMinutes)
					mins = minutes - CMinutes
				mins = input(usr, "How long (in minutes)? (Default: 1440)", "Ban time", mins ? mins : 1440) as num|null
				if(!mins)
					return TRUE
				mins = min(525599, mins)
				minutes = CMinutes + mins
				duration = GetExp(minutes)
			if("No")
				temp = 0
				duration = "Perma"
			else
				return TRUE
		reason = sanitize(input(usr, "Reason?", "reason", reason2) as text|null)
		if(!reason)
			return TRUE
		ban_unban_log_save("[key_name(usr)] edited [banned_key]'s ban. Reason: [reason] Duration: [duration]")
		log_and_message_staff("edited [banned_key]'s ban. Reason: [reason] Duration: [duration]")
		Banlist.cd = "/base/[folder]"
		to_save(Banlist["reason"], reason)
		to_save(Banlist["temp"], temp)
		to_save(Banlist["minutes"], minutes)
		to_save(Banlist["bannedby"], usr.ckey)
		Banlist.cd = "/base"
		SSstatistics.add_field("ban_edit",1)
		SStgui.update_uis(src)
		return TRUE
	return FALSE
