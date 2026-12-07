/datum/category_item/player_setup_item/background/quirks
	name = "Quirks"
	sort_order = 4

/datum/category_item/player_setup_item/background/quirks/get_setup_data(mob/user)
	var/list/data = list()
	var/list/quirk_list = list()
	var/list/all_quirks = SSquirks.get_quirks()

	for(var/quirk_name in SSquirks.sorted_quirks)
		var/datum/quirk/quirk = all_quirks[quirk_name]
		quirk_list += list(list(
			"name" = quirk_name,
			"desc" = quirk.desc,
			"genre" = quirk.quirk_genre,
			"selected" = (quirk_name in pref.quirks),
		))

	data["quirks"] = quirk_list
	data["points_left"] = QUIRK_MAX_POINTS - LAZYLEN(pref.quirks)
	data["selected"] = jointext(pref.quirks, ", ")
	return data

/datum/category_item/player_setup_item/background/quirks/act_setup(action, list/params, mob/user)
	if(..())
		return TRUE

	if(action == "toggle_quirk")
		var/quirk_name = params["quirk_name"]
		var/datum/quirk/quirk = SSquirks.quirks[quirk_name]
		if(!quirk)
			return TRUE
		if(quirk_name in pref.quirks)
			pref.quirks -= quirk_name
		else if(LAZYLEN(pref.quirks) < QUIRK_MAX_POINTS)
			pref.quirks |= quirk_name
		else
			to_chat(user, SPAN_WARNING("You can only take [QUIRK_MAX_POINTS] quirks."))
		return TRUE
	return FALSE

/datum/category_item/player_setup_item/background/quirks/load_character(datum/pref_record_reader/R)
	pref.quirks = R.read("quirks")
	if(!istype(pref.quirks))
		pref.quirks = list()
	pref.quirks = SSquirks.filter_invalid_quirks(pref.quirks)

/datum/category_item/player_setup_item/background/quirks/save_character(datum/pref_record_writer/W)
	W.write("quirks", pref.quirks)

/datum/category_item/player_setup_item/background/quirks/sanitize_character()
	if(!istype(pref.quirks))
		pref.quirks = list()
	pref.quirks = SSquirks.filter_invalid_quirks(pref.quirks)
