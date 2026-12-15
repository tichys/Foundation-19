

/datum/disease/prion
	pathogen_class = PATHOGEN_PRION
	form = "Prion"
	agent = "misfolded prion protein"
	viable_mobtypes = list(/mob/living/carbon/human)
	desc = "A transmissible misfolded protein that progressively destroys neural tissue."
	max_stages = 4
	mutable = FALSE
	disease_flags = 0
	spread_flags = DISEASE_SPREAD_BLOOD | DISEASE_SPREAD_SPECIAL
	incubation_period = 600
	prodromal_period = 180
	illness_duration = 100000
	convalescence_period = 0
	naturally_clears = FALSE

/datum/disease/prion/immune_susceptible()
	return FALSE

/datum/disease/prion/cure_chem_effect()
	return null

/datum/disease/prion/fatal_irreversible()
	return TRUE

/datum/disease/prion/decontamination_resistance()
	return 100

/datum/disease/bacterial
	pathogen_class = PATHOGEN_BACTERIAL
	form = "Bacterial infection"
	agent = "pathogenic bacteria"
	viable_mobtypes = list(/mob/living/carbon/human)
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN | DISEASE_SPREAD_CONTACT_FLUIDS
	desc = "A colony of bacteria reproducing within the host and releasing toxins."
	max_stages = 4
	var/toxin_damage_rate = 0.05

/datum/disease/bacterial/cure_chem_effect()
	return CE_ANTIBIOTIC

/datum/disease/bacterial/produces_toxin()
	return TRUE

/datum/disease/bacterial/ApplyPathogenEffects(dt)
	var/mob/living/carbon/C = affected_mob
	if(!istype(C) || C.stat == DEAD || !produces_toxin())
		return
	var/fraction = clamp(viral_load / max(1, max_viral_load), 0, 1)
	if(fraction <= 0)
		return
	C.adjustToxLoss(toxin_damage_rate * fraction * dt)

/datum/disease/fungal
	pathogen_class = PATHOGEN_FUNGAL
	form = "Fungal infection"
	agent = "fungal spores"
	viable_mobtypes = list(/mob/living/carbon/human)
	spread_flags = DISEASE_SPREAD_AIRBORNE | DISEASE_SPREAD_CONTACT_SKIN
	desc = "Opportunistic fungal growth that takes hold when the host's defenses are weak."
	max_stages = 4

/datum/disease/fungal/cure_chem_effect()
	return CE_ANTIFUNGAL

/datum/disease/fungal/needs_immunosuppression()
	return TRUE

/datum/disease/protozoan
	pathogen_class = PATHOGEN_PROTOZOAN
	form = "Protozoan infection"
	agent = "protozoa"
	viable_mobtypes = list(/mob/living/carbon/human)
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS | DISEASE_SPREAD_CONTACT_SKIN
	desc = "A single-celled protozoan parasite replicating within the host."
	max_stages = 4

/datum/disease/protozoan/cure_chem_effect()
	return CE_ANTIPROTOZOAL

/datum/disease/helminth
	pathogen_class = PATHOGEN_HELMINTH
	form = "Helminth infection"
	agent = "parasitic worms"
	viable_mobtypes = list(/mob/living/carbon/human)
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS | DISEASE_SPREAD_CONTACT_SKIN
	desc = "Macroscopic parasitic worms infesting the host, their burden fixed by exposure."
	max_stages = 3
	max_viral_load = 40

/datum/disease/helminth/agent_replicates()
	return FALSE

/datum/disease/helminth/cure_chem_effect()
	return CE_ANTIPARASITE

/datum/disease/anomalous
	pathogen_class = PATHOGEN_ANOMALOUS
	form = "Anomalous pathogen"
	agent = "anomalous agent"
	viable_mobtypes = list(/mob/living/carbon/human)
	desc = "An infectious anomaly with biology that defies conventional classification."
