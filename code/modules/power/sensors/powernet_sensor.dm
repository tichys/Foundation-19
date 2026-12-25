// POWERNET SENSOR
//
// Last Change 31.12.2014 by Atlantis
//
// Powernet sensors are devices which relay information about connected powernet. This information may be relayed
// via two procs. Proc return_reading_text will return fully HTML styled string which contains all information. This
// may be used in PDAs or similar applications. Second proc, return_reading_data will return list containing needed data.
// This is used in NanoUI, for example.

/obj/machinery/power_sensor
	name = "Powernet Sensor"
	desc = "Small machine which transmits data about specific powernet."
	anchored = TRUE
	plane = DEFAULT_PLANE
	use_power = POWER_USE_OFF // Process() sets it on the first tick; same start as when it was a power machine
	density = FALSE
	level = 1
	icon = 'icons/obj/objects.dmi'
	icon_state = "floor_beacon" // If anyone wants to make better sprite, feel free to do so without asking me.

	var/name_tag = "#UNKN#" // ID tag displayed in list of powernet sensors. Each sensor should have it's own tag!
	var/long_range = 0		// If 1, sensor reading will show on all computers, regardless of Zlevel

	var/list/history = list()
	var/record_size = 60
	var/record_interval = 50
	var/next_record = 0

// Proc: New()
// Parameters: None
// Description: Automatically assigns name according to ID tag.
/obj/machinery/power_sensor/New()
	..()
	auto_set_name()

/obj/machinery/power_sensor/Initialize()
	. = ..()
	history["supply"] = list()
	history["demand"] = list()
	START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

// Proc: auto_set_name()
// Parameters: None
// Description: Sets name of this sensor according to the ID tag.
/obj/machinery/power_sensor/proc/auto_set_name()
	name = "[name_tag] - Powernet Sensor"

// Proc: get_powernet()
// Parameters: None
// Description: Powernet of the node cable on the sensor's turf, or null. The sensor isn't a powernet node,
// so it reads the cable under it each time instead of keeping a copy that can go stale.
/obj/machinery/power_sensor/proc/get_powernet()
	var/turf/T = loc
	if(!istype(T))
		return null
	var/obj/structure/cable/node_cable = T.get_cable_node()
	if(node_cable?.powernet)
		return node_cable.powernet
	for(var/obj/structure/cable/C in T)
		if(C.powernet)
			return C.powernet
	return node_cable?.powernet

// Proc: check_grid_warning()
// Parameters: None
// Description: Checks connected powernet for warnings. If warning is found returns 1
/obj/machinery/power_sensor/proc/check_grid_warning()
	var/datum/powernet/net_to_check = get_powernet() // runs for every sensor on every console tick; read only, no reconnect~
	if(net_to_check?.problem)
		return 1
	return 0

// Proc: reading_to_text()
// Parameters: 1 (amount - Power in Watts to be converted to W, kW or MW)
// Description: Helper proc that converts reading in Watts to kW or MW (returns string version of amount parameter)
/obj/machinery/power_sensor/proc/reading_to_text(amount = 0)
	var/units = ""
	// 10kW and less - Watts
	if(amount < 10000)
		units = "W"
	// 10MW and less - KiloWatts
	else if(amount < 10000000)
		units = "kW"
		amount = (round(amount/100) / 10)
	// More than 10MW - MegaWatts
	else
		units = "MW"
		amount = (round(amount/10000) / 100)
	if (units == "W")
		return "[amount] W"
	else
		return "~[amount] [units]" //kW and MW are only approximate readings, therefore add "~"

// Proc: process()
// Parameters: None
// Description: This tracks historical usage, for TGUI power monitors
/obj/machinery/power_sensor/Process()
	var/datum/powernet/net_to_check = get_powernet()
	if(!net_to_check)
		use_power = POWER_USE_IDLE
	else
		use_power = POWER_USE_ACTIVE
		record(net_to_check)
	return 1

// Proc: find_apcs()
// Parameters: 1 (net_to_check - powernet to search, from get_powernet())
// Description: Searches the given powernet for APCs and returns them in a list.
/obj/machinery/power_sensor/proc/find_apcs(datum/powernet/net_to_check)
	if(!net_to_check)
		return

	var/list/L = list()
	for(var/obj/machinery/power/terminal/term in net_to_check.nodes)
		var/obj/machinery/apc/A = term.master_machine()
		if(istype(A))
			L += A

	return L


// Proc: return_reading_text()
// Parameters: None
// Description: Generates string which contains HTML table with reading data.
/obj/machinery/power_sensor/proc/return_reading_text()
	var/datum/powernet/powernet = get_powernet()
	var/out = ""
	if(!powernet) // No powernet.
		out = "# SYSTEM ERROR - NO POWERNET #"
		return out


	var/list/L = find_apcs(powernet)
	var/total_apc_load = 0
	if(L.len <= 0) 	// No APCs found.
		out = "<b>No APCs located in connected powernet!</b>"
	else			// APCs found. Create very ugly (but working!) HTML table.

		out += "<table><tr><th>Name<th>EQUIP<th>LIGHT<th>ENVIRON<th>CELL<th>LOAD"

		// These lists are used as replacement for number based APC settings
		var/list/S = list("M-OFF","A-OFF","M-ON", "A-ON")
		var/list/chg = list("N","C","F")

		// Split to multiple lines to make it more readable
		for(var/obj/machinery/apc/A in L)
			out += "<tr><td>\The [A.area]" 															// Add area name
			out += "<td>[S[A.equipment+1]]<td>[S[A.lighting+1]]<td>[S[A.environ+1]]" 				// Show status of channels
			var/obj/item/cell/cell = A.get_cell()
			if(cell)
				out += "<td>[round(cell.percent())]% - [chg[A.charging+1]]"
			else
				out += "<td>NO CELL"
			var/load = A.lastused_total // Load.
			total_apc_load += load
			load = reading_to_text(load)
			out += "<td>[load]"

	out += "<br><b>TOTAL AVAILABLE: [reading_to_text(powernet.avail)]</b>"
	out += "<br><b>APC LOAD: [reading_to_text(total_apc_load)]</b>"
	out += "<br><b>OTHER LOAD: [reading_to_text(max(powernet.load - total_apc_load, 0))]</b>"
	out += "<br><b>TOTAL GRID LOAD: [reading_to_text(powernet.viewload)] ([round((powernet.load / powernet.avail) * 100)]%)</b>"

	if(powernet.problem)
		out += "<br><b>WARNING: Abnormal grid activity detected!</b>"
	return out

// Proc: return_reading_data()
// Parameters: None
// Description: Generates list containing all powernet data. Optimised for usage with NanoUI
/obj/machinery/power_sensor/proc/return_reading_data()
	var/datum/powernet/powernet = get_powernet()
	var/list/data = list()
	data["name"] = name_tag
	if(!powernet)
		data["error"] = "# SYSTEM ERROR - NO POWERNET #"
		data["alarm"] = 0 // Runtime Prevention
		return data

	var/list/L = find_apcs(powernet)
	var/total_apc_load = 0
	var/list/APC_data = list()
	if(L.len > 0)
		// These lists are used as replacement for number based APC settings
		var/list/S = list("M-OFF", "DC-OFF","A-OFF","M-ON", "A-ON")
		var/list/chg = list("N","C","F")

		for(var/obj/machinery/apc/A in L)
			var/list/APC_entry = list()
			// Channel Statuses
			APC_entry["s_equipment"] = S[A.equipment+1]
			APC_entry["s_lighting"] = S[A.lighting+1]
			APC_entry["s_environment"] = S[A.environ+1]
			// Cell Status
			var/obj/item/cell/cell = A.get_cell()
			APC_entry["cell_charge"] = cell ? round(cell.percent()) : "NO CELL"
			APC_entry["cell_status"] = cell ? chg[A.charging+1] : "N"
			// Other info
			APC_entry["total_load"] = reading_to_text(A.lastused_total)
			APC_entry["name"] = A.area.name
			// Add data into main list of APC data.
			APC_data += list(APC_entry)
			// Add load of this APC to total APC load calculation
			total_apc_load += A.lastused_total
	data["apc_data"] = APC_data
	data["total_avail"] = reading_to_text(max(powernet.avail, 0))
	data["total_used_apc"] = reading_to_text(max(total_apc_load, 0))
	data["total_used_other"] = reading_to_text(max(powernet.viewload - total_apc_load, 0))
	data["total_used_all"] = reading_to_text(max(powernet.viewload, 0))
	// Prevents runtimes when avail is 0 (division by zero)
	if(powernet.avail)
		data["load_percentage"] = round((powernet.viewload / powernet.avail) * 100)
	else
		data["load_percentage"] = 100
	data["alarm"] = powernet.problem ? 1 : 0
	return data

// This tracks historical usage, for TGUI power monitors
/obj/machinery/power_sensor/proc/record(datum/powernet/connected_powernet)
	if(world.time >= next_record)
		next_record = world.time + record_interval

		var/list/supply = history["supply"]
		if(connected_powernet)
			supply += connected_powernet.viewavail
		if(supply.len > record_size)
			supply.Cut(1, 2)

		var/list/demand = history["demand"]
		if(connected_powernet)
			demand += connected_powernet.viewload
		if(demand.len > record_size)
			demand.Cut(1, 2)

/obj/machinery/power_sensor/tgui_data(mob/user = null)
	var/list/data = list()
	if(!history)
		history = list()
	if(!history["supply"])
		history["supply"] = list()
	if(!history["demand"])
		history["demand"] = list()

	data["name"] = name_tag
	data["stored"] = record_size
	data["interval"] = record_interval / 10
	var/datum/powernet/net_to_check = get_powernet()
	data["attached"] = !!net_to_check
	data["history"] = history

	data["areas"] = list()
	if(net_to_check)
		for(var/obj/machinery/power/terminal/term in net_to_check.nodes)
			var/obj/machinery/apc/A = term.master_machine()
			if(istype(A))
				if(istype(A))
					var/obj/item/stock_parts/power/battery/bat = A.get_component_of_type(/obj/item/stock_parts/power/battery)
					var/cell_charge
					if(!bat?.cell) // an APC can lose its battery slot part; count it as empty instead of a runtime~
						cell_charge = 0
					else
						cell_charge = bat.cell.percent()
					data["areas"] += list(list(
						"name" = A.area.name,
						"ref" = "\ref[A]",
						"charge" = cell_charge,
						"load" = DisplayPower(A.lastused_total),
						"charging" = A.charging,
						"eqp" = A.equipment,
						"lgt" = A.lighting,
						"env" = A.environ,
					))

	return data
