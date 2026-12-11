#define TEG_EFFICIENCY 0.65

/obj/machinery/power/thermoelectric_generator
	name = "thermoelectric generator"
	desc = "A high-efficiency thermoelectric generator; produces power from the temperature difference between two gas circulators."
	icon = 'icons/obj/power.dmi'
	icon_state = "portgen0"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	construct_state = /decl/machine_construction/default/panel_closed
	base_type = /obj/machinery/power/thermoelectric_generator
	machine_name = "thermoelectric generator"
	machine_desc = "Generates power from the temperature difference between a hot and a cold gas loop."

	var/obj/machinery/atmospherics/binary/circulator/circuit_a
	var/obj/machinery/atmospherics/binary/circulator/circuit_b
	var/lastgen = 0
	var/lastgenlev = 0

/obj/machinery/power/thermoelectric_generator/Initialize()
	. = ..()
	find_circulators()
	connect_to_network()

/obj/machinery/power/thermoelectric_generator/Destroy()
	circuit_a = null
	circuit_b = null
	return ..()

/obj/machinery/power/thermoelectric_generator/Process()
	..()
	var/power_output = round(lastgen / 10)
	add_avail(power_output)
	lastgenlev = power_output
	lastgen -= power_output
	process_air()

/obj/machinery/power/thermoelectric_generator/proc/process_air()
	if(!circuit_a || !circuit_b || !powernet)
		return
	var/datum/gas_mixture/mix_a = circuit_a.return_transfer_air()
	var/datum/gas_mixture/mix_b = circuit_b.return_transfer_air()
	if(!mix_a || !mix_b)
		return
	var/datum/gas_mixture/hot_circ_air = mix_a
	var/datum/gas_mixture/cold_circ_air = mix_b
	var/obj/machinery/atmospherics/binary/circulator/hot_circ = circuit_a
	var/obj/machinery/atmospherics/binary/circulator/cold_circ = circuit_b
	if(mix_b.temperature > mix_a.temperature)
		hot_circ_air = mix_b
		cold_circ_air = mix_a
		hot_circ = circuit_b
		cold_circ = circuit_a
	var/cold_hc = cold_circ_air.heat_capacity()
	var/hot_hc = hot_circ_air.heat_capacity()
	var/delta = hot_circ_air.temperature - cold_circ_air.temperature
	if(delta > 0 && cold_hc > 0 && hot_hc > 0)
		var/energy_transfer = delta * hot_hc * cold_hc / (hot_hc + cold_hc)
		var/heat = energy_transfer * (1 - TEG_EFFICIENCY)
		lastgen += energy_transfer * TEG_EFFICIENCY
		hot_circ_air.temperature -= energy_transfer / hot_hc
		cold_circ_air.temperature += heat / cold_hc
	hot_circ.air1.merge(hot_circ_air)
	cold_circ.air1.merge(cold_circ_air)
	if(hot_circ.network1)
		hot_circ.network1.update = 1
	if(cold_circ.network1)
		cold_circ.network1.update = 1

/obj/machinery/power/thermoelectric_generator/proc/find_circulators()
	circuit_a = null
	circuit_b = null
	var/list/found = list()
	for(var/d in list(NORTH, SOUTH, EAST, WEST))
		var/turf/T = get_step(src, d)
		if(!T)
			continue
		for(var/obj/machinery/atmospherics/binary/circulator/C in T)
			found += C
	if(found.len >= 1)
		circuit_a = found[1]
	if(found.len >= 2)
		circuit_b = found[2]

/obj/machinery/power/thermoelectric_generator/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ThermoElectricGenerator", name)
		ui.open()

/obj/machinery/power/thermoelectric_generator/tgui_data(mob/user)
	var/list/data = list()
	data["last_power_output"] = lastgenlev
	data["powernet"] = !isnull(powernet)
	var/list/cold_data = list("temperature" = 0, "pressure" = 0)
	var/list/hot_data = list("temperature" = 0, "pressure" = 0)
	if(circuit_a && circuit_b)
		var/obj/machinery/atmospherics/binary/circulator/hot = circuit_a
		var/obj/machinery/atmospherics/binary/circulator/cold = circuit_b
		if(circuit_b.air1.temperature > circuit_a.air1.temperature)
			hot = circuit_b
			cold = circuit_a
		cold_data["temperature"] = round(cold.air1.temperature, 0.1)
		cold_data["pressure"] = round(cold.air1.return_pressure(), 0.1)
		hot_data["temperature"] = round(hot.air1.temperature, 0.1)
		hot_data["pressure"] = round(hot.air1.return_pressure(), 0.1)
	data["cold_data"] = cold_data
	data["hot_data"] = hot_data
	return data

/obj/item/stock_parts/circuitboard/thermoelectric_generator
	name = T_BOARD("thermoelectric generator")
	build_path = /obj/machinery/power/thermoelectric_generator
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 4)
	req_components = list(
		/obj/item/stack/cable_coil = 5,
		/obj/item/stock_parts/capacitor = 1
	)
