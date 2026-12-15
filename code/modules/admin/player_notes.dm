
//Hijacking this file for BS12 playernotes functions. ~ Chinsky.

/proc/notes_add(key, note, mob/user)
	if (!key || !note)
		return

	//Loading list of notes for this key
	var/savefile/info = new("data/player_saves/[copytext(key, 1, 2)]/[key]/info.sav")
	var/list/infos
	from_save(info, infos)
	if(!infos) infos = list()

	//Overly complex timestamp creation
	var/modifyer = "th"
	switch(time2text(world.timeofday, "DD"))
		if("01","21","31")
			modifyer = "st"
		if("02","22",)
			modifyer = "nd"
		if("03","23")
			modifyer = "rd"
	var/day_string = "[time2text(world.timeofday, "DD")][modifyer]"
	if(copytext(day_string,1,2) == "0")
		day_string = copytext(day_string,2)
	var/full_date = time2text(world.timeofday, "DDD, Month DD of YYYY")
	var/day_loc = findtext(full_date, time2text(world.timeofday, "DD"))

	var/datum/player_info/P = new
	if (ismob(user))
		P.author = user.key
		P.rank = user.client.holder.rank
	else if (istext(user))
		P.author = user
		P.rank = "Bot"
	else
		P.author = "Adminbot"
		P.rank = "Friendly Robot"
	P.content = note
	P.timestamp = "[copytext(full_date,1,day_loc)][day_string][copytext(full_date,day_loc+2)]"

	infos += P
	to_save(info, infos)

	message_staff(SPAN_NOTICE("[P.author] has edited [key]'s notes."))
	log_admin("[P.author] has edited [key]'s notes.")

	del(info) // savefile, so NOT qdel

	//Updating list of keys with notes on them
	var/savefile/note_list = new("data/player_notes.sav")
	var/list/note_keys
	from_save(note_list, note_keys)
	if(!note_keys) note_keys = list()
	if(!list_find(note_keys, key)) note_keys += key
	to_save(note_list, note_keys)
	del(note_list) // savefile, so NOT qdel


/proc/notes_del(key, index)
	var/savefile/info = new("data/player_saves/[copytext(key, 1, 2)]/[key]/info.sav")
	var/list/infos
	from_save(info, infos)
	if(!infos || infos.len < index) return

	var/datum/player_info/item = infos[index]
	if(!(item.author == usr.key || item.author == "Adminbot" || ishost(usr)))
		return
	infos.Remove(item)
	to_save(info, infos)

	message_staff(SPAN_NOTICE("[key_name_admin(usr)] deleted one of [key]'s notes."))
	log_admin("[key_name(usr)] deleted one of [key]'s notes.")

	del(info) // savefile, so NOT qdel

/proc/show_player_info_irc(key as text)
	var/dat = "          Info on [key]\n"
	var/savefile/info = new("data/player_saves/[copytext(key, 1, 2)]/[key]/info.sav")
	var/list/infos
	from_save(info, infos)
	if(!infos)
		dat = "No information found on the given key."
	else
		for(var/datum/player_info/I in infos)
			dat += "[I.content]\nby [I.author] ([I.rank]) on [I.timestamp]\n\n"

	return list2params(list(dat))

/datum/admin_player_notes
	var/filter_term = ""
	var/selected_key = null

/datum/admin_player_notes/New(mob/user, key = null, filter = "")
	filter_term = filter || ""
	selected_key = key ? ckey(key) : null
	tgui_interact(user)

/datum/admin_player_notes/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/admin_player_notes/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AdminPlayerNotes", "Player Notes", 620, 640)
		ui.open()

/datum/admin_player_notes/proc/get_keys()
	var/list/keys = list()
	var/savefile/S = new("data/player_notes.sav")
	from_save(S, keys)
	del(S)
	if(!keys)
		keys = list()
	return keys

/datum/admin_player_notes/tgui_data(mob/user)
	var/list/data = list()
	data["filter"] = filter_term
	data["selected"] = selected_key
	var/list/keys = list()
	for(var/k in sortList(get_keys()))
		if(filter_term && !findtext(lowertext("[k]"), lowertext(filter_term)))
			continue
		keys += k
	data["keys"] = keys
	if(selected_key)
		var/p_age
		for(var/client/C in GLOB.clients)
			if(C.ckey == selected_key)
				p_age = C.player_age
				break
		if(p_age == null)
			p_age = get_player_age(selected_key)
		data["age"] = p_age ? p_age : "unknown"
		var/list/notes = list()
		var/savefile/info = new("data/player_saves/[copytext(selected_key, 1, 2)]/[selected_key]/info.sav")
		var/list/infos
		from_save(info, infos)
		if(infos)
			var/index = 0
			for(var/datum/player_info/I in infos)
				index++
				notes += list(list(
					"index" = index,
					"content" = I.content,
					"author" = I.author,
					"rank" = I.rank,
					"timestamp" = I.timestamp,
					"can_remove" = (I.author == user.key || I.author == "Adminbot" || ishost(user))
				))
		data["notes"] = notes
	else
		data["age"] = null
		data["notes"] = list()
	return data

/datum/admin_player_notes/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("filter")
			filter_term = params["filter"] || ""
			return TRUE
		if("select")
			selected_key = ckey(params["key"])
			return TRUE
		if("add")
			if(!selected_key)
				return TRUE
			var/note = params["note"]
			if(!note)
				return TRUE
			notes_add(selected_key, note, usr)
			SStgui.update_uis(src)
			return TRUE
		if("remove")
			if(!selected_key)
				return TRUE
			notes_del(selected_key, text2num(params["index"]))
			SStgui.update_uis(src)
			return TRUE
	return FALSE
