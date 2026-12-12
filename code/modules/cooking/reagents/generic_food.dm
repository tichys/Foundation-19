/datum/reagent/condiment
	fallback_specific_heat = 1

//
//Lipozine?
//
/datum/reagent/condiment/gravy
	name = "Gravy"
	description = "A thick sauce made from the juice of meat that occurs naturally during cooking."
	taste_description = "gravy"
	color = "#a36a35"
	condiment_desc = "A thick meaty sauce for your dishes."
	taste_mult = 3

//
// Chemistry things people probably shouldnt eat.
//
/datum/reagent/nutriment/protein/cheese // Also bad for skrell.
	name = "Cheese"
	color = "#EDB91F"
	taste_description = "cheese"

//
//Fats
//
/datum/reagent/nutriment/protein/seafood // Good for Skrell!
	name = "Seafood Protein"
	color = "#f5f4e9"
	taste_description = "fish"
/datum/reagent/nutriment/protein/seafood/cosmozoan
	name = "Cosmozoan Protein"
	taste_description = "cold, bitter slime"

/datum/reagent/nutriment/protein/seafood/cosmozoan/affect_ingest(mob/living/carbon/M, alien, removed, datum/reagents/holder)
	M.add_chemical_effect(CE_PAINKILLER, 10)
/datum/reagent/nutriment/protein/seafood/mollusc
	name = "Mollusc Protein"
	taste_description = "cold, bitter slime"
/datum/reagent/nutriment/protein/tofu //Good for Skrell!
	name = "Tofu Protein"
	color = "#fdffa8"
	taste_description = "tofu"
/datum/reagent/nutriment/pumpkinpulp
	name = "Pumpkin Pulp"
	description = "The gooey insides of a slain pumpkin. This day is the greatest..."
	color = "#f9ab28"
	taste_description = "gooey pumpkin"
	condiment_name = "Pumpkin Pulp Jar"
	condiment_desc = "An orange jar with a picture of a pumpkin on its label. Spooky."
	condiment_icon_state = "pumpkinpulp"
	condiment_center_of_mass = "x=16;y=8"
