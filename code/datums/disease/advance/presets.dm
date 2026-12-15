//Randomly generated Disease, for virus crates and events
/datum/disease/advance/random
	name = "Experimental Disease"
	desc = "An naturally formed variant of an engineered disease which can contain a multitude of symptoms."
	form = "Mutated Advance Disease"
	copy_type = /datum/disease/advance

/datum/disease/advance/random/New(max_symptoms, max_level = 8)
	if(!max_symptoms)
		max_symptoms = rand(1, VIRUS_SYMPTOM_LIMIT)
	var/list/datum/symptom/possible_symptoms = list()
	for(var/symptom in subtypesof(/datum/symptom))
		var/datum/symptom/S = symptom
		if(initial(S.level) > max_level)
			continue
		if(initial(S.level) <= 0) //unobtainable symptoms
			continue
		possible_symptoms += S
	for(var/i in 1 to max_symptoms)
		var/datum/symptom/chosen_symptom = pick_n_take(possible_symptoms)
		if(chosen_symptom)
			var/datum/symptom/S = new chosen_symptom
			symptoms += S
	Refresh()

	name = "Sample #[rand(1,10000)]"

// Cold
/datum/disease/advance/cold
	copy_type = /datum/disease/advance

/datum/disease/advance/cold/New()
	name = "Cold"
	symptoms += new /datum/symptom/sneeze
	..()

// Flu
/datum/disease/advance/flu
	copy_type = /datum/disease/advance

/datum/disease/advance/flu/New()
	name = "Flu"
	symptoms += new /datum/symptom/cough
	..()

// Paranoia
/datum/disease/advance/paranoia
	copy_type = /datum/disease/advance

/datum/disease/advance/paranoia/New()
	name = "Paranoia"
	symptoms += new /datum/symptom/paranoia
	..()

// Conspiracy! Paranoia that spreads and is difficult to notice
/datum/disease/advance/conspiracy
	copy_type = /datum/disease/advance

/datum/disease/advance/conspiracy/New()
	name = "Conspirological Virus"
	symptoms += new /datum/symptom/paranoia
	symptoms += new /datum/symptom/viraladaptation
	var/datum/symptom/itching/I = new
	I.neutered = TRUE
	symptoms += I
	var/datum/symptom/fever/F = new
	F.neutered = TRUE
	symptoms += F
	var/datum/symptom/sneeze/S = new
	S.neutered = TRUE
	symptoms += S
	var/datum/symptom/cough/C = new
	C.neutered = TRUE
	symptoms += C
	..()

// Influenza
/datum/disease/advance/influenza
	copy_type = /datum/disease/advance

/datum/disease/advance/influenza/New()
	name = "Influenza"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/cough
	symptoms += new /datum/symptom/sneeze
	symptoms += new /datum/symptom/headache
	..()

// Gastroenteritis
/datum/disease/advance/gastroenteritis
	copy_type = /datum/disease/advance

/datum/disease/advance/gastroenteritis/New()
	name = "Gastroenteritis"
	symptoms += new /datum/symptom/vomit
	symptoms += new /datum/symptom/diarrhea
	symptoms += new /datum/symptom/dizzy
	symptoms += new /datum/symptom/fever
	..()

// Hemorrhagic Fever
/datum/disease/advance/hemorrhagic_fever
	copy_type = /datum/disease/advance

/datum/disease/advance/hemorrhagic_fever/New()
	name = "Hemorrhagic Fever"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/hemorrhage
	symptoms += new /datum/symptom/pain
	..()

// Necrotizing Fasciitis
/datum/disease/advance/necrotizing_fasciitis
	copy_type = /datum/disease/advance

/datum/disease/advance/necrotizing_fasciitis/New()
	name = "Necrotizing Fasciitis"
	symptoms += new /datum/symptom/flesh_eating
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/pain
	..()

// Paranoid Psychosis
/datum/disease/advance/paranoid_psychosis
	copy_type = /datum/disease/advance

/datum/disease/advance/paranoid_psychosis/New()
	name = "Paranoid Psychosis"
	symptoms += new /datum/symptom/paranoia
	symptoms += new /datum/symptom/hallucigen
	symptoms += new /datum/symptom/confusion
	..()

// Deafening Mumps
/datum/disease/advance/deafening_mumps
	copy_type = /datum/disease/advance

/datum/disease/advance/deafening_mumps/New()
	name = "Deafening Mumps"
	symptoms += new /datum/symptom/deafness
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/cough
	..()

// Hypothermic Virus
/datum/disease/advance/hypothermic_virus
	copy_type = /datum/disease/advance

/datum/disease/advance/hypothermic_virus/New()
	name = "Hypothermic Virus"
	symptoms += new /datum/symptom/chills
	symptoms += new /datum/symptom/dizzy
	symptoms += new /datum/symptom/headache
	..()

/datum/disease/advance/measles
	copy_type = /datum/disease/advance

/datum/disease/advance/measles/New()
	name = "Measles"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/cough
	symptoms += new /datum/symptom/sneeze
	symptoms += new /datum/symptom/itching
	..()

/datum/disease/advance/mumps
	copy_type = /datum/disease/advance

/datum/disease/advance/mumps/New()
	name = "Mumps"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/deafness
	symptoms += new /datum/symptom/headache
	..()

/datum/disease/advance/rabies
	copy_type = /datum/disease/advance

/datum/disease/advance/rabies/New()
	name = "Rabies"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/confusion
	symptoms += new /datum/symptom/hallucigen
	symptoms += new /datum/symptom/narcolepsy
	..()

/datum/disease/advance/dengue
	copy_type = /datum/disease/advance

/datum/disease/advance/dengue/New()
	name = "Dengue Fever"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/pain
	symptoms += new /datum/symptom/hemorrhage
	symptoms += new /datum/symptom/chills
	..()

/datum/disease/advance/ebola
	copy_type = /datum/disease/advance

/datum/disease/advance/ebola/New()
	name = "Viral Hemorrhagic Fever"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/hemorrhage
	symptoms += new /datum/symptom/vomit
	symptoms += new /datum/symptom/flesh_eating
	..()

/datum/disease/advance/hepatitis
	copy_type = /datum/disease/advance

/datum/disease/advance/hepatitis/New()
	name = "Hepatitis"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/vomit
	symptoms += new /datum/symptom/weight_loss
	symptoms += new /datum/symptom/pain
	..()

/datum/disease/advance/chickenpox
	copy_type = /datum/disease/advance

/datum/disease/advance/chickenpox/New()
	name = "Chickenpox"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/itching
	..()

/datum/disease/advance/norovirus
	copy_type = /datum/disease/advance

/datum/disease/advance/norovirus/New()
	name = "Norovirus"
	symptoms += new /datum/symptom/vomit
	symptoms += new /datum/symptom/diarrhea
	symptoms += new /datum/symptom/dizzy
	symptoms += new /datum/symptom/fever
	..()

/datum/disease/advance/viral_meningitis
	copy_type = /datum/disease/advance

/datum/disease/advance/viral_meningitis/New()
	name = "Viral Meningitis"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/headache
	symptoms += new /datum/symptom/confusion
	..()

/datum/disease/advance/smallpox
	copy_type = /datum/disease/advance

/datum/disease/advance/smallpox/New()
	name = "Smallpox"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/vomit
	symptoms += new /datum/symptom/pain
	symptoms += new /datum/symptom/itching
	..()

/datum/disease/advance/rsv
	copy_type = /datum/disease/advance

/datum/disease/advance/rsv/New()
	name = "Respiratory Syncytial Virus"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/cough
	symptoms += new /datum/symptom/choking
	..()
