// Runtime prefab placement checker adapted for Foundation's mapPrefab API.
#define PREFAB_CHECK_GAP 5

/proc/prefab_runtime_plan(list/datum/mapPrefab/prefabs, max_x = world.maxx, max_y = world.maxy, margin = 1, gap = PREFAB_CHECK_GAP)
	. = list()
	if(!islist(prefabs) || !length(prefabs))
		return
	var/list/ordered = prefabs.Copy()
	for(var/i = 1 to length(ordered))
		for(var/j = (i + 1) to length(ordered))
			var/datum/mapPrefab/a = ordered[i]
			var/datum/mapPrefab/b = ordered[j]
			if(!istype(a) || !istype(b))
				continue
			var/a_height = a.prefabSizeY
			var/b_height = b.prefabSizeY
			if(isnull(a_height) || isnull(b_height))
				var/list/a_measured = isnull(a_height) ? a.measure_size() : null
				var/list/b_measured = isnull(b_height) ? b.measure_size() : null
				if(a_measured)
					a_height = a_measured[2]
				if(b_measured)
					b_height = b_measured[2]
			if(!isnull(a_height) && !isnull(b_height) && a_height < b_height)
				ordered[i] = b
				ordered[j] = a
	var/x = margin
	var/y = margin
	var/row_height = 0
	for(var/datum/mapPrefab/prefab in ordered)
		if(!istype(prefab))
			continue
		var/width = prefab.prefabSizeX
		var/height = prefab.prefabSizeY
		if(isnull(width) || isnull(height))
			var/list/measured = prefab.measure_size()
			if(measured)
				if(isnull(width))
					width = measured[1]
				if(isnull(height))
					height = measured[2]
		if(isnull(width) || isnull(height) || width <= 0 || height <= 0)
			log_error("prefab_runtime_plan: Prefab '[prefab.name]' has no usable size.")
			continue
		if(width > max_x - (margin * 2) || height > max_y - (margin * 2))
			log_error("prefab_runtime_plan: Prefab '[prefab.name]' ([width]x[height]) exceeds available map space.")
			continue
		if(x + width - 1 > max_x - margin && x > margin)
			x = margin
			y += row_height + gap
			row_height = 0
		if(y + height - 1 > max_y - margin)
			log_error("prefab_runtime_plan: Map space exhausted before prefab '[prefab.name]'.")
			continue
		. += list(list(
			"prefab" = prefab,
			"x" = x,
			"y" = y,
			"width" = width,
			"height" = height,
		))
		x += width + gap
		row_height = max(row_height, height)

/proc/place_prefabs_for_checking(list/datum/mapPrefab/prefabs, z = 1, overwrite_contents = TRUE, margin = 1, gap = PREFAB_CHECK_GAP)
	var/list/report = list()
	if(!z || z < 1 || z > world.maxz)
		return report
	var/list/plan = prefab_runtime_plan(prefabs, world.maxx, world.maxy, margin, gap)
	for(var/list/entry in plan)
		var/datum/mapPrefab/prefab = entry["prefab"]
		if(!prefab)
			continue
		var/turf/target = locate(entry["x"], entry["y"], z)
		if(!target)
			report += list(list("prefab" = prefab.name, "path" = prefab.prefabPath, "x" = entry["x"], "y" = entry["y"], "z" = z, "success" = FALSE))
			continue
		var/success = prefab.applyTo(target, overwrite_contents)
		report += list(list("prefab" = prefab.name, "path" = prefab.prefabPath, "x" = entry["x"], "y" = entry["y"], "z" = z, "success" = !!success))
	return report

/proc/run_prefab_runtime_check(list/prefab_types, z = 1)
	var/list/all_prefabs = list()
	for(var/prefab_type in prefab_types)
		var/list/prefabs = get_map_prefabs(prefab_type)
		for(var/name in prefabs)
			all_prefabs += prefabs[name]
	return place_prefabs_for_checking(all_prefabs, z, TRUE)

#undef PREFAB_CHECK_GAP
