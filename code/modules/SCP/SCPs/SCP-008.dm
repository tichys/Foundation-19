/datum/reagent/scp008
	name = "008 Prions"
	description = "An oily substance which slowly churns of its own accord."
	taste_description = "decaying blood"
	color = "#540000"
	taste_mult = 5
	metabolism = REM
	overdose = 200
	hidden_from_codex = TRUE
	heating_products = null
	heating_point = null
	should_admin_log = TRUE

/datum/reagent/scp008/affect_blood(mob/living/carbon/M, alien, removed)
	if(!ishuman(M))
		return
	var/mob/living/carbon/human/H = M

	if(!(H.species.name in GLOB.zombie_species) || isspecies(H, SPECIES_DIONA) || H.isSynthetic())
		remove_self(volume)
		return

	if(!M.SCP)
		var/SCP008_instance_count = 1
		for(var/mob/living/carbon/human/instance in GLOB.SCP_list)
			if(isspecies(instance, SPECIES_ZOMBIE))
				SCP008_instance_count++

		M.SCP = new /datum/scp(
		M, // Ref to actual SCP atom
		"", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_EUCLID, //Obj Class
		"008-[SCP008_instance_count]", //Numerical Designation
		SCP_PLAYABLE
	)

	var/already_infected = FALSE
	for(var/datum/disease/D in H.diseases)
		if(istype(D, /datum/disease/prion/scp008))
			already_infected = TRUE
			break
	if(!already_infected)
		H.ForceContractDisease(new /datum/disease/prion/scp008(), FALSE, TRUE)

/datum/reagent/scp008/affect_touch(mob/living/carbon/M, alien, removed)
	affect_blood(M, alien, removed * 0.5)

/datum/reagent/scp008/affect_ingest(mob/living/carbon/M, alien, removed)
	affect_blood(M, alien, removed)

/datum/disease/prion/scp008
	name = "SCP-008"
	desc = "A prion-like agent that necrotizes tissue and drives the host into a ravenous, infectious state."
	agent = "008 prion"
	incubation_period = 120
	prodromal_period = 90
	illness_duration = 100000
	process_dead = TRUE

/datum/disease/prion/scp008/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.isSynthetic() || isspecies(H, SPECIES_ZOMBIE))
		return
	if(phase == DISEASE_PHASE_INCUBATION)
		return
	var/fraction = max(0.05, get_load_fraction())
	H.adjustBrainLoss(fraction * 0.15 * dt)
	H.bodytemperature = min(H.bodytemperature + 6 * fraction * dt, H.species.heat_level_2)
	if(fraction >= 0.5)
		H.hallucination(50, min(50, round(fraction * 50)))
	if(prob(3 * fraction))
		H.emote(pick("twitch", "shiver"))
	if(prob(2))
		to_chat(H, SPAN_WARNING(pick("You feel uncomfortably warm.", "Your muscles cramp.", "You feel dizzy.", "Your skin itches.")))
	if(H.getBrainLoss() >= 140)
		H.zombify()
	else if(phase == DISEASE_PHASE_ILLNESS && get_load_fraction() >= 0.85 && prob(5))
		H.zombify()
