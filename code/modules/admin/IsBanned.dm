//Blocks an attempt to connect before even creating our client datum thing.
/world/IsBanned(key,address,computer_id)
	if(ckey(key) in GLOB.admin_datums)
		return ..()

	//Guest Checking
	if(!config.guests_allowed && IsGuestKey(key))
		log_access("Failed Login: [key] - Guests not allowed")
		message_staff(SPAN_NOTICE("Failed Login: [key] - Guests not allowed"))
		return list("reason"="guest", "desc"="\nReason: Guests not allowed. Please sign in with a byond account.")

	// sticky bans match the ckey; ip or computer id; telemetry only reports them so they're enforced here~
	ensure_stickybans_loaded()
	var/list/sticky = check_stickyban(key, address, computer_id)
	if(sticky)
		log_access("Failed Login: [key] [computer_id] [address] - Stickybanned [sticky["reason"]]")
		message_staff(SPAN_NOTICE("Failed Login: [key] id:[computer_id] ip:[address] - Stickybanned [sticky["reason"]]"))
		return list("reason"="stickyban", "desc"="\nReason: You, or another user of this computer or connection, is banned from playing here. The ban reason is:\n[sticky["reason"]]")

	if(config.ban_legacy_system)

		//Ban Checking
		. = CheckBan( ckey(key), computer_id, address )
		if(.)
			log_access("Failed Login: [key] [computer_id] [address] - Banned [.["reason"]]")
			message_staff(SPAN_NOTICE("Failed Login: [key] id:[computer_id] ip:[address] - Banned [.["reason"]]"))
			return .

		return ..()	//default pager ban stuff

	else

		var/ckeytext = ckey(key)

		if(!SSdbcore.Connect())
			error("Ban database connection failure. Key [ckeytext] not checked")
			log_misc("Ban database connection failure. Key [ckeytext] not checked")
			return

		var/failedcid = 1
		var/failedip = 1

		if (config.minimum_player_age && get_player_age(key) < config.minimum_player_age)
			message_staff("[key] tried to join but did not meet the configured minimum player age.")
			return list("reason"="player age", "desc"="This server is not currently allowing accounts with a low number of days since first connection to join.")

		var/ipquery = ""
		var/cidquery = ""
		if(address)
			failedip = 0
			ipquery = " OR ip = '[address]' "

		if(computer_id)
			failedcid = 0
			cidquery = " OR computerid = '[computer_id]' "

		var/datum/db_query/query = SSdbcore.NewQuery("SELECT ckey, ip, computerid, a_ckey, reason, expiration_time, duration, bantime, bantype FROM erro_ban WHERE (ckey = '[ckeytext]' [ipquery] [cidquery]) AND (bantype = 'PERMABAN'  OR (bantype = 'TEMPBAN' AND expiration_time > Now())) AND isnull(unbanned)")

		query.Execute()

		while(query.NextRow())
			var/pckey = query.item[1]
			//var/pip = query.item[2]
			//var/pcid = query.item[3]
			var/ackey = query.item[4]
			var/reason = query.item[5]
			var/expiration = query.item[6]
			var/duration = query.item[7]
			var/bantime = query.item[8]
			var/bantype = query.item[9]

			var/expires = ""
			if(text2num(duration) > 0)
				expires = " The ban is for [minutes_to_readable(duration)] and expires on [expiration] (server time)."

			var/desc = "\nReason: You, or another user of this computer or connection ([pckey]) is banned from playing here. The ban reason is:\n[reason]\nThis ban was applied by [ackey] on [bantime], [expires]"

			qdel(query)
			return list("reason"="[bantype]", "desc"="[desc]")
		qdel(query)

		if (failedcid)
			message_staff("[key] has logged in with a blank computer id in the ban check.")
		if (failedip)
			message_staff("[key] has logged in with a blank ip in the ban check.")
		return ..()	//default pager ban stuff
