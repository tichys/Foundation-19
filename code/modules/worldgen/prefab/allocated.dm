/datum/mapPrefab/allocated
	stored_as_subtypes = TRUE

/datum/mapPrefab/allocated/proc/load()
	var/datum/allocated_region/region = GLOB.region_allocator.allocate(prefabSizeX, prefabSizeY, name)
	if(isnull(region))
		log_error("Failed to allocate region for prefab '[name]' ([prefabSizeX]x[prefabSizeY])")
		return null
	if(!src.applyTo(region.bottom_left, TRUE))
		region.free()
		qdel(region)
		return null
	return region
