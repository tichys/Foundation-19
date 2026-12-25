/datum/unit_test/roundstart_cable_connectivity
	name = "POWER: Roundstart Cables that are Connected Share Powernets"

/datum/unit_test/roundstart_cable_connectivity/proc/find_connected_neighbours(obj/structure/cable/C)
	. = list()
	if(C.d1 != 0)
		. += get_connected_neighbours(C, C.d1)
	if(C.d2 != 0)
		. += get_connected_neighbours(C, C.d2)

/datum/unit_test/roundstart_cable_connectivity/proc/get_connected_neighbours(obj/structure/cable/self, dir)
	var/turf/T = get_step(get_turf(self), dir)
	var/reverse = GLOB.reverse_dir[dir]

	. = list() //can have multiple connected neighbours for a dir, e.g. Y-junctions
	for(var/obj/structure/cable/other in T)
		if(other.d1 == reverse || other.d2 == reverse)
			. += other

/datum/unit_test/roundstart_cable_connectivity/start_test()
	var/failed = 0
	var/list/found_cables = list()

	//there is a cable list, but for testing purposes we search every cable in the world
	for(var/obj/structure/cable/C in world)
		if(C in found_cables)
			continue
		var/list/to_search = list(C)
		var/list/searched = list()
		while(to_search.len)
			var/obj/structure/cable/next = to_search[to_search.len]
			to_search.len--
			searched += next
			for(var/obj/structure/cable/other in get_connected_neighbours(next))
				if(other in searched)
					continue
				if(next.powernet != other.powernet)
					fail("Cable at ([next.x], [next.y], [next.z]) did not share powernet with connected neighbour at ([other.x], [other.y], [other.z])")
					failed++
				to_search += other

		found_cables += searched

	if(failed)
		fail("Found [failed] bad cables.")
	else
		pass("All connected roundstart cables have matching powernets.")

	return 1


/datum/unit_test/areas_apc_uniqueness
	name = "POWER: Each area should have at most one APC."

/datum/unit_test/areas_apc_uniqueness/start_test()
	var/failure = ""
	for(var/area/A in world)
		var/obj/machinery/apc/found_apc = null
		for(var/obj/machinery/apc/APC in A)
			if(!found_apc)
				found_apc = APC
				continue
			if(failure)
				failure = "[failure]\n"
			failure = "[failure]Duplicated APCs in area: [A.name]. #1: [log_info_line(found_apc)]  #2: [log_info_line(APC)]"

	if(failure)
		fail(failure)
	else
		pass("No areas with duplicated APCs have been found.")
	return 1

/datum/unit_test/area_power_tally_accuracy
	name = "POWER: All areas must have accurate power use values."

/datum/unit_test/area_power_tally_accuracy/start_test()
	var/failed = FALSE
	var/list/channel_names = list("equip", "light", "environ")
	for(var/area/A in world)
		var/list/old_values = list(A.used_equip, A.used_light, A.used_environ)
		A.retally_power()
		var/list/new_values = list(A.used_equip, A.used_light, A.used_environ)
		for(var/i in 1 to length(old_values))
			if(abs(old_values[i] - new_values[i]) > 1) // Round because there can in fact be roundoff error here apparently.
				failed = TRUE
				log_bad("The area [A.name] had improper power use values on the [channel_names[i]] channel: was [old_values[i]] but should be [new_values[i]].")

	if(failed)
		fail("At least one area had improper power use values")
	else
		pass("All areas had accurate power use values.")
	return 1

/datum/unit_test/power_monitor_data
	name = "POWER: Power monitor console reports sensors and APC readings"

/datum/unit_test/power_monitor_data/start_test()
	var/datum/tgui_module/power_monitor/PM = new(null)
	var/list/data = PM.tgui_data(null)
	var/list/sensors = data["all_sensors"]
	if(!islist(sensors) || !length(sensors))
		fail("Power monitor did not return any sensors.")
		qdel(PM)
		return 1
	var/found_primary = FALSE
	for(var/list/entry in sensors)
		if(entry["name"] == "#PRIMARY POWER GRID#")
			found_primary = TRUE
			break
	if(!found_primary)
		fail("Power monitor did not list the primary power grid sensor.")
		qdel(PM)
		return 1
	var/obj/machinery/power_sensor/primary_sensor
	for(var/obj/machinery/power_sensor/S in PM.grid_sensors)
		if(!S.get_powernet())
			fail("[S.name_tag] is not connected to a powernet.")
			qdel(PM)
			return 1
		if(S.name_tag == "#PRIMARY POWER GRID#")
			primary_sensor = S
	var/list/grid_apcs = primary_sensor.find_apcs(primary_sensor.get_powernet())
	if(!length(grid_apcs))
		fail("Primary grid sensor did not find any APCs.")
		qdel(PM)
		return 1
	var/obj/machinery/apc/test_apc = grid_apcs[1]
	var/old_lighting = test_apc.lighting
	if(!test_apc.cycle_power_channel("lgt") || test_apc.lighting == old_lighting)
		fail("APC channel cycling did not change the lighting channel.")
		qdel(PM)
		return 1
	test_apc.lighting = old_lighting
	test_apc.force_update_channels()
	PM.active_sensor = "#PRIMARY POWER GRID#"
	data = PM.tgui_data(null)
	var/list/focus = data["focus"]
	if(!islist(focus) || !islist(focus["areas"]) || !length(focus["areas"]))
		fail("Power monitor focus did not include APC/area data.")
		qdel(PM)
		return 1
	for(var/obj/machinery/computer/power_monitor/C in world)
		if(!C.power_monitor)
			continue
		C.power_monitor.active_sensor = "#PRIMARY POWER GRID#"
		var/list/console_data = C.power_monitor.tgui_data(null)
		var/list/console_focus = console_data["focus"]
		if(!islist(console_focus) || !islist(console_focus["areas"]) || !length(console_focus["areas"]))
			fail("Mapped power monitor console did not populate its sensor data.")
			qdel(PM)
			return 1
		break
	pass("Power monitor reports sensors and APC area readings.")
	qdel(PM)
	return 1
