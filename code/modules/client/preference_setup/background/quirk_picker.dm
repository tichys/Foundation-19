/datum/quirk_picker
	var/client/owner_client

/datum/quirk_picker/tgui_state(mob/user)
	return GLOB.input_modal_tgui_state

/datum/quirk_picker/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "QuirkPicker")
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/quirk_picker/tgui_data(mob/user)
	var/datum/preferences/P = user?.client?.prefs
	if(!P)
		return list()
	if(!istype(P.quirks))
		P.quirks = list()
	var/list/all = SSquirks.get_quirks()
	var/list/quirks_out = list()
	for(var/qname in SSquirks.get_quirks())
		var/datum/quirk/quirk_type = all[qname]
		if(!quirk_type)
			continue
		var/selected = (qname in P.quirks)
		var/incompatible = FALSE
		if(!selected)
			for(var/other_name in P.quirks)
				var/datum/quirk/other = all[other_name]
				if(!other)
					continue
				if(SSquirks.quirks_incompatible(quirk_type, other))
					incompatible = TRUE
					break
		quirks_out += list(list(
			"name" = qname,
			"desc" = quirk_type.desc,
			"genre" = quirk_type.quirk_genre,
			"points" = SSquirks.quirk_type_points(quirk_type),
			"selected" = selected,
			"incompatible" = incompatible,
		))
	var/list/totals = SSquirks.get_point_totals(P.quirks)
	var/list/_genre_hist = list()
	for(var/_q in quirks_out)
		var/_g = "[_q["genre"]]"
		_genre_hist[_g] = (_genre_hist[_g] || 0) + 1
	log_tgui(user, "QUIRKPICKER count=[length(quirks_out)] genres=[json_encode(_genre_hist)]")
	var/list/data = list()
	data["quirks"] = quirks_out
	data["spent"] = totals["spent"]
	data["granted"] = totals["granted"]
	data["available"] = totals["available"]
	data["remaining"] = totals["remaining"]
	return data

/datum/quirk_picker/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui?.user || usr
	var/datum/preferences/P = user?.client?.prefs
	if(!P)
		return
	if(!istype(P.quirks))
		P.quirks = list()
	switch(action)
		if("toggle")
			var/qname = params["quirk"]
			var/datum/quirk/quirk_type = SSquirks.quirks[qname]
			if(!quirk_type)
				return
			if(qname in P.quirks)
				P.quirks -= qname
				return TRUE
			for(var/other_name in P.quirks)
				var/datum/quirk/other = SSquirks.quirks[other_name]
				if(!other)
					continue
				if(SSquirks.quirks_incompatible(quirk_type, other))
					to_chat(user, SPAN_WARNING("[qname] is incompatible with [other_name]."))
					return TRUE
			var/list/trial = P.quirks.Copy()
			trial += qname
			var/list/totals = SSquirks.get_point_totals(trial)
			if(totals["spent"] > totals["available"])
				to_chat(user, SPAN_WARNING("Not enough trait points for [qname]. Take more banes first."))
				return TRUE
			P.quirks = trial
			return TRUE
		if("clear")
			P.quirks = list()
			return TRUE
		if("close")
			SStgui.close_uis(src)
			return TRUE
