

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




GLOBAL_LIST_EMPTY(pathogen_contaminations)

/datum/pathogen_contamination
	var/datum/disease/sample
	var/load = 0
	
	var/decay_rate = 0.2
	var/expire_at = 0

/datum/pathogen_contamination/New(datum/disease/source, amount)
	..()
	if(!source)
		return
	sample = source.Copy()
	load = amount
	decay_rate = 0.2 + source.decontamination_resistance() * 0.01
	expire_at = world.time + (5 MINUTES)

/datum/pathogen_contamination/Destroy()
	sample = null
	return ..()

/proc/contaminate_turf(turf/T, datum/disease/source, amount = 0)
	if(!isturf(T) || !source || amount <= 0)
		return
	var/list/contams = GLOB.pathogen_contaminations[T]
	if(!contams && length(GLOB.pathogen_contaminations) > 500)
		return
	if(!contams)
		contams = list()
		GLOB.pathogen_contaminations[T] = contams
	for(var/datum/pathogen_contamination/PC in contams)
		if(PC.sample && PC.sample.type == source.type)
			PC.load = min(PC.load + amount, 100)
			PC.expire_at = world.time + (5 MINUTES)
			return
	contams += new /datum/pathogen_contamination(source, amount)

/proc/clear_pathogen_contamination(turf/T)
	var/list/contams = GLOB.pathogen_contaminations[T]
	if(!contams)
		return
	for(var/datum/pathogen_contamination/PC in contams.Copy())
		if(PC.sample && PC.sample.decontamination_resistance() >= 100)
			continue
		contams -= PC
		qdel(PC)
	if(!contams.len)
		GLOB.pathogen_contaminations -= T

SUBSYSTEM_DEF(pathogens)
	name = "Pathogens"
	wait = 5 SECONDS

/datum/controller/subsystem/pathogens/fire(resumed = 0)
	var/list/turf_list = GLOB.pathogen_contaminations
	for(var/turf/T in turf_list.Copy())
		if(!isturf(T))
			turf_list -= T
			continue
		var/list/contams = turf_list[T]
		if(!contams)
			turf_list -= T
			continue
		var/step = wait / 10
		for(var/datum/pathogen_contamination/PC in contams.Copy())
			PC.load -= PC.decay_rate * step
			if(PC.load <= 0 || world.time > PC.expire_at)
				contams -= PC
				qdel(PC)
				continue
			for(var/mob/living/carbon/C in T)
				PC.sample.TryContract(C, PC.load * 0.05, PC.sample.GetAirbornePPE(C))
		if(!contams.len)
			turf_list -= T




/datum/disease/prion/spongiform
	name = "Spongiform Encephalopathy"
	desc = "A prion disease that slowly vacuolates the brain, causing progressive neurological decline."
	agent = "prion protein"
	incubation_period = 600
	prodromal_period = 180

/datum/disease/prion/spongiform/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	if(phase != DISEASE_PHASE_ILLNESS)
		return
	var/fraction = get_load_fraction()
	H.adjustBrainLoss(fraction * 0.08 * dt)
	if(prob(6))
		to_chat(H, SPAN_WARNING(pick("Your hands tremble.", "You lose your train of thought.", "A wave of dizziness washes over you.", "You feel unsteady on your feet.")))
	if(prob(2))
		H.emote(pick("shiver", "twitch"))

/datum/disease/protozoan/amoeba
	name = "Amoebic Meningoencephalitis"
	desc = "A fulminant amoebic infection of the brain, contracted from contaminated warm water."
	agent = "Naegleria-like amoeba"
	incubation_period = 120
	prodromal_period = 60
	illness_duration = 900

/datum/disease/protozoan/amoeba/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD || phase == DISEASE_PHASE_INCUBATION)
		return
	var/fraction = get_load_fraction()
	H.adjustBrainLoss(fraction * 0.2 * dt)
	if(prob(5))
		to_chat(H, SPAN_DANGER(pick("Your head is pounding!", "Your neck feels stiff.", "Bright light is agony.", "You cannot stop shivering.")))

/datum/disease/protozoan/dysentery
	name = "Amebic Dysentery"
	desc = "An intestinal amoebic infection causing severe diarrhea and dehydration."
	agent = "Entamoeba-like amoeba"
	incubation_period = 240
	prodromal_period = 90
	illness_duration = 900

/datum/disease/protozoan/dysentery/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_enteric(H, dt, get_load_fraction(), 1)

/datum/disease/bacterial/sepsis
	name = "Sepsis"
	desc = "A systemic bacterial infection causing fever, hypotension and widespread organ stress."
	agent = "opportunistic bacteria"
	incubation_period = 120
	prodromal_period = 60
	illness_duration = 720
	toxin_damage_rate = 0.08

/datum/disease/bacterial/sepsis/ApplyPathogenEffects(dt)
	..()
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD || phase != DISEASE_PHASE_ILLNESS)
		return
	var/fraction = get_load_fraction()
	H.bodytemperature = min(H.species.heat_level_2, H.bodytemperature + 2 * fraction * dt)
	if(prob(4))
		to_chat(H, SPAN_WARNING(pick("You feel feverish and weak.", "Your skin is clammy.", "Your heart is racing.", "You feel short of breath.")))

/datum/disease/bacterial/cholera
	name = "Cholera"
	desc = "A waterborne bacterial infection causing profuse watery diarrhea and rapid dehydration."
	agent = "Vibrio-like bacteria"
	incubation_period = 180
	prodromal_period = 60
	illness_duration = 900
	toxin_damage_rate = 0.02

/datum/disease/bacterial/cholera/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_enteric(H, dt, fraction, 1.3)
	syndrome_toxin(H, dt, fraction, 0.5)

/datum/disease/fungal/aspergillosis
	name = "Invasive Aspergillosis"
	desc = "A fungal infection of the lungs that spreads aggressively in immunocompromised hosts."
	agent = "Aspergillus-like fungus"
	incubation_period = 300
	prodromal_period = 120
	illness_duration = 1200

/datum/disease/fungal/aspergillosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD || phase != DISEASE_PHASE_ILLNESS)
		return
	var/fraction = get_load_fraction()
	H.adjustOxyLoss(fraction * 0.1 * dt)
	if(prob(4))
		to_chat(H, SPAN_WARNING(pick("You cough up something dark.", "Your chest feels tight.", "It hurts to breathe.")))

/datum/disease/helminth/ascariasis
	name = "Ascariasis"
	desc = "A roundworm infestation of the intestines that can obstruct the bowel."
	agent = "Ascaris-like roundworm"
	incubation_period = 300
	prodromal_period = 120
	naturally_clears = FALSE

/datum/disease/helminth/ascariasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	var/fraction = get_load_fraction()
	H.adjust_nutrition(-1.5 * fraction * dt)
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("Your abdomen aches.", "You feel something moving in your gut.", "You feel bloated and nauseous.")))

/datum/disease/helminth/hookworm
	name = "Hookworm Infestation"
	desc = "Intestinal hookworms that feed on blood, causing chronic anemia."
	agent = "Hookworm"
	incubation_period = 360
	prodromal_period = 120
	naturally_clears = FALSE

/datum/disease/helminth/hookworm/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	var/fraction = get_load_fraction()
	H.adjust_nutrition(-1 * fraction * dt)
	if(prob(2))
		H.adjustBruteLoss(1)
		to_chat(H, SPAN_WARNING("You feel faint and short of breath."))




/datum/disease/bacterial/tuberculosis
	name = "Tuberculosis"
	desc = "A chronic airborne bacterial infection of the lungs that causes a persistent cough and wasting."
	agent = "Mycobacterium tuberculosis"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 600
	prodromal_period = 180
	illness_duration = 6000
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/bacterial/tuberculosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_respiratory(H, dt, fraction, 1.2)
	syndrome_fever(H, dt, fraction, 0.5)
	if(prob(1.5 * fraction))
		H.emote("cough")
		H.drip(rand(1, 3))
		var/turf/blood_turf = get_step(H, H.dir)
		if(blood_turf)
			blood_splatter(blood_turf, H, 0)
		H.visible_message(SPAN_WARNING("\The [H] coughs up a spray of blood!"), SPAN_WARNING("You cough up blood!"))

/datum/disease/bacterial/anthrax
	name = "Anthrax"
	desc = "A spore-forming bacterium that causes severe systemic infection and necrosis."
	agent = "Bacillus anthracis"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN | DISEASE_SPREAD_BLOOD
	incubation_period = 120
	prodromal_period = 60
	illness_duration = 900
	severity = DISEASE_SEVERITY_BIOHAZARD

/datum/disease/bacterial/anthrax/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_toxin(H, dt, fraction, 1.5)
	syndrome_fever(H, dt, fraction, 1)
	syndrome_hemorrhagic(H, dt, fraction, 0.5)

/datum/disease/bacterial/tetanus
	name = "Tetanus"
	desc = "A wound bacterium whose toxin locks the muscles into spasms."
	agent = "Clostridium tetani"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 300
	prodromal_period = 90
	illness_duration = 1200
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/bacterial/tetanus/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_paralysis(H, dt, fraction, 1.5)
	syndrome_musculoskeletal(H, dt, fraction, 1)
	syndrome_toxin(H, dt, fraction, 0.4)

/datum/disease/bacterial/botulism
	name = "Botulism"
	desc = "A foodborne bacterium whose toxin causes progressive flaccid paralysis."
	agent = "Clostridium botulinum"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 240
	prodromal_period = 60
	illness_duration = 1200
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/bacterial/botulism/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_paralysis(H, dt, fraction, 1.5)
	syndrome_neurological(H, dt, fraction, 0.5)

/datum/disease/bacterial/plague
	name = "Bubonic Plague"
	desc = "A severe plague bacterium spread by fleas and respiratory droplets."
	agent = "Yersinia pestis"
	spread_flags = DISEASE_SPREAD_AIRBORNE | DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 180
	prodromal_period = 60
	illness_duration = 900
	severity = DISEASE_SEVERITY_BIOHAZARD

/datum/disease/bacterial/plague/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_fever(H, dt, fraction, 1.2)
	syndrome_toxin(H, dt, fraction, 1)
	syndrome_hemorrhagic(H, dt, fraction, 0.6)

/datum/disease/bacterial/typhoid
	name = "Typhoid Fever"
	desc = "A waterborne bacterium causing prolonged fever and abdominal illness."
	agent = "Salmonella typhi"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 300
	prodromal_period = 90
	illness_duration = 1800
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/bacterial/typhoid/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_enteric(H, dt, fraction, 1)
	syndrome_fever(H, dt, fraction, 0.8)

/datum/disease/bacterial/meningitis
	name = "Bacterial Meningitis"
	desc = "An infection of the membranes surrounding the brain and spinal cord."
	agent = "Neisseria meningitidis"
	spread_flags = DISEASE_SPREAD_AIRBORNE | DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 180
	prodromal_period = 60
	illness_duration = 900
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/bacterial/meningitis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 2)
	syndrome_fever(H, dt, fraction, 1)

/datum/disease/bacterial/diphtheria
	name = "Diphtheria"
	desc = "An airborne bacterium that coats the throat in a membrane and releases toxin."
	agent = "Corynebacterium diphtheriae"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 240
	prodromal_period = 90
	illness_duration = 1200
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/bacterial/diphtheria/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_respiratory(H, dt, fraction, 1.5)
	syndrome_toxin(H, dt, fraction, 0.5)

/datum/disease/bacterial/pertussis
	name = "Pertussis"
	desc = "A highly contagious airborne bacterium causing violent coughing fits."
	agent = "Bordetella pertussis"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 300
	prodromal_period = 90
	illness_duration = 1800
	severity = DISEASE_SEVERITY_MEDIUM

/datum/disease/bacterial/pertussis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_respiratory(H, dt, fraction, 1)
	if(phase == DISEASE_PHASE_ILLNESS && prob(3 * fraction))
		H.emote("cough")
		H.Stun(10)
	syndrome_fever(H, dt, fraction, 0.3)

/datum/disease/bacterial/staphylococcus
	name = "Staphylococcal Infection"
	desc = "An opportunistic skin and wound bacterium that can seed systemic infection."
	agent = "Staphylococcus aureus"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 120
	prodromal_period = 60
	illness_duration = 900
	severity = DISEASE_SEVERITY_MEDIUM

/datum/disease/bacterial/staphylococcus/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_toxin(H, dt, fraction, 0.8)
	syndrome_dermatologic(H, dt, fraction, 0.5)

/datum/disease/bacterial/salmonellosis
	name = "Salmonellosis"
	desc = "A foodborne bacterium causing gastroenteritis."
	agent = "Salmonella enterica"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 180
	prodromal_period = 60
	illness_duration = 900
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/bacterial/salmonellosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_enteric(H, dt, fraction, 1.2)

/datum/disease/bacterial/brucellosis
	name = "Brucellosis"
	desc = "A chronic systemic bacterium transmitted from animals and contaminated food."
	agent = "Brucella abortus"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 400
	prodromal_period = 120
	illness_duration = 2400
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/bacterial/brucellosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_fever(H, dt, fraction, 1)
	syndrome_musculoskeletal(H, dt, fraction, 0.6)

/datum/disease/bacterial/leprosy
	name = "Leprosy"
	desc = "A slow chronic bacterium that damages skin and peripheral nerves."
	agent = "Mycobacterium leprae"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 1200
	prodromal_period = 240
	illness_duration = 100000
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/bacterial/leprosy/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_dermatologic(H, dt, fraction, 0.6)
	syndrome_neurological(H, dt, fraction, 0.4)

/datum/disease/fungal/candidiasis
	name = "Candidiasis"
	desc = "An opportunistic yeast infection that flourishes in immunocompromised hosts."
	agent = "Candida albicans"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 300
	prodromal_period = 120
	illness_duration = 1800
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/fungal/candidiasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_dermatologic(H, dt, fraction, 0.6)
	syndrome_enteric(H, dt, fraction, 0.3)

/datum/disease/fungal/cryptococcosis
	name = "Cryptococcosis"
	desc = "An airborne yeast that can invade the brain and cause meningitis."
	agent = "Cryptococcus neoformans"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 400
	prodromal_period = 150
	illness_duration = 2400
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/fungal/cryptococcosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1.5)
	syndrome_fever(H, dt, fraction, 0.5)
	syndrome_respiratory(H, dt, fraction, 0.5)

/datum/disease/fungal/histoplasmosis
	name = "Histoplasmosis"
	desc = "A fungal lung infection from inhaling spores from contaminated soil."
	agent = "Histoplasma capsulatum"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 400
	prodromal_period = 150
	illness_duration = 2400
	severity = DISEASE_SEVERITY_MEDIUM

/datum/disease/fungal/histoplasmosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_respiratory(H, dt, fraction, 1.2)
	syndrome_fever(H, dt, fraction, 0.6)

/datum/disease/fungal/coccidioidomycosis
	name = "Coccidioidomycosis"
	desc = "A spore-borne fungus that can cause pneumonia and disseminated disease."
	agent = "Coccidioides immitis"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 500
	prodromal_period = 180
	illness_duration = 2400
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/fungal/coccidioidomycosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_respiratory(H, dt, fraction, 1.2)
	syndrome_fever(H, dt, fraction, 0.8)
	syndrome_musculoskeletal(H, dt, fraction, 0.5)

/datum/disease/fungal/mucormycosis
	name = "Mucormycosis"
	desc = "An aggressive opportunistic mould that invades and necroses tissue."
	agent = "Mucorales"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 240
	prodromal_period = 90
	illness_duration = 1200
	severity = DISEASE_SEVERITY_BIOHAZARD

/datum/disease/fungal/mucormycosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_toxin(H, dt, fraction, 1)
	syndrome_dermatologic(H, dt, fraction, 1)
	syndrome_fever(H, dt, fraction, 0.5)

/datum/disease/fungal/dermatophytosis
	name = "Dermatophytosis"
	desc = "A common superficial fungal skin infection."
	agent = "Trichophyton"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 600
	prodromal_period = 180
	illness_duration = 6000
	severity = DISEASE_SEVERITY_NONTHREAT

/datum/disease/fungal/dermatophytosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_dermatologic(H, dt, get_load_fraction(), 0.5)

/datum/disease/fungal/pneumocystis
	name = "Pneumocystis Pneumonia"
	desc = "An opportunistic fungus that causes severe pneumonia in weakened hosts."
	agent = "Pneumocystis jirovecii"
	spread_flags = DISEASE_SPREAD_AIRBORNE
	incubation_period = 400
	prodromal_period = 120
	illness_duration = 2400
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/fungal/pneumocystis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_respiratory(H, dt, get_load_fraction(), 1.5)

/datum/disease/protozoan/malaria
	name = "Malaria"
	desc = "A mosquito-borne protozoan that destroys red blood cells in cyclical fevers."
	agent = "Plasmodium falciparum"
	spread_flags = DISEASE_SPREAD_SPECIAL
	incubation_period = 300
	prodromal_period = 120
	illness_duration = 2400
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/protozoan/malaria/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_fever(H, dt, fraction, 1)
	syndrome_hemorrhagic(H, dt, fraction, 0.5)
	syndrome_toxin(H, dt, fraction, 0.4)

/datum/disease/protozoan/toxoplasmosis
	name = "Toxoplasmosis"
	desc = "A protozoan from contaminated food or cat litter that can affect the brain."
	agent = "Toxoplasma gondii"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 400
	prodromal_period = 150
	illness_duration = 3000
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/protozoan/toxoplasmosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 0.4)
	if(prob(2 * fraction))
		H.hallucination(25, 10)

/datum/disease/protozoan/giardiasis
	name = "Giardiasis"
	desc = "A waterborne protozoan that colonizes the gut and causes diarrhea."
	agent = "Giardia lamblia"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 240
	prodromal_period = 90
	illness_duration = 1200
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/protozoan/giardiasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_enteric(H, dt, get_load_fraction(), 1.2)

/datum/disease/protozoan/leishmaniasis
	name = "Leishmaniasis"
	desc = "A vector-borne protozoan that ulcerates skin and can damage internal organs."
	agent = "Leishmania"
	spread_flags = DISEASE_SPREAD_SPECIAL
	incubation_period = 500
	prodromal_period = 180
	illness_duration = 3000
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/protozoan/leishmaniasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_dermatologic(H, dt, fraction, 1)
	syndrome_toxin(H, dt, fraction, 0.4)

/datum/disease/protozoan/trypanosomiasis
	name = "Sleeping Sickness"
	desc = "A vector-borne protozoan that invades the nervous system and disrupts sleep."
	agent = "Trypanosoma brucei"
	spread_flags = DISEASE_SPREAD_SPECIAL
	incubation_period = 400
	prodromal_period = 150
	illness_duration = 3000
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/protozoan/trypanosomiasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1)
	if(prob(40))
		H.adjust_drowsiness((2 * fraction * dt) SECONDS)

/datum/disease/protozoan/babesiosis
	name = "Babesiosis"
	desc = "A tick-borne protozoan that infects and destroys red blood cells."
	agent = "Babesia"
	spread_flags = DISEASE_SPREAD_SPECIAL
	incubation_period = 300
	prodromal_period = 120
	illness_duration = 1800
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/protozoan/babesiosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_hemorrhagic(H, dt, fraction, 0.8)
	syndrome_toxin(H, dt, fraction, 0.5)
	syndrome_fever(H, dt, fraction, 0.6)

/datum/disease/protozoan/cryptosporidiosis
	name = "Cryptosporidiosis"
	desc = "A chlorine-resistant waterborne protozoan causing watery diarrhea."
	agent = "Cryptosporidium"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 180
	prodromal_period = 60
	illness_duration = 1200
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/protozoan/cryptosporidiosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_enteric(H, dt, get_load_fraction(), 1.3)

/datum/disease/helminth/strongyloidiasis
	name = "Strongyloidiasis"
	desc = "A roundworm that burrows through skin and can autoinfect its host."
	agent = "Strongyloides stercoralis"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 300
	prodromal_period = 120
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_MEDIUM

/datum/disease/helminth/strongyloidiasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_enteric(H, dt, fraction, 0.6)
	syndrome_dermatologic(H, dt, fraction, 0.4)

/datum/disease/helminth/trichuriasis
	name = "Trichuriasis"
	desc = "A whipworm infestation of the large intestine."
	agent = "Trichuris trichiura"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 400
	prodromal_period = 150
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/helminth/trichuriasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_enteric(H, dt, get_load_fraction(), 0.8)

/datum/disease/helminth/enterobiasis
	name = "Pinworm Infection"
	desc = "A common intestinal pinworm causing intense perianal itching."
	agent = "Enterobius vermicularis"
	spread_flags = DISEASE_SPREAD_CONTACT_SKIN
	incubation_period = 400
	prodromal_period = 150
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_NONTHREAT

/datum/disease/helminth/enterobiasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_enteric(H, dt, fraction, 0.4)
	syndrome_dermatologic(H, dt, fraction, 0.6)

/datum/disease/helminth/taeniasis
	name = "Taeniasis"
	desc = "A tapeworm infestation acquired from undercooked meat."
	agent = "Taenia solium"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 600
	prodromal_period = 180
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_MINOR

/datum/disease/helminth/taeniasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_enteric(H, dt, get_load_fraction(), 1)

/datum/disease/helminth/cysticercosis
	name = "Cysticercosis"
	desc = "Tapeworm larvae that encyst in tissue, including the brain, causing seizures."
	agent = "Taenia solium larvae"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 800
	prodromal_period = 240
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_DANGEROUS

/datum/disease/helminth/cysticercosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1.5)
	if(phase == DISEASE_PHASE_ILLNESS && prob(2 * fraction))
		H.seizure()

/datum/disease/helminth/schistosomiasis
	name = "Schistosomiasis"
	desc = "A blood fluke acquired from contaminated fresh water."
	agent = "Schistosoma"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 500
	prodromal_period = 180
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/helminth/schistosomiasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_hemorrhagic(H, dt, fraction, 0.3)
	syndrome_toxin(H, dt, fraction, 0.5)
	syndrome_musculoskeletal(H, dt, fraction, 0.4)

/datum/disease/helminth/filariasis
	name = "Filariasis"
	desc = "A vector-borne worm that blocks lymphatic vessels and swells the limbs."
	agent = "Wuchereria bancrofti"
	spread_flags = DISEASE_SPREAD_SPECIAL
	incubation_period = 800
	prodromal_period = 240
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/helminth/filariasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_musculoskeletal(H, dt, fraction, 0.5)
	syndrome_fever(H, dt, fraction, 0.3)

/datum/disease/helminth/onchocerciasis
	name = "River Blindness"
	desc = "A vector-borne worm that damages skin and the eyes, potentially blinding the host."
	agent = "Onchocerca volvulus"
	spread_flags = DISEASE_SPREAD_SPECIAL
	incubation_period = 1000
	prodromal_period = 300
	naturally_clears = FALSE
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/helminth/onchocerciasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_dermatologic(H, dt, fraction, 0.6)
	syndrome_blindness(H, dt, fraction, 0.5)

/datum/disease/helminth/trichinosis
	name = "Trichinosis"
	desc = "A worm acquired from undercooked meat that encysts in muscle."
	agent = "Trichinella spiralis"
	spread_flags = DISEASE_SPREAD_CONTACT_FLUIDS
	incubation_period = 400
	prodromal_period = 150
	illness_duration = 2400
	severity = DISEASE_SEVERITY_HARMFUL

/datum/disease/helminth/trichinosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_musculoskeletal(H, dt, fraction, 1.2)
	syndrome_fever(H, dt, fraction, 0.6)

/datum/disease/prion/kuru
	name = "Kuru"
	desc = "A prion disease transmitted by consuming contaminated neural tissue, causing tremors and decline."
	agent = "kuru prion"
	incubation_period = 800
	prodromal_period = 300

/datum/disease/prion/kuru/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1.2)
	if(prob(3 * fraction))
		H.emote("shiver")

/datum/disease/prion/vcjd
	name = "Variant CJD"
	desc = "A prion disease from contaminated tissue that rapidly destroys the brain."
	agent = "vCJD prion"
	incubation_period = 700
	prodromal_period = 240

/datum/disease/prion/vcjd/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1.5)
	syndrome_dermatologic(H, dt, fraction, 0.2)

/datum/disease/prion/fatal_insomnia
	name = "Fatal Familial Insomnia"
	desc = "A prion disease that destroys the sleep centers of the brain."
	agent = "FFI prion"
	incubation_period = 700
	prodromal_period = 240

/datum/disease/prion/fatal_insomnia/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1)
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("You cannot sleep.", "Your body refuses rest.", "You feel wide awake and exhausted at once.")))
		H.adjust_drowsiness(-5 SECONDS)

/datum/disease/prion/gss
	name = "Gerstmann-Straussler-Scheinker"
	desc = "A hereditable prion disease causing progressive ataxia and dementia."
	agent = "GSS prion"
	incubation_period = 900
	prodromal_period = 300

/datum/disease/prion/gss/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_neurological(H, dt, fraction, 1.2)
	if(prob(3 * fraction))
		H.set_dizzy_if_lower(10 SECONDS)
