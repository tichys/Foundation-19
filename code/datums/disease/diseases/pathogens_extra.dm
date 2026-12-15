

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
