/mob/living/simple_animal/basic/anomalous
	faction = "anomalous_fauna"
	mob_class = MOB_CLASS_ABERRATION
	see_in_dark = 8
	taser_kill = FALSE
	response_help = "inspects"
	response_disarm = "shoves"
	response_harm = "strikes"
	loot_list = list(/obj/item/anomaly_core = 1)
	min_gas = null
	max_gas = null
	minbodytemp = 0

/mob/living/simple_animal/basic/anomalous/void_crawler
	name = "void crawler"
	desc = "A skittering predator of folded space, all legs and sightless eyes. It moves too fast to be natural."
	icon = 'icons/mob/simple_animal/random_monster.dmi'
	icon_state = "spider"
	icon_living = "spider"
	icon_dead = "spider_dead"
	maxHealth = 45
	health = 45
	movement_cooldown = 2
	natural_weapon = /obj/item/natural_weapon/bite
	attacktext = list("bites")
	attack_sound = 'sounds/hallucinations/growl1.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile/evasive
	say_list_type = /datum/say_list/anomalous_void_crawler

/mob/living/simple_animal/basic/anomalous/void_crawler/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(35))
			H.adjust_sanity(-6, "void_crawler")
			to_chat(H, SPAN_WARNING("Reality frays at the edges of your vision as the crawler's chittering digs into your mind."))

/mob/living/simple_animal/basic/anomalous/rift_aberration
	name = "rift aberration"
	desc = "A hulking, wrong-shaped mass dragging itself through a tear in space. Something about it hurts to look at."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "abomination"
	icon_living = "abomination"
	icon_dead = "abomination_dead"
	maxHealth = 220
	health = 220
	movement_cooldown = 6
	natural_weapon = /obj/item/natural_weapon/claws
	attacktext = list("mauls")
	attack_sound = 'sounds/hallucinations/growl2.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/anomalous_rift_aberration

/mob/living/simple_animal/basic/anomalous/rift_aberration/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(25))
			H.adjust_sanity(-10, "rift_aberration")
			to_chat(H, SPAN_WARNING("The aberration's touch sends a spike of wrongness through your thoughts."))

/mob/living/simple_animal/basic/anomalous/hollow_shade
	name = "hollow shade"
	desc = "The silhouette of a person that was never there, its outline bleeding static. It walks toward you without a sound."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "horror_alt"
	icon_living = "horror_alt"
	icon_dead = "horror_alt_dead"
	maxHealth = 90
	health = 90
	movement_cooldown = 3
	natural_weapon = /obj/item/natural_weapon/claws/weak
	attacktext = list("rakes")
	attack_sound = 'sounds/hallucinations/wail.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile/evasive
	say_list_type = /datum/say_list/anomalous_hollow_shade

/mob/living/simple_animal/basic/anomalous/hollow_shade/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(30))
			H.adjust_sanity(-8, "hollow_shade")
			to_chat(H, SPAN_WARNING("The shade's raking fingers leave your thoughts feeling thin and cold."))

/datum/say_list/anomalous_void_crawler
	emote_hear = list("chitters.", "scrapes across the floor.", "hisses static.")
	emote_see = list("scuttles in place.", "twitches its many legs.", "flickers at the edge of perception.")
	say_got_target = list("shrieks and scuttles forward!")

/datum/say_list/anomalous_rift_aberration
	emote_hear = list("bellows.", "groans.", "roars!")
	emote_see = list("drags itself forward.", "ripples unnaturally.", "snaps at the air.")
	say_got_target = list("roars, splitting the air!")

/datum/say_list/anomalous_hollow_shade
	emote_hear = list("whispers.", "goes silent.", "hums a dead note.")
	emote_see = list("turns its head.", "flickers.", "stands perfectly still.")
	say_got_target = list("steps toward you, silent and certain.")

/proc/spawn_anomalous_fauna(turf/destination, count = 1)
	if(!destination)
		return FALSE
	var/list/fauna_types = list(
		/mob/living/simple_animal/basic/anomalous/void_crawler,
		/mob/living/simple_animal/basic/anomalous/rift_aberration,
		/mob/living/simple_animal/basic/anomalous/hollow_shade,
	)
	for(var/i in 1 to count)
		var/fauna_type = pick(fauna_types)
		new fauna_type(destination)
	return TRUE
