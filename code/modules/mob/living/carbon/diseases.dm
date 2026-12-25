/mob/living/carbon/handle_diseases()
	if(!diseases)
		return
	for(var/datum/disease/D in diseases.Copy())
		D.Spread()

		if(stat != DEAD || D.process_dead)
			D.StageAct()
