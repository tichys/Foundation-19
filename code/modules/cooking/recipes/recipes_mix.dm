/datum/cooking_recipe/humankabob
	items = list(
		/obj/item/stack/material/rods,
		/obj/item/reagent_containers/food/snacks/meat/human,
		/obj/item/reagent_containers/food/snacks/meat/human
	)
	result = /obj/item/reagent_containers/food/snacks/human/kabob

/datum/cooking_recipe/monkeykabob
	items = list(
		/obj/item/stack/material/rods,
		/obj/item/reagent_containers/food/snacks/meat,
		/obj/item/reagent_containers/food/snacks/meat
	)
	result = /obj/item/reagent_containers/food/snacks/monkeykabob

/datum/cooking_recipe/syntikabob
	items = list(
		/obj/item/stack/material/rods,
		/obj/item/reagent_containers/food/snacks/meat/syntiflesh,
		/obj/item/reagent_containers/food/snacks/meat/syntiflesh
	)
	result = /obj/item/reagent_containers/food/snacks/monkeykabob

/datum/cooking_recipe/tofukabob
	items = list(
		/obj/item/stack/material/rods,
		/obj/item/reagent_containers/food/snacks/tofu,
		/obj/item/reagent_containers/food/snacks/tofu
	)
	result = /obj/item/reagent_containers/food/snacks/tofukabob

/datum/cooking_recipe/readerolls
	fruit = list("cabbage" = 1, "corn" = 1)
	items = list(
		/obj/item/reagent_containers/food/snacks/mashedpotato,
		/obj/item/reagent_containers/food/snacks/crabmeat
		)
	reagents = list(/datum/reagent/drink/juice/lime = 2)
	reagent_mix = RECIPE_REAGENT_REPLACE //Simplify end product
	result = /obj/item/reagent_containers/food/snacks/readerolls

// Salads

/datum/cooking_recipe/applesalad
	fruit = list("cabbage" = 2, "tomato" = 1, "carrot" = 1, "apple" = 1)
	result = /obj/item/reagent_containers/food/snacks/salad/applesalad

/datum/cooking_recipe/aesirsalad
	fruit = list("goldapple" = 1, "ambrosiadeus" = 1)
	result = /obj/item/reagent_containers/food/snacks/salad/aesirsalad

/datum/cooking_recipe/validsalad
	fruit = list("potato" = 1, "ambrosia" = 3)
	items = list(/obj/item/reagent_containers/food/snacks/meatball)
	result = /obj/item/reagent_containers/food/snacks/salad/validsalad

/datum/cooking_recipe/validsalad/make_food(var/obj/container as obj)
	. = ..(container)

/datum/cooking_recipe/potato_salad //ported from tg
	fruit = list("potato" = 2, "onion" = 1)
	items = list(
		/obj/item/reagent_containers/food/snacks/boiledegg,
		/obj/item/reagent_containers/food/snacks/boiledegg
		)
	reagents = list(/datum/reagent/nutriment/mayonnaise = 5)
	result = /obj/item/reagent_containers/food/snacks/salad/potato_salad
	reagent_mix = RECIPE_REAGENT_REPLACE //Simplify end product

/datum/cooking_recipe/caesar_salad //ported from tg with a changed recipe
	fruit = list("cabbage" = 1, "garlic" = 1)
	items = list(
		/obj/item/reagent_containers/food/snacks/fish,
		/obj/item/reagent_containers/food/snacks/cheesewedge
	)
	reagents = list(/datum/reagent/drink/juice/lemon = 5, /datum/reagent/nutriment/protein/egg = 3)
	result = /obj/item/reagent_containers/food/snacks/salad/caesar_salad
	reagent_mix = RECIPE_REAGENT_REPLACE //Simplify end product

/datum/cooking_recipe/citrus_delight //ported from tg
	fruit = list("orange" = 1, "lemon" = 1, "lime" = 1)
	result = /obj/item/reagent_containers/food/snacks/salad/citrus_delight
	reagent_mix = RECIPE_REAGENT_REPLACE //Simplify end product

// Churning: cream + salt -> butter. Butter is required by several recipes
// (alfajores, imperial scallops, buttered noodles...) and had no source.
/datum/cooking_recipe/butter
	appliance = MIX
	reagents = list(/datum/reagent/drink/milk/cream = 10, /datum/reagent/sodiumchloride = 1)
	reagent_mix = RECIPE_REAGENT_REPLACE
	result = /obj/item/reagent_containers/food/snacks/spreads/butter
