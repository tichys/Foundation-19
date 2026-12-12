/datum/cooking_recipe/popcorn
	appliance = SAUCEPAN | MICROWAVE
	fruit = list("corn" = 1)
	result = /obj/item/reagent_containers/food/snacks/popcorn

/datum/cooking_recipe/popcorn_chocolate
	appliance = MIX
	reagents = list(/datum/reagent/condiment/syrup_chocolate = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/popcorn
	)
	result = /obj/item/reagent_containers/food/snacks/popcorn/chocolate

/datum/cooking_recipe/popcorn_caramel
	appliance = MIX
	reagents = list(/datum/reagent/condiment/syrup_caramel = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/popcorn
	)
	result = /obj/item/reagent_containers/food/snacks/popcorn/caramel

/datum/cooking_recipe/popcorn_cheese
	appliance = MIX
	reagents = list(/datum/reagent/nutriment/protein/cheese = 5)
	items = list(
		/obj/item/reagent_containers/food/snacks/popcorn
	)
	result = /obj/item/reagent_containers/food/snacks/popcorn/cheese

// Jellies

/datum/cooking_recipe/amanitajelly
	appliance = SAUCEPAN | MICROWAVE
	reagents = list(/datum/reagent/water = 5, /datum/reagent/ethanol/vodka = 5, /datum/reagent/toxin/amatoxin = 5)
	result = /obj/item/reagent_containers/food/snacks/amanitajelly

/datum/cooking_recipe/amanitajelly/make_food(obj/container as obj)
	. = ..(container)

/datum/cooking_recipe/mint
	appliance = SAUCEPAN | MICROWAVE
	reagents = list(/datum/reagent/sugar = 5, /datum/reagent/frostoil = 5)
	result = /obj/item/reagent_containers/food/snacks/mint

/datum/cooking_recipe/microchips
	appliance = MICROWAVE
	items = list(
		/obj/item/reagent_containers/food/snacks/rawsticks
	)
	result = /obj/item/reagent_containers/food/snacks/microchips
