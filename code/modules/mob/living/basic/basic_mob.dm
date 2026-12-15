/mob/living/simple_animal/basic
	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/wanderer
	icon = 'icons/mob/simple_animal/animal.dmi'
	health = 20
	maxHealth = 20

/mob/living/simple_animal/basic/controller_demo
	name = "controller test construct"
	desc = "A test construct driven by the behavior-tree AI controller rather than ai_holder."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 100
	maxHealth = 100
	natural_weapon = /obj/item/natural_weapon/bite/strong
	faction = "hostile"
	ai_controller_type = /datum/ai_controller/basic_hostile

/mob/living/simple_animal/basic/controller_demo_prey
	name = "controller test prey"
	desc = "A test prey construct that flees nearby hostiles using the behavior-tree AI controller."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 30
	maxHealth = 30
	faction = "prey"
	ai_controller_type = /datum/ai_controller/basic_skittish

/mob/living/simple_animal/basic/controller_demo_coward
	name = "controller test coward"
	desc = "A test construct that fights while healthy and flees when badly hurt."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 60
	maxHealth = 60
	natural_weapon = /obj/item/natural_weapon/bite
	faction = "hostile"
	ai_controller_type = /datum/ai_controller/basic_coward

/mob/living/simple_animal/basic/controller_demo_guard
	name = "controller test guard"
	desc = "A test construct that guards its post and returns to it after chasing threats."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 80
	maxHealth = 80
	natural_weapon = /obj/item/natural_weapon/bite/strong
	faction = "hostile"
	ai_controller_type = /datum/ai_controller/basic_guard

/mob/living/simple_animal/basic/controller_demo_retaliate
	name = "controller test sentry"
	desc = "A test construct that only fights back when attacked, then returns to idling."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 70
	maxHealth = 70
	natural_weapon = /obj/item/natural_weapon/bite
	faction = "hostile"
	ai_controller_type = /datum/ai_controller/basic_retaliate

/mob/living/simple_animal/basic/xeno_grazer
	name = "xeno grazer"
	desc = "A docile six-legged grazer, all placid eyes and slow chewing. It spooks easily."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 30
	maxHealth = 30
	faction = "xeno_prey"
	ai_controller_type = /datum/ai_controller/basic_skittish
	say_list_type = /datum/say_list/xeno_grazer

/mob/living/simple_animal/basic/xeno_stalker
	name = "xeno stalker"
	desc = "A lean, many-legged predator that skitters across the ground and lunges for the throat."
	icon = 'icons/mob/simple_animal/random_monster.dmi'
	icon_state = "spider"
	icon_living = "spider"
	icon_dead = "spider_dead"
	health = 55
	maxHealth = 55
	faction = "xeno"
	natural_weapon = /obj/item/natural_weapon/bite
	ai_controller_type = /datum/ai_controller/basic_hostile/evasive
	say_list_type = /datum/say_list/xeno_stalker

/datum/say_list/xeno_grazer
	emote_hear = list("chuffs softly.", "chews noisily.", "snorts.")
	emote_see = list("chews placidly.", "swivels its many eyes.", "shuffles in place.")

/datum/say_list/xeno_stalker
	emote_hear = list("chitters.", "hisses.", "skitters.")
	emote_see = list("clicks its mandibles.", "tenses its legs.", "flicks its tail.")
	say_got_target = list("screeches and darts forward!")

/mob/living/simple_animal/basic/xeno_brute
	name = "xeno brute"
	desc = "A hulking, plated xenofauna that keeps to itself until provoked. Then it charges."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "abomination"
	icon_living = "abomination"
	icon_dead = "abomination_dead"
	health = 160
	maxHealth = 160
	faction = "xeno"
	natural_weapon = /obj/item/natural_weapon/claws/strong
	ai_controller_type = /datum/ai_controller/basic_retaliate
	say_list_type = /datum/say_list/xeno_brute

/datum/say_list/xeno_brute
	emote_hear = list("bellows.", "rumbles deeply.", "snorts a plume of vapour.")
	emote_see = list("shifts its bulk.", "scrapes a plated limb on the ground.", "lowers its head.")
	say_got_target = list("roars and charges!")

/mob/living/simple_animal/basic/controller_demo_follower
	name = "controller test follower"
	desc = "A test companion. Help-click it to befriend it and it will follow you."
	icon = 'icons/mob/simple_animal/critter.dmi'
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 40
	maxHealth = 40
	faction = "neutral"
	ai_controller_type = /datum/ai_controller/basic_follower

/mob/living/simple_animal/basic/controller_demo_follower/attack_hand(mob/living/carbon/human/M)
	if(M && M.a_intent == I_HELP && ai_controller)
		ai_controller.set_blackboard_key(AI_BB_LEADER, M)
		visible_message(SPAN_NOTICE("[src] fixes its gaze on [M] and trots after them!"))
		return
	return ..()
