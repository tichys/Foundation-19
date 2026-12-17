#define MODE_OXYGEN (1<<0)
#define MODE_NITROGEN (1<<1)
#define MODE_CO2 (1<<2)
#define MODE_PLASMA (1<<3)

/obj/machinery/atmospherics/trinary/retrofilter
	icon = 'icons/atmos/filter.dmi'
	icon_state = "off"
	name = "Gas filter"
	desc = "A manual gas filtration unit that can be configured to release specific gases."

	req_access = list(ACCESS_ENGINE_EQUIP)
	use_power = POWER_USE_IDLE
	idle_power_usage = 50
	connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_FUEL

	var/target_pressure = ONE_ATMOSPHERE
	var/transfer_ratio = 0.8
	var/filter_mode = 0
	var/locked = TRUE
	var/open = FALSE
	var/hacked = FALSE

/obj/machinery/atmospherics/trinary/retrofilter/Initialize()
	air1.volume = ATMOS_DEFAULT_VOLUME_FILTER
	air2.volume = ATMOS_DEFAULT_VOLUME_FILTER
	air3.volume = ATMOS_DEFAULT_VOLUME_FILTER
	. = ..()

/obj/machinery/atmospherics/trinary/retrofilter/on_update_icon()
	icon_state = (stat & NOPOWER) ? "off" : "on"

/obj/machinery/atmospherics/trinary/retrofilter/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, -180))
		add_underlay(T, node2, turn(dir, -90))
		add_underlay(T, node3, dir)

/obj/machinery/atmospherics/trinary/retrofilter/hide(i)
	update_icon()
	update_underlays()

/obj/machinery/atmospherics/trinary/retrofilter/interface_interact(mob/user)
	if(stat & (NOPOWER|BROKEN))
		to_chat(user, SPAN_WARNING("\The [src] is unpowered."))
		return TRUE
	open_menu(user)
	return TRUE

/obj/machinery/atmospherics/trinary/retrofilter/proc/open_menu(mob/user)
	if(stat & NOPOWER)
		to_chat(user, SPAN_WARNING("\The [src] is unpowered."))
		return
	user.set_machine(src)
	add_fingerprint(user)
	var/releasing = filter_mode
	while(TRUE)
		var/list/menu = list(
			"Oxygen: [releasing & MODE_OXYGEN ? "Releasing" : "Passing"]",
			"Nitrogen: [releasing & MODE_NITROGEN ? "Releasing" : "Passing"]",
			"Carbon Dioxide: [releasing & MODE_CO2 ? "Releasing" : "Passing"]",
			"Plasma: [releasing & MODE_PLASMA ? "Releasing" : "Passing"]",
			"Finish"
		)
		var/choice = tgui_input_list(user, "Gas Filtration Unit Mk VII", name, menu)
		if(!choice || choice == "Finish" || !user.Adjacent(src))
			break
		if(locked && !issilicon(user))
			to_chat(user, SPAN_WARNING("The controls are locked."))
			break
		var/bit = 0
		if(findtext(choice, "Oxygen"))
			bit = MODE_OXYGEN
		else if(findtext(choice, "Nitrogen"))
			bit = MODE_NITROGEN
		else if(findtext(choice, "Carbon Dioxide"))
			bit = MODE_CO2
		else if(findtext(choice, "Plasma"))
			bit = MODE_PLASMA
		if(bit)
			if(releasing & bit)
				releasing &= ~bit
			else
				releasing |= bit
			filter_mode = releasing

/obj/machinery/atmospherics/trinary/retrofilter/examine(mob/user)
	. = ..()
	var/list/active = list()
	if(filter_mode & MODE_OXYGEN)
		active += "oxygen"
	if(filter_mode & MODE_NITROGEN)
		active += "nitrogen"
	if(filter_mode & MODE_CO2)
		active += "carbon dioxide"
	if(filter_mode & MODE_PLASMA)
		active += "plasma"
	if(length(active))
		. += SPAN_NOTICE("It is currently releasing [jointext(active, ", ")].")
	else
		. += SPAN_NOTICE("It is passing all gases through.")
	if(open)
		. += SPAN_NOTICE("Its access panel is open.")
	if(hacked)
		. += SPAN_WARNING("Foreign wires bypass its access system.")

/obj/machinery/atmospherics/trinary/retrofilter/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/card/id))
		add_fingerprint(user)
		if(hacked)
			to_chat(user, SPAN_WARNING("Remove the foreign wires first!"))
			return TRUE
		if(allowed(user))
			locked = !locked
			to_chat(user, SPAN_NOTICE("Controls are now [locked ? "locked" : "unlocked"]."))
		else
			to_chat(user, SPAN_WARNING("Access denied."))
		return TRUE
	if(isScrewdriver(W))
		if(hacked)
			to_chat(user, SPAN_WARNING("Remove the foreign wires first!"))
			return TRUE
		add_fingerprint(user)
		to_chat(user, SPAN_NOTICE("You begin [open ? "re" : "un"]securing the access system panel..."))
		if(!do_after(user, 3 SECONDS, src, bonus_percentage = 25))
			return TRUE
		open = !open
		to_chat(user, SPAN_NOTICE("Done!"))
		update_icon()
		return TRUE
	if(istype(W, /obj/item/stack/cable_coil) && !hacked)
		if(!open)
			to_chat(user, SPAN_WARNING("You must remove the panel first!"))
			return TRUE
		var/obj/item/stack/cable_coil/C = W
		if(C.amount < 4)
			to_chat(user, SPAN_WARNING("Not enough cable! (Requires four pieces)"))
			return TRUE
		add_fingerprint(user)
		to_chat(user, SPAN_NOTICE("You begin bypassing the access system... (This may take a while)"))
		if(!do_after(user, 10 SECONDS, src, bonus_percentage = 25))
			return TRUE
		if(C.use(4))
			hacked = TRUE
			locked = FALSE
			update_icon()
		return TRUE
	if(isWirecutter(W) && hacked)
		add_fingerprint(user)
		to_chat(user, SPAN_NOTICE("You begin removing the bypass wires... (This may take a while)"))
		if(!do_after(user, 5 SECONDS, src, bonus_percentage = 25))
			return TRUE
		hacked = FALSE
		update_icon()
		return TRUE
	return ..()

/obj/machinery/atmospherics/trinary/retrofilter/emag_act(remaining_charges, mob/user, emag_source)
	if(emagged)
		return FALSE
	emagged = TRUE
	if(user)
		add_fingerprint(user)
		visible_message(SPAN_ALERT("\The [user] has shorted out \the [src] with an electromagnetic card!"))
	update_icon()
	return TRUE

/obj/machinery/atmospherics/trinary/retrofilter/proc/demag(mob/user)
	if(!emagged)
		return FALSE
	if(user)
		to_chat(user, SPAN_NOTICE("You repair \the [src]'s wiring!"))
	emagged = FALSE
	update_icon()
	return TRUE

/obj/machinery/atmospherics/trinary/retrofilter/power_change()
	..()
	update_icon()

/obj/machinery/atmospherics/trinary/retrofilter/Process()
	last_power_draw = 0
	last_flow_rate = 0

	if(stat & (NOPOWER|BROKEN))
		return
	if(!air3)
		return

	var/output_starting_pressure = air2.return_pressure()

	if(output_starting_pressure >= target_pressure)
		return TRUE

	var/pressure_delta = target_pressure - output_starting_pressure
	var/transfer_moles = 0

	if(air1.temperature)
		transfer_moles = (pressure_delta * air3.volume) / (air1.temperature * R_IDEAL_GAS_EQUATION)

	if(transfer_moles > 0)
		var/datum/gas_mixture/removed = air1.remove_ratio(transfer_ratio)
		if(removed)
			var/datum/gas_mixture/filtered_out = new /datum/gas_mixture
			filtered_out.volume = removed.volume
			if(air1.temperature)
				filtered_out.temperature = air1.temperature

			var/list/modes_to_gas = list()
			if(filter_mode & MODE_PLASMA)
				modes_to_gas += GAS_PHORON
			if(filter_mode & MODE_OXYGEN)
				modes_to_gas += GAS_OXYGEN
			if(filter_mode & MODE_NITROGEN)
				modes_to_gas += GAS_NITROGEN
			if(filter_mode & MODE_CO2)
				modes_to_gas += GAS_CO2

			for(var/gas_id in modes_to_gas)
				var/amount = removed.gas[gas_id]
				if(amount)
					filtered_out.gas[gas_id] = amount
					removed.gas[gas_id] = 0

			removed.update_values()
			filtered_out.update_values()
			air2.merge(filtered_out)
			air3.merge(removed)

	if(network1)
		network1.update = TRUE
	if(network2)
		network2.update = TRUE
	if(network3)
		network3.update = TRUE

	return TRUE

#undef MODE_OXYGEN
#undef MODE_NITROGEN
#undef MODE_CO2
#undef MODE_PLASMA
