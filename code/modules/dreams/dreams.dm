/datum/dream/generic
	weight = 100

/datum/dream/generic/GenerateDream(mob/living/carbon/dreamer)
	. = list()
	var/count = rand(1, 3)
	for(var/i in 1 to count)
		. += pick(GLOB.dream_tokens)

/datum/dream/hatman
	weight = 5
	nightmare = TRUE

/datum/dream/hatman/GenerateDream(mob/living/carbon/dreamer)
	return list(
		"a long hallway. The lights are out, but something is moving",
		"a pale figure. It has no face. It has many faces. You cannot look away",
		"a tall man in a dark hat, standing at the end of the corridor. He is not moving, but he is closer than he was",
		"cold breath on the back of your neck. You do not remember lying down here",
		"waking up"
	)

/datum/dream/nightmare_fires
	weight = 5
	nightmare = TRUE

/datum/dream/nightmare_fires/GenerateDream(mob/living/carbon/dreamer)
	return list(
		"fire. Fire everywhere, climbing the walls, eating the ceiling",
		"a man made of flame walking through it, unhurt, unbothered",
		"the heat is inside you now. You are burning from within",
		"screaming. You realize it is your own",
		"waking up in a cold sweat"
	)

/datum/dream/containment_breach
	weight = 8
	nightmare = TRUE

/datum/dream/containment_breach/GenerateDream(mob/living/carbon/dreamer)
	return list(
		"the alarms. They have been ringing for hours, or minutes, or years",
		"a locked door with a window of shatterproof glass. Something on the other side presses against it",
		"a corridor lit by emergency lighting, painted in red",
		"a person in a uniform. They are standing very still. They are not breathing",
		"waking up"
	)

/datum/dream/scp173
	weight = 4
	nightmare = TRUE

/datum/dream/scp173/GenerateDream(mob/living/carbon/dreamer)
	return list(
		"a statue made of concrete and rebar, painted with spray paint",
		"you blink",
		"it is closer now. It has not moved. It is much closer now",
		"the crack of vertebrae, one after another, like popcorn",
		"waking up"
	)

/datum/dream/scp106
	weight = 4
	nightmare = TRUE

/datum/dream/scp106/GenerateDream(mob/living/carbon/dreamer)
	return list(
		"a rotting elderly man approaching through a wall, smiling like a grandfather",
		"his hand passes through solid concrete. His hand passes through your chest",
		"you are falling through a pocket dimension, corridors of black iron and rust",
		"he is counting. He has been counting for a very long time",
		"waking up"
	)
