/*
 * /datum/cooking_recipe by rastaf0            13 apr 2011
 * This is a powerful and flexible recipe system. It exists not only for food.
 * Supports both reagents and objects as prerequisites.
 * In order to use this system you have to define a derivative from /datum/cooking_recipe
 *  - reagents are reagents. Acid, milk, booze, etc.
 *  - items are objects. Fruits, tools, circuit boards.
 *  - result is the type to create as new object
 *
 * Functions you need:
 *  /datum/cooking_recipe/proc/make_food(obj/container)
 *    Creates the result inside container, deletes prerequisite reagents,
 *    transfers reagents from prerequisite objects, deletes all prerequisite
 *    objects (even ones not needed for the recipe at the moment).
 *
 *  /proc/select_cooking_recipe(obj/container, exact, appliance)
 *    Selects a suitable recipe for the container's contents.
 *
 * Functions you do not need to call directly but could:
 *  /datum/cooking_recipe/proc/check_reagents(datum/reagents/avail_reagents)
 *  /datum/cooking_recipe/proc/check_items(obj/container)
 */

/datum/cooking_instruction
	var/result = null
	var/result_quantity = null
	var/reagent_mix = null
	var/note = null

/datum/cooking_recipe
	var/display_name
	var/list/reagents // example: = list(/datum/reagent/drink/juice/berry = 5) // do not list same reagent twice
	var/list/recipe_taste_override // example: = list("uncooked dough" = "crispy dough")
	var/list/items    // example: = list(/obj/item/crowbar, /obj/item/welder) // place /foo/bar before /foo
	var/list/tools    // typepaths of tools required by the recipe; these are not consumed when cooking
	var/list/fruit    // example: = list("fruit" = 3)
	var/coating = null//Required coating on all items in the recipe. The default value of null explicitly requires no coating
	//A value of -1 is permissive and cares not for any coatings
	//Any typepath indicates a specific coating reagent that should be present
	//Coatings are used for batter, breadcrumbs, beer-batter, etc

	var/result        // example: = /obj/item/reagent_containers/food/snacks/donut/normal
	var/result_quantity = 1 //number of instances of result that are created.
	var/list/variants // assoc list of special ingredient typepath = result typepath
	var/variants_quantity = 1 // how many of the special ingredient are required for the variant
	var/wildcard_quantity = 0 // how many extra non-recipe items are allowed when checking ingredients
	var/list/recipe_instructions // assoc list of appliance flag = /datum/cooking_instruction path or datum
	var/list/instruction_cache

	var/reagent_mix = RECIPE_REAGENT_MAX	//How to handle reagent differences between the ingredients and the results

	var/appliance = MIX//Which appliances this recipe can be made in.
	//Bitfield; see code/__defines/cooking.dm for the flag list

/datum/cooking_recipe/proc/get_appliance_names()
	var/list/appliance_names
	if(appliance & GRILL)
		LAZYADD(appliance_names, "a grill")
	if(appliance & MIX)
		LAZYADD(appliance_names, "a mixing bowl or plate")
	if(appliance & FRYER)
		LAZYADD(appliance_names, "a fryer")
	if(appliance & OVEN)
		LAZYADD(appliance_names, "an oven")
	if(appliance & SKILLET)
		LAZYADD(appliance_names, "a skillet")
	if(appliance & SAUCEPAN)
		LAZYADD(appliance_names, "a saucepan")
	if(appliance & POT)
		LAZYADD(appliance_names, "a pot")
	if(appliance & MICROWAVE)
		LAZYADD(appliance_names, "a microwave")
	return english_list(appliance_names, and_text = " or ")

/datum/cooking_recipe/proc/check_reagents(datum/reagents/avail_reagents)
	if (isemptylist(reagents))
		return avail_reagents?.total_volume ? COOK_CHECK_EXTRA : COOK_CHECK_EXACT

	if (!avail_reagents)
		return COOK_CHECK_EXTRA

	. = COOK_CHECK_EXACT
	for (var/r_r in reagents)
		var/aval_r_amnt = avail_reagents.get_reagent_amount(r_r)
		if (aval_r_amnt - reagents[r_r] >= 0)
			if (aval_r_amnt > reagents[r_r])
				. = COOK_CHECK_EXTRA
		else
			return COOK_CHECK_FAIL

	if ((reagents ? length(reagents) : 0) < length(avail_reagents.reagent_list))
		return COOK_CHECK_EXTRA
	return .

/datum/cooking_recipe/proc/check_fruit(obj/container)
	if (isemptylist(fruit))
		var/obj/item/reagent_containers/food/snacks/grown/G = locate() in container
		return G ? COOK_CHECK_EXTRA : COOK_CHECK_EXACT
	. = COOK_CHECK_EXTRA
	var/list/checklist = fruit.Copy()
	for (var/obj/item/reagent_containers/food/snacks/S in container)
		var/use_tag
		if (istype(S, /obj/item/reagent_containers/food/snacks/grown))
			var/obj/item/reagent_containers/food/snacks/grown/G = S
			if (!G.seed || !G.seed.kitchen_tag)
				continue
			use_tag = G.dry ? "dried [G.seed.kitchen_tag]" : G.seed.kitchen_tag
		else if (istype(S, /obj/item/reagent_containers/food/snacks/fruit_slice))
			var/obj/item/reagent_containers/food/snacks/fruit_slice/FS = S
			if (!FS.seed || !FS.seed.kitchen_tag)
				continue
			use_tag = "[FS.seed.kitchen_tag] slice"
		use_tag = "[S.dry ? "dried " : ""][use_tag]"
		if (isnull(checklist[use_tag]))
			continue
		if (check_coating(S))
			checklist[use_tag]--
	for (var/ktag in checklist)
		if (!isnull(checklist[ktag]))
			if (checklist[ktag] < 0)
				. = COOK_CHECK_EXTRA
			else if (checklist[ktag] > 0)
				. = COOK_CHECK_FAIL
				break
	return .

/datum/cooking_recipe/proc/get_recipe_result(obj/container)
	if(LAZYLEN(variants))
		for(var/special_type in variants)
			var/needed = max(1, variants_quantity)
			var/found = 0
			for(var/obj/O in container)
				if(istype(O, special_type))
					found++
					if(found >= needed)
						return variants[special_type]
	return result

/datum/cooking_recipe/proc/get_recipe_instruction(appliance)
	if(!appliance || isemptylist(recipe_instructions))
		return null
	if(!instruction_cache)
		instruction_cache = list()
	for(var/key in recipe_instructions)
		if(!(appliance & key))
			continue
		var/instruction_type = recipe_instructions[key]
		if(ispath(instruction_type, /datum/cooking_instruction))
			if(!instruction_cache[key])
				instruction_cache[key] = new instruction_type()
			return instruction_cache[key]
		if(istype(instruction_type, /datum/cooking_instruction))
			return instruction_type
	return null

/datum/cooking_recipe/proc/check_items(obj/container)
	var/list/required = list()
	if(LAZYLEN(items))
		required += items
	if(LAZYLEN(tools))
		required += tools
	if(isemptylist(required))
		var/extra = length(container?.contents ? container.contents : list())
		if(!extra)
			return COOK_CHECK_EXACT
		if(wildcard_quantity > 0 && extra <= wildcard_quantity)
			return COOK_CHECK_EXACT
		return COOK_CHECK_EXTRA
	. = COOK_CHECK_EXACT
	var/list/checklist = required.Copy()
	var/extras = 0
	for (var/obj/O in container)
		if (istype(O, /obj/item/reagent_containers/food/snacks/grown))
			continue // Fruit is handled in check_fruit().
		var/found = 0
		for (var/i = 1; i < length(checklist) + 1; i++)
			var/item_type = checklist[i]
			if (istype(O, item_type))
				if (check_coating(O))
					checklist.Cut(i, i + 1)
					found = 1
					break
		if (!found)
			extras++
	if (length(checklist))
		return COOK_CHECK_FAIL
	if(extras > 0)
		if(wildcard_quantity > 0)
			if(extras <= wildcard_quantity)
				return COOK_CHECK_EXACT
			return COOK_CHECK_FAIL
		. = COOK_CHECK_EXTRA
	return .

//This is called on individual items within the container.
/datum/cooking_recipe/proc/check_coating(obj/item/reagent_containers/food/snacks/S)
	if (!istype(S))
		return TRUE//Only snacks can be coated

	if (coating == -1)
		return TRUE //-1 value doesn't care

	return !coating || (S.coating == coating)

//general version
/datum/cooking_recipe/proc/make(obj/container)
	var/obj/result_obj = new result(container)
	for (var/obj/O in (container.contents - result_obj))
		if (O.reagents)
			O.reagents.trans_to_obj(result_obj, O.reagents.total_volume)
		qdel(O)
	container.reagents.clear_reagents()
	return result_obj

// food-related
//This proc is called under the assumption that the container has already been checked and found to contain the necessary ingredients
/datum/cooking_recipe/proc/make_food(obj/container, appliance = null)
	var/datum/cooking_instruction/instruction = get_recipe_instruction(appliance)
	var/chosen_result = instruction && instruction.result ? instruction.result : get_recipe_result(container)
	if (!chosen_result)
		return
	var/chosen_quantity = (instruction && instruction.result_quantity != null) ? instruction.result_quantity : result_quantity
	var/chosen_mix = (instruction && instruction.reagent_mix != null) ? instruction.reagent_mix : reagent_mix

//We will subtract all the ingredients from the container, and transfer their reagents into a buffer
//We will not touch things which are not required for this recipe. They will be left behind for the caller
//to decide what to do. They may be used again to make another recipe or discarded, or merged into the results,
//thats no longer the concern of this proc
	var/obj/reagent_buffer_host/buffer_host = new /obj/reagent_buffer_host(null)
	buffer_host.atom_flags |= ATOM_FLAG_NO_REACT
	buffer_host.create_reagents(100000)
	var/datum/reagents/buffer = buffer_host.reagents

	//Find items we need
	if (LAZYLEN(items))
		for (var/i in items)
			var/obj/item/I = locate(i) in container
			if (I && I.reagents)
				I.reagents.trans_to_holder(buffer, I.reagents.total_volume)
				qdel(I)

	//Find fruits
	if (LAZYLEN(fruit))
		var/list/checklist = fruit.Copy()

		for (var/obj/item/reagent_containers/food/snacks/grown/G in container)
			if (!G.seed || !G.seed.kitchen_tag || isnull(checklist[G.seed.kitchen_tag]))
				continue
			if (checklist[G.seed.kitchen_tag] > 0)
				//We found a thing we need
				checklist[G.seed.kitchen_tag]--
				if (G && G.reagents)
					G.reagents.trans_to_holder(buffer, G.reagents.total_volume)
				qdel(G)

	//And lastly deduct necessary quantities of reagents
	if (LAZYLEN(reagents))
		for (var/r in reagents)
			//Doesn't matter whether or not there's enough, we assume that check is done before
			container.reagents.trans_type_to(buffer, r, reagents[r])

	// this is the generic list of reagent tastes to change, but the recipe-specific one overrides this
	var/list/taste_replacers = list(
		"uncooked dough" = "cooked dough"
	)
	for (var/datum/reagent/R in buffer.reagent_list)
		if (!islist(R.data))
			continue
		var/list/rd = R.data.Copy()
		for (var/taste in rd)
			if (taste in recipe_taste_override)
				R.data[recipe_taste_override[taste]] = rd[taste]
				R.data -= taste
				continue
			if (taste in taste_replacers)
				R.data[taste_replacers[taste]] = rd[taste]
				R.data -= taste
				continue

	/*
	Now we've removed all the ingredients that were used and we have the buffer containing the total of
	all their reagents. If we have multiple results, holder will be used as a buffer to hold reagents for
	the result objects. If, as in the most common case, there is only a single result, then it will just
	be a reference to the single-result's reagents
	*/
	var/obj/reagent_buffer_host/holder_host = new /obj/reagent_buffer_host(null)
	holder_host.atom_flags |= ATOM_FLAG_NO_REACT
	holder_host.create_reagents(100000)
	var/datum/reagents/holder = holder_host.reagents
	var/list/results = list()
	for (var/_ in 1 to chosen_quantity)
		var/obj/result_obj = new chosen_result(container)
		results.Add(result_obj)

		if (!result_obj.reagents)//This shouldn't happen
			//If the result somehow has no reagents defined, then create a new holder
			result_obj.create_reagents(buffer.total_volume * 1.5)

		if (chosen_quantity == 1)
			holder = result_obj.reagents
			qdel(holder_host)
			holder_host = null
		else
			result_obj.reagents.trans_to_holder(holder, result_obj.reagents.total_volume)

	switch (chosen_mix)
		if (RECIPE_REAGENT_SUM)
			//Sum is easy, just shove the entire buffer into the result
			buffer.trans_to_holder(holder, buffer.total_volume)
		if (RECIPE_REAGENT_MAX)
			//We want the highest of each. Iterate through everything in buffer. If the target has less
			//than the buffer, then top it up
			for (var/datum/reagent/R in buffer.reagent_list)
				var/rvol = holder.get_reagent_amount(R.type)
				var/bvol = R.volume
				if (rvol < bvol)
					//Transfer the difference
					buffer.trans_type_to(holder, R.type, bvol - rvol)
		if (RECIPE_REAGENT_MIN)
			//Min is slightly more complex. We want the lowest from each side
			//But zero will not count. Where a side has zero its ignored and the side with a nonzero value is used
			for (var/datum/reagent/R in buffer.reagent_list)
				var/rvol = holder.get_reagent_amount(R.type)
				var/bvol = R.volume
				if (rvol == 0) //If the target has zero of this reagent
					buffer.trans_type_to(holder, R.type, bvol)
					//Then transfer all of ours
				else if (rvol > bvol)
					//if the target has more than ours
					//Remove the difference
					holder.remove_reagent(R.type, rvol - bvol)

	if (length(results) > 1)
		//If we're here, then holder is a buffer containing the total reagents for all the results.
		//So now we redistribute it among them
		var/total = holder.total_volume
		for (var/i in results)
			var/atom/a = i //optimisation
			holder.trans_to(a, total / length(results))

	// REPLACE semantics: reagents in the ingredients are discarded, only
	// compiletime result reagents are used. Whatever excess the cook poured
	// in (extra water, etc.) must not linger in the container -- it makes
	// check_contents() report CONTAINER_MANY and the eject menu hands the
	// player the whole pot with the food stuck inside.
	if (chosen_mix == RECIPE_REAGENT_REPLACE && container.reagents)
		container.reagents.clear_reagents()

	QDEL_NULL(buffer_host)
	if (holder_host)
		QDEL_NULL(holder_host)
	return results

//When exact is false, extraneous ingredients are ignored
//When exact is true, extraneous ingredients will fail the recipe
//In both cases, the full complement of required ingredients is still needed
/proc/select_cooking_recipe(obj/container, exact = COOK_CHECK_EXTRA, appliance = null)
	if (!appliance)
		CRASH("Null appliance flag passed to select_recipe!")
	var/list/possible_recipes = list()
	for (var/datum/cooking_recipe/recipe in SScuisine.cooking_recipes)
		if (!(appliance & recipe.appliance))
			continue
		if ((recipe.check_reagents(container.reagents) < exact) || (recipe.check_items(container) < exact) || (recipe.check_fruit(container) < exact))
			continue
		possible_recipes |= recipe
	if (isemptylist(possible_recipes))
		return null
	sortTim(possible_recipes, GLOBAL_PROC_REF(cmp_cooking_recipe_complexity_dsc)) // Select the most complex recipe
	return possible_recipes[1]

/proc/cmp_cooking_recipe_complexity_dsc(datum/cooking_recipe/a, datum/cooking_recipe/b)
	var/a_complexity = LAZYLEN(a.items) + LAZYLEN(a.tools) + LAZYLEN(a.reagents) + LAZYLEN(a.fruit)
	var/b_complexity = LAZYLEN(b.items) + LAZYLEN(b.tools) + LAZYLEN(b.reagents) + LAZYLEN(b.fruit)
	if (a_complexity == b_complexity)
		return 0
	return (a_complexity > b_complexity) ? -1 : 1
