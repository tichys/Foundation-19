/obj/machinery/power/tesla_coil
	name = "tesla coil"
	desc = "A resonant coil that converts tesla arcs into usable power."
	icon = 'icons/obj/tesla_engine/tesla_coil.dmi'
	icon_state = "coil"
	anchored = FALSE
	density = TRUE
	use_power = POWER_USE_OFF
	construct_state = /decl/machine_construction/default/panel_closed
	base_type = /obj/machinery/power/tesla_coil
	machine_name = "tesla coil"
	machine_desc = "Resonates with tesla arcs to generate electrical power."

	var/power_loss = 2
	var/input_power_multiplier = 1

/obj/machinery/power/tesla_coil/Initialize()
	. = ..()
	connect_to_network()

/obj/machinery/power/tesla_coil/on_update_icon()
	cut_overlays()
	if(anchored)
		add_overlay("[icon_state]+bolts")
		add_overlay("[icon_state]+lights")

/obj/machinery/power/tesla_coil/RefreshParts()
	..()
	var/power_multiplier = 0
	for(var/obj/item/stock_parts/capacitor/C in component_parts)
		power_multiplier += C.rating
	input_power_multiplier = max(1, power_multiplier)

/obj/machinery/power/tesla_coil/attackby(obj/item/W, mob/user)
	if(isWrench(W))
		anchored = !anchored
		playsound(src.loc, 'sounds/items/Ratchet.ogg', 75, 1)
		to_chat(user, SPAN_NOTICE("You [anchored ? "fasten" : "unfasten"] \the [src] to the flooring."))
		on_update_icon()
		if(anchored)
			connect_to_network()
		else
			disconnect_from_network()
		return TRUE
	return ..()

/obj/machinery/power/tesla_coil/tesla_act(power, melt = FALSE)
	if(anchored && !being_shocked)
		being_shocked = TRUE
		var/power_produced = powernet ? power / power_loss : power
		add_avail(power_produced * input_power_multiplier)
		flick("coilhit", src)
		playsound(src.loc, 'sounds/magic/LightningShock.ogg', 100, 1, extrarange = 5)
		addtimer(CALLBACK(src, PROC_REF(reset_shocked)), 10)
	else
		..()

/obj/machinery/power/grounding_rod
	name = "grounding rod"
	desc = "Safely dissipates tesla arcs to protect nearby equipment."
	icon = 'icons/obj/tesla_engine/tesla_coil.dmi'
	icon_state = "grounding_rod"
	anchored = FALSE
	density = TRUE
	use_power = POWER_USE_OFF
	construct_state = /decl/machine_construction/default/panel_closed
	base_type = /obj/machinery/power/grounding_rod
	machine_name = "grounding rod"
	machine_desc = "Bleeds off tesla arcs harmlessly."

/obj/machinery/power/grounding_rod/on_update_icon()
	cut_overlays()
	if(anchored)
		add_overlay("[icon_state]+bolts")
		add_overlay("[icon_state]+lights")

/obj/machinery/power/grounding_rod/attackby(obj/item/W, mob/user)
	if(isWrench(W))
		anchored = !anchored
		playsound(src.loc, 'sounds/items/Ratchet.ogg', 75, 1)
		to_chat(user, SPAN_NOTICE("You [anchored ? "fasten" : "unfasten"] \the [src] to the flooring."))
		on_update_icon()
		return TRUE
	return ..()

/obj/machinery/power/grounding_rod/tesla_act(power, melt = FALSE)
	flick("coil_shock_1", src)

/obj/item/stock_parts/circuitboard/tesla_coil
	name = T_BOARD("tesla coil")
	build_path = /obj/machinery/power/tesla_coil
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 2, TECH_MAGNET = 2)
	req_components = list(/obj/item/stock_parts/capacitor = 1)

/obj/item/stock_parts/circuitboard/grounding_rod
	name = T_BOARD("grounding rod")
	build_path = /obj/machinery/power/grounding_rod
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 2, TECH_MAGNET = 1)
	req_components = list(/obj/item/stock_parts/capacitor = 1)
