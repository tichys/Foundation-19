// SCP additions: switchgear, reactor statistics computer, and gas stats meter.

/obj/machinery/power/switchgear
	name = "High Voltage Switchgear"
	desc = "A cabinet of heavy electrical switches used to cut supply to area power controllers."
	icon = 'icons/obj/computer.dmi'
	icon_state = "power"
	anchored = TRUE
	density = TRUE
	req_access = list(ACCESS_ENGINEERING_LVL2)
	var/locked = TRUE
	var/open = FALSE
	var/mainsupply = TRUE
	var/list/obj/machinery/apc/managed_apcs = list()
	var/list/obj/machinery/apc/disabled_apcs = list()

/obj/machinery/power/switchgear/Initialize()
	. = ..()
	connect_to_network()
	refresh_apcs()

/obj/machinery/power/switchgear/Destroy()
	restore_disabled_apcs()
	managed_apcs.Cut()
	return ..()

/obj/machinery/power/switchgear/proc/refresh_apcs()
	managed_apcs = list()
	if(!powernet)
		return
	for(var/obj/machinery/power/terminal/term in powernet.nodes)
		if(!istype(term))
			continue
		var/obj/machinery/master = term.master_machine()
		if(istype(master, /obj/machinery/apc))
			managed_apcs |= master

/obj/machinery/power/switchgear/proc/restore_disabled_apcs()
	for(var/obj/machinery/apc/A in disabled_apcs)
		if(!QDELETED(A) && !A.operating)
			A.toggle_breaker()
	disabled_apcs.Cut()

/obj/machinery/power/switchgear/proc/set_main_supply(new_value)
	mainsupply = !!new_value
	refresh_apcs()
	if(mainsupply)
		restore_disabled_apcs()
	else
		for(var/obj/machinery/apc/A in managed_apcs)
			if(QDELETED(A) || !A.operating)
				continue
			disabled_apcs |= A
			A.toggle_breaker()
	return TRUE

/obj/machinery/power/switchgear/proc/toggle_apc_supply(obj/machinery/apc/A)
	if(QDELETED(A) || !istype(A))
		return FALSE
	if(A.operating)
		disabled_apcs |= A
		A.toggle_breaker()
	else
		disabled_apcs -= A
		A.toggle_breaker()
	return TRUE

/obj/machinery/power/switchgear/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/card/id))
		if(open)
			to_chat(user, SPAN_WARNING("You need to close the panel first."))
			return TRUE
		if(allowed(user))
			locked = !locked
			to_chat(user, SPAN_NOTICE("You [locked ? "lock" : "unlock"] the switchgear access panel."))
		else
			to_chat(user, SPAN_WARNING("Access denied."))
		return TRUE
	return ..()

/obj/machinery/power/switchgear/attack_hand(mob/user)
	add_fingerprint(user)
	if(stat & (BROKEN|NOPOWER))
		return
	if(!open)
		if(locked)
			to_chat(user, SPAN_WARNING("The access panel is locked."))
			return
		open = TRUE
		to_chat(user, SPAN_NOTICE("You open the access panel."))
		return
	if(!ishuman(user))
		return
	refresh_apcs()
	var/list/choices = list("Main supply: [mainsupply ? "On" : "Off"]", "Close panel")
	for(var/obj/machinery/apc/A in managed_apcs)
		var/area/A_area = get_area(A)
		choices += "[A_area ? A_area.name : "APC"] - [A.operating ? "On" : "Off"]"
	var/choice = tgui_input_list(user, "Switchgear Control", name, choices)
	if(!choice)
		return
	if(choice == "Close panel")
		open = FALSE
		return
	if(findtext(choice, "Main supply:"))
		set_main_supply(!mainsupply)
		return
	for(var/obj/machinery/apc/A in managed_apcs)
		var/area/A_area = get_area(A)
		var/label = "[A_area ? A_area.name : "APC"] - [A.operating ? "On" : "Off"]"
		if(label == choice)
			toggle_apc_supply(A)
			break

/obj/machinery/power/reactor_stats
	name = "Engine Statistics Computer"
	desc = "A powerful computer used to monitor a thermoelectric generator and its gas loops."
	icon = 'icons/obj/computer.dmi'
	icon_state = "power"
	anchored = TRUE
	density = TRUE
	var/obj/machinery/power/thermoelectric_generator/teg
	var/obj/machinery/atmospherics/binary/circulator/hot_circ
	var/obj/machinery/atmospherics/binary/circulator/cold_circ
	var/list/history = list()
	var/history_max = 50

/obj/machinery/power/reactor_stats/Initialize()
	. = ..()
	find_teg()

/obj/machinery/power/reactor_stats/Process()
	if(!teg || QDELETED(teg))
		find_teg()
	if(teg)
		history += list(sample_data())
		if(length(history) > history_max)
			history.Cut(1, length(history) - history_max + 1)

/obj/machinery/power/reactor_stats/proc/find_teg()
	teg = null
	hot_circ = null
	cold_circ = null
	for(var/obj/machinery/power/thermoelectric_generator/T in range(7, src))
		if(QDELETED(T))
			continue
		teg = T
		break
	if(!teg)
		return
	var/obj/machinery/atmospherics/binary/circulator/a = teg.circuit_a
	var/obj/machinery/atmospherics/binary/circulator/b = teg.circuit_b
	if(a && b)
		if(b.air1 && a.air1 && b.air1.temperature > a.air1.temperature)
			hot_circ = b
			cold_circ = a
		else
			hot_circ = a
			cold_circ = b

/obj/machinery/power/reactor_stats/proc/sample_data()
	var/list/data = list(
		"connected" = FALSE,
		"output" = 0,
		"hot_temp" = 0,
		"hot_pressure" = 0,
		"cold_temp" = 0,
		"cold_pressure" = 0,
	)
	if(!teg || QDELETED(teg))
		return data
	data["connected"] = TRUE
	data["output"] = round(teg.lastgen, 0.1)
	if(teg.circuit_a && teg.circuit_a.air1)
		var/list/a_data = list("temperature" = round(teg.circuit_a.air1.temperature, 0.1), "pressure" = round(teg.circuit_a.air1.return_pressure(), 0.1))
		if(teg.circuit_a == hot_circ)
			data["hot_temp"] = a_data["temperature"]
			data["hot_pressure"] = a_data["pressure"]
		else
			data["cold_temp"] = a_data["temperature"]
			data["cold_pressure"] = a_data["pressure"]
	if(teg.circuit_b && teg.circuit_b.air1)
		var/list/b_data = list("temperature" = round(teg.circuit_b.air1.temperature, 0.1), "pressure" = round(teg.circuit_b.air1.return_pressure(), 0.1))
		if(teg.circuit_b == hot_circ)
			data["hot_temp"] = b_data["temperature"]
			data["hot_pressure"] = b_data["pressure"]
		else
			data["cold_temp"] = b_data["temperature"]
			data["cold_pressure"] = b_data["pressure"]
	return data

/obj/machinery/power/reactor_stats/attack_hand(mob/user)
	if(!teg || QDELETED(teg))
		find_teg()
	var/list/data = sample_data()
	if(!data["connected"])
		to_chat(user, SPAN_WARNING("No connected thermoelectric generator detected."))
		return TRUE
	to_chat(user, SPAN_NOTICE("<b>Engine Statistics:</b> Output: [data["output"]] W | Hot: [data["hot_temp"]] K / [data["hot_pressure"]] kPa | Cold: [data["cold_temp"]] K / [data["cold_pressure"]] kPa"))
	return TRUE

/obj/machinery/power/reactor_stats/examine(mob/user)
	. = ..()
	var/list/data = sample_data()
	if(!data["connected"])
		to_chat(user, SPAN_NOTICE("The screen reads: No generator connection."))
	else
		to_chat(user, SPAN_NOTICE("The screen reads: [data["output"]] W output, hot [data["hot_temp"]] K, cold [data["cold_temp"]] K."))

/obj/machinery/stats_meter
	name = "Gas Meter"
	desc = "A gas metering device attached to a pipe."
	icon = 'icons/obj/atmos.dmi'
	icon_state = "meter"
	anchored = TRUE
	density = FALSE
	var/obj/machinery/atmospherics/pipe/target

/obj/machinery/stats_meter/Initialize()
	. = ..()
	target = locate(/obj/machinery/atmospherics/pipe) in get_turf(src)

/obj/machinery/stats_meter/proc/get_sample()
	if(QDELETED(target) || !target)
		target = locate(/obj/machinery/atmospherics/pipe) in get_turf(src)
	if(!target)
		return null
	var/datum/gas_mixture/G = target.return_air()
	if(!G)
		return null
	return list("temperature" = round(G.temperature, 0.1), "pressure" = round(G.return_pressure(), 0.1))

/obj/machinery/stats_meter/attack_hand(mob/user)
	var/list/sample = get_sample()
	if(!sample)
		to_chat(user, SPAN_WARNING("The gas meter is not connected to a pipe or has no air sample."))
		return TRUE
	to_chat(user, SPAN_NOTICE("<b>Gas Meter:</b> [sample["temperature"]] K, [sample["pressure"]] kPa"))
	return TRUE

/obj/machinery/stats_meter/examine(mob/user)
	. = ..()
	var/list/sample = get_sample()
	if(sample)
		to_chat(user, SPAN_NOTICE("The meter reads: [sample["temperature"]] K, [sample["pressure"]] kPa."))
