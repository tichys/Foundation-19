/proc/get_covering_cameras(atom/target, max_range = 11)
	var/list/covering = list()
	var/turf/T = get_turf(target)
	if(!T)
		return covering
	for(var/obj/machinery/camera/C in range(max_range, T))
		if(!C.can_use())
			continue
		if(get_dist(C, T) > C.view_range)
			continue
		if(target in C.can_see())
			covering += C
	return covering

/proc/is_under_camera_coverage(atom/target, max_range = 11)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	for(var/obj/machinery/camera/C in range(max_range, T))
		if(!C.can_use())
			continue
		if(get_dist(C, T) > C.view_range)
			continue
		if(target in C.can_see())
			return TRUE
	return FALSE
