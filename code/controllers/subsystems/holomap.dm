SUBSYSTEM_DEF(holomap)
	name = "Holomap"
	flags = SS_NO_FIRE
	init_order = SS_INIT_HOLOMAP

	var/list/holomaps_by_z
	var/list/minimaps
	var/list/minimap_icons
	var/icon/invalid_holomap_icon
	var/offset_x
	var/offset_y

/datum/controller/subsystem/holomap/Initialize(start_timeofday)
	holomaps_by_z = new /list(world.maxz)
	minimaps = new /list(world.maxz)
	minimap_icons = new /list(world.maxz)

	if(!length(GLOB.using_map.holomap_offsets))
		GLOB.using_map.holomap_offsets = list(round((HOLOMAP_SIZE - world.maxx) / 2), round((HOLOMAP_SIZE - world.maxy) / 2))
	offset_x = GLOB.using_map.holomap_offsets[1]
	offset_y = GLOB.using_map.holomap_offsets[2]

	invalid_holomap_icon = icon('icons/blanks/480x480.dmi', "nothing")
	var/icon/backdrop = icon('icons/hud/holomap/holomap_480x480.dmi', "stationmap")
	var/icon/text = icon('icons/hud/holomap/holomap_64x64.dmi', "notfound")

	invalid_holomap_icon.Blend(backdrop, ICON_UNDERLAY)
	invalid_holomap_icon.Blend(text, ICON_OVERLAY, HOLOMAP_SIZE / 2, HOLOMAP_SIZE / 2)

	generate_holomaps()

	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_HOLOMAPS_READY)
	return ..()

/datum/controller/subsystem/holomap/proc/generate_holomaps()
	for(var/z_value in GLOB.using_map.station_levels)
		if(z_value < 1 || z_value > world.maxz)
			continue
		var/icon/canvas = icon('icons/blanks/480x480.dmi', "nothing")
		for(var/x = 1 to world.maxx)
			for(var/y = 1 to world.maxy)
				var/turf/T = locate(x, y, z_value)
				if(!T)
					continue
				var/area/A = T.loc
				if(!A || isnull(A.holomap_color))
					continue
				var/pixel_x = x + offset_x
				var/pixel_y = y + offset_y

				if(locate(/obj/machinery/door/airlock/external, T))
					var/spacebound = FALSE
					for(var/check_dir in GLOB.cardinal)
						var/turf/other_turf = get_step(T, check_dir)
						var/area/other_area = other_turf ? other_turf.loc : null
						if(!other_area || isnull(other_area.holomap_color))
							spacebound = TRUE
							break
					if(spacebound)
						canvas.DrawBox(HOLOMAP_COLOR_EXTERNAL_AIRLOCK, pixel_x, pixel_y)
						continue

				var/obj/structure/window/W
				var/is_obstacle = istype(T, /turf/simulated/wall) || istype(T, /turf/unsimulated/wall) || istype(T, /turf/simulated/mineral)
				if(!is_obstacle && locate(/obj/structure/plasticflaps, T))
					is_obstacle = TRUE
				if(!is_obstacle && ((W = locate(/obj/structure/window, T)) && W.is_fulltile()))
					is_obstacle = TRUE
				if(is_obstacle)
					var/on_boundary = FALSE
					for(var/check_dir in GLOB.cardinal)
						var/turf/other_turf = get_step(T, check_dir)
						var/area/other_area = other_turf ? other_turf.loc : null
						if(!other_area || isnull(other_area.holomap_color) || other_area.holomap_color != A.holomap_color)
							on_boundary = TRUE
							break
					if(on_boundary)
						canvas.DrawBox(HOLOMAP_COLOR_WALL, pixel_x, pixel_y)
						continue

				canvas.DrawBox(A.holomap_color, pixel_x, pixel_y)
			CHECK_TICK

		generate_minimaps(canvas, z_value)

		var/icon/backdrop = icon('icons/hud/holomap/holomap_480x480.dmi', "stationmap")
		canvas.Blend(backdrop, ICON_UNDERLAY)
		holomaps_by_z[z_value] = canvas

/datum/controller/subsystem/holomap/proc/generate_minimaps(icon/canvas, z)
	var/icon/mini = icon('icons/blanks/480x480.dmi', "nothing")
	mini.Blend(canvas, ICON_OVERLAY)
	mini.Scale(32, 32)

	minimaps[z] = list(
		"[NORTH]" = image(mini),
	)
	minimap_icons[z] = list(
		"[NORTH]" = mini,
	)

	var/icon/east = icon(mini)
	east.Turn(90)
	minimap_icons[z]["[EAST]"] = east
	minimaps[z]["[EAST]"] = image(east)

	var/icon/south = icon(mini)
	south.Turn(180)
	minimap_icons[z]["[SOUTH]"] = south
	minimaps[z]["[SOUTH]"] = image(south)

	var/icon/west = icon(mini)
	west.Turn(270)
	minimap_icons[z]["[WEST]"] = west
	minimaps[z]["[WEST]"] = image(west)

/datum/controller/subsystem/holomap/proc/get_holomap(z)
	if(!z || z < 1 || z > length(holomaps_by_z))
		return null
	return holomaps_by_z[z]
