/datum/category_item/player_setup_item/background/quirks
	name = "Quirks"
	sort_order = 4

/datum/category_item/player_setup_item/background/quirks/get_setup_data(mob/user)
	var/list/data = list()
	var/list/totals = SSquirks.get_point_totals(pref.quirks)
	data["spent"] = totals["spent"]
	data["granted"] = totals["granted"]
	data["available"] = totals["available"]
	data["remaining"] = totals["remaining"]
	data["count"] = LAZYLEN(pref.quirks)
	data["selected"] = jointext(pref.quirks, ", ")
	return data

/datum/category_item/player_setup_item/background/quirks/act_setup(action, list/params, mob/user)
	if(..())
		return TRUE
	switch(action)
		if("open_quirk_picker")
			var/datum/quirk_picker/picker = new()
			picker.tgui_interact(user)
			return TRUE
		if("clear_quirks")
			pref.quirks = list()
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
	while(length(pref.quirks))
		var/list/totals = SSquirks.get_point_totals(pref.quirks)
		if(totals["spent"] <= totals["available"])
			break
		var/removed = FALSE
		for(var/qn in pref.quirks)
			var/qt = SSquirks.quirks[qn]
			if(qt && SSquirks.quirk_type_points(qt) < 0)
				pref.quirks -= qn
				removed = TRUE
				break
		if(!removed)
			break
