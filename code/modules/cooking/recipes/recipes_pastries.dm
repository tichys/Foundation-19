/datum/cooking_recipe/muffin
	appliance = OVEN | MICROWAVE
	reagents = list(/datum/reagent/drink/milk = 20, /datum/reagent/sugar = 20)
	reagent_mix = RECIPE_REAGENT_REPLACE
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin
	result_quantity = 6

/datum/cooking_recipe/muffin/berry
	fruit = list("berries" = 2)
	result = /obj/item/reagent_containers/food/snacks/muffin/berry

/datum/cooking_recipe/muffin/chocolate
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/chocolatebar,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin/chocolate

/datum/cooking_recipe/muffin/whitechocolate
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/whitechocolate,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin/whitechocolate

/datum/cooking_recipe/muffin/cheese
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/cheesewedge,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin/cheese

/datum/cooking_recipe/muffin/cheese/honkers
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/cheesiehonkers,
	)

/datum/cooking_recipe/muffin/butter
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/spreads/butter,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin/butter

/datum/cooking_recipe/muffin/raisin
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/no_raisin,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin/raisin

/datum/cooking_recipe/muffin/meat
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/meat,
	)
	result = /obj/item/reagent_containers/food/snacks/muffin/meat

/datum/cooking_recipe/muffin/meat/meatsnack
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/meatsnack,
	)

////////////////////////////////////////////PANCAKES////////////////////////////////////////////

/datum/cooking_recipe/pancakes
	appliance = SKILLET
	reagents = list(/datum/reagent/sugar = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough
	)
	result = /obj/item/reagent_containers/food/snacks/pancakes

/datum/cooking_recipe/pancakes/berry //alternate way to get berry pancakes if you want to use actual berries and not syrup.
	fruit = list("berries" = 1)
	reagents = list(/datum/reagent/sugar = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough
	)
	result = /obj/item/reagent_containers/food/snacks/pancakes/berry

////////////////////////////////////////////WAFFLES////////////////////////////////////////////

/datum/cooking_recipe/waffles
	appliance = SKILLET
	reagents = list(/datum/reagent/sugar = 10)
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough
	)
	result = /obj/item/reagent_containers/food/snacks/waffles

/datum/cooking_recipe/soywafers
	appliance = OVEN | MICROWAVE
	fruit = list("soybeans" = 1)
	reagents = list(/datum/reagent/nutriment/flour = 10)
	reagent_mix = RECIPE_REAGENT_REPLACE
	result = /obj/item/reagent_containers/food/snacks/soywafers

/datum/cooking_recipe/rofflewaffles
	appliance = OVEN | MICROWAVE
	reagents = list(/datum/reagent/psilocybin = 5, /datum/reagent/sugar = 10)
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/dough
	)
	result = /obj/item/reagent_containers/food/snacks/rofflewaffles

////////////////////////////////////////////OTHER////////////////////////////////////////////

/datum/cooking_recipe/cookie
	appliance = OVEN
	reagents = list(/datum/reagent/drink/milk = 10, /datum/reagent/sugar = 10)
	items = list(
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/chocolatebar
	)
	result = /obj/item/reagent_containers/food/snacks/cookie
	result_quantity = 4
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/fortunecookie
	appliance = OVEN
	reagents = list(/datum/reagent/sugar = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/doughslice,
		/obj/item/paper
	)
	result = /obj/item/reagent_containers/food/snacks/fortunecookie

/datum/cooking_recipe/fortunecookie/make_food(obj/container as obj)

	var/obj/item/paper/paper

	//Fuck fortune cookies. This is a quick hack
	//Duplicate the item searching code with a special case for paper
	for (var/i in items)
		var/obj/item/I = locate(i) in container
		if (!paper  && istype(I, /obj/item/paper))
			paper = I
			continue

		if (I)
			qdel(I)

	//Then store and null out the items list so it wont delete any paper
	var/list/L = items.Copy()
	items = null
	. = ..(container)

	//Restore items list, so that making fortune cookies once doesnt break the oven
	items = L

/datum/cooking_recipe/fortunecookie/check_items(obj/container as obj)
	. = ..()
	if (. != COOK_CHECK_FAIL)
		var/obj/item/paper/paper = locate() in container
		if (!paper || !istype(paper))
			return COOK_CHECK_FAIL
	return .

/datum/cooking_recipe/brownies
	appliance = OVEN
	reagents = list(/datum/reagent/browniemix = 10, /datum/reagent/nutriment/protein/egg = 3)
	reagent_mix = RECIPE_REAGENT_REPLACE //No egg or mix in final recipe
	result = /obj/item/reagent_containers/food/snacks/sliceable/brownies

/datum/cooking_recipe/cosmicbrownies
	appliance = OVEN
	reagents = list(/datum/reagent/browniemix = 10, /datum/reagent/nutriment/protein/egg = 3)
	fruit = list("ambrosia" = 1)
	reagent_mix = RECIPE_REAGENT_REPLACE //No egg or mix in final recipe
	result = /obj/item/reagent_containers/food/snacks/sliceable/cosmicbrownies

/datum/cooking_recipe/cake
	appliance = OVEN
	reagents = list(/datum/reagent/drink/milk = 5, /datum/reagent/nutriment/flour = 15, /datum/reagent/sugar = 15, /datum/reagent/nutriment/protein/egg = 9)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/plain
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/cake/carrot
	fruit = list("carrot" = 3)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/carrot

/datum/cooking_recipe/cake/cheese
	reagents = list(/datum/reagent/drink/milk = 5, /datum/reagent/nutriment/flour = 15, /datum/reagent/sugar = 15, /datum/reagent/nutriment/protein/egg = 9, /datum/reagent/nutriment/protein/cream_cheese = 10)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/cheese

/datum/cooking_recipe/cake/orange
	fruit = list("orange" = 2)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/orange

/datum/cooking_recipe/cake/lime
	appliance = OVEN
	fruit = list("lime" = 2)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/lime

/datum/cooking_recipe/cake/lemon
	appliance = OVEN
	fruit = list("lemon" = 2)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/lemon

/datum/cooking_recipe/cake/chocolate
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/chocolatebar,
		/obj/item/reagent_containers/food/snacks/chocolatebar
	)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/chocolate

/datum/cooking_recipe/cake/birthday
	appliance = OVEN
	items = list(/obj/item/flame/candle)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/birthday

/datum/cooking_recipe/cake/apple
	appliance = OVEN
	fruit = list("apple" = 2)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/apple

/datum/cooking_recipe/cake/ntella_cheesecake
	reagents = list(/datum/reagent/drink/milk = 5, /datum/reagent/nutriment/choconutspread = 15, /datum/reagent/sugar = 10, /datum/reagent/nutriment/protein/cream_cheese = 10)
	items = list(
		/obj/item/reagent_containers/food/snacks/cookiesnack,
		/obj/item/reagent_containers/food/snacks/cookiesnack,
		/obj/item/reagent_containers/food/snacks/cookiesnack,
		/obj/item/reagent_containers/food/snacks/cookiesnack,
		/obj/item/reagent_containers/food/snacks/cookiesnack,
		/obj/item/reagent_containers/food/snacks/cookiesnack //Oreo cookies aren't a thing in the game yet but if/when they're made, please replace this with them!
	)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/ntella_cheesecake

/datum/cooking_recipe/cake/starcake
	fruit = list("orange" = 1)
	reagents = list(/datum/reagent/nutriment/flour = 10, /datum/reagent/sugar = 15, /datum/reagent/nutriment/coco = 10, /datum/reagent/drink/milk/cream = 5, /datum/reagent/nutriment/protein/egg = 6)
	result = /obj/item/reagent_containers/food/snacks/sliceable/cake/starcake

//Predesigned pies
//=======================

/datum/cooking_recipe/berryclafoutis
	appliance = OVEN
	fruit = list("berries" = 1)
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough
	)
	result = /obj/item/reagent_containers/food/snacks/berryclafoutis

/datum/cooking_recipe/meatpie
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough,
		/obj/item/reagent_containers/food/snacks/meat
	)
	recipe_taste_override = list("uncooked dough" = "crispy dough")
	result = /obj/item/reagent_containers/food/snacks/meatpie

/datum/cooking_recipe/tofupie
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough,
		/obj/item/reagent_containers/food/snacks/tofu
	)
	result = /obj/item/reagent_containers/food/snacks/tofupie

/datum/cooking_recipe/xemeatpie
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough,
		/obj/item/reagent_containers/food/snacks/xenomeat
	)
	result = /obj/item/reagent_containers/food/snacks/xemeatpie

/datum/cooking_recipe/pie
	appliance = OVEN
	fruit = list("banana" = 1)
	reagents = list(/datum/reagent/sugar = 5)
	items = list(/obj/item/reagent_containers/food/snacks/sliceable/flatdough)
	result = /obj/item/reagent_containers/food/snacks/pie

/datum/cooking_recipe/pie/apple
	fruit = list("apple" = 1)
	result = /obj/item/reagent_containers/food/snacks/applepie

/datum/cooking_recipe/pie/cherry
	fruit = list("cherries" = 1)
	reagents = list(/datum/reagent/sugar = 10)
	result = /obj/item/reagent_containers/food/snacks/cherrypie

/datum/cooking_recipe/pie/amanita
	fruit = null
	reagents = list(/datum/reagent/toxin/amatoxin = 5)
	result = /obj/item/reagent_containers/food/snacks/amanita_pie

/datum/cooking_recipe/pie/plump
	fruit = list("plumphelmet" = 1)
	reagents = null
	result = /obj/item/reagent_containers/food/snacks/plump_pie

/datum/cooking_recipe/pie/pumpkin
	fruit = null
	reagents = list(/datum/reagent/sugar = 5, /datum/reagent/nutriment/pumpkinpulp = 5, /datum/reagent/spacespice/pumpkinspice = 2)
	result = /obj/item/reagent_containers/food/snacks/sliceable/pumpkinpie
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/keylimepie
	appliance = OVEN
	fruit = list("lime" = 2)
	reagents = list(/datum/reagent/drink/milk = 5, /datum/reagent/sugar = 5, /datum/reagent/nutriment/protein/egg = 3, /datum/reagent/nutriment/flour = 10)
	result = /obj/item/reagent_containers/food/snacks/sliceable/keylimepie
	reagent_mix = RECIPE_REAGENT_REPLACE //No raw egg in finished product, protein after cooking causes magic meatballs otherwise

/datum/cooking_recipe/quiche
	appliance = OVEN
	reagents = list(/datum/reagent/drink/milk = 5, /datum/reagent/nutriment/protein/egg = 9, /datum/reagent/nutriment/flour = 10)
	items = list(/obj/item/reagent_containers/food/snacks/cheesewedge)
	result = /obj/item/reagent_containers/food/snacks/sliceable/quiche
	reagent_mix = RECIPE_REAGENT_REPLACE //No raw egg in finished product, protein after cooking causes magic meatballs otherwise

/datum/cooking_recipe/appletart
	appliance = OVEN
	fruit = list("goldapple" = 1)
	reagents = list(/datum/reagent/sugar = 5, /datum/reagent/drink/milk = 5, /datum/reagent/nutriment/flour = 10, /datum/reagent/nutriment/protein/egg = 3)
	result = /obj/item/reagent_containers/food/snacks/appletart
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/truffle
	appliance = OVEN
	reagents = list(/datum/reagent/nutriment/coco = 2, /datum/reagent/drink/milk/cream = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/chocolatebar
	)
	reagent_mix = RECIPE_REAGENT_REPLACE
	result = /obj/item/reagent_containers/food/snacks/truffle
	result_quantity = 4

/datum/cooking_recipe/giffypie
	appliance = OVEN
	reagents = list(/datum/reagent/drink/milk = 5, /datum/reagent/sugar = 5, /datum/reagent/nutriment/protein/egg = 3, /datum/reagent/nutriment/flour = 10, /datum/reagent/nutriment/grapejelly = 10, /datum/reagent/nutriment/peanutbutter = 10)
	result = /obj/item/reagent_containers/food/snacks/sliceable/giffypie
	reagent_mix = RECIPE_REAGENT_REPLACE //No raw egg in finished product, protein after cooking causes magic meatballs otherwise

//Roulades

/datum/cooking_recipe/ylpharoulade
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough,
		/obj/item/reagent_containers/food/snacks/whitechocolate
	)
	reagents = list(/datum/reagent/sugar = 10, /datum/reagent/drink/ylphaberryjuice = 10)
	result = /obj/item/reagent_containers/food/snacks/sliceable/ylpharoulade
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/chocolateroulade
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/sliceable/flatdough,
		/obj/item/reagent_containers/food/snacks/chocolatebar,
		/obj/item/reagent_containers/food/snacks/chocolatebar
	)
	reagents = list(/datum/reagent/sugar = 10)
	result = /obj/item/reagent_containers/food/snacks/sliceable/chocolateroulade
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/strawberrybars
	appliance = OVEN
	fruit = list("strawberries" = 2)
	items = list(
		/obj/item/reagent_containers/food/snacks/spreads/butter
	)
	reagents = list(/datum/reagent/nutriment/flour = 10, /datum/reagent/sugar = 10)
	reagent_mix = RECIPE_REAGENT_REPLACE
	result = /obj/item/reagent_containers/food/snacks/sliceable/strawberrybars

/datum/cooking_recipe/lavacake
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/spreads/butter,
		/obj/item/reagent_containers/food/snacks/chocolatebar,
		/obj/item/reagent_containers/food/snacks/chocolatebar
	)
	reagents = list(/datum/reagent/nutriment/flour = 5, /datum/reagent/nutriment/protein/egg = 3)
	result = /obj/item/reagent_containers/food/snacks/lava_cake
	reagent_mix = RECIPE_REAGENT_REPLACE

/datum/cooking_recipe/lavacake_white
	appliance = OVEN
	items = list(
		/obj/item/reagent_containers/food/snacks/spreads/butter,
		/obj/item/reagent_containers/food/snacks/chocolatebar,
		/obj/item/reagent_containers/food/snacks/whitechocolate
	)
	reagents = list(/datum/reagent/nutriment/flour = 5, /datum/reagent/nutriment/protein/egg = 3)
	result = /obj/item/reagent_containers/food/snacks/lava_cake/white
	reagent_mix = RECIPE_REAGENT_REPLACE
