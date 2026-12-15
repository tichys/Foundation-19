/datum/event/disease_outbreak
	announceWhen = 100

	var/virus_type
	// Affects the maximum amount of symptoms and level of symptoms in advanced diseases
	var/max_severity = 3

/datum/event/disease_outbreak/announce()
	GLOB.using_map.level_x_biohazard_announcement(7)

/datum/event/disease_outbreak/setup()
	announceWhen = rand(100, 250)

/datum/event/disease_outbreak/start()
	var/advanced_virus = FALSE
	max_severity = severity * 2 + prob(50)
	if(!virus_type && prob(20 + (10 * max_severity)))
		advanced_virus = TRUE

	if(!virus_type && !advanced_virus)
		switch(severity)
			if(EVENT_LEVEL_MAJOR) // TODO: Somewhat dangerous non-advanced diseases
				// virus_type = pick()
				advanced_virus = TRUE
			if(EVENT_LEVEL_MODERATE)
				var/moderate_random = SSdisease.get_random_pathogen_type()
				virus_type = (moderate_random && prob(60)) ? moderate_random : pick(/datum/disease/cold, /datum/disease/advance/conspiracy)
			if(EVENT_LEVEL_MUNDANE)
				var/mundane_random = SSdisease.get_random_pathogen_type()
				virus_type = (mundane_random && prob(40)) ? mundane_random : pick(/datum/disease/advance/flu, /datum/disease/advance/cold)

	var/datum/disease/D
	if(!advanced_virus)
		D = new virus_type()
	else
		D = new /datum/disease/advance/random(max_severity, max_severity)

	for(var/mob/living/carbon/human/H in shuffle(SSmobs.mob_list))
		var/turf/T = get_turf(H)
		if(!T)
			continue
		if(!(T.z in affecting_z))
			continue
		if(!H.client)
			continue
		if(H.stat == DEAD)
			continue
		// don't infect someone that already has a disease
		if(LAZYLEN(H.diseases))
			continue
		if(!H.CanContractDisease(D))
			continue

		H.ForceContractDisease(D, FALSE, TRUE)

		if(advanced_virus)
			var/datum/disease/advance/A = D
			var/list/name_symptoms = list() //for feedback
			for(var/datum/symptom/S in A.symptoms)
				name_symptoms += S.name
			message_admins("An event has triggered a random advanced virus outbreak on [key_name_admin(H)]! It has these symptoms: [english_list(name_symptoms)]")
			log_game("An event has triggered a random advanced virus outbreak on [key_name(H)]! It has these symptoms: [english_list(name_symptoms)]")
		else
			message_admins("An event has triggered a virus outbreak on [key_name_admin(H)]! Disease type is: [D.type]")
			log_game("An event has triggered a virus outbreak on [key_name(H)]! Disease type is: [D.type]")
		break

/hook/roundstart/proc/seed_initial_infection()
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(seed_roundstart_infection), 5), 60 SECONDS)
	return 1

/proc/pick_roundstart_disease()
	var/list/pool = list()
	for(var/path in SSdisease.pathogen_types)
		if(ispath(path, /datum/disease/prion))
			continue
		pool += path
	pool += SSdisease.advance_types
	if(!length(pool))
		return null
	var/chosen_type = pick(pool)
	return new chosen_type()

/proc/seed_roundstart_infection(attempts_left = 5)
	if(attempts_left <= 0)
		return
	if(length(GLOB.clients) < 15)
		return
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(!H.client || H.stat == DEAD || H.isSynthetic())
			continue
		if(isspecies(H, SPECIES_ZOMBIE))
			continue
		candidates += H
	if(!length(candidates))
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(seed_roundstart_infection), attempts_left - 1), 60 SECONDS)
		return
	for(var/mob/living/carbon/human/victim in shuffle(candidates))
		var/datum/disease/D = pick_roundstart_disease()
		if(!D)
			return
		if(victim.ForceContractDisease(D, FALSE, TRUE))
			message_admins("Roundstart infection seeded: [D.name] ([D.pathogen_class]) in [key_name_admin(victim)].")
			log_game("Roundstart infection seeded: [D.name] ([D.pathogen_class]) in [key_name(victim)].")
			return
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(seed_roundstart_infection), attempts_left - 1), 60 SECONDS)
