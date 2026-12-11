/obj/machinery/power/smes/portable
	name = "portable SMES bank"
	desc = "A movable superconducting magnetic energy storage bank. Anchor it on a powered cable with a wrench to charge or discharge."
	anchored = FALSE
	should_be_mapped = 1
	uncreated_component_parts = null

/obj/machinery/power/smes/portable/Initialize()
	. = ..()
	connect_to_network()

/obj/machinery/power/smes/portable/populate_parts()
	return

/obj/machinery/power/smes/portable/Process()
	if(stat & BROKEN)
		return
	if(!anchored || !powernet)
		inputting = 0
		outputting = 0
		if(last_chrg != 0 || last_onln != 0)
			update_icon()
			last_chrg = 0
			last_onln = 0
		return

	input_available = 0
	if(input_attempt && charge < capacity)
		var/to_input = min((capacity - charge) / CELLRATE, input_level)
		var/drawn = powernet.draw_power(to_input)
		if(drawn)
			add_charge(drawn)
			input_available = drawn
			inputting = (drawn >= to_input) ? 2 : 1
		else
			inputting = 0
	else
		inputting = 0

	output_used = 0
	if(output_attempt && charge > 0)
		output_used = min(charge / CELLRATE, output_level)
		remove_charge(output_used)
		add_avail(output_used)
		outputting = 2
	else
		outputting = 1

	if(last_disp != chargedisplay() || last_chrg != inputting || last_onln != outputting)
		update_icon()
	last_disp = chargedisplay()
	last_chrg = inputting
	last_onln = outputting

/obj/machinery/power/smes/portable/attackby(obj/item/W, mob/user)
	if(isWrench(W))
		if(anchored)
			disconnect_from_network()
			anchored = FALSE
			to_chat(user, SPAN_NOTICE("You unsecure \the [src] from the floor."))
		else
			anchored = TRUE
			connect_to_network()
			to_chat(user, SPAN_NOTICE("You secure \the [src] to the floor."))
		update_icon()
		return TRUE
	return ..()

/obj/item/stock_parts/circuitboard/portable_smes
	name = T_BOARD("portable SMES bank")
	build_path = /obj/machinery/power/smes/portable
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 4, TECH_POWER = 4)
	req_components = list(
		/obj/item/stock_parts/capacitor = 1
	)
