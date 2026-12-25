// Additional advanced-disease symptoms (adapted to our symptom API).

/datum/symptom/chills
	name = "Chills"
	desc = "The virus disrupts the body's thermoregulation, cooling the host down."
	stealth = 1
	resistance = 2
	stage_speed = 3
	transmittable = 2
	level = 2
	severity = 2
	base_message_chance = 10
	symptom_delay_min = 2
	symptom_delay_max = 4
	threshold_descs = list(
		"Stage Speed 5" = "Increases the intensity of the cooling; the host can fall below safe temperature levels.",
		"Stage Speed 10" = "Increases the intensity of the cooling even further."
	)
	var/unsafe = FALSE

/datum/symptom/chills/Start(datum/disease/advance/A)
	if(!..())
		return
	if(A.properties["stage_speed"] >= 5)
		power = 1.5
		unsafe = TRUE
	if(A.properties["stage_speed"] >= 10)
		power = 2.5

/datum/symptom/chills/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H))
		return
	if(prob(base_message_chance))
		if(!unsafe || A.stage < 4)
			to_chat(H, SPAN_WARNING(pick("You feel cold.", "You shiver.")))
		else
			to_chat(H, SPAN_USERDANGER(pick("You feel your blood run cold.", "You shiver violently.")))
	var/floor_temp = unsafe ? H.species.cold_level_3 : H.species.cold_level_2
	H.bodytemperature = max(H.bodytemperature - 6 * power * A.stage, floor_temp)

/datum/symptom/hallucigen
	name = "Hallucigen"
	desc = "The virus stimulates the brain, causing occasional hallucinations."
	stealth = 1
	resistance = -2
	stage_speed = 2
	transmittable = -1
	level = 3
	severity = 2
	base_message_chance = 25
	symptom_delay_min = 5
	symptom_delay_max = 10
	threshold_descs = list(
		"Stage Speed 7" = "Increases the amount of hallucinations."
	)

/datum/symptom/hallucigen/Start(datum/disease/advance/A)
	if(!..())
		return
	if(A.properties["stage_speed"] >= 7)
		power = 2

/datum/symptom/hallucigen/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H))
		return
	switch(A.stage)
		if(1, 2)
			if(prob(base_message_chance))
				to_chat(H, SPAN_NOTICE(pick("Something appears in your peripheral vision, then winks out.", "You hear a faint whisper with no source.", "Your head aches.")))
		if(3, 4)
			if(prob(base_message_chance))
				to_chat(H, SPAN_DANGER(pick("Something is following you.", "You are being watched.", "You hear a whisper in your ear.", "Thumping footsteps slam toward you from nowhere.")))
		else
			if(prob(base_message_chance))
				to_chat(H, SPAN_USERDANGER(pick("Oh, your head...", "Your head pounds.", "They're everywhere! Run!")))
			H.hallucination_power = max(H.hallucination_power, 40 * power)
			H.hallucination_duration = max(H.hallucination_duration, 60 SECONDS)

/datum/symptom/oxygen
	name = "Self-Respiration"
	desc = "The virus synthesizes oxygen for the host, easing their need to breathe."
	stealth = 1
	resistance = -3
	stage_speed = -3
	transmittable = -4
	level = 7
	severity = 1
	base_message_chance = 3
	symptom_delay_min = 1
	symptom_delay_max = 2

/datum/symptom/oxygen/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H))
		return
	H.adjustOxyLoss(-5)
	if(prob(base_message_chance))
		to_chat(H, SPAN_NOTICE("Your lungs feel great."))

/datum/symptom/deafness
	name = "Deafness"
	desc = "The virus attacks the host's inner ear, gradually muffling their hearing."
	stealth = 1
	resistance = 0
	stage_speed = 1
	transmittable = -1
	level = 3
	severity = 2
	symptom_delay_min = 2
	symptom_delay_max = 4

/datum/symptom/deafness/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H))
		return
	H.ear_deaf = max(H.ear_deaf, A.stage * 2)

/datum/symptom/fire
	name = "Spontaneous Combustion"
	desc = "The virus causes the host's body to smoulder and burn from within."
	stealth = 0
	resistance = -3
	stage_speed = -1
	transmittable = -2
	level = 5
	severity = 4
	base_message_chance = 15
	symptom_delay_min = 2
	symptom_delay_max = 6

/datum/symptom/fire/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H))
		return
	if(prob(base_message_chance))
		to_chat(H, SPAN_USERDANGER("Your body feels like it's burning from within!"))
	H.adjustFireLoss(2 * A.stage)




/datum/symptom/diarrhea
	name = "Diarrhea"
	desc = "The virus irritates the bowels, causing frequent, watery diarrhea."
	stealth = -1
	resistance = 1
	stage_speed = 1
	transmittable = 3
	level = 2
	severity = 2
	base_message_chance = 50
	symptom_delay_min = 5
	symptom_delay_max = 15

/datum/symptom/diarrhea/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H))
		return
	switch(A.stage)
		if(1, 2)
			if(prob(base_message_chance))
				to_chat(H, SPAN_WARNING(pick("Your stomach gurgles.", "You feel an urgent need for a toilet.", "Your guts churn.")))
		else
			H.defecate()
