/atom/movable
	var/list/important_recursive_contents
	var/spatial_grid_key

/atom/movable/proc/on_entered_recursive_contents(atom/movable/arrived)
	if(!LAZYLEN(arrived.important_recursive_contents))
		return
	var/list/nested_locs = get_nested_locs(src) + src
	for(var/channel in arrived.important_recursive_contents)
		for(var/atom/movable/location in nested_locs)
			LAZYINITLIST(location.important_recursive_contents)
			var/list/recursive_contents = location.important_recursive_contents
			LAZYINITLIST(recursive_contents[channel])
			switch(channel)
				if(RECURSIVE_CONTENTS_CLIENT_MOBS, RECURSIVE_CONTENTS_HEARING_SENSITIVE, RECURSIVE_CONTENTS_AI_TARGETS)
					if(!length(recursive_contents[channel]))
						SSspatial_grid.add_grid_awareness(location, channel)
			recursive_contents[channel] |= arrived.important_recursive_contents[channel]

/atom/movable/proc/on_exited_recursive_contents(atom/movable/gone)
	if(!LAZYLEN(gone.important_recursive_contents))
		return
	var/list/nested_locs = get_nested_locs(src) + src
	for(var/channel in gone.important_recursive_contents)
		for(var/atom/movable/location in nested_locs)
			if(!LAZYLEN(location.important_recursive_contents))
				continue
			var/list/recursive_contents = location.important_recursive_contents
			if(!LAZYLEN(recursive_contents[channel]))
				continue
			recursive_contents[channel] -= gone.important_recursive_contents[channel]
			switch(channel)
				if(RECURSIVE_CONTENTS_CLIENT_MOBS, RECURSIVE_CONTENTS_HEARING_SENSITIVE, RECURSIVE_CONTENTS_AI_TARGETS)
					if(!length(recursive_contents[channel]))
						SSspatial_grid.remove_grid_awareness(location, channel)
			ASSOC_UNSETEMPTY(recursive_contents, channel)
			UNSETEMPTY(location.important_recursive_contents)

/atom/movable/Exited(atom/movable/gone, direction)
	. = ..()
	on_exited_recursive_contents(gone)

/atom/movable/proc/spatial_grid_moved(atom/movable/source, atom/old_loc, atom/new_loc)
	SIGNAL_HANDLER
	if(!SSspatial_grid || !SSspatial_grid.initialized)
		return
	if(!spatial_grid_key)
		return
	var/turf/old_turf = get_turf(old_loc)
	var/turf/new_turf = get_turf(src)
	if(old_turf && new_turf && old_turf.z == new_turf.z \
		&& GET_SPATIAL_INDEX(old_turf.x) == GET_SPATIAL_INDEX(new_turf.x) \
		&& GET_SPATIAL_INDEX(old_turf.y) == GET_SPATIAL_INDEX(new_turf.y))
		return
	if(old_turf)
		SSspatial_grid.exit_cell(src, old_turf)
	if(new_turf)
		SSspatial_grid.enter_cell(src, new_turf)

/atom/movable/proc/spatial_grid_qdel_cleanup(datum/source)
	SIGNAL_HANDLER
	if(spatial_grid_key && SSspatial_grid)
		SSspatial_grid.force_remove_from_grid(src)
	if(LAZYLEN(important_recursive_contents))
		for(var/atom/movable/location in get_nested_locs(src) + src)
			if(location == src || !LAZYLEN(location.important_recursive_contents))
				continue
			for(var/channel in important_recursive_contents)
				var/list/recursive_contents = location.important_recursive_contents[channel]
				if(!recursive_contents)
					continue
				recursive_contents -= important_recursive_contents[channel]
				if(!length(recursive_contents))
					location.important_recursive_contents -= channel
			UNSETEMPTY(location.important_recursive_contents)
	LAZYNULL(important_recursive_contents)

/atom/movable/proc/become_hearing_sensitive(trait_source = TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_HEARING_SENSITIVE, trait_source)
	if(!HAS_TRAIT(src, TRAIT_HEARING_SENSITIVE))
		return
	if(!SSspatial_grid)
		return
	for(var/atom/movable/location in get_nested_locs(src) + src)
		LAZYINITLIST(location.important_recursive_contents)
		var/list/recursive_contents = location.important_recursive_contents
		if(!length(recursive_contents[RECURSIVE_CONTENTS_HEARING_SENSITIVE]))
			SSspatial_grid.add_grid_awareness(location, SPATIAL_GRID_CONTENTS_TYPE_HEARING)
		recursive_contents[RECURSIVE_CONTENTS_HEARING_SENSITIVE] += list(src)
	SSspatial_grid.add_grid_membership(src, get_turf(src), SPATIAL_GRID_CONTENTS_TYPE_HEARING)

/atom/movable/proc/lose_hearing_sensitivity(trait_source = TRAIT_GENERIC)
	if(!HAS_TRAIT(src, TRAIT_HEARING_SENSITIVE))
		return
	REMOVE_TRAIT(src, TRAIT_HEARING_SENSITIVE, trait_source)
	if(HAS_TRAIT(src, TRAIT_HEARING_SENSITIVE))
		return
	if(!SSspatial_grid)
		return
	SSspatial_grid.remove_grid_membership(src, get_turf(src), SPATIAL_GRID_CONTENTS_TYPE_HEARING)
	for(var/atom/movable/location in get_nested_locs(src) + src)
		if(!location)
			continue
		var/list/recursive_contents = location.important_recursive_contents
		if(!recursive_contents)
			continue
		recursive_contents[RECURSIVE_CONTENTS_HEARING_SENSITIVE] -= src
		if(!length(recursive_contents[RECURSIVE_CONTENTS_HEARING_SENSITIVE]))
			SSspatial_grid.remove_grid_awareness(location, SPATIAL_GRID_CONTENTS_TYPE_HEARING)
		ASSOC_UNSETEMPTY(recursive_contents, RECURSIVE_CONTENTS_HEARING_SENSITIVE)
		UNSETEMPTY(location.important_recursive_contents)

/atom/movable/proc/become_area_sensitive(trait_source = TRAIT_GENERIC)
	if(!HAS_TRAIT(src, TRAIT_AREA_SENSITIVE))
		for(var/atom/movable/location in get_nested_locs(src) + src)
			LAZYADDASSOCLIST(location.important_recursive_contents, RECURSIVE_CONTENTS_AREA_SENSITIVE, src)
	ADD_TRAIT(src, TRAIT_AREA_SENSITIVE, trait_source)

/atom/movable/proc/lose_area_sensitivity(trait_source = TRAIT_GENERIC)
	if(!HAS_TRAIT(src, TRAIT_AREA_SENSITIVE))
		return
	REMOVE_TRAIT(src, TRAIT_AREA_SENSITIVE, trait_source)
	if(HAS_TRAIT(src, TRAIT_AREA_SENSITIVE))
		return
	for(var/atom/movable/location in get_nested_locs(src) + src)
		LAZYREMOVEASSOC(location.important_recursive_contents, RECURSIVE_CONTENTS_AREA_SENSITIVE, src)

/mob/proc/enable_client_mobs_in_contents()
	if(!SSspatial_grid)
		return
	for(var/atom/movable/movable_loc in get_nested_locs(src) + src)
		LAZYINITLIST(movable_loc.important_recursive_contents)
		var/list/recursive_contents = movable_loc.important_recursive_contents
		if(!length(recursive_contents[RECURSIVE_CONTENTS_CLIENT_MOBS]))
			SSspatial_grid.add_grid_awareness(movable_loc, SPATIAL_GRID_CONTENTS_TYPE_CLIENTS)
		LAZYINITLIST(recursive_contents[RECURSIVE_CONTENTS_CLIENT_MOBS])
		recursive_contents[RECURSIVE_CONTENTS_CLIENT_MOBS] |= src
	SSspatial_grid.add_grid_membership(src, get_turf(src), SPATIAL_GRID_CONTENTS_TYPE_CLIENTS)

/mob/proc/clear_important_client_contents()
	if(!SSspatial_grid)
		return
	SSspatial_grid.remove_grid_membership(src, get_turf(src), SPATIAL_GRID_CONTENTS_TYPE_CLIENTS)
	for(var/atom/movable/movable_loc in get_nested_locs(src) + src)
		LAZYINITLIST(movable_loc.important_recursive_contents)
		var/list/recursive_contents = movable_loc.important_recursive_contents
		LAZYINITLIST(recursive_contents[RECURSIVE_CONTENTS_CLIENT_MOBS])
		recursive_contents[RECURSIVE_CONTENTS_CLIENT_MOBS] -= src
		if(!length(recursive_contents[RECURSIVE_CONTENTS_CLIENT_MOBS]))
			SSspatial_grid.remove_grid_awareness(movable_loc, SPATIAL_GRID_CONTENTS_TYPE_CLIENTS)
		ASSOC_UNSETEMPTY(recursive_contents, RECURSIVE_CONTENTS_CLIENT_MOBS)
		UNSETEMPTY(movable_loc.important_recursive_contents)

/atom/movable/proc/add_to_target_grid()
	if(!SSspatial_grid)
		return
	for(var/atom/movable/location in get_nested_locs(src) + src)
		LAZYINITLIST(location.important_recursive_contents)
		var/list/recursive_contents = location.important_recursive_contents
		if(!length(recursive_contents[RECURSIVE_CONTENTS_AI_TARGETS]))
			SSspatial_grid.add_grid_awareness(location, SPATIAL_GRID_CONTENTS_TYPE_TARGETS)
		LAZYINITLIST(recursive_contents[RECURSIVE_CONTENTS_AI_TARGETS])
		recursive_contents[RECURSIVE_CONTENTS_AI_TARGETS] |= src
	SSspatial_grid.add_grid_membership(src, get_turf(src), SPATIAL_GRID_CONTENTS_TYPE_TARGETS)

/atom/movable/proc/clear_from_target_grid()
	if(!SSspatial_grid)
		return
	SSspatial_grid.remove_grid_membership(src, get_turf(src), SPATIAL_GRID_CONTENTS_TYPE_TARGETS)
	for(var/atom/movable/movable_loc in get_nested_locs(src) + src)
		LAZYINITLIST(movable_loc.important_recursive_contents)
		var/list/recursive_contents = movable_loc.important_recursive_contents
		LAZYINITLIST(recursive_contents[RECURSIVE_CONTENTS_AI_TARGETS])
		recursive_contents[RECURSIVE_CONTENTS_AI_TARGETS] -= src
		if(!length(recursive_contents[RECURSIVE_CONTENTS_AI_TARGETS]))
			SSspatial_grid.remove_grid_awareness(movable_loc, SPATIAL_GRID_CONTENTS_TYPE_TARGETS)
		ASSOC_UNSETEMPTY(recursive_contents, RECURSIVE_CONTENTS_AI_TARGETS)
		UNSETEMPTY(movable_loc.important_recursive_contents)
