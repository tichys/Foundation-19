/obj/machinery/appliance/cooker/oven
	name = "oven"
	desc = "Cookies are ready, dear."
	icon_state = "ovenopen"
	cook_type = "baked"
	appliancetype = OVEN
	food_color = "#a34719"
	can_burn_food = TRUE
	active_power_usage = 6000
	heating_power = 6000
	//Based on a double deck electric convection oven
	resistance = 10000 // Approx. 4 minutes.
	idle_power_usage = 2000
	//uses ~30% power to stay warm
	optimal_power = 1.2
	light_x = 2
	max_contents = 5
	construct_state = /decl/machine_construction/default/panel_closed/appliance
	var/open = FALSE // Start closed so people don't heat up ovens with the door open
	///Looping sound for the oven
	var/datum/looping_sound/oven/oven_loop
	///Open door icon_state
	var/door_open = "ovenopen"
	///Closed door icon_state
	var/door_closed = "ovenclosed"
	var/door_open_overlay = "ovenopen_on"
	var/door_closed_overlay = "ovenclosed_on"

	starts_with = list(
		/obj/item/reagent_containers/cooking_container/oven,
		/obj/item/reagent_containers/cooking_container/oven,
		/obj/item/reagent_containers/cooking_container/oven,
		/obj/item/reagent_containers/cooking_container/oven,
		/obj/item/reagent_containers/cooking_container/oven
	)

	output_options = list(
		"Pizza" = /obj/item/reagent_containers/food/snacks/variable/pizza,
		"Bread" = /obj/item/reagent_containers/food/snacks/variable/bread,
		"Pie" = /obj/item/reagent_containers/food/snacks/variable/pie,
		"Cake" = /obj/item/reagent_containers/food/snacks/variable/cake,
		"Hot Pocket" = /obj/item/reagent_containers/food/snacks/variable/pocket,
		"Kebab" = /obj/item/reagent_containers/food/snacks/variable/kebab,
		"Waffles" = /obj/item/reagent_containers/food/snacks/variable/waffles,
		"Cookie" = /obj/item/reagent_containers/food/snacks/variable/cookie,
		"Donut" = /obj/item/reagent_containers/food/snacks/variable/donut,
		"Macaron" = /obj/item/reagent_containers/food/snacks/variable/macaron,
	)

/obj/machinery/appliance/cooker/oven/examine(mob/user, distance)
	// F19 examine returns TRUE, not a list -- to_chat convention.
	. = ..()
	if (distance <= 1)
		to_chat(user, "Alt-click to open or close the oven door.")

/obj/machinery/appliance/cooker/oven/Initialize()
	. = ..()
	oven_loop = new(src)

/obj/machinery/appliance/cooker/oven/Destroy()
	QDEL_NULL(oven_loop)
	. = ..()

/obj/machinery/appliance/cooker/oven/on_update_icon()
	// Base handles overlay clearing and the power light; door state goes on top.
	..()
	update_baking_audio()
	if(!open)
		icon_state = door_closed
		if(!stat)
			var/image/ovenclosed_on = image('icons/obj/cooking/cooking_machines.dmi', door_closed_overlay)
			ovenclosed_on.plane = EFFECTS_ABOVE_LIGHTING_PLANE
			add_overlay(ovenclosed_on)
	else
		icon_state = door_open
		if(!stat)
			var/image/ovenopen_on = image('icons/obj/cooking/cooking_machines.dmi', door_open_overlay)
			ovenopen_on.plane = EFFECTS_ABOVE_LIGHTING_PLANE
			add_overlay(ovenopen_on)

/obj/machinery/appliance/cooker/oven/AltClick(mob/user)
	try_toggle_door(user)
	user.setClickCooldown(CLICK_CD_ATTACK)

/obj/machinery/appliance/cooker/oven/verb/toggle_door()
	set src in oview(1)
	set category = "Object"
	set name = "Open/close oven door"

	try_toggle_door(usr)

/obj/machinery/appliance/cooker/oven/proc/try_toggle_door(mob/user)
	var/error = use_check_and_message(user, 0, src)
	if (error)
		to_chat(user, SPAN_WARNING(error))
		return
	open = !open
	loss = (heating_power / resistance) * (0.5 + open)
	//When the oven door is opened, oven slowly loses heat
	if(open)
		playsound(src, 'sounds/machines/oven/oven_close.ogg', 75, TRUE)
	else
		playsound(src, 'sounds/machines/oven/oven_open.ogg', 75, TRUE)
	update_icon()

/obj/machinery/appliance/cooker/oven/proc/update_baking_audio()
	if(!oven_loop)
		return
	if(use_power)
		oven_loop.start()
	else
		oven_loop.stop()

/obj/machinery/appliance/cooker/oven/proc/manip(obj/item/I)
	// check if someone's trying to manipulate the machine

	return isCrowbar(I) || isScrewdriver(I) || istype(I, /obj/item/storage/part_replacer) || istype(I, /obj/item/stock_parts)

/obj/machinery/appliance/cooker/oven/can_insert(obj/item/I, mob/user)
	if (!open && !manip(I, user))
		to_chat(user, SPAN_WARNING("You can't put anything in while the door is closed!"))
		return FALSE

	else
		return ..()

/obj/machinery/appliance/cooker/oven/can_remove_items(mob/user)
	if (!open)
		to_chat(user, SPAN_WARNING("You can't take anything out while the door is closed!"))
		return FALSE
	return ..()

//Oven has lots of recipes and combine options. The chance for interference is high, so
//If a combine target is set the oven will do it instead of checking recipes
/obj/machinery/appliance/cooker/oven/finish_cooking(datum/cooking_item/CI)
	if(CI.combine_target)
		visible_message("<b>[src]</b> pings!")
		combination_cook(CI)
		apply_cooking_skill(CI)
		return
	..()

/obj/machinery/appliance/cooker/oven/small
	name = "compact oven"
	desc = "A lightweight, small oven. Doesn't hold much, but it cooks just fine."
	density = FALSE

	max_contents = 2
	icon_state = "small_ovenopen"
	door_open = "small_ovenopen"
	door_closed = "small_ovenclosed"
	door_open_overlay = "small_ovenopen_on"
	door_closed_overlay = "small_ovenclosed_on"
