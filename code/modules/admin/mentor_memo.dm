/client/proc/mentor_memo()
	set name = "Mentor Memo"
	set category = "Staff Help"

	if(config.enable_memos)
		if(!is_mentor(src) && !check_rights(R_ADMIN, FALSE, src))
			return

		mentor_memo_show()
		if(!has_mentor_perm(src, MENTOR_PERM_EDIT_MEMO))
			return
		switch(input(usr) in list("write", "show", "delete"))
			if("write")		mentor_memo_write()
			if("show")		mentor_memo_show()
			if("delete")	mentor_memo_delete()

/client/proc/mentor_memo_write()
	var/savefile/F = new(MENTOR_MEMO_FILE)
	if(F)
		var/memo = sanitize(input(src,"Type your memo\n(Leaving it blank will delete your current memo):","Write Memo",null) as null|message, extra = 0)
		switch(memo)
			if(null)
				return
			if("")
				F.dir.Remove(ckey)
				to_chat(src, SPAN_BOLD("Memo removed."))
				return
		if(findtext(memo,"<script",1,0) )
			return
		to_save(F[ckey], "[key] on [time2text(world.realtime,"(DDD) DD MMM hh:mm")]<br>[memo]")
		message_staff("[key] set a mentor memo:<br>[memo]")

/client/proc/mentor_memo_show()
	if(config.enable_memos)
		var/savefile/F = new(MENTOR_MEMO_FILE)
		if(F)
			if(!F.dir.len)
				to_chat(src, SPAN_NOTICE("No memos found."))
				return
			for(var/ckey in F.dir)
				to_chat(src, "<center><span class='motd'><b>Mentor Memo</b><i> by [F[ckey]]</i></span></center>")
		else
			to_chat(src, SPAN_NOTICE("No memos found."))

/client/proc/mentor_memo_delete()
	var/savefile/F = new(MENTOR_MEMO_FILE)
	if(F)
		var/memo_ckey
		if(check_rights(R_SERVER,0) || has_mentor_perm(src, MENTOR_PERM_EDIT_MEMO))
			memo_ckey = input(src,"Whose memo shall we remove?","Remove Memo",null) as null|anything in F.dir
		else
			memo_ckey = src.ckey
		if(memo_ckey)
			F.dir.Remove(memo_ckey)
			to_chat(src, "<b>Removed memo created by [memo_ckey].</b>")
			message_staff("[src] removed a mentor memo created by [memo_ckey].")
