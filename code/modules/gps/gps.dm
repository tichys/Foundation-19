/obj/effect/landmark/gps_waypoint
	name = "GPS Waypoint"
	icon_state = "x2"

/client
	var/list/GPS_Path
	var/list/GPS_Images
	var/gps_menu_open = FALSE

/proc/build_gps_waypoints(z_level = null)
	var/list/waypoints = list()
	for(var/obj/effect/landmark/L in landmarks_list)
		if(istype(L, /obj/effect/landmark/gps_waypoint))
			var/turf/T = get_turf(L)
			if(T && (!z_level || T.z == z_level))
				waypoints[T] = L.name
	if(!length(waypoints))
		for(var/obj/effect/landmark/L in landmarks_list)
			if(istype(L, /obj/effect/landmark/start))
				var/turf/T = get_turf(L)
				if(T && (!z_level || T.z == z_level))
					var/area/A = get_area(T)
					if(A)
						waypoints[T] = A.name
	return waypoints

/mob/proc/DoGPS(id)
	var/client/C = client
	if(!C)
		return
	if(removeGpsPath(1))
		return
	if(C.gps_menu_open)
		return
	var/turf/start = get_turf(src)
	if(!start)
		return
	var/list/waypoints = build_gps_waypoints(start.z)
	var/list/choices_by_name = list()
	for(var/turf/wp in waypoints)
		var/nm = waypoints[wp]
		if(!nm)
			var/area/A = get_area(wp)
			nm = A ? A.name : "Unknown"
		if(!choices_by_name[nm] || get_dist(start, wp) < get_dist(start, choices_by_name[nm]))
			choices_by_name[nm] = wp
	if(!length(choices_by_name))
		to_chat(src, SPAN_WARNING("No GPS waypoints found on this z-level."))
		return
	var/list/choices = list()
	for(var/nm in choices_by_name)
		choices += nm
	sortList(choices, GLOBAL_PROC_REF(cmp_text_asc))
	C.gps_menu_open = TRUE
	var/target = tgui_input_list(src, "Choose a destination!", "GPS Destination", choices)
	C.gps_menu_open = FALSE
	if(QDELETED(C) || !target || !choices_by_name[target])
		return
	gpsToTurf(choices_by_name[target], 1, id)

/mob/proc/gpsToTurf(turf/dest, doText = 1, id = null)
	removeGpsPath(0)
	var/turf/start = get_turf(src)
	if(!start || !dest || dest.z != start.z)
		if(doText)
			to_chat(src, SPAN_WARNING("You are on a different z-level!"))
		return
	var/list/path = get_path_to(src, dest, max_distance = 120, min_target_dist = 1, id = id, skip_first = FALSE)
	if(!length(path))
		if(doText)
			to_chat(src, SPAN_WARNING("Could not locate a path! Try moving around, or get more access."))
		return
	var/client/C = client
	if(!C)
		return
	C.GPS_Path = path
	if(doText)
		to_chat(src, SPAN_NOTICE("Path located! Use the GPS verb again to clear it."))
	C.GPS_Images = list()
	spawn(0)
		for(var/i = 2; i < path.len; i++)
			if(QDELETED(C) || !C.GPS_Path)
				break
			var/turf/prev = path[i - 1]
			var/turf/t = path[i]
			var/turf/next = path[i + 1]
			if(!prev || !t || !next)
				continue
			var/image/img = image('icons/obj/power_cond.dmi', t)
			img.layer = DECAL_LAYER
			img.color = "#5555ff"
			var/D1 = turn(angle2dir(Get_Angle(next, t)), 180)
			var/D2 = turn(angle2dir(Get_Angle(prev, t)), 180)
			if(D1 > D2)
				var/td = D1
				D1 = D2
				D2 = td
			img.icon_state = "[D1]-[D2]"
			C.images += img
			C.GPS_Images += img
			img.alpha = 0
			var/matrix/xf = matrix()
			img.transform = xf / 2
			animate(img, alpha = 255, transform = xf, time = 2)
			if(i % 8 == 0)
				sleep(0)

/mob/proc/removeGpsPath(doText = 1)
	if(client?.GPS_Path)
		client.GPS_Path = null
		for(var/image/img in client.GPS_Images)
			client.images -= img
		client.GPS_Images = list()
		if(doText)
			to_chat(src, SPAN_NOTICE("Path removed!"))
		return 1
	return 0

/mob/living/carbon/verb/GPS()
	set name = "GPS"
	set category = "Commands"
	set desc = "Find your way around with ease!"
	if(!client?.GPS_Path && on_cooldown_simple(src, "gps", 10 SECONDS))
		to_chat(src, SPAN_WARNING("GPS is on cooldown."))
		return
	DoGPS(src.GetIdCard())

/mob/living/silicon/verb/GPS()
	set name = "GPS"
	set category = "Commands"
	set desc = "Find your way around with ease!"
	if(!client?.GPS_Path && on_cooldown_simple(src, "gps", 10 SECONDS))
		to_chat(src, SPAN_WARNING("GPS is on cooldown."))
		return
	DoGPS(src.GetIdCard())
