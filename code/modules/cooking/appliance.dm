// Root type for cooking machines. See following files for specific implementations.

/decl/machine_construction/default/panel_closed/appliance
	cannot_print = TRUE

/obj/machinery/appliance
	name = "cooker"
	icon = 'icons/obj/cooking/cooking_machines.dmi'
	var/appliancetype = 0
	density = TRUE
	anchored = TRUE

	use_power = POWER_USE_OFF
	idle_power_usage = 5			// Power used when turned on, but not processing anything
	active_power_usage = 1000		// Power used when turned on and actively cooking something

	maximum_component_parts = list(/obj/item/stock_parts = 20)
	construct_state = /decl/machine_construction/default/panel_closed/appliance
	init_flags = INIT_MACHINERY_PROCESS_SELF

	var/cooking_power = 0			// Effectiveness/speed at cooking
	var/cooking_coeff = 0			// Part-based cooking power multiplier
	var/heating_power = 1000		// Effectiveness at heating up; not used for mixers, should be equal to active_power_usage
	var/max_contents = 1			// Maximum number of things this appliance can simultaneously cook
	var/on_icon						// Icon state used when cooking.
	var/off_icon					// Icon state used when not cooking.
	var/cooking						// Whether or not the machine is currently operating.
	var/cook_type					// A string value used to track what kind of food this machine makes.
	var/can_cook_mobs				// Whether or not this machine accepts grabbed mobs.
	var/mobdamagetype = DAMAGE_BRUTE		// Burn damage for cooking appliances, brute for cereal/candy
	var/food_color					// Colour of resulting food item.
	var/cooked_sound = 'sounds/machines/ding.ogg'				// Sound played when cooking completes.
	var/can_burn_food				// Can the object burn food that is left inside?
	var/burn_chance = 10			// How likely is the food to burn?
	var/list/cooking_objs = list()	// List of things being cooked
	var/particles/particle_holder
	var/particle_type = /particles/cooking_smoke
	var/smoke_percent = 0

	// If the machine has multiple output modes, define them here.
	var/selected_option
	var/list/output_options = list()
	var/finish_verb = "pings!"
	var/place_verb = "into"
	var/combine_first = FALSE//If 1, this appliance will do combination cooking before checking recipes

/obj/machinery/appliance/examine(mob/user, distance)
	// F19 examine returns TRUE, not a list -- appending to . would runtime.
	// Output via to_chat per F19 convention.
	. = ..()
	if (distance <= 1)
		to_chat(user, "Control-click this to change its temperature.")
		var/list/contents_text = list_contents(user)
		if (islist(contents_text))
			to_chat(user, jointext(contents_text, "<br>"))
		else if (contents_text)
			to_chat(user, contents_text)

/obj/machinery/appliance/Initialize()
	. = ..()
	if (length(output_options))
		verbs += /obj/machinery/appliance/proc/choose_output
	if (powered())
		stat &= ~NOPOWER
	else
		stat |= NOPOWER
	particle_holder = new particle_type

/obj/machinery/appliance/Destroy()
	for (var/a in cooking_objs)
		var/datum/cooking_item/CI = a
		qdel(CI.container)//Food is fragile, it probably doesnt survive the destruction of the machine
		cooking_objs -= CI
		qdel(CI)
	. = ..()

/obj/machinery/appliance/proc/list_contents(mob/user)
	. = list()
	if (isemptylist(cooking_objs))
		. = SPAN_NOTICE("It is empty.")
		return
	. = "Contains...<ul>"
	for (var/datum/cooking_item/CI in cooking_objs)
		. += "<li>\a [CI.container.label(null, CI.combine_target)], [report_progress(CI)]</li>"
	. += "</ul>"

/obj/machinery/appliance/proc/report_progress(datum/cooking_item/CI)
	if (!CI || !CI.max_cookwork)
		return null

	if (!CI.cookwork)
		return "it is cold."
	var/progress = CI.cookwork / CI.max_cookwork
	var/half_overcook = (CI.overcook_mult - 1)*0.5
	switch (progress)
		if (0 to 0.25)
			return "it's barely started cooking."
		if (0.25 to 0.75)
			return SPAN_NOTICE("it's cooking away nicely.")
		if (0.75 to 1)
			return SPAN_NOTICE("<b>it's almost ready!</b>")
	if (progress < 1 + half_overcook)
		return SPAN_NOTICE("<b>it is done!</b>")
	if (progress < CI.overcook_mult)
		return SPAN_WARNING("it looks overcooked, get it out!")
	return SPAN_DANGER("it is burning!")

/obj/machinery/appliance/proc/get_cooking_item_from_container(obj/item/reagent_containers/cooking_container/CC)
	for (var/C in cooking_objs)
		var/datum/cooking_item/CI = C
		if (CI.container == CC)
			return CI

/obj/machinery/appliance/on_update_icon()
	// Machines that draw their own body state (oven doors, etc.) leave
	// on_icon/off_icon unset; don't clobber what they set.
	if (on_icon && off_icon)
		if (!stat && length(cooking_objs))
			icon_state = on_icon
		else
			icon_state = off_icon

/obj/machinery/appliance/proc/attempt_toggle_power(mob/user, ranged = FALSE)
	var/error = use_check_and_message(user, issilicon(user) ? USE_ALLOW_NON_ADJACENT : 0, src)
	if (error)
		to_chat(user, SPAN_WARNING(error))
		return

	stat ^= POWEROFF // Toggles power
	update_use_power(stat & POWEROFF ? POWER_USE_OFF : POWER_USE_ACTIVE)
	if (user)
		user.visible_message("[user] turns [src] [use_power ? "on" : "off"].", "You turn [use_power ? "on" : "off"] [src].")
	playsound(src, 'sounds/machines/click.ogg', 40, 1)
	update_icon()

/obj/machinery/appliance/AICtrlClick(mob/user)
	attempt_toggle_power(user)

/obj/machinery/appliance/proc/choose_output()
	set src in view()
	set name = "Choose Output"
	set category = "Object"

	var/error = use_check_and_message(usr, issilicon(usr) ? USE_ALLOW_NON_ADJACENT : 0, src)
	if (error)
		to_chat(usr, SPAN_WARNING(error))
		return
	if (isemptylist(output_options))
		return
	var/choice = tgui_input_list(usr, "What specific food do you wish to make with [src]?", "Choose Output", output_options + "Default")
	if (!choice)
		return
	selected_option = (choice == "Default") ? null : choice
	to_chat(usr, SPAN_NOTICE("You decide to make [choice == "Default" ? "nothing specific" : choice] with [src]."))

//Handles all validity checking and error messages for inserting things
/obj/machinery/appliance/proc/can_insert(obj/item/I, mob/user)
	// We are trying to cook a grabbed mob.
	var/obj/item/grab/G = I
	if (istype(G))
		if (!can_cook_mobs)
			to_chat(user, SPAN_WARNING("That's not going to fit."))
			return CANNOT_INSERT

		if (!isliving(G.affecting))
			to_chat(user, SPAN_WARNING("You can't cook that."))
			return CANNOT_INSERT

		return INSERT_GRABBED

	if (!has_space(I))
		to_chat(user, SPAN_WARNING("There's no room in [src] for that!"))
		return CANNOT_INSERT

	if (istype(I, /obj/item/reagent_containers/cooking_container))
		var/obj/item/reagent_containers/cooking_container/CC = I
		if (CC.appliancetype & appliancetype)
			return CAN_INSERT

	// We're trying to cook something else. Check if it's valid.
	var/obj/item/reagent_containers/food/snacks/check = I
	if (istype(check) && LAZYISIN(cook_type, check.cooked))
		to_chat(user, SPAN_WARNING("[check] has already been [cook_type]."))
		return CANNOT_INSERT
	else if (istype(I, /obj/item/reagent_containers/glass))
		to_chat(user, SPAN_WARNING("That would probably break [I]."))
		return CANNOT_INSERT
	else if (isCrowbar(I) || isScrewdriver(I) || istype(I, /obj/item/storage/part_replacer))
		return CANNOT_INSERT
	else if (!istype(check) && !istype(I, /obj/item/holder))
		to_chat(user, SPAN_WARNING("That's not edible."))
		return CANNOT_INSERT
	return CAN_INSERT

//This function is overridden by cookers that do stuff with containers
/obj/machinery/appliance/proc/has_space(obj/item/I)
	if (length(cooking_objs) >= max_contents)
		return FALSE
	return TRUE

/obj/machinery/appliance/attackby(obj/item/attacking_item, mob/user)
	var/result = can_insert(attacking_item, user)
	if (result == CANNOT_INSERT)
		return ..()

	if (result == INSERT_GRABBED)
		var/obj/item/grab/G = attacking_item
		if (G && istype(G) && G.affecting)
			cook_mob(G.affecting, user)
			return

	//From here we can start cooking food
	add_content(attacking_item, user)
	update_icon()

//Override for container mechanics
/obj/machinery/appliance/proc/add_content(obj/item/I, mob/user)
	if (!user.unEquip(I))
		return

	var/datum/cooking_item/CI = has_space(I)
	if (istype(I, /obj/item/reagent_containers/cooking_container) && CI)
		var/obj/item/reagent_containers/cooking_container/CC = I
		CI = new /datum/cooking_item(CC)
		I.forceMove(src)
		cooking_objs.Add(CI)
		if (CC.check_contents() == CONTAINER_EMPTY)//If we're just putting an empty container in here, then dont start any processing.
			user.visible_message("<b>[user]</b> puts [I] [place_verb] [src].")
			playsound(src, 'sounds/items/drop/metal_pot.ogg', 50, 1)
			return
	else
		if (CI && istype(CI))
			I.forceMove(CI.container)
		else //Something went wrong
			return

	if (selected_option)
		CI.combine_target = selected_option

	// Whoever last added something to be cooked is considered the preparer of the resulting food.
	CI.cook_skill_level = user.get_skill_value(SKILL_COOKING)

	// We can actually start cooking now.
	user.visible_message("<b>[user]</b> puts [I] [place_verb] [src].")
	playsound(src, 'sounds/items/drop/metal_pot.ogg', 50, 1)
	if (selected_option || length(CI.container.contents) || select_cooking_recipe(CI.container, appliance = CI.container.appliancetype)) // we're doing combo cooking, we're not just heating reagents, OR we have a valid reagent-only recipe
		// this is to stop reagents from burning when you're heating stuff
		get_cooking_work(CI)
		cooking = TRUE

	return CI

/obj/machinery/appliance/proc/get_cooking_work(datum/cooking_item/CI)
	for (var/obj/item/J in CI.container)
		oilwork(J, CI)

	for (var/datum/reagent/R in CI.container.reagents.reagent_list)
		if (istype(R, /datum/reagent/nutriment))
			CI.max_cookwork += R.volume * 2//Added reagents contribute less than those in food items due to granular form

			//Nonfat reagents will soak oil
			if (!istype(R, /datum/reagent/nutriment/triglyceride))
				CI.max_oil += R.volume * 0.25
		else
			CI.max_cookwork += R.volume
			CI.max_oil += R.volume * 0.10

	//Rescaling cooking work to avoid insanely long times for large things
	var/brackets = CI.max_cookwork / 4
	CI.max_cookwork = 4 * (1 - 0.95**brackets)/0.05

//Just a helper to save code duplication in the above
/obj/machinery/appliance/proc/oilwork(obj/item/I, datum/cooking_item/CI)
	var/obj/item/reagent_containers/food/snacks/S = I
	var/work = 0
	if (istype(S) && S.reagents)
		for (var/datum/reagent/R in S.reagents.reagent_list)
			if (istype(R, /datum/reagent/nutriment))
				work += R.volume * 3//Core nutrients contribute much more than peripheral chemicals

				//Nonfat reagents will soak oil
				if (!istype(R, /datum/reagent/nutriment/triglyceride))
					CI.max_oil += R.volume * 0.35
			else
				work += R.volume
				CI.max_oil += R.volume * 0.15

	else if (istype(I, /obj/item/holder))
		var/obj/item/holder/H = I
		var/mob/living/contained = locate(/mob/living) in H.contents
		if (contained)
			work += (contained.mob_size * contained.mob_size * 2) + 2

	// Solid food with no reagents (a raw meatball has none) would otherwise
	// contribute zero cookwork, so the appliance never accumulates progress and
	// the item never finishes cooking. Give reagent-less snacks a base.
	if (istype(S) && work <= 0)
		work = 3

	CI.max_cookwork += work

//Called every tick while we're cooking something
/obj/machinery/appliance/proc/do_cooking_tick(datum/cooking_item/CI)
	if (!CI.max_cookwork)
		return FALSE

	var/was_done = (CI.cookwork >= CI.max_cookwork)

	CI.cookwork += cooking_power

	if (!was_done && CI.cookwork >= CI.max_cookwork)
		//If cookwork has gone from above to below 0, then this item finished cooking
		finish_cooking(CI)

	else if (can_burn_food && !CI.burned && CI.cookwork > CI.max_cookwork * CI.overcook_mult)
		burn_food(CI)

	// Gotta hurt.
	for (var/obj/item/holder/H in CI.container.contents)
		var/mob/living/M = locate(/mob/living) in H.contents
		if (M)
			M.apply_damage(rand(1,3), mobdamagetype, BP_CHEST)

	return TRUE

/obj/machinery/appliance/proc/get_smoke_percent()
	if (can_burn_food == FALSE)
		return 0
	var/closest_to_burn = 0
	for (var/datum/cooking_item/i in cooking_objs)
		if (i.burned || !i.max_cookwork)
			continue
		var/progress = i.cookwork / i.max_cookwork
		var/half_overcook = (i.overcook_mult - 1)*0.5
		var/normalized_burn = (progress - half_overcook)/(i.overcook_mult - half_overcook)
		if (progress < 1 + half_overcook)
			continue
		if (normalized_burn > closest_to_burn)
			closest_to_burn = normalized_burn
	return closest_to_burn

/obj/machinery/appliance/proc/adjust_smoke()
	smoke_percent = get_smoke_percent()
	particle_holder.spawning = 3 * smoke_percent
	if (smoke_percent > 0)
		particles = particle_holder
	else
		particles = null

/obj/machinery/appliance/Process()
	if (cooking_power > 0 && cooking)
		for (var/i in cooking_objs)
			do_cooking_tick(i)
	if (can_burn_food)
		adjust_smoke()

/obj/machinery/appliance/proc/finish_cooking(datum/cooking_item/CI)
	if (finish_verb)
		audible_message(SPAN_NOTICE("<b>[src]</b> [finish_verb]"))
	if (cooked_sound)
		playsound(get_turf(src), cooked_sound, 50, 1)
	//Check recipes first, a valid recipe overrides other options
	var/datum/cooking_recipe/recipe = null
	var/atom/C = null
	var/appliance
	if (CI.container && CI.container.appliancetype)
		C = CI.container
		appliance = CI.container.appliancetype
	else if (appliancetype)
		C = src
		appliance = appliancetype
	if (appliance)
		recipe = select_cooking_recipe(C, appliance = appliance)

	if (recipe)
		var/list/results = recipe.make_food(C, appliance)

		var/obj/temp = new /obj(src) //To prevent infinite loops, all results will be moved into a temporary location so they're not considered as inputs for other recipes

		for (var/atom/movable/AM in results)
			AM.forceMove(temp)

		//making multiple copies of a recipe from one container. For example, tons of fries
		while (select_cooking_recipe(C, appliance = appliance) == recipe)
			var/list/TR = list()
			TR += recipe.make_food(C, appliance)
			for (var/atom/movable/AM in TR) //Move results to buffer
				AM.forceMove(temp)
			results += TR

		for (var/r in results)
			var/obj/item/reagent_containers/food/snacks/R = r
			R.forceMove(C) //Move everything from the buffer back to the container
			LAZYDISTINCTADD(R.cooked, cook_type)

		QDEL_NULL(temp) //delete buffer object
		. = TRUE //None of the rest of this proc is relevant for recipe cooking

	else if (CI.combine_target)
		. = combination_cook(CI)

	else
		//Otherwise, we're just doing standard modification cooking. change a color + name
		for (var/obj/item/i in CI.container)
			modify_cook(i, CI)

	//Final step. Cook function just handles coated food for now.
	for (var/obj/item/reagent_containers/food/snacks/S in CI.container)
		S.cook()

	apply_cooking_skill(CI)

/// Applies the Cooking skill of whoever prepared the contents of a cooking item to all the finished food inside it.
/obj/machinery/appliance/proc/apply_cooking_skill(datum/cooking_item/CI)
	if (!CI?.container || !CI.cook_skill_level)
		return
	for (var/obj/item/reagent_containers/food/snacks/S in CI.container)
		apply_cooking_skill_to_food(S, CI.cook_skill_level)

/// Quality prefixes: skilled cooks visibly produce better food.
/proc/apply_cooking_skill_to_food(obj/item/reagent_containers/food/snacks/food, skill_level)
	if (!istype(food) || QDELETED(food) || istype(food, /obj/item/reagent_containers/food/snacks/badrecipe))
		return
	if (!skill_level || skill_level < SKILL_TRAINED)
		return
	var/food_quality = rand(1, 20) + 3 * skill_level
	var/prefix
	switch (food_quality)
		if (-INFINITY to 5)
			prefix = "bland "
		if (5 to 10)
			prefix = "passable "
		if (10 to 15)
			prefix = "well-prepared "
		if (15 to 20)
			prefix = "delicious "
		if (20 to INFINITY)
			prefix = "exquisite "
	if (!prefix)
		return
	if (food.quality_prefix && copytext(food.name, 1, length(food.quality_prefix) + 1) == food.quality_prefix)
		food.name = copytext(food.name, length(food.quality_prefix) + 1)
	food.quality_prefix = prefix
	food.name = prefix + food.name

//Combination cooking involves combining the names and reagents of ingredients into a predefined output object
//The ingredients represent flavours or fillings. EG: donut pizza, cheese bread
/obj/machinery/appliance/proc/combination_cook(datum/cooking_item/CI)
	if (!CI.combine_target)
		return
	var/cook_path = output_options[CI.combine_target]

	var/list/words = list()
	var/list/cooktypes = list()
	var/obj/reagent_buffer_host/buffer_host = new /obj/reagent_buffer_host(null)
	buffer_host.atom_flags |= ATOM_FLAG_NO_REACT
	buffer_host.create_reagents(1000)
	var/datum/reagents/buffer = buffer_host.reagents
	var/totalcolour

	for (var/obj/item/I in CI.container)
		var/obj/item/reagent_containers/food/snacks/S
		if (istype(I, /obj/item/holder))
			S = create_mob_food(I, CI)
		else if (istype(I, /obj/item/reagent_containers/food/snacks))
			S = I

		if (!S)
			continue

		words |= splittext(S.name, " ")
		cooktypes |= S.cooked

		if (S.reagents && S.reagents.total_volume > 0)
			if (S.filling_color)
				if (!totalcolour || !buffer.total_volume)
					totalcolour = S.filling_color
				else
					var/t = buffer.total_volume / (buffer.total_volume + S.reagents.total_volume)
					totalcolour = BlendRGB(totalcolour, S.filling_color, t)
					//Blend colours in order to find a good filling color

			S.reagents.trans_to_holder(buffer, S.reagents.total_volume)
		//Cleanup these empty husk ingredients now
		if (I)
			qdel(I)
		if (S)
			qdel(S)

	CI.container.reagents.trans_to_holder(buffer, CI.container.reagents.total_volume)

	var/obj/item/reagent_containers/food/snacks/variable/result = new cook_path(CI.container)
	buffer.trans_to(result, buffer.total_volume)

	//Filling overlay
	var/image/I = image(result.icon, "[result.icon_state]_filling")
	I.color = totalcolour
	result.add_overlay(I)
	result.filling_color = totalcolour

	//Set the name.
	words -= list("and", "the", "in", "is", "bar", "raw", "sticks", "boiled", "fried", "deep", "-o-", "warm", "two", "flavored")
	//Remove common connecting words and unsuitable ones from the list. Unsuitable words include those describing
	//the shape, cooked-ness/temperature or other state of an ingredient which doesn't apply to the finished product
	words.Remove(result.name)
	shuffle(words)
	var/num = 6 //Maximum number of words
	result.name = result.get_name_sans_prefix()
	while (num > 0)
		num--
		if (isemptylist(words))
			break
		//Add prefixes from the ingredients in a random order until we run out or hit limit
		result.name = "[pop(words)] [result.name]"

	//This proc sets the size of the output result
	result.update_prefix()

	QDEL_NULL(buffer_host)
	return result

//Helper proc for standard modification cooking
/obj/machinery/appliance/proc/modify_cook(obj/item/input, datum/cooking_item/CI)
	var/obj/item/reagent_containers/food/snacks/result
	if (istype(input, /obj/item/holder))
		result = create_mob_food(input, CI)
	else if (istype(input, /obj/item/reagent_containers/food/snacks))
		result = input
	else
		//Nonviable item
		return

	if (!result)
		return

	LAZYDISTINCTADD(result.cooked, cook_type)

	// Set icon and appearance.
	change_product_appearance(result, CI)

	// Update strings.
	change_product_strings(result, CI)

/obj/machinery/appliance/proc/burn_food(datum/cooking_item/CI)
	// You dun goofed.
	CI.burned = TRUE
	CI.container.clear()
	new /obj/item/reagent_containers/food/snacks/badrecipe(CI.container)

	// Produce nasty smoke.
	visible_message(SPAN_DANGER("[src] vomits a gout of rancid smoke!"))
	var/datum/effect/effect/system/smoke_spread/bad/smoke = new /datum/effect/effect/system/smoke_spread/bad
	smoke.attach(src)
	smoke.set_up(10, 0, get_turf(src))
	smoke.start()

/obj/machinery/appliance/CtrlClick(mob/user)
	var/error = use_check_and_message(user, 0, src)
	if (error)
		to_chat(user, SPAN_WARNING(error))
		return
	attempt_toggle_power(user)

/obj/machinery/appliance/attack_hand(mob/user)
	if (isemptylist(cooking_objs))
		return ..()
	if (removal_menu(user))
		return
	. = ..()

/obj/machinery/appliance/proc/removal_menu(mob/user)
	var/error = use_check_and_message(user, 0, src)
	if (error)
		to_chat(user, SPAN_WARNING(error))
		return FALSE
	if (!can_remove_items(user))
		return FALSE
	var/list/choices = list()
	var/list/menuoptions = list()
	for (var/a in cooking_objs)
		var/datum/cooking_item/CI = a
		if (CI.container)
			var/current_iteration_len = length(menuoptions) + 1
			menuoptions[CI.container.label(current_iteration_len)] = CI
			var/obj/item/icon_to_use = CI.container
			if (length(CI.container.contents) == 1)
				var/obj/item/I = locate() in CI.container.contents
				icon_to_use = I
			choices[CI.container.label(current_iteration_len)] = icon_to_use

	var/selection = show_radial_menu(user, src, choices, require_near = TRUE, no_repeat_close = TRUE)
	if (!selection)
		return TRUE
	var/datum/cooking_item/CI = menuoptions[selection]
	if (CI && CI.container && length(CI.container.contents) > 1)
		// Second-level menu: take one piece out of the container, or take
		// the whole container at once.
		var/list/item_choices = list()
		var/list/item_map = list()
		for (var/obj/item/I in CI.container.contents)
			var/key = "[I.name] [length(item_map) + 1]"
			item_choices[key] = I
			item_map[key] = I
		item_choices["Take whole [CI.container.shortname]"] = CI.container
		var/item_selection = show_radial_menu(user, src, item_choices, require_near = TRUE, no_repeat_close = TRUE)
		if (item_selection && item_map[item_selection])
			remove_single_item(CI, item_map[item_selection], user)
		else
			eject(CI, user)
	else
		eject(CI, user)
	update_icon()
	return TRUE

/// Takes one item out of a container that stays in the machine, scaling
/// the cooking progress to the remaining contents.
/obj/machinery/appliance/proc/remove_single_item(datum/cooking_item/CI, obj/item/I, mob/user)
	if (!I || !CI || !CI.container)
		return
	I.forceMove(get_turf(src))
	if (!user || !user.put_in_hands(I))
		I.forceMove(get_turf(src))
	user.visible_message("<b>[user]</b> takes [I] out of [src].")
	var/old_max = CI.max_cookwork
	var/old_work = CI.cookwork
	var/old_combine = CI.combine_target
	var/burned = CI.burned
	CI.reset()
	get_cooking_work(CI)
	CI.combine_target = old_combine
	CI.burned = burned
	if (CI.max_cookwork > 0 && old_max > 0)
		CI.cookwork = old_work * (CI.max_cookwork / old_max)

/obj/machinery/appliance/proc/can_remove_items(mob/user)
	return isnull(use_check_and_message(user, 0, src))

/obj/machinery/appliance/proc/eject(datum/cooking_item/CI, mob/user = null)
	var/obj/item/thing
	var/delete = TRUE
	var/status = CI.container.check_contents()
	var/obj/item/food_in_container = locate(/obj/item/reagent_containers/food/snacks) in CI.container
	if (status == CONTAINER_SINGLE || (food_in_container && length(CI.container.contents) == 1))//If there's only one object in a container then we extract that
		thing = food_in_container || locate(/obj/item) in CI.container
		delete = FALSE
	else//If the container is empty OR contains more than one thing, then we must extract the container
		thing = CI.container
		cooking_objs -= CI
	if (!user || !user.put_in_hands(thing))
		thing.forceMove(get_turf(src))

	if (delete)
		qdel(CI)
	else
		CI.reset()//reset instead of deleting if the container is left inside

/obj/machinery/appliance/proc/cook_mob(mob/living/victim, mob/user)
	return

/obj/machinery/appliance/proc/change_product_strings(obj/item/reagent_containers/food/snacks/product, datum/cooking_item/CI)
	product.name = "[cook_type] [product.name]"
	product.desc = "[product.desc]\nIt has been [cook_type]."

/obj/machinery/appliance/proc/change_product_appearance(obj/item/reagent_containers/food/snacks/product, datum/cooking_item/CI)
	if (!product.coating) //Coatings change colour through a new sprite
		product.color = food_color
	product.filling_color = food_color

//This function creates a food item which represents a dead mob
/obj/machinery/appliance/proc/create_mob_food(obj/item/holder/H, datum/cooking_item/CI)
	var/mob/living/victim = locate(/mob/living) in H.contents
	if (!istype(H) || !victim)
		qdel(H)
		return null
	if (victim.stat != DEAD)
		return null //Victim somehow survived the cooking, they do not become food

	var/obj/item/reagent_containers/food/snacks/variable/mob/result = new /obj/item/reagent_containers/food/snacks/variable/mob(CI.container)
	result.w_class = clamp(victim.mob_size, ITEM_SIZE_TINY, ITEM_SIZE_GARGANTUAN)
	var/reagent_amount = victim.mob_size ** 2 * 3
	if (isanimal(victim))
		var/mob/living/simple_animal/SA = victim
		if (SA.meat_amount)
			reagent_amount = SA.meat_amount * 9 // at a rate of 9 protein per meat
	var/digest_product_type = victim.get_digestion_product() // RETURNS A PATH
	if(!ispath(digest_product_type))
		return // Nothing to digest (e.g. items with no digestion product) -
		// adding an empty reagent type would spam warnings.
	var/list/data
	var/meat_name = result.kitchen_tag || victim.name
	if (ishuman(victim))
		var/mob/living/carbon/human/CH = victim
		meat_name = CH.species?.name || meat_name
	if (ispath(digest_product_type, /datum/reagent/nutriment/protein))
		data = list("[meat_name] meat" = reagent_amount)
	result.reagents.add_reagent(digest_product_type, reagent_amount, data)

	if (victim.reagents)
		victim.reagents.trans_to(result, victim.reagents.total_volume)

	result.appearance = victim
	result.size = result.reagents.total_volume // so taking a bite doesn't suddenly make it HUGE

	var/matrix/M = matrix()
	M.Turn(45)
	M.Translate(1, -2)
	result.transform = M

	// all done, now delete the old objects
	victim.forceMove(null)
	QDEL_NULL(victim)
	QDEL_NULL(H)

	return result

/datum/cooking_item
	var/max_cookwork
	var/cookwork
	var/overcook_mult = 5
	var/obj/item/reagent_containers/cooking_container/container = null
	var/combine_target = null
	var/burned = FALSE

	var/oil = 0
	var/max_oil = 0//Used for fryers.

	// The Cooking skill level of whoever last added ingredients to this item.
	var/cook_skill_level = null

/datum/cooking_item/New(obj/item/I)
	container = I

//This is called for containers whose contents are ejected without removing the container
/datum/cooking_item/proc/reset()
	max_cookwork = 0
	cookwork = 0
	burned = FALSE
	max_oil = 0
	oil = 0
	combine_target = null
	cook_skill_level = null
	//Container is not reset

/obj/machinery/appliance/proc/update_cooking_power()
	cooking_power = cooking_coeff

/obj/machinery/appliance/RefreshParts()
	..()
	var/scan_rating = 0
	var/cap_rating = 0

	for (var/obj/item/stock_parts/P in component_parts)
		if (istype(P, /obj/item/stock_parts/capacitor))
			cap_rating += P.rating - 1
		if (istype(P, /obj/item/stock_parts/scanning_module))
			scan_rating += P.rating - 1

	change_power_consumption(initial(active_power_usage) - scan_rating * 25, POWER_USE_ACTIVE)
	heating_power = initial(heating_power) + cap_rating * 50 // + 50W per tier
	cooking_coeff = (1 + (scan_rating + cap_rating) / 20) // +20% per tier
