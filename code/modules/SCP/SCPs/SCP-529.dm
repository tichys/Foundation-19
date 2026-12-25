/mob/living/simple_animal/friendly/cat/fluff/scp529
	name = "mutilated cat"
	desc = "A friendly tabby cat that seems to be missing half of her body."
	icon = 'icons/SCP/scp-529.dmi'

	icon_state = "cat"
	item_state = "cat"
	icon_living = "cat"
	icon_dead = "cat_dead"

	turns_per_move = 5
	speak_emote = list("purrs", "meows", "chirps")

	response_help = "strokes"
	response_disarm = "gently pushes aside"
	response_harm = "kicks"

	minbodytemp = 223		//Below -50 Degrees Celsius
	maxbodytemp = 323	//Above 50 Degrees Celsius
	mob_size = MOB_SMALL
	gender = FEMALE
	see_invisible = SEE_INVISIBLE_NOLIGHTING
	see_in_dark = 7
	pass_flags = PASS_FLAG_TABLE
	density = FALSE
	health = 50
	maxHealth = 50

	var/pets_received = 0
	var/food_given = 0
	var/interactions_logged = 0
	var/happiness_level = 50
	var/max_happiness = 100
	var/regeneration_rate = 0.5
	var/list/interaction_log = list()

/mob/living/simple_animal/friendly/cat/fluff/scp529/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src, // Ref to actual SCP atom
		"mutilated cat", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_SAFE, //Obj Class
		"529" //Numerical Designation
	)

/mob/living/simple_animal/friendly/cat/fluff/scp529/Life()
	..()
	if(stat == DEAD)
		return
	if(health < maxHealth)
		adjustBruteLoss(-regeneration_rate)
	if(happiness_level < max_happiness)
		happiness_level = min(max_happiness, happiness_level + 0.1)
	if(prob(1))
		visible_message(SPAN_NOTICE("[src]'s missing half briefly shimmers."))

/mob/living/simple_animal/friendly/cat/fluff/scp529/attack_hand(mob/living/carbon/human/M)
	. = ..()
	if(!M || !ishuman(M) || M.a_intent == I_HURT)
		return
	pets_received++
	happiness_level = min(max_happiness, happiness_level + 5)
	interactions_logged++
	interaction_log["[world.time]"] = list("user" = M.ckey, "type" = "pet")
	visible_message(SPAN_NOTICE("[src] purrs and leans into [M]'s hand."))
	hook_scp_care(M, "529", "petting")

/mob/living/simple_animal/friendly/cat/fluff/scp529/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/reagent_containers/food))
		food_given++
		happiness_level = min(max_happiness, happiness_level + 10)
		interactions_logged++
		interaction_log["[world.time]"] = list("user" = user?.ckey, "type" = "food")
		visible_message(SPAN_NOTICE("[src] happily eats \the [I]!"))
		if(ishuman(user))
			hook_scp_care(user, "529", "feeding")
		qdel(I)
		return TRUE
	return ..()

/mob/living/simple_animal/friendly/cat/fluff/scp529/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Despite having no rear half, this cat appears perfectly healthy and content."))
	to_chat(user, SPAN_NOTICE("It seems to be named 'Josie'."))

/mob/living/simple_animal/friendly/cat/fluff/scp529/get_status_tab_items()
	. = ..()
	. += "Happiness: [round(happiness_level)]%"
	. += "Pets: [pets_received]"
	. += "Food given: [food_given]"
