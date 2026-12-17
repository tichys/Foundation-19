/atom/proc/can_smooth_with(atom/other)
	return TRUE

/atom/proc/smooth_icon()
	smoothing_flags &= ~SMOOTH_QUEUED
	if(z == 0)
		return
	bitmask_smooth()

/atom/proc/bitmask_smooth()
	var/new_junction = NONE
	var/groups = canSmoothWith
	for(var/direction in GLOB.cardinal)
		if(smooth_matches_direction(direction, groups))
			new_junction |= direction
	if(!(new_junction & (NORTH|SOUTH)) || !(new_junction & (EAST|WEST)))
		set_smoothed_icon_state(new_junction)
		return
	if((new_junction & NORTH_JUNCTION) && (new_junction & WEST_JUNCTION) && smooth_matches_direction(NORTHWEST, groups))
		new_junction |= NORTHWEST_JUNCTION
	if((new_junction & NORTH_JUNCTION) && (new_junction & EAST_JUNCTION) && smooth_matches_direction(NORTHEAST, groups))
		new_junction |= NORTHEAST_JUNCTION
	if((new_junction & SOUTH_JUNCTION) && (new_junction & WEST_JUNCTION) && smooth_matches_direction(SOUTHWEST, groups))
		new_junction |= SOUTHWEST_JUNCTION
	if((new_junction & SOUTH_JUNCTION) && (new_junction & EAST_JUNCTION) && smooth_matches_direction(SOUTHEAST, groups))
		new_junction |= SOUTHEAST_JUNCTION
	set_smoothed_icon_state(new_junction)

/atom/proc/smooth_matches_direction(direction, groups)
	var/turf/neighbor = get_step(src, direction)
	if(!neighbor)
		return (smoothing_flags & SMOOTH_BORDER) ? TRUE : FALSE
	if(isnull(groups))
		if(isturf(src))
			return type == neighbor.type
		for(var/atom/movable/thing in neighbor)
			if(thing.type == type && thing.anchored && can_smooth_with(thing))
				return TRUE
		return FALSE
	var/neighbor_groups = neighbor.smoothing_groups
	if(neighbor_groups && (neighbor_groups & groups) && can_smooth_with(neighbor))
		return TRUE
	if(!isturf(src) || (smoothing_flags & SMOOTH_OBJ))
		for(var/atom/movable/thing in neighbor)
			if(!thing.anchored || !thing.smoothing_groups)
				continue
			if((thing.smoothing_groups & groups) && can_smooth_with(thing))
				return TRUE
	return FALSE

/atom/proc/set_smoothed_icon_state(new_junction)
	. = smoothing_junction
	if(!smoothing_base_icon_state || smoothing_junction == new_junction)
		return .
	smoothing_junction = new_junction
	icon_state = "[smoothing_base_icon_state]-[smoothing_junction]"
	update_icon()
	return .
