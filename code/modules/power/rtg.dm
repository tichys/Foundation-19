/obj/machinery/power/rtg
	name = "radioisotope thermoelectric generator"
	desc = "A simple nuclear power generator, used in small outposts to reliably provide power for decades."
	icon = 'icons/obj/power.dmi'
	icon_state = "portgen0"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	construct_state = /decl/machine_construction/default/panel_closed
	base_type = /obj/machinery/power/rtg
	machine_name = "radioisotope thermoelectric generator"
	machine_desc = "A simple, long-lived nuclear generator that steadily trickles power into a connected grid."

	var/power_gen = 4000

/obj/machinery/power/rtg/Initialize()
	. = ..()
	connect_to_network()

/obj/machinery/power/rtg/Process()
	..()
	add_avail(power_gen)

/obj/machinery/power/rtg/RefreshParts()
	..()
	var/part_level = 0
	for(var/obj/item/stock_parts/SP in component_parts)
		part_level += SP.rating
	power_gen = initial(power_gen) * max(1, part_level)

/obj/machinery/power/rtg/advanced
	desc = "An advanced RTG capable of moderating isotope decay, increasing power output by consuming phoron-laced fuel."
	power_gen = 5000

/obj/item/stock_parts/circuitboard/rtg
	name = T_BOARD("radioisotope thermoelectric generator")
	build_path = /obj/machinery/power/rtg
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 3)
	req_components = list(
		/obj/item/stack/cable_coil = 5,
		/obj/item/stock_parts/capacitor = 1,
		/obj/item/stack/material/uranium = 10
	)

/obj/item/stock_parts/circuitboard/rtg/advanced
	name = T_BOARD("advanced radioisotope thermoelectric generator")
	build_path = /obj/machinery/power/rtg/advanced
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 3)
	req_components = list(
		/obj/item/stack/cable_coil = 5,
		/obj/item/stock_parts/capacitor = 1,
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stack/material/uranium = 10,
		/obj/item/stack/material/phoron = 5
	)
