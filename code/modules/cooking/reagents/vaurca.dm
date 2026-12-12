/datum/reagent/drink/milk/nemiik
	name = "Ne'miik"
	description = "A thick, pus-like substance extracted from the Sky'au creatures native to Sedantis. It is largely believed the louder and more horrifying the Sky'au's screams are as it is being milked, the tastier the ne'miik is. It is full of minerals! It's safe for Vaurcae and Skrell to drink, but generally causes some discomfort in other species."
	taste_description = "tangy sweet ooze"
	color = "#71fa21"
	glass_name = "glass of ne'miik"
	glass_desc = "A thick, pus-like substance extracted from the Sky'au creatures native to Sedantis. It is largely believed the louder and more horrifying the Sky'au's screams are as it is being milked, the tastier the ne'miik is. It is full of minerals! It's safe for Vaurcae and Skrell to drink, but generally causes some discomfort in other species."
	glass_icon_state = "nemiik"

/datum/reagent/drink/milk/nemiik/affect_ingest(mob/living/carbon/M, alien, removed, datum/reagents/holder)
	..()
	if(ishuman(M) && prob(5))
		to_chat(M, SPAN_WARNING("Your stomach feels a bit unsettled..."))

//
// Drinks
//
/datum/reagent/nakarka
	name = "Nakarka Cheese"
	color = "#5bbd22"
	taste_description = "sharp tangy cheese"
	reagent_state = SOLID
	taste_mult = 3
	fallback_specific_heat = 1

/datum/reagent/nakarka/affect_ingest(mob/living/carbon/M, alien, removed, datum/reagents/holder)
	..()
	if(ishuman(M) && prob(5))
		to_chat(M, SPAN_WARNING("Your throat tingles slightly..."))

//
// Milk
//
