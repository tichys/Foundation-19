/turf
	var/mob/oranges_ear/assigned_oranges_ear

/proc/stack_trace(message)
	log_world("STACK_TRACE: [message]")

/proc/get_nested_locs(atom/movable/atom_on_location, include_turf = FALSE)
	. = list()
	var/atom/location = atom_on_location.loc
	var/turf/our_turf = get_turf(atom_on_location)
	while (location && location != our_turf)
		. += location
		location = location.loc
	if(our_turf && include_turf)
		. += our_turf

/mob/oranges_ear
	name = null
	icon_state = null
	density = FALSE
	mouse_opacity = 0
	var/list/references = list()

/mob/oranges_ear/Initialize()
	. = ..()
	STOP_PROCESSING(SSmobs, src)

/mob/oranges_ear/Move()
	return 0

/mob/oranges_ear/Bump()
	return 0

/mob/oranges_ear/proc/unassign()
	var/turf/turf_loc = loc
	if(isturf(turf_loc) && turf_loc.assigned_oranges_ear == src)
		turf_loc.assigned_oranges_ear = null
	loc = null
	references.Cut()

/mob/oranges_ear/Destroy()
	if(SSspatial_grid)
		SSspatial_grid.pregenerated_oranges_ears -= src
		SSspatial_grid.number_of_oranges_ears = length(SSspatial_grid.pregenerated_oranges_ears)
	var/turf/turf_loc = loc
	if(isturf(turf_loc) && turf_loc.assigned_oranges_ear == src)
		turf_loc.assigned_oranges_ear = null
	return ..()

/proc/get_hearers_in_view(view_radius, atom/source)
	var/turf/center_turf = get_turf(source)
	if(!center_turf)
		return
	. = list()
	if(view_radius <= 0)
		for(var/atom/movable/target in center_turf)
			var/list/recursive_contents = target.important_recursive_contents?[RECURSIVE_CONTENTS_HEARING_SENSITIVE]
			if(recursive_contents)
				. += recursive_contents
		return .
	if(!SSspatial_grid || !SSspatial_grid.initialized)
		return .
	var/list/hearables_from_grid = SSspatial_grid.orthogonal_range_search(source, RECURSIVE_CONTENTS_HEARING_SENSITIVE, view_radius)
	if(!length(hearables_from_grid))
		return .
	var/list/assigned_oranges_ears = SSspatial_grid.assign_oranges_ears(hearables_from_grid)
	for(var/mob/oranges_ear/ear in hearers(view_radius, center_turf))
		. += ear.references
	for(var/mob/oranges_ear/remaining_ear in assigned_oranges_ears)
		remaining_ear.unassign()
	return .

/proc/get_hearers_in_range(range, atom/source)
	var/turf/center_turf = get_turf(source)
	if(!center_turf)
		return
	. = list()
	if(range <= 0)
		for(var/atom/movable/target in center_turf)
			var/list/recursive_contents = target.important_recursive_contents?[RECURSIVE_CONTENTS_HEARING_SENSITIVE]
			if(recursive_contents)
				. += recursive_contents
		return .
	if(!SSspatial_grid || !SSspatial_grid.initialized)
		return .
	var/list/hearables_from_grid = SSspatial_grid.orthogonal_range_search(source, RECURSIVE_CONTENTS_HEARING_SENSITIVE, range)
	for(var/atom/movable/hearable in hearables_from_grid)
		if(get_dist(center_turf, hearable) <= range)
			. += hearable
	return .

/proc/get_hearers_in_LOS(view_radius, atom/source)
	var/turf/center_turf = get_turf(source)
	if(!center_turf)
		return
	if(view_radius <= 0)
		. = list()
		for(var/atom/movable/target in center_turf)
			var/list/hearing_contents = target.important_recursive_contents?[RECURSIVE_CONTENTS_HEARING_SENSITIVE]
			if(hearing_contents)
				. += hearing_contents
		return
	if(!SSspatial_grid || !SSspatial_grid.initialized)
		. = list()
		return
	. = SSspatial_grid.orthogonal_range_search(source, SPATIAL_GRID_CONTENTS_TYPE_HEARING, view_radius)
	for(var/atom/movable/target in .)
		var/turf/target_turf = get_turf(target)
		var/distance = get_dist(center_turf, target_turf)
		if(distance > view_radius)
			. -= target
			continue
		else if(distance < 2)
			continue
		var/turf/inbetween_turf = center_turf
		for(var/step_counter in 1 to distance)
			inbetween_turf = get_step_towards(inbetween_turf, target_turf)
			if(inbetween_turf == target_turf)
				break
			if(inbetween_turf.opacity)
				. -= target
				break
