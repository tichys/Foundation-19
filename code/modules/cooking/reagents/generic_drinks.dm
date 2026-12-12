/datum/reagent/drink/blueberryjuice
	name = "Blueberry Juice"
	description = "A delicious blend of several blueberries."
	color = "#1C225C"
	taste_description = "blueberries"
	glass_icon_state = "berryjuice"
	glass_name = "glass of blueberry juice"
	glass_desc = "Blueberry juice. Or maybe it's jam. Who cares?"
/datum/reagent/drink/carrotjuice
	name = "Carrot Juice"
	description = "It is just like a carrot but without crunching."
	color = "#FF8C00" // rgb: 255, 140, 0
	taste_description = "carrots"
	glass_icon_state = "carrotjuice"
	glass_name = "glass of carrot juice"
	glass_desc = "It is just like a carrot but without crunching."

/datum/reagent/drink/carrotjuice/affect_ingest(mob/living/carbon/M, alien, removed, datum/reagents/holder)
	..()
	if(alien == IS_DIONA)
		return
/datum/reagent/drink/doctorsdelight
	name = "The Doctor's Delight"
	description = "A gulp a day keeps the MediBot away. That's probably for the best."
	reagent_state = LIQUID
	color = "#BA7CBA"
	taste_description = "homely fruit"

	value = 0.3

	glass_icon_state = "doctorsdelightglass"
	glass_name = "glass of The Doctor's Delight"
	glass_desc = "A healthy mixture of juices, guaranteed to keep you healthy until the next toolboxing takes place."
	glass_center_of_mass = "x=16;y=8"


/datum/reagent/drink/doctorsdelight/affect_ingest(mob/living/carbon/M, alien, removed, datum/reagents/holder)
	..()
	if(alien != IS_DIONA)
		M.adjustOxyLoss(-4 * removed)
		M.heal_organ_damage(2 * removed, 2 * removed)

//
// Alcohol
//
/datum/reagent/drink/orangejuice
	name = "Orange Juice"
	description = "Both delicious AND rich in Vitamin C, what more do you need?"
	color = "#E78108"
	taste_description = "oranges"

	glass_icon_state = "glass_orange"
	glass_name = "glass of orange juice"
	glass_desc = "Vitamins! Yay!"

	condiment_name = "orange juice"
	condiment_desc = "Full of vitamins and deliciousness!"
	condiment_icon_state = "orangejuice"

/datum/reagent/drink/orangejuice/affect_ingest(mob/living/carbon/M, alien, removed, datum/reagents/holder)
	..()
	if(alien == IS_DIONA)
		return
	M.adjustOxyLoss(-2 * removed)
/datum/reagent/drink/shake_strawberry
	name = "Strawberry Milkshake"
	description = "Milkshake with a healthy heaping of strawberry syrup mixed in."
	color = "#ff7575"
	taste_description = "sugary strawberry"

	value = 0.13

	glass_icon_state = "shake_strawberry"
	glass_name = "glass of strawberry milkshake"
	glass_desc = "A sweet, chilly milkshake with neon red syrup. So sweet you could pop!"
	glass_center_of_mass = "x=16;y=7"
/datum/reagent/drink/strawberryjuice
	name = "Strawberry Juice"
	description = "A delicious blend of several strawberries."
	color = "#bb0202"
	taste_description = "strawberries"
	glass_icon_state = "berryjuice"
	glass_name = "glass of strawberry juice"
	glass_desc = "Strawberry juice. Or maybe it's jam. Who cares?"
