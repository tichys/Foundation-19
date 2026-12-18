#define SIPHONING 0
#define RELEASING 1

#define BOUND_EXTERNAL (1<<0)
#define BOUND_INPUT (1<<1)
#define BOUND_OUTPUT (1<<2)

/obj/machinery/atmospherics/binary/dp_vent_pump
	name = "Dual Port Air Vent"
	desc = "Has a valve and pump attached to it. There are two ports."
	icon = 'icons/obj/atmospherics/dp_vent_pump.dmi'
	icon_state = "off"

	level = 1
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = 1
	connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_FUEL

	var/on = FALSE
	var/pump_direction = RELEASING
	var/external_pressure_bound = ONE_ATMOSPHERE
	var/input_pressure_min = 0
	var/output_pressure_max = 0
	var/frequency = 0
	var/id = null
	var/datum/radio_frequency/radio_connection
	var/pressure_checks = BOUND_EXTERNAL

/obj/machinery/atmospherics/binary/dp_vent_pump/Initialize()
	. = ..()
	if(frequency)
		set_frequency(frequency)

/obj/machinery/atmospherics/binary/dp_vent_pump/Destroy()
	unregister_radio(src, frequency)
	. = ..()

/obj/machinery/atmospherics/binary/dp_vent_pump/on_update_icon()
	var/turf/T = get_turf(src)
	var/hide_pipe = T && level == 1 && !T.is_plating()
	if(on && node1 && node2)
		if(pump_direction)
			icon_state = "[hide_pipe ? "h" : ""]out"
		else
			icon_state = "[hide_pipe ? "h" : ""]in"
	else
		icon_state = "[hide_pipe ? "h" : ""]off"

/obj/machinery/atmospherics/binary/dp_vent_pump/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, 180))
		add_underlay(T, node2, dir)

/obj/machinery/atmospherics/binary/dp_vent_pump/hide(i)
	update_icon()
	update_underlays()

/obj/machinery/atmospherics/binary/dp_vent_pump/Process()
	..()

	if(!on)
		return FALSE

	var/turf/T = get_turf(src)
	if(!istype(T))
		return FALSE
	var/datum/gas_mixture/environment = T.return_air()
	if(!environment)
		return FALSE

	var/environment_pressure = environment.return_pressure()

	if(pump_direction)
		var/pressure_delta = 10000

		if(pressure_checks & BOUND_EXTERNAL)
			pressure_delta = min(pressure_delta, (external_pressure_bound - environment_pressure))
		if(pressure_checks & BOUND_INPUT)
			pressure_delta = min(pressure_delta, (air1.return_pressure() - input_pressure_min))

		if(pressure_delta > 0 && air1.temperature > 0)
			var/transfer_moles = pressure_delta * environment.volume / (air1.temperature * R_IDEAL_GAS_EQUATION)
			var/datum/gas_mixture/removed = air1.remove(transfer_moles)
			if(removed)
				T.assume_air(removed)
				if(network1)
					network1.update = TRUE

	else
		var/pressure_delta = 10000

		if(pressure_checks & BOUND_EXTERNAL)
			pressure_delta = min(pressure_delta, (environment_pressure - external_pressure_bound))
		if(pressure_checks & BOUND_OUTPUT)
			pressure_delta = min(pressure_delta, (output_pressure_max - air2.return_pressure()))

		if(pressure_delta > 0 && environment.temperature > 0)
			var/transfer_moles = pressure_delta * air2.volume / (environment.temperature * R_IDEAL_GAS_EQUATION)
			var/datum/gas_mixture/removed = T.remove_air(transfer_moles)
			if(removed)
				air2.merge(removed)
				if(network2)
					network2.update = TRUE

	return TRUE

/obj/machinery/atmospherics/binary/dp_vent_pump/proc/set_frequency(new_frequency)
	radio_controller.remove_object(src, frequency)
	frequency = new_frequency
	if(frequency)
		radio_connection = radio_controller.add_object(src, frequency, object_filter = RADIO_ATMOSIA)

/obj/machinery/atmospherics/binary/dp_vent_pump/proc/broadcast_status()
	if(!radio_connection)
		return FALSE
	var/datum/signal/signal = new
	signal.transmission_method = TRANSMISSION_RADIO
	signal.source = src
	signal.data = list(
		"tag" = id,
		"device" = "ADVP",
		"power" = on ? "on" : "off",
		"direction" = pump_direction ? "release" : "siphon",
		"checks" = pressure_checks,
		"input" = input_pressure_min,
		"output" = output_pressure_max,
		"external" = external_pressure_bound,
		"sigtype" = "status"
	)
	radio_connection.post_signal(src, signal, radio_filter = RADIO_ATMOSIA)
	return TRUE

/obj/machinery/atmospherics/binary/dp_vent_pump/receive_signal(datum/signal/signal)
	if(!signal || !signal.data)
		return FALSE
	if(!signal.data["tag"] || (signal.data["tag"] != id) || (signal.data["sigtype"] != "command"))
		if(signal.data["command"] != "broadcast_status")
			return FALSE

	var/changed = FALSE
	var/command = signal.data["command"]
	var/parameter = signal.data["parameter"]
	var/number = text2num(parameter)

	switch(command)
		if("broadcast_status")
			addtimer(CALLBACK(src, PROC_REF(broadcast_status)), 5)
			return FALSE
		if("power_on")
			on = TRUE
			changed = TRUE
		if("power_off")
			on = FALSE
			changed = TRUE
		if("power_toggle")
			on = !on
			changed = TRUE
		if("set_direction")
			if(isnum(number))
				pump_direction = number > 0.5 ? RELEASING : SIPHONING
				changed = TRUE
		if("set_checks")
			if(isnum(number))
				pressure_checks = round(number)
				changed = TRUE
		if("purge")
			pressure_checks &= ~BOUND_EXTERNAL
			pump_direction = SIPHONING
			changed = TRUE
		if("stabalize", "stabilize")
			pressure_checks |= BOUND_EXTERNAL
			pump_direction = RELEASING
			changed = TRUE
		if("set_input_pressure")
			if(isnum(number))
				input_pressure_min = clamp(number, 0, ONE_ATMOSPHERE*50)
				changed = TRUE
		if("set_output_pressure")
			if(isnum(number))
				output_pressure_max = clamp(number, 0, ONE_ATMOSPHERE*50)
				changed = TRUE
		if("set_external_pressure")
			if(isnum(number))
				external_pressure_bound = clamp(number, 0, ONE_ATMOSPHERE*50)
				changed = TRUE
		if("set_power")
			on = text2num(signal.data["set_power"])
			changed = TRUE

	if(changed)
		update_icon()
		playsound(src, 'sounds/machines/chime.ogg', 25, 1)
		addtimer(CALLBACK(src, PROC_REF(broadcast_status)), 5)
	return changed

/obj/machinery/atmospherics/binary/dp_vent_pump/releasing
	icon_state = "out"
	on = TRUE

/obj/machinery/atmospherics/binary/dp_vent_pump/siphoning
	icon_state = "in"
	on = TRUE

/obj/machinery/atmospherics/binary/dp_vent_pump/high_volume
	name = "Large Dual Port Air Vent"

/obj/machinery/atmospherics/binary/dp_vent_pump/high_volume/Initialize()
	air1.volume = 1000
	air2.volume = 1000
	. = ..()

/obj/machinery/atmospherics/binary/dp_vent_pump/high_volume/releasing
	icon_state = "out"
	on = TRUE

/obj/machinery/atmospherics/binary/dp_vent_pump/high_volume/siphoning
	icon_state = "in"
	on = TRUE

#undef SIPHONING
#undef RELEASING
#undef BOUND_EXTERNAL
#undef BOUND_INPUT
#undef BOUND_OUTPUT
