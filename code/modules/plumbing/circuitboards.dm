/obj/item/stock_parts/circuitboard/reagent_pipe
	name = T_BOARD("reagent pipe")
	build_path = /obj/machinery/plumbing
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 1)
	req_components = list(
		/obj/item/stock_parts/matter_bin = 1
	)

/obj/item/stock_parts/circuitboard/reagent_pump
	name = T_BOARD("reagent pump")
	build_path = /obj/machinery/plumbing/reagent_pump
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 2, TECH_POWER = 1)
	req_components = list(
		/obj/item/stock_parts/manipulator = 1,
		/obj/item/stock_parts/capacitor = 1
	)

/obj/item/stock_parts/circuitboard/reagent_drain
	name = T_BOARD("reagent drain")
	build_path = /obj/machinery/plumbing/reagent_drain
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 2)
	req_components = list(
		/obj/item/stock_parts/manipulator = 1,
		/obj/item/stock_parts/matter_bin = 1
	)

/obj/item/stock_parts/circuitboard/reaction_chamber
	name = T_BOARD("reaction chamber")
	build_path = /obj/machinery/plumbing/reaction_chamber
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 2, TECH_MATERIAL = 1)
	req_components = list(
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stock_parts/capacitor = 1
	)
