// SCP-themed chemistry that exercises the extended reaction engine:
// temperature-driven purity, impurity byproducts, and multi-product reactions.

/datum/reagent/medicine/scp/stabilized_dylovene
	name = "Stabilized Dylovene"
	description = "A refined antitoxin whose potency depends on how cleanly it was synthesized."
	color = "#3fbf7f"
	scannable = TRUE
	overdose = REAGENTS_OVERDOSE * 2
	value = 6

/datum/reagent/medicine/scp/stabilized_dylovene/affect_blood(mob/living/carbon/M, alien, removed)
	if(alien == IS_DIONA)
		return
	var/p = get_purity()
	M.adjustToxLoss(-6 * removed * p)
	if(ishuman(M))
		var/mob/living/carbon/human/H = M
		if(H.sanity)
			H.adjust_sanity(0.2 * p)

// Single product. Run it near 340K for a clean yield; too far off-temp leaves
// ammonia waste and a weaker batch (lower purity scales both yield and effect).
/datum/chemical_reaction/scp/stabilized_dylovene
	name = "Stabilized Dylovene"
	required_reagents = list(/datum/reagent/medicine/dylovene = 1, /datum/reagent/water = 1, /datum/reagent/sugar = 1)
	result = /datum/reagent/medicine/scp/stabilized_dylovene
	result_amount = 3
	ideal_temperature = 340
	byproducts = list(/datum/reagent/ammonia = 1)
	mix_message = "The mixture clarifies into a faintly luminous green."

// Multi-product reaction: yields the stabilized compound plus recovered bicaridine,
// with acetone waste when run impurely.
/datum/chemical_reaction/scp/bifurcated_stimulant
	name = "Bifurcated Stimulant"
	required_reagents = list(/datum/reagent/medicine/dylovene = 1, /datum/reagent/medicine/bicaridine = 1)
	result = /datum/reagent/medicine/scp/stabilized_dylovene
	result_amount = 2
	results = list(/datum/reagent/medicine/bicaridine = 1)
	ideal_temperature = 310
	byproducts = list(/datum/reagent/acetone = 1)
	mix_message = "The solution splits into two layers before recombining."
