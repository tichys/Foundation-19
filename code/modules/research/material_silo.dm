/obj/machinery/r_n_d/material_silo
	name = "material silo"
	desc = "A centralized material store shared by linked research fabricators."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "server"
	base_type = /obj/machinery/r_n_d/material_silo
	construct_state = /decl/machine_construction/default/panel_closed
	idle_power_usage = 30
	var/max_material_storage = 400000

/obj/machinery/r_n_d/material_silo/New()
	materials = list(
		MATERIAL_STEEL = 0,
		MATERIAL_PLASTEEL = 0,
		MATERIAL_ALUMINIUM = 0,
		MATERIAL_PLASTIC = 0,
		MATERIAL_GLASS = 0,
		MATERIAL_GOLD = 0,
		MATERIAL_SILVER = 0,
		MATERIAL_DIAMOND = 0,
		MATERIAL_PHORON = 0,
		MATERIAL_URANIUM = 0
	)
	..()

/obj/machinery/r_n_d/material_silo/proc/get_material_amount(material_name)
	return materials[material_name] || 0

/obj/machinery/r_n_d/material_silo/proc/has_material(material_name, amount)
	return get_material_amount(material_name) >= amount

/obj/machinery/r_n_d/material_silo/proc/add_material(material_name, amount)
	if(amount <= 0)
		return 0
	var/accepted = min(amount, max_material_storage - TotalMaterials())
	if(accepted <= 0)
		return 0
	materials[material_name] = get_material_amount(material_name) + accepted
	return accepted

/obj/machinery/r_n_d/material_silo/proc/remove_material(material_name, amount)
	if(amount <= 0)
		return TRUE
	if(!has_material(material_name, amount))
		return FALSE
	materials[material_name] -= amount
	return TRUE

/obj/machinery/r_n_d/material_silo/interface_interact(mob/user)
	. = TRUE
	if(!Adjacent(user) || (stat & (BROKEN | NOPOWER)))
		return
	var/list/stored = list()
	for(var/M in materials)
		if(materials[M] >= SHEET_MATERIAL_AMOUNT)
			stored += M
	if(!length(stored))
		to_chat(user, SPAN_NOTICE("\The [src] is empty."))
		return
	var/choice = input(user, "Select a material to eject.", "Material Silo") as null|anything in stored
	if(!choice || !Adjacent(user))
		return
	var/material/material = SSmaterials.get_material_by_name(choice)
	var/sheet_units = material ? material.units_per_sheet : SHEET_MATERIAL_AMOUNT
	var/max_sheets = round(materials[choice] / sheet_units)
	var/amount = input(user, "How many sheets?", "Material Silo", min(10, max_sheets)) as num|null
	if(!amount || !Adjacent(user))
		return
	eject(choice, amount)

/obj/machinery/r_n_d/material_silo/attackby(obj/item/O, mob/user)
	if(component_attackby(O, user))
		return TRUE
	if(panel_open)
		to_chat(user, SPAN_NOTICE("You can't load \the [src] while it's opened."))
		return TRUE
	if(!istype(O, /obj/item/stack/material))
		return ..()
	if(stat & (BROKEN | NOPOWER))
		return TRUE
	var/obj/item/stack/material/stack = O
	if(TotalMaterials() + SHEET_MATERIAL_AMOUNT > max_material_storage)
		to_chat(user, SPAN_NOTICE("\The [src] is full."))
		return TRUE
	var/amount = min(stack.get_amount(), round((max_material_storage - TotalMaterials()) / SHEET_MATERIAL_AMOUNT))
	if(amount < 1)
		to_chat(user, SPAN_NOTICE("\The [src] is full."))
		return TRUE
	use_power_oneoff(max(1000, SHEET_MATERIAL_AMOUNT * amount / 10))
	if(do_after(user, 1 SECOND, src, bonus_percentage = 100) && stack.use(amount))
		materials[stack.material.name] = get_material_amount(stack.material.name) + amount * SHEET_MATERIAL_AMOUNT
		to_chat(user, SPAN_NOTICE("You add [amount] sheet\s of [stack.material.name] to \the [src]."))
	return TRUE

/obj/machinery/r_n_d/material_silo/examine(mob/user, distance, infix = "", suffix = "")
	. = ..()
	var/list/stored = list()
	for(var/M in materials)
		if(materials[M] >= SHEET_MATERIAL_AMOUNT)
			var/material/material = SSmaterials.get_material_by_name(M)
			var/units = material ? material.units_per_sheet : SHEET_MATERIAL_AMOUNT
			stored += "[round(materials[M] / units)] [M]"
	if(length(stored))
		. += SPAN_NOTICE("It contains [english_list(stored)].")
	else
		. += SPAN_NOTICE("It is empty.")

/obj/machinery/r_n_d/material_silo/state_transition(decl/machine_construction/default/new_state)
	. = ..()
	if(istype(new_state) && linked_console)
		linked_console.linked_silo = null
		linked_console = null
