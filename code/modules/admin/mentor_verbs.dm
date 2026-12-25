/client/verb/mentorhelp(msg as text)
	set name = "Mhelp"
	set desc = "Request an in-game mentor to help you with one of the game's mechanics."
	set category = "Staff Help"

	if(!msg || !usr)
		return
	msg = sanitize(copytext(msg, 1, MAX_MESSAGE_LEN))
	if(!msg || !usr)
		return
	if(prefs.muted & MUTE_MENTOR)
		to_chat(src, SPAN_WARNING("You are unable to mentorhelp (muted)."))
		return

	if(SSmentor)
		SSmentor.submit_request(src.ckey, src.key, msg)
	var/mentormsg = SPAN_MENTOR(SPAN_BOLD("MENTORHELP: [key_name_mentor(src)]: ") + msg)

	log_mentor("MENTORHELP: [key_name_mentor(src)]: [msg]")

	var/list/online_mentors = SSmentor ? SSmentor.get_online_mentors() : GLOB.admins
	for(var/client/C in online_mentors)
		if(is_mentor(C) && C != src)
			sound_to(C, 'sounds/items/bikehorn.ogg')
			to_chat(C, mentormsg)

	if(SSmentor)
		SSmentor.update_mentor_ui()
	to_chat(src, SPAN_MENTOR(SPAN_BOLD("PM to mentors: ") + msg + " " + SPAN_NOTICE("(Use 'Mentor Help Inbox' under Staff Help to reread replies.)")))

/proc/key_name_mentor(asker)
	var/mob/M
	var/client/C
	var/ckey

	if(!asker)
		return "ERROR"

	if(istype(asker, /client))
		C = asker
		ckey = C.ckey
	else if(ismob(asker))
		M = asker
		C = M.client
		ckey = C.ckey
	else if(istext(asker))
		C = GLOB.ckey_directory[asker]
		ckey = asker
	else
		return "ERROR"

	return "<a href='byond://?mentorreply=[ckey]'>[ckey][!C ? "(DC)" : ""]</a>"

/proc/is_mentor(target)
	return get_mentor_rank(target) > MENTOR_RANK_NONE

/client/proc/mentorpm_mob(mob/M as mob in SSmobs.mob_list)
	set name = "Mentor PM Mob"
	set category = null

	if(!is_mentor(usr))
		return
	if(!M.client)
		to_chat(usr, SPAN_WARNING("That mob has no associated player, or their player has disconnected."))
		return
	mentorpm(M)

/client/proc/mentorpm_panel()
	set name = "Mentor PM"
	set category = "Staff Help"

	if(!is_mentor(usr))
		return
	var/list/client/targets[0]

	for(var/client/C in GLOB.clients)
		targets |= C

	targets = sortList(targets)
	var/bullseye = input(src, "To whom shall we send a message?", "Mentor PM") in targets|null
	if(!bullseye)
		return
	mentorpm(bullseye)

/client/proc/mentorpm(target, msg)
	if(prefs.muted & MUTE_MENTOR)
		to_chat(src, SPAN_WARNING("You are unable to mentor PM (muted)."))
		return

	var/client/C
	var/mob/M
	if(isclient(target))
		C = target
	else if(istext(target))
		C = GLOB.ckey_directory[mentor_normalize_ckey(target)]
	else if(ismob(target))
		M = target
		C = M.client
	if(!C)
		if(is_mentor(src))
			to_chat(src, SPAN_WARNING("Cannot reply: Client not found."))
		else
			mentorhelp(msg)
		return

	var/list/mentor_recipients = SSmentor ? SSmentor.get_online_mentors() : GLOB.admins
	if(!msg)
		for(var/client/L in mentor_recipients)
			if(is_mentor(L))
				to_chat(L, SPAN_NOTICE("[src] has started replying to [target]'s mentorhelp."))

		msg = input(src, "Message:", "Mentor message") as text|null

		if(!msg)
			for(var/client/L in mentor_recipients)
				if(is_mentor(L))
					to_chat(L, SPAN_NOTICE("[src] has stopped replying to [target]'s mentorhelp."))
			return

	msg = sanitize(copytext(msg, 1, MAX_MESSAGE_LEN))
	if(!msg)
		return

	log_mentor("Mentor PM: [SPAN_BOLD(key_name_mentor(src))] -> [SPAN_BOLD(key_name_mentor(C))]: [msg]")

	sound_to(C, 'sounds/items/bikehorn.ogg')
	to_chat(C, SPAN_NOTICE("Mentor PM from " + SPAN_BOLD(key_name_mentor(src)) + ": [msg]"))
	to_chat(src, SPAN_NOTICE("Mentor PM to " + SPAN_BOLD(key_name_mentor(C)) + ": [msg]"))

	if(is_mentor(src) && SSmentor)
		SSmentor.record_reply(src.ckey, C.ckey, msg)
		SSmentor.update_mentor_ui()

	for(var/client/L in mentor_recipients)
		if(is_mentor(L) && L.ckey != ckey && L.ckey != C.ckey)
			to_chat(L, SPAN_MENTOR("Mentor PM: [SPAN_BOLD(key_name_mentor(src))] -> [SPAN_BOLD(key_name_mentor(C))]: [msg]"))
