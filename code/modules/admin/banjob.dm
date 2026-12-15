var/jobban_runonce			// Updates legacy bans with new info
var/jobban_keylist[0]		//to store the keys & ranks

/proc/jobban_fullban(mob/M, rank, reason)
	if(!M)
		return
	var/last_ckey = LAST_CKEY(M)
	if(!last_ckey)
		return
	jobban_keylist.Add(text("[last_ckey] - [rank] ## [reason]"))
	jobban_savebanfile()

/proc/jobban_client_fullban(ckey, rank)
	if (!ckey || !rank) return
	jobban_keylist.Add(text("[ckey] - [rank]"))
	jobban_savebanfile()

//returns a reason if M is banned from rank, returns 0 otherwise
/proc/jobban_isbanned(mob/M, rank)
	if(M && rank)
		if (SSjobs.guest_jobbans(rank))
			if(config.guest_jobban && IsGuestKey(M.key))
				return "Guest Job-ban"
			if(config.usewhitelist && !check_whitelist(M))
				return "Whitelisted Job"
		return ckey_is_jobbanned(M.ckey, rank)
	return 0

/proc/ckey_is_jobbanned(check_key, rank)
	for(var/s in jobban_keylist)
		if(findtext(s,"[check_key] - [rank]") == 1 )
			var/startpos = findtext(s, "## ")+3
			if(startpos && startpos<length(s))
				var/text = copytext(s, startpos, 0)
				if(text)
					return text
			return "Reason Unspecified"
	return 0

/hook/startup/proc/loadJobBans()
	jobban_loadbanfile()
	return 1

/proc/jobban_loadbanfile()
	if(config.ban_legacy_system)
		var/savefile/S=new("data/job_full.ban")
		from_save(S["keys[0]"],  jobban_keylist)
		log_admin("Loading jobban_rank")
		from_save(S["runonce"], jobban_runonce)

		if (!length(jobban_keylist))
			jobban_keylist=list()
			log_admin("jobban_keylist was empty")
	else
		if(!SSdbcore.Connect())
			error("Database connection failed. Reverting to the legacy ban system.")
			log_misc("Database connection failed. Reverting to the legacy ban system.")
			config.ban_legacy_system = 1
			jobban_loadbanfile()
			return

		//Job permabans
		var/datum/db_query/query = SSdbcore.NewQuery("SELECT ckey, job FROM erro_ban WHERE bantype = 'JOB_PERMABAN' AND isnull(unbanned)")
		query.Execute()

		while(query.NextRow())
			var/ckey = query.item[1]
			var/job = query.item[2]

			jobban_keylist.Add("[ckey] - [job]")

		//Job tempbans
		var/datum/db_query/query1 = SSdbcore.NewQuery("SELECT ckey, job FROM erro_ban WHERE bantype = 'JOB_TEMPBAN' AND isnull(unbanned) AND expiration_time > Now()")
		query1.Execute()

		while(query1.NextRow())
			var/ckey = query1.item[1]
			var/job = query1.item[2]

			jobban_keylist.Add("[ckey] - [job]")

		qdel(query)
		qdel(query1)

/proc/jobban_savebanfile()
	var/savefile/S=new("data/job_full.ban")
	to_save(S["keys[0]"], jobban_keylist)

/proc/jobban_unban(mob/M, rank)
	jobban_remove("[M.ckey] - [rank]")
	jobban_savebanfile()


/proc/ban_unban_log_save(formatted_log)
	text2file(formatted_log,"data/ban_unban_log.txt")


/proc/jobban_remove(X)
	for (var/i = 1; i <= length(jobban_keylist); i++)
		if( findtext(jobban_keylist[i], "[X]") )
			jobban_keylist.Remove(jobban_keylist[i])
			jobban_savebanfile()
			return 1
	return 0

/client/proc/cmd_admin_job_ban(mob/M)
	if(!check_rights(R_BAN|R_MOD))
		return

	if(holder)
		holder.job_ban(M)


/datum/admins/proc/job_ban(mob/M)
	if(!ismob(M))
		to_chat(usr, "This can only be used on instances of type /mob")
		return
	if(!M.ckey)
		to_chat(usr, "This mob has no ckey")
		return
	new /datum/admin_job_bans(usr, M)

/datum/admin_job_bans
	var/mob/target

/datum/admin_job_bans/New(mob/user, mob/M)
	target = M
	tgui_interact(user)

/datum/admin_job_bans/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/admin_job_bans/tgui_status(mob/user, datum/tgui_state/state)
	if(!target || QDELETED(target))
		return STATUS_CLOSE
	return ..()

/datum/admin_job_bans/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AdminJobBans", "Jobbans - [target.name]", 720, 700)
		ui.open()

/datum/admin_job_bans/tgui_data(mob/user)
	var/list/data = list()
	data["target_name"] = target.name
	data["target_ckey"] = target.ckey
	var/list/groups = list()
	var/list/depts = list(
		list("name" = "Command", "id" = COM),
		list("name" = "Command Support", "id" = SPT),
		list("name" = "Security", "id" = SEC),
		list("name" = "Engineering", "id" = ENG),
		list("name" = "Medical", "id" = MED),
		list("name" = "Science", "id" = SCI),
		list("name" = "Exploration", "id" = EXP),
		list("name" = "Service", "id" = SRV),
		list("name" = "Supply", "id" = SUP),
		list("name" = "Civilian", "id" = CIV),
		list("name" = "Non-Human", "id" = MSC)
	)
	for(var/d in depts)
		var/list/roles = list()
		for(var/jobPos in SSjobs.distinct_titles_by_department(d["id"]))
			if(!jobPos)
				continue
			roles += list(list("label" = jobPos, "key" = jobPos, "banned" = !!jobban_isbanned(target, jobPos)))
		if(d["id"] == MSC)
			roles += list(list("label" = "pAI", "key" = "pAI", "banned" = !!jobban_isbanned(target, "pAI")))
		if(length(roles))
			groups += list(list("name" = d["name"], "roles" = roles))
	var/list/antags = list()
	for(var/antag_type in GLOB.all_antag_types_)
		var/datum/antagonist/antag = GLOB.all_antag_types_[antag_type]
		if(antag && antag.id)
			antags += list(list("label" = antag.role_text, "key" = antag.id, "banned" = !!jobban_isbanned(target, antag.id)))
	if(length(antags))
		groups += list(list("name" = "Antagonists", "roles" = antags))
	var/list/misc = list()
	for(var/entry in list("Dionaea","Graffiti","Safe SCP","Non-Safe SCP"))
		misc += list(list("label" = entry, "key" = entry, "banned" = !!jobban_isbanned(target, entry)))
	if(length(misc))
		groups += list(list("name" = "Other Roles", "roles" = misc))
	var/list/chans = list()
	for(var/channel_type in decls_repository.get_decls_of_subtype(/decl/communication_channel))
		var/decl/communication_channel/channel = decls_repository.get_decl(channel_type)
		if(channel)
			chans += list(list("label" = channel.name, "key" = channel.name, "banned" = !!jobban_isbanned(target, channel.name)))
	if(length(chans))
		groups += list(list("name" = "Channel Bans", "roles" = chans))
	data["groups"] = groups
	return data

/datum/admin_job_bans/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!check_rights(R_BAN))
		return TRUE
	if(!target || QDELETED(target))
		return TRUE
	var/datum/admins/holder = usr.client ? usr.client.holder : null
	if(!holder)
		return TRUE
	var/role = params["role"]
	if(!role)
		return TRUE
	if(action != "toggle")
		return FALSE
	if(jobban_isbanned(target, role))
		if(config.ban_legacy_system)
			ban_unban_log_save("[key_name(usr)] unjobbanned [key_name(target)] from [role]")
			log_admin("[key_name(usr)] unbanned [key_name(target)] from [role]")
			jobban_unban(target, role)
			SSstatistics.add_field("ban_job_unban",1)
			SSstatistics.add_field_details("ban_job_unban","- [role]")
			message_staff("[key_name_admin(usr)] unbanned [key_name_admin(target)] from [role]", 1)
		else
			var/datum/db_query/Q = SSdbcore.NewQuery("SELECT bantype FROM erro_ban WHERE ckey = '[target.ckey]' AND job = '[sql_sanitize_text(role)]' AND (unbanned IS NULL OR unbanned = false) LIMIT 1")
			Q.Execute()
			var/btype = null
			if(Q.NextRow())
				switch(Q.item[1])
					if("JOB_PERMABAN")
						btype = BANTYPE_JOB_PERMA
					if("JOB_TEMPBAN")
						btype = BANTYPE_JOB_TEMP
			qdel(Q)
			if(btype)
				holder.DB_ban_unban(target.ckey, btype, role)
				jobban_unban(target, role)
				ban_unban_log_save("[key_name(usr)] unjobbanned [key_name(target)] from [role]")
				log_admin("[key_name(usr)] unbanned [key_name(target)] from [role]")
				message_staff("[key_name_admin(usr)] unbanned [key_name_admin(target)] from [role]", 1)
				to_chat(target, SPAN_DANGER("You have been un-jobbanned by [usr.client.ckey] from [role]."))
		SStgui.update_uis(src)
		return TRUE
	var/temp = alert(usr, "Temporary ban?", "Job Ban", "Yes", "No", "Cancel")
	if(!temp || temp == "Cancel")
		return TRUE
	var/reason
	var/mins
	if(temp == "Yes")
		if(config.ban_legacy_system)
			to_chat(usr, SPAN_WARNING("Your server uses the legacy ban system, which does not support temporary job bans."))
			return TRUE
		mins = input(usr, "How long (in minutes)?", "Ban time", 1440) as num|null
		if(!mins)
			return TRUE
		reason = sanitize(input(usr, "Reason?", "Please State Reason", "") as text|null)
		if(!reason)
			return TRUE
		holder.DB_ban_record(BANTYPE_JOB_TEMP, target, mins, reason, role)
		jobban_fullban(target, role, "[reason]; By [usr.ckey] on [time2text(world.realtime)]")
		ban_unban_log_save("[key_name(usr)] temp-jobbanned [key_name(target)] from [role] for [minutes_to_readable(mins)]. reason: [reason]")
		log_admin("[key_name(usr)] temp-jobbanned [key_name(target)] from [role] for [minutes_to_readable(mins)]")
		SSstatistics.add_field("ban_job_tmp",1)
		SSstatistics.add_field_details("ban_job_tmp","- [role]")
		notes_add(LAST_CKEY(target), "Banned from [role] - [reason]", usr)
		message_staff("[key_name_admin(usr)] banned [key_name_admin(target)] from [role] for [minutes_to_readable(mins)]", 1)
		to_chat(target, SPAN_DANGER("You have been jobbanned by [usr.client.ckey] from: [role]."))
		to_chat(target, SPAN_WARNING("The reason is: [reason]"))
		to_chat(target, SPAN_WARNING("This jobban will be lifted in [minutes_to_readable(mins)]."))
	else
		reason = sanitize(input(usr, "Reason?", "Please State Reason", "") as text|null)
		if(!reason)
			return TRUE
		holder.DB_ban_record(BANTYPE_JOB_PERMA, target, -1, reason, role)
		jobban_fullban(target, role, "[reason]; By [usr.ckey] on [time2text(world.realtime)]")
		ban_unban_log_save("[key_name(usr)] perma-jobbanned [key_name(target)] from [role]. reason: [reason]")
		log_admin("[key_name(usr)] perma-banned [key_name(target)] from [role]")
		SSstatistics.add_field("ban_job",1)
		SSstatistics.add_field_details("ban_job","- [role]")
		notes_add(LAST_CKEY(target), "Banned from [role] - [reason]", usr)
		message_staff("[key_name_admin(usr)] banned [key_name_admin(target)] from [role]", 1)
		to_chat(target, SPAN_DANGER("You have been jobbanned by [usr.client.ckey] from: [role]."))
		to_chat(target, SPAN_WARNING("The reason is: [reason]"))
		to_chat(target, SPAN_WARNING("Jobban can be lifted only upon request."))
	SStgui.update_uis(src)
	return TRUE

