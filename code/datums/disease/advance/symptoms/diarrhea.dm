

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
