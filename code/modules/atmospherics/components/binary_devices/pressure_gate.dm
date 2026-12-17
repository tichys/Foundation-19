/obj/machinery/atmospherics/binary/pressure_gate
	icon = 'icons/atmos/passive_gate.dmi'
	icon_state = "map_off"
	level = 1
	name = "pressure relief gate"
	desc = "A gate that automatically opens and closes when the red side reaches the set pressures."

	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = 1

	var/open = FALSE
	var/inverted = FALSE
	var/open_pres = 10000
	var/close_pres = 5000

	var/frequency = 0
	var/id = null
	var/datum/radio_frequency/radio_connection

	connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_FUEL
	build_icon_state = "passivegate"

/obj/machinery/atmospherics/binary/pressure_gate/Initialize()
	. = ..()
	air1.volume = ATMOS_DEFAULT_VOLUME_PUMP
	air2.volume = ATMOS_DEFAULT_VOLUME_PUMP
	if(frequency)
		set_frequency(frequency)

/obj/machinery/atmospherics/binary/pressure_gate/Destroy()
	unregister_radio(src, frequency)
	. = ..()

/obj/machinery/atmospherics/binary/pressure_gate/on_update_icon()
	icon_state = open ? "on" : "off"

/obj/machinery/atmospherics/binary/pressure_gate/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, 180))
		add_underlay(T, node2, dir)

/obj/machinery/atmospherics/binary/pressure_gate/hide(i)
	update_underlays()

/obj/machinery/atmospherics/binary/pressure_gate/proc/check_pressure()
	var/pressure = air1.return_pressure()
	var/new_open = open
	if(inverted ? (pressure >= close_pres) : (pressure <= close_pres))
		new_open = FALSE
	else if(inverted ? (pressure <= open_pres) : (pressure >= open_pres))
		new_open = TRUE
	if(new_open != open)
		open = new_open
		update_icon()
	return open

/obj/machinery/atmospherics/binary/pressure_gate/Process()
	..()
	if(!node1 || !node2)
		if(open)
			open = FALSE
			update_icon()
		return 0
	if(!check_pressure())
		return 0
	var/datum/gas_mixture/temp = air1.remove_ratio(1)
	if(temp)
		air2.merge(temp)
	temp = air2.remove_ratio(0.5)
	if(temp)
		air1.merge(temp)
	if(network1)
		network1.update = 1
	if(network2)
		network2.update = 1
	return 1

/obj/machinery/atmospherics/binary/pressure_gate/proc/configure(mob/user)
	var/inverted_text = inverted ? "yes" : "no"
	var/choice = tgui_input_list(user, "Select a setting to change:", name, list("Opening pressure ([open_pres] kPa)", "Closing pressure ([close_pres] kPa)", "Toggle inverted ([inverted_text])"))
	if(!choice)
		return
	if(findtext(choice, "Opening"))
		var/value = tgui_input_number(user, "Opening pressure in kPa (minimum 0):", "Pressure Relief Gate", open_pres, 100000, 0)
		if(isnum(value))
			open_pres = max(value, 0)
			check_pressure()
	else if(findtext(choice, "Closing"))
		var/value = tgui_input_number(user, "Closing pressure in kPa (minimum 0):", "Pressure Relief Gate", close_pres, 100000, 0)
		if(isnum(value))
			close_pres = max(value, 0)
			check_pressure()
	else
		inverted = !inverted
		check_pressure()

/obj/machinery/atmospherics/binary/pressure_gate/attackby(obj/item/W, mob/user)
	if(isMultitool(W))
		configure(user)
		return 1
	return ..()

/obj/machinery/atmospherics/binary/pressure_gate/proc/set_frequency(new_frequency)
	radio_controller.remove_object(src, frequency)
	frequency = new_frequency
	if(frequency)
		radio_connection = radio_controller.add_object(src, frequency, object_filter = RADIO_ATMOSIA)

/obj/machinery/atmospherics/binary/pressure_gate/proc/broadcast_status()
	if(!radio_connection)
		return 0
	var/datum/signal/signal = new
	signal.transmission_method = TRANSMISSION_RADIO
	signal.source = src
	signal.data = list(
		"tag" = id,
		"device" = "APR",
		"power" = open,
		"open_pres" = open_pres,
		"close_pres" = close_pres,
		"inverted" = inverted,
		"sigtype" = "status"
	)
	radio_connection.post_signal(src, signal, radio_filter = RADIO_ATMOSIA)
	return 1

/obj/machinery/atmospherics/binary/pressure_gate/receive_signal(datum/signal/signal)
	if(!signal.data["tag"] || (signal.data["tag"] != id) || (signal.data["sigtype"] != "command"))
		return 0
	if("set_power" in signal.data)
		open = text2num(signal.data["set_power"])
	if("set_open_pres" in signal.data)
		open_pres = max(0, text2num(signal.data["set_open_pres"]))
	if("set_close_pres" in signal.data)
		close_pres = max(0, text2num(signal.data["set_close_pres"]))
	if("set_inverted" in signal.data)
		inverted = text2num(signal.data["set_inverted"])
	if("status" in signal.data)
		spawn(2)
			broadcast_status()
		return 0
	spawn(2)
		broadcast_status()
	check_pressure()
	update_icon()
	return 1
