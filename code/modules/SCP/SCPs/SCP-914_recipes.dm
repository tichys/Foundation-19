/datum/scp914_recipe
	var/input_type
	var/input_name
	var/list/outputs = list()

/datum/scp914_recipe/New(input_type, input_name, rough, coarse, one_to_one, fine, very_fine)
	src.input_type = input_type
	src.input_name = input_name
	if(!isnull(rough))
		outputs[MODE_ROUGH] = rough
	if(!isnull(coarse))
		outputs[MODE_COARSE] = coarse
	if(!isnull(one_to_one))
		outputs[MODE_ONE_TO_ONE] = one_to_one
	if(!isnull(fine))
		outputs[MODE_FINE] = fine
	if(!isnull(very_fine))
		outputs[MODE_VERY_FINE] = very_fine

/datum/scp914_recipe/proc/get_output(mode)
	if(!isnull(outputs[mode]))
		return outputs[mode]
	if((mode == MODE_FINE || mode == MODE_VERY_FINE) && !isnull(outputs[MODE_ONE_TO_ONE]))
		return outputs[MODE_ONE_TO_ONE]
	return null

GLOBAL_LIST_INIT(scp914_recipes, init_scp914_recipes())

/proc/init_scp914_recipes()
	var/list/recipes = list()

	recipes += new /datum/scp914_recipe(/obj/item/crowbar, "crowbar", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/wrench, /obj/item/wrench, /obj/item/crowbar)
	recipes += new /datum/scp914_recipe(/obj/item/wrench, "wrench", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/crowbar, /obj/item/crowbar, /obj/item/wrench)
	recipes += new /datum/scp914_recipe(/obj/item/screwdriver, "screwdriver", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/wirecutters, /obj/item/wirecutters, /obj/item/screwdriver)
	recipes += new /datum/scp914_recipe(/obj/item/wirecutters, "wirecutters", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/screwdriver, /obj/item/screwdriver, /obj/item/wirecutters)
	recipes += new /datum/scp914_recipe(/obj/item/weldingtool, "welding tool", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/weldingtool, /obj/item/weldingtool, /obj/item/weldingtool)
	recipes += new /datum/scp914_recipe(/obj/item/extinguisher, "fire extinguisher", /obj/item/stack/material/iron, /obj/item/stack/material/iron, /obj/item/extinguisher, /obj/item/extinguisher, /obj/item/extinguisher)

	recipes += new /datum/scp914_recipe(/obj/item/stack/material/iron, "iron sheet", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/stack/material/plasteel, /obj/item/stack/material/plasteel, /obj/item/stack/material/diamond)
	recipes += new /datum/scp914_recipe(/obj/item/stack/material/glass, "glass sheet", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/stack/material/glass/reinforced, /obj/item/stack/material/glass/reinforced, /obj/item/stack/material/glass/reinforced)
	recipes += new /datum/scp914_recipe(/obj/item/stack/material/plasteel, "plasteel sheet", /obj/item/stack/material/iron, /obj/item/stack/material/iron, /obj/item/stack/material/plasteel, /obj/item/stack/material/diamond, /obj/item/stack/material/diamond)
	recipes += new /datum/scp914_recipe(/obj/item/stack/material/glass/reinforced, "reinforced glass", /obj/item/stack/material/glass, /obj/item/stack/material/glass, /obj/item/stack/material/glass/reinforced, /obj/item/stack/material/glass/reinforced, /obj/item/stack/material/diamond)
	recipes += new /datum/scp914_recipe(/obj/item/stack/material/rods, "metal rods", null, null, /obj/item/stack/material/iron, /obj/item/stack/material/iron, /obj/item/stack/material/plasteel)
	recipes += new /datum/scp914_recipe(/obj/item/stack/cable_coil, "cable coil", null, null, /obj/item/stack/cable_coil, /obj/item/stack/material/iron, /obj/item/stack/material/glass)

	recipes += new /datum/scp914_recipe(/obj/item/stack/medical/bruise_pack, "bruise pack", null, null, /obj/item/stack/medical/ointment, /obj/item/stack/medical/ointment, /obj/item/stack/medical/ointment)
	recipes += new /datum/scp914_recipe(/obj/item/stack/medical/ointment, "ointment", null, null, /obj/item/stack/medical/bruise_pack, /obj/item/stack/medical/bruise_pack, /obj/item/stack/medical/bruise_pack)

	recipes += new /datum/scp914_recipe(/obj/item/shovel, "shovel", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/pickaxe, /obj/item/pickaxe, /obj/item/pickaxe)
	recipes += new /datum/scp914_recipe(/obj/item/pickaxe, "pickaxe", /obj/item/stack/material/rods, /obj/item/stack/material/rods, /obj/item/shovel, /obj/item/shovel, /obj/item/shovel)

	recipes += new /datum/scp914_recipe(/obj/item/pen, "pen", null, null, /obj/item/pen, /obj/item/pen, /obj/item/pen)
	recipes += new /datum/scp914_recipe(/obj/item/book, "book", null, null, /obj/item/book, /obj/item/book, /obj/item/book)

	recipes += new /datum/scp914_recipe(/obj/item/reagent_containers/syringe, "syringe", null, /obj/item/stack/material/rods, /obj/item/reagent_containers/pill, /obj/item/reagent_containers/pill, /obj/item/reagent_containers/pill)
	recipes += new /datum/scp914_recipe(/obj/item/reagent_containers/pill, "pill", null, /obj/item/stack/material/rods, /obj/item/reagent_containers/syringe, /obj/item/reagent_containers/syringe, /obj/item/reagent_containers/syringe)
	recipes += new /datum/scp914_recipe(/obj/item/device/flashlight, "flashlight", /obj/item/stack/cable_coil, /obj/item/stack/cable_coil, /obj/item/device/flashlight, /obj/item/device/flashlight, /obj/item/device/flashlight)
	recipes += new /datum/scp914_recipe(/obj/item/clothing/head/helmet, "helmet", /obj/item/stack/material/iron, /obj/item/stack/material/iron, /obj/item/clothing/head/helmet, /obj/item/clothing/head/helmet, /obj/item/clothing/head/helmet)
	recipes += new /datum/scp914_recipe(/obj/item/clothing/suit/armor/vest, "armor vest", /obj/item/stack/material/iron, /obj/item/stack/material/iron, /obj/item/clothing/suit/armor/vest, /obj/item/clothing/suit/armor/vest, /obj/item/clothing/suit/armor/vest)
	recipes += new /datum/scp914_recipe(/obj/item/storage/toolbox, "toolbox", /obj/item/stack/material/iron, /obj/item/stack/material/iron, /obj/item/storage/toolbox, /obj/item/storage/toolbox, /obj/item/storage/toolbox)

	return recipes

/proc/scp914_find_recipe(obj/item/input)
	if(!input)
		return null
	for(var/datum/scp914_recipe/recipe in GLOB.scp914_recipes)
		if(istype(input, recipe.input_type))
			return recipe
	return null
