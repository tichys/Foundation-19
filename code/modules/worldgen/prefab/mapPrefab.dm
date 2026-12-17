GLOBAL_LIST_EMPTY(map_prefab_cache)

/proc/recursive_flist_strings(path)
	. = list()
	var/list/entries
	try
		entries = flist(path)
	catch
		return list()
	for(var/entry in entries)
		var/entry_text = "[entry]"
		if(copytext(entry_text, -1) == "/")
			. += recursive_flist_strings("[path][entry_text]")
		else
			. += "[path][entry_text]"

/datum/mapPrefab
	var/name = null
	var/probability = 100
	var/required = FALSE
	var/maxNum = -1
	var/prefabPath = null
	var/prefabSizeX = null
	var/prefabSizeY = null
	var/list/tags = null
	var/nPlaced = 0
	var/required_distance_from_mapedge = 0
	var/folder = null
	var/stored_as_subtypes = FALSE

/datum/mapPrefab/New()
	..()
	if(isnull(name) && !isnull(prefabPath))
		generate_default_name()
	init()

/datum/mapPrefab/proc/init()
	return

/datum/mapPrefab/proc/post_init()
	if(isnull(name) && !isnull(prefabPath))
		generate_default_name()

/datum/mapPrefab/proc/generate_default_name()
	if(!prefabPath)
		return
	var/list/parts = splittext(prefabPath, "/")
	var/filename = parts[parts.len]
	if(lowertext(copytext(filename, -4, 0)) == ".dmm")
		filename = copytext(filename, 1, length(filename) - 3)
	name = filename

/datum/mapPrefab/proc/measure_size()
	if(!prefabPath || !fexists(prefabPath))
		return null
	var/datum/map_load_metadata/M = maploader.load_map(file(prefabPath), 1, 1, 1, cropMap = FALSE, measureOnly = TRUE, no_changeturf = TRUE)
	if(!M || !M.bounds)
		return null
	return list(M.bounds[MAP_MAXX] - M.bounds[MAP_MINX] + 1, M.bounds[MAP_MAXY] - M.bounds[MAP_MINY] + 1)

/datum/mapPrefab/proc/adjust_position(turf/target)
	if(!target)
		return null
	if(!isnull(prefabSizeX) && (target.x + prefabSizeX - 1) > (world.maxx - required_distance_from_mapedge))
		stack_trace("mapPrefab: Prefab '[name]' with path '[prefabPath]' X size exceeds map size")
		return null
	if(!isnull(prefabSizeY) && (target.y + prefabSizeY - 1) > (world.maxy - required_distance_from_mapedge))
		stack_trace("mapPrefab: Prefab '[name]' with path '[prefabPath]' Y size exceeds map size")
		return null
	return target

/datum/mapPrefab/proc/verify_position(turf/target)
	return TRUE

/datum/mapPrefab/proc/pre_cleanup(turf/target)
	return

/datum/mapPrefab/proc/post_cleanup(turf/target, datum/map_load_metadata/loaded)
	return

/datum/mapPrefab/proc/applyTo(turf/target, overwrite_contents = FALSE)
	target = adjust_position(target)
	if(isnull(target) || !verify_position(target))
		return FALSE
	if(!prefabPath || !fexists(prefabPath))
		log_error("mapPrefab: Prefab '[name]' with path '[prefabPath]' not found")
		return FALSE
	pre_cleanup(target)
	var/datum/map_load_metadata/loaded = maploader.load_map(file(prefabPath), target.x, target.y, target.z, cropMap = TRUE, clear_contents = overwrite_contents)
	if(!loaded)
		log_error("mapPrefab: Failed to load prefab '[name]' from '[prefabPath]'")
		return FALSE
	var/loaded_width = loaded.bounds[MAP_MAXX] - loaded.bounds[MAP_MINX] + 1
	var/loaded_height = loaded.bounds[MAP_MAXY] - loaded.bounds[MAP_MINY] + 1
	if(!isnull(prefabSizeX) && prefabSizeX != loaded_width)
		log_error("mapPrefab: size of prefab [prefabPath] is incorrect ([prefabSizeX] != [loaded_width] width)")
	if(!isnull(prefabSizeY) && prefabSizeY != loaded_height)
		log_error("mapPrefab: size of prefab [prefabPath] is incorrect ([prefabSizeY] != [loaded_height] height)")
	var/datum/map_template/init_helper = new
	init_helper.init_atoms(loaded.atoms_to_initialise)
	SSlighting.InitializeTurfs(loaded.atoms_to_initialise)
	post_cleanup(target, loaded)
	nPlaced++
	return TRUE

/proc/map_prefab_from_path(prefab_type, full_path, local_path)
	var/datum/mapPrefab/prefab = new prefab_type()
	prefab.prefabPath = full_path
	var/list/path_parts = splittext(local_path, "/")
	var/list/path_tags = list()
	for(var/i = 1 to path_parts.len - 1)
		path_tags += path_parts[i]
	prefab.tags = path_tags
	prefab.name = full_path
	prefab.post_init()
	return prefab

/proc/get_map_prefabs(prefab_type)
	if(!ispath(prefab_type, /datum/mapPrefab))
		return list()
	var/list/cache = GLOB.map_prefab_cache
	if(prefab_type in cache)
		return cache[prefab_type]
	var/datum/mapPrefab/template = prefab_type
	var/folder = initial(template.folder)
	var/stored_as_subtypes = initial(template.stored_as_subtypes)
	if(isnull(folder) && !stored_as_subtypes)
		log_error("mapPrefab: Prefab type '[prefab_type]' has no folder set and its prefabs are not stored as subtypes")
		cache[prefab_type] = list()
		return cache[prefab_type]
	var/list/prefabs = list()
	cache[prefab_type] = prefabs
	if(stored_as_subtypes)
		for(var/prefab_type_path in subtypesof(prefab_type))
			if(prefab_type_path == prefab_type)
				continue
			var/datum/mapPrefab/initial_prefab = prefab_type_path
			if(isnull(initial(initial_prefab.prefabPath)))
				continue
			var/datum/mapPrefab/prefab = new prefab_type_path()
			if(isnull(prefab.name))
				prefab.generate_default_name()
			if(prefab.name in prefabs)
				stack_trace("mapPrefab: Prefab type '[prefab_type]' has multiple prefabs with the same name '[prefab.name]'")
			prefabs[prefab.name] = prefab
	else
		var/base_path = "maps/prefabs/[folder]/"
		for(var/filepath in recursive_flist_strings(base_path))
			if(lowertext(copytext(filepath, -4, 0)) != ".dmm")
				continue
			var/local_path = copytext(filepath, length(base_path) + 1)
			var/datum/mapPrefab/prefab = map_prefab_from_path(prefab_type, filepath, local_path)
			if(isnull(prefab))
				continue
			if(isnull(prefab.name))
				prefab.generate_default_name()
			if(prefab.name in prefabs)
				stack_trace("mapPrefab: Prefab type '[prefab_type]' has multiple prefabs with the same name '[prefab.name]'")
			prefabs[prefab.name] = prefab
	return prefabs

/proc/prefab_has_tag(datum/mapPrefab/prefab, tag)
	return prefab.tags && (tag in prefab.tags)

/proc/pick_map_prefab(prefab_type, list/wanted_tags_any = null, list/wanted_tags_all = null, list/unwanted_tags = null)
	var/list/prefab_list = get_map_prefabs(prefab_type)
	if(!length(prefab_list))
		return null
	var/list/choices = list()
	for(var/name in prefab_list)
		var/datum/mapPrefab/prefab = prefab_list[name]
		if(length(wanted_tags_any))
			var/any_ok = FALSE
			for(var/tag in wanted_tags_any)
				if(prefab_has_tag(prefab, tag))
					any_ok = TRUE
					break
			if(!any_ok)
				continue
		if(length(wanted_tags_all))
			var/all_ok = TRUE
			for(var/tag in wanted_tags_all)
				if(!prefab_has_tag(prefab, tag))
					all_ok = FALSE
					break
			if(!all_ok)
				continue
		if(length(unwanted_tags))
			var/unwanted_found = FALSE
			for(var/tag in unwanted_tags)
				if(prefab_has_tag(prefab, tag))
					unwanted_found = TRUE
					break
			if(unwanted_found)
				continue
		if(prefab.maxNum > 0 && prefab.nPlaced >= prefab.maxNum)
			continue
		choices[prefab] = prefab.probability
	if(!length(choices))
		return null
	var/list/required_choices = list()
	for(var/datum/mapPrefab/prefab in choices)
		if(prefab.required)
			required_choices[prefab] = prefab.probability
	if(length(required_choices))
		return pickweight(required_choices)
	return pickweight(choices)
