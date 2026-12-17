/datum/map_correctness_check
	var/check_name = "unnamed map correctness check"

/datum/map_correctness_check/proc/run_check()
	return list()

/datum/map_correctness_check/stacked_tables
	check_name = "stacked tables"

/datum/map_correctness_check/stacked_tables/run_check()
	. = list()
	for(var/z in GLOB.using_map.station_levels)
		if(z < 1 || z > world.maxz)
			continue
		for(var/turf/T in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			var/table_count = 0
			for(var/obj/structure/table/table in T)
				table_count++
			if(table_count > 1)
				. += "[table_count] tables stacked on turf at [T.x],[T.y],[T.z]"

/datum/map_correctness_check/objects_in_walls
	check_name = "loose objects in walls"

/datum/map_correctness_check/objects_in_walls/run_check()
	. = list()
	for(var/z in GLOB.using_map.station_levels)
		if(z < 1 || z > world.maxz)
			continue
		for(var/turf/T in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			if(!istype(T, /turf/simulated/wall) && !istype(T, /turf/unsimulated/wall))
				continue
			for(var/obj/O in T)
				if(O.anchored)
					continue
				if(!istype(O, /obj/item) && !istype(O, /obj/structure/table) && !istype(O, /obj/structure/closet))
					continue
				. += "unanchored object [O.name] ([O.type]) inside wall at [T.x],[T.y],[T.z]"

/datum/map_correctness_check/unwired_apcs
	check_name = "unwired apcs"

/datum/map_correctness_check/unwired_apcs/run_check()
	. = list()
	for(var/obj/machinery/power/apc/apc in SSmachines.machinery)
		if(!(apc.z in GLOB.using_map.station_levels))
			continue
		var/turf/T = apc.loc
		var/wired = FALSE
		if(T)
			for(var/obj/structure/cable/cable in T)
				if(cable.d1 == 0)
					wired = TRUE
					break
		if(!wired)
			. += "APC without a knot cable at [T ? "[T.x],[T.y],[T.z]" : "invalid turf"]"

/datum/map_correctness_check/door_turfs
	check_name = "doors on invalid turfs"

/datum/map_correctness_check/door_turfs/run_check()
	. = list()
	for(var/obj/machinery/door/door in SSmachines.machinery)
		if(!(door.z in GLOB.using_map.station_levels))
			continue
		var/turf/T = door.loc
		if(!isturf(T))
			continue
		if((istype(T, /turf/space) && !istype(door, /obj/machinery/door/blast)) || T.density)
			. += "door [door.name] ([door.type]) on invalid turf at [T.x],[T.y],[T.z]"

/datum/map_correctness_check/window_turfs
	check_name = "windows on invalid turfs"

/datum/map_correctness_check/window_turfs/run_check()
	. = list()
	for(var/z in GLOB.using_map.station_levels)
		if(z < 1 || z > world.maxz)
			continue
		for(var/turf/T in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			if(!istype(T, /turf/space) && !T.density)
				continue
			for(var/obj/structure/window/window in T)
				. += "window on invalid turf at [T.x],[T.y],[T.z]"

/datum/map_correctness_check/duplicate_area_names
	check_name = "duplicate area names"

/datum/map_correctness_check/duplicate_area_names/run_check()
	. = list()
	var/list/name_types = list()
	for(var/area/A in world)
		if(!A.z || !(A.z in GLOB.using_map.station_levels))
			continue
		if(isnull(A.name))
			continue
		if(!name_types[A.name])
			name_types[A.name] = list()
		if(!(A.type in name_types[A.name]))
			name_types[A.name] += A.type
	for(var/area_name in name_types)
		if(length(name_types[area_name]) > 1)
			. += "\"[area_name]\" used by [length(name_types[area_name])] area types"

/datum/unit_test/map_correctness_checks
	name = "MAP: Map correctness checks"

/datum/unit_test/map_correctness_checks/start_test()
	var/list/failures = list()
	var/checks_run = 0
	for(var/check_type in subtypesof(/datum/map_correctness_check))
		var/datum/map_correctness_check/check = new check_type()
		checks_run++
		var/list/check_failures = check.run_check()
		if(length(check_failures))
			for(var/failure in check_failures)
				log_bad("[check.check_name]: [failure]")
			failures += "[check.check_name]: [length(check_failures)] failure(s)"

	if(length(failures))
		fail("Map correctness checks failed ([checks_run] run): [english_list(failures)]")
	else
		pass("All [checks_run] map correctness checks passed.")
	return 1

