/datum/admins/proc/create_object(mob/user)
	new /datum/admin_spawn_menu(user, "obj")

/datum/admin_spawn_menu
	var/mode = "obj"
	var/query = ""
	var/list/results = list()

/datum/admin_spawn_menu/New(mob/user, requested_mode = "obj")
	mode = requested_mode
	tgui_interact(user)

/datum/admin_spawn_menu/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/admin_spawn_menu/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/title = "Create Object"
		if(mode == "turf")
			title = "Create Turf"
		else if(mode == "mob")
			title = "Create Mob"
		ui = new(user, src, "AdminSpawn", title, 520, 640)
		ui.open()

/datum/admin_spawn_menu/proc/refresh_results()
	results = list()
	if(length(query) < 2)
		return
	var/list/all_paths
	switch(mode)
		if("turf")
			all_paths = typesof(/turf)
		if("mob")
			all_paths = typesof(/mob)
		else
			all_paths = typesof(/obj)
	var/q = lowertext(query)
	for(var/path in all_paths)
		if(findtext(lowertext("[path]"), q))
			results += "[path]"
			if(length(results) >= 100)
				break

/datum/admin_spawn_menu/tgui_data(mob/user)
	var/list/data = list()
	data["mode"] = mode
	data["query"] = query
	data["results"] = results
	return data

/datum/admin_spawn_menu/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("mode")
			mode = params["mode"]
			results = list()
			return TRUE
		if("search")
			query = params["query"] || ""
			src.refresh_results()
			return TRUE
		if("spawn")
			src.spawn_path(usr, params["path"], text2num(params["count"]))
			return TRUE
	return FALSE

/datum/admin_spawn_menu/proc/spawn_path(mob/user, path_text, count = 1)
	if(!check_rights(R_SPAWN, 0, user.client))
		return
	if(!config.allow_admin_spawning)
		to_chat(user, "Spawning of items is not allowed.")
		return
	var/path = text2path(path_text)
	if(!path)
		return
	if(!ispath(path, /obj) && !ispath(path, /turf) && !ispath(path, /mob))
		return
	if(!check_rights(R_FUN, 0, user.client) && (ispath(path, /obj/item/gun/energy/pulse_rifle) || ispath(path, /obj/item/melee/energy/blade) || ispath(path, /obj/effect/bhole)))
		return
	var/turf/T = get_turf(user)
	if(!T)
		return
	if(ispath(path, /turf))
		count = 1
	count = clamp(count, 1, 25)
	for(var/i in 1 to count)
		new path(T)
	log_and_message_staff("spawned [count] of [path].", user)
