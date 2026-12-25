// Observer/admin station map using Foundation holomap/minimap data.

GLOBAL_LIST_EMPTY(observer_minimaps)

/datum/observer_minimap
	var/mob/owner
	var/current_z = 1

/datum/observer_minimap/New(mob/O)
	owner = O
	var/turf/T = get_turf(O)
	current_z = (T && T.z) ? T.z : 1
	if(O)
		GLOB.observer_minimaps["[REF(O)]"] = src

/datum/observer_minimap/Destroy()
	if(owner)
		GLOB.observer_minimaps.Remove("[REF(owner)]")
	owner = null
	return ..()

/datum/observer_minimap/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ObserverMap", "Station Map", 640, 720)
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/observer_minimap/tgui_state(mob/user)
	if(owner && owner.client && check_rights(R_ADMIN, 0, owner.client))
		return GLOB.admin_tgui_state
	return GLOB.input_modal_tgui_state

/datum/observer_minimap/proc/get_offset_x()
	if(SSholomap && !isnull(SSholomap.offset_x))
		return SSholomap.offset_x
	return 0

/datum/observer_minimap/proc/get_offset_y()
	if(SSholomap && !isnull(SSholomap.offset_y))
		return SSholomap.offset_y
	return 0

/datum/observer_minimap/tgui_data(mob/user)
	var/list/data = list()
	var/z = current_z
	if(!z || z < 1 || z > world.maxz)
		z = 1
	data["z"] = z
	var/icon/map_icon = SSholomap ? SSholomap.get_holomap(z) : null
	data["map_image"] = map_icon ? icon2base64(map_icon) : null
	var/list/levels = list()
	if(GLOB.using_map && islist(GLOB.using_map.station_levels))
		for(var/level_z in GLOB.using_map.station_levels)
			levels += list(list("z" = level_z, "label" = "Deck [level_z]"))
	var/current_in_levels = FALSE
	for(var/list/level in levels)
		if(level["z"] == z)
			current_in_levels = TRUE
			break
	if(!current_in_levels)
		levels += list(list("z" = z, "label" = "Deck [z]"))
	data["levels"] = levels
	var/offset_x = get_offset_x()
	var/offset_y = get_offset_y()
	var/turf/owner_turf = owner ? get_turf(owner) : null
	if(owner_turf)
		data["self_x"] = round(((owner_turf.x + offset_x) / 480) * 100, 0.1)
		data["self_y"] = round(100 - (((owner_turf.y + offset_y) / 480) * 100), 0.1)
		data["self_z"] = owner_turf.z
	var/list/markers = list()
	var/viewer_is_admin = user && user.client && check_rights(R_ADMIN, 0, user.client)
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client)
			continue
		var/turf/MT = get_turf(M)
		if(!MT || MT.z != z)
			continue
		if(isobserver(M) && !viewer_is_admin)
			continue
		var/marker_color = "#66ddff"
		if(M.SCP)
			marker_color = "#ff6666"
		else if(isobserver(M))
			marker_color = "#aaaaaa"
		markers += list(list(
			"name" = M.real_name || M.name,
			"x" = round(((MT.x + offset_x) / 480) * 100, 0.1),
			"y" = round(100 - (((MT.y + offset_y) / 480) * 100), 0.1),
			"color" = marker_color,
			"self" = (M == user),
		))
	data["markers"] = markers
	return data

/datum/observer_minimap/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("set_z")
			var/new_z = text2num("[params["z"]]")
			if(new_z && new_z >= 1 && new_z <= world.maxz)
				current_z = new_z
			if(ui)
				ui.close()
			if(owner)
				tgui_interact(owner)
			return TRUE
		if("refresh")
			if(ui)
				ui.close()
			if(owner)
				tgui_interact(owner)
			return TRUE
	return TRUE

/mob/observer/ghost/verb/observer_map()
	set category = "Ghost"
	set name = "View Station Map"
	set desc = "View a map of station decks with crew markers."
	if(!client)
		return
	var/datum/observer_minimap/map = GLOB.observer_minimaps["[REF(src)]"]
	if(!map || QDELETED(map))
		map = new(src)
	map.tgui_interact(src)

/client/proc/admin_minimap()
	set name = "View Admin Minimap"
	set desc = "View the station map and crew locations."
	set category = "Special Verbs"
	if(!holder)
		to_chat(src, SPAN_DANGER("Only administrators may use this command."))
		return
	if(!mob)
		return
	var/datum/observer_minimap/map = GLOB.observer_minimaps["[REF(mob)]"]
	if(!map || QDELETED(map))
		map = new(mob)
	map.tgui_interact(mob)
