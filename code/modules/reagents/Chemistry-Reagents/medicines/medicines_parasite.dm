/datum/reagent/medicine/antiparasitic
	name = "Antiparasitic"
	description = "A broad-spectrum vermifuge that purges internal parasites."
	taste_description = "bitter medicine"
	color = "#8ba85a"
	metabolism = REM * 0.5

/datum/reagent/medicine/antiparasitic/affect_blood(mob/living/carbon/M, alien, removed)
	if(alien == IS_DIONA)
		return
	M.add_chemical_effect(CE_ANTIPARASITE, 2)

/datum/reagent/medicine/antifungal
	name = "Fluconazole"
	description = "An antifungal agent that clears fungal infections."
	taste_description = "chalky medicine"
	color = "#dfe9c9"
	metabolism = REM * 0.5

/datum/reagent/medicine/antifungal/affect_blood(mob/living/carbon/M, alien, removed)
	if(alien == IS_DIONA)
		return
	M.add_chemical_effect(CE_ANTIFUNGAL, 1)

/datum/reagent/medicine/antiprotozoal
	name = "Metronidazole"
	description = "An antiprotozoal agent that clears protozoan and amoebic infections."
	taste_description = "metallic medicine"
	color = "#c9d2df"
	metabolism = REM * 0.5

/datum/reagent/medicine/antiprotozoal/affect_blood(mob/living/carbon/M, alien, removed)
	if(alien == IS_DIONA)
		return
	M.add_chemical_effect(CE_ANTIPROTOZOAL, 1)

/datum/reagent/toxin/nerveworm_eggs
	name = "Nerve worm eggs"
	description = "Microscopic eggs that hatch into painful nerve flukes inside a host."
	taste_description = "something wriggling"
	color = "#b8b060"

/datum/reagent/toxin/nerveworm_eggs/affect_blood(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	var/mob/living/carbon/human/H = M
	if(prob(2))
		H.infest_with_parasite(/obj/item/organ/internal/parasite/nerveworm, H.get_organ(BP_L_ARM), 100)

/datum/reagent/toxin/heartworm_eggs
	name = "Heart worm eggs"
	description = "Tiny eggs that mature into heart flukes within a host's chest."
	taste_description = "iron and rot"
	color = "#a86a5a"

/datum/reagent/toxin/heartworm_eggs/affect_blood(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	var/mob/living/carbon/human/H = M
	if(prob(2))
		H.infest_with_parasite(/obj/item/organ/internal/parasite/heartworm, H.get_organ(BP_CHEST), 100)

/datum/reagent/toxin/malignant_cells
	name = "Malignant cells"
	description = "Runaway cells that seed malignant growths in living tissue."
	taste_description = "nothing good"
	color = "#7a3a4a"

/datum/reagent/toxin/malignant_cells/affect_blood(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	var/mob/living/carbon/human/H = M
	if(prob(2))
		H.infest_with_parasite(/obj/item/organ/internal/parasite/malignant_tumour, H.get_organ(BP_CHEST), 100)

/datum/reagent/toxin/parasite_water
	name = "Contaminated water"
	description = "Foul water teeming with unidentifiable parasites and cysts."
	taste_description = "filth"
	color = "#6a7a55"

/datum/reagent/toxin/parasite_water/affect_blood(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	var/mob/living/carbon/human/H = M
	if(prob(2))
		var/list/choices = list(
			/obj/item/organ/internal/parasite/nerveworm,
			/obj/item/organ/internal/parasite/heartworm,
			/obj/item/organ/internal/parasite/benign_tumour,
		)
		var/parasite_type = pick(choices)
		H.infest_with_parasite(parasite_type, H.get_organ(pick(BP_L_ARM, BP_CHEST, BP_L_LEG)), 100)

/obj/item/reagent_containers/glass/bottle/parasite_sample
	name = "parasite sample vial"
	desc = "A sealed, chilled vial of live parasite eggs intended for research."

/obj/item/reagent_containers/glass/bottle/parasite_sample/New()
	. = ..()
	reagents.add_reagent(/datum/reagent/toxin/nerveworm_eggs, 5)
	reagents.add_reagent(/datum/reagent/toxin/heartworm_eggs, 5)
/datum/reagent/toxin/nerveworm_eggs/affect_ingest(mob/living/carbon/M, alien, removed)
	affect_blood(M, alien, removed)

/datum/reagent/toxin/heartworm_eggs/affect_ingest(mob/living/carbon/M, alien, removed)
	affect_blood(M, alien, removed)

/datum/reagent/toxin/malignant_cells/affect_ingest(mob/living/carbon/M, alien, removed)
	affect_blood(M, alien, removed)

/datum/reagent/toxin/parasite_water/affect_ingest(mob/living/carbon/M, alien, removed)
	affect_blood(M, alien, removed)

/obj/item/reagent_containers/food/snacks/meat/contaminated_ration
	name = "rancid meat"
	desc = "A hunk of spoiled meat crawling with something just beneath the surface."

/obj/item/reagent_containers/food/snacks/meat/contaminated_ration/New()
	. = ..()
	reagents.add_reagent(/datum/reagent/toxin/parasite_water, 5)
	reagents.add_reagent(/datum/reagent/toxin/nerveworm_eggs, 3)

/obj/item/reagent_containers/food/snacks/meat/pathogen_ration
	name = "tainted meat"
	desc = "A slab of undercooked meat crawling with something just beneath the surface."

/obj/item/reagent_containers/food/snacks/meat/pathogen_ration/New()
	. = ..()
	reagents.add_reagent(/datum/reagent/toxin/pathogen_meat, 5)

/datum/reagent/toxin/pathogen_water
	name = "Contaminated water"
	description = "Foul water carrying enteric pathogens."
	taste_description = "filth"
	color = "#6a7a55"

/datum/reagent/toxin/pathogen_water/affect_ingest(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	if(prob(2))
		M.ForceContractDisease(new /datum/disease/bacterial/cholera(), FALSE, TRUE)
	if(prob(2))
		M.ForceContractDisease(new /datum/disease/protozoan/dysentery(), FALSE, TRUE)

/datum/reagent/toxin/pathogen_meat
	name = "Contaminated meat"
	description = "Undercooked meat riddled with parasitic cysts."
	taste_description = "rot"
	color = "#7a3a3a"

/datum/reagent/toxin/pathogen_meat/affect_ingest(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	if(prob(3))
		M.ForceContractDisease(new /datum/disease/helminth/ascariasis(), FALSE, TRUE)
	if(prob(1))
		M.ForceContractDisease(new /datum/disease/prion/spongiform(), FALSE, TRUE)
