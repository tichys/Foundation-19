/obj/machinery/atmospherics/binary/thermostatic_gate
	icon = 'icons/atmos/passive_gate.dmi'
	icon_state = "map_off"
	level = 1
	name = "thermostatic gate"
	desc = "A gate that automatically opens and closes when the blue side reaches the set temperatures."

	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = 1

	var/open = FALSE
	var/inverted = FALSE
	var/open_temp = T100C
	var/close_temp = T20C

	var/frequency = 0
	var/id = null
	var/datum/radio_frequency/radio_connection

	connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_FUEL
	build_icon_state = "passivegate"

/obj/machinery/atmospherics/binary/thermostatic_gate/Initialize()
	. = ..()
	air1.volume = ATMOS_DEFAULT_VOLUME_PUMP
	air2.volume = ATMOS_DEFAULT_VOLUME_PUMP
	if(frequency)
		set_frequency(frequency)

/obj/machinery/atmospherics/binary/thermostatic_gate/Destroy()
	unregister_radio(src, frequency)
	. = ..()

/obj/machinery/atmospherics/binary/thermostatic_gate/on_update_icon()
	icon_state = open ? "on" : "off"

/obj/machinery/atmospherics/binary/thermostatic_gate/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, 180))
		add_underlay(T, node2, dir)

/obj/machinery/atmospherics/binary/thermostatic_gate/hide(i)
	update_underlays()

/obj/machinery/atmospherics/binary/thermostatic_gate/proc/check_temperature()
	var/temperature = air1.temperature
	var/new_open = open
	if(inverted ? (temperature >= close_temp) : (temperature <= close_temp))
		new_open = FALSE
	else if(inverted ? (temperature <= open_temp) : (temperature >= open_temp))
		new_open = TRUE
	if(new_open != open)
		open = new_open
		update_icon()
	return open

/obj/machinery/atmospherics/binary/thermostatic_gate/Process()
	..()
	if(!node1 || !node2)
		if(open)
			open = FALSE
			update_icon()
		return 0
	if(!check_temperature())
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

/obj/machinery/atmospherics/binary/thermostatic_gate/proc/configure(mob/user)
	var/inverted_text = inverted ? "yes" : "no"
	var/choice = tgui_input_list(user, "Select a setting to change:", name, list("Opening temperature ([open_temp] K)", "Closing temperature ([close_temp] K)", "Toggle inverted ([inverted_text])"))
	if(!choice)
		return
	if(findtext(choice, "Opening"))
		var/value = tgui_input_number(user, "Opening temperature in Kelvin (minimum 0):", "Thermostatic Gate", open_temp, 10000, 0)
		if(isnum(value))
			open_temp = max(value, 0)
			check_temperature()
	else if(findtext(choice, "Closing"))
		var/value = tgui_input_number(user, "Closing temperature in Kelvin (minimum 0):", "Thermostatic Gate", close_temp, 10000, 0)
		if(isnum(value))
			close_temp = max(value, 0)
			check_temperature()
	else
		inverted = !inverted
		check_temperature()

/obj/machinery/atmospherics/binary/thermostatic_gate/attackby(obj/item/W, mob/user)
	if(isMultitool(W))
		configure(user)
		return 1
	return ..()

/obj/machinery/atmospherics/binary/thermostatic_gate/proc/set_frequency(new_frequency)
	radio_controller.remove_object(src, frequency)
	frequency = new_frequency
	if(frequency)
		radio_connection = radio_controller.add_object(src, frequency, object_filter = RADIO_ATMOSIA)

/obj/machinery/atmospherics/binary/thermostatic_gate/proc/broadcast_status()
	if(!radio_connection)
		return 0
	var/datum/signal/signal = new
	signal.transmission_method = TRANSMISSION_RADIO
	signal.source = src
	signal.data = list(
		"tag" = id,
		"device" = "ATG",
		"power" = open,
		"open_temp" = open_temp,
		"close_temp" = close_temp,
		"inverted" = inverted,
		"sigtype" = "status"
	)
	radio_connection.post_signal(src, signal, radio_filter = RADIO_ATMOSIA)
	return 1

/obj/machinery/atmospherics/binary/thermostatic_gate/receive_signal(datum/signal/signal)
	if(!signal.data["tag"] || (signal.data["tag"] != id) || (signal.data["sigtype"] != "command"))
		return 0
	if("set_power" in signal.data)
		open = text2num(signal.data["set_power"])
	if("set_open_temp" in signal.data)
		open_temp = max(0, text2num(signal.data["set_open_temp"]))
	if("set_close_temp" in signal.data)
		close_temp = max(0, text2num(signal.data["set_close_temp"]))
	if("set_inverted" in signal.data)
		inverted = text2num(signal.data["set_inverted"])
	if("status" in signal.data)
		spawn(2)
			broadcast_status()
		return 0
	spawn(2)
		broadcast_status()
	check_temperature()
	update_icon()
	return 1
