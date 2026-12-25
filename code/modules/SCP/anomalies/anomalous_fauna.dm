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

/mob/living/simple_animal/basic/anomalous/thermal_wraith
	name = "thermal wraith"
	desc = "A shimmering humanoid figure wreathed in heat distortion. The air around it warps and burns."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "horror"
	icon_living = "horror"
	icon_dead = "horror_dead"
	color = "#ff6633"
	maxHealth = 80
	health = 80
	movement_cooldown = 4
	natural_weapon = /obj/item/natural_weapon/claws
	attacktext = list("burns")
	attack_sound = 'sounds/hallucinations/growl2.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/anomalous_thermal_wraith

/mob/living/simple_animal/basic/anomalous/thermal_wraith/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(50))
			H.adjust_fire_stacks(2)
			if(prob(35))
				H.IgniteMob()
		if(prob(25))
			H.adjust_sanity(-7, "thermal_wraith")

/mob/living/simple_animal/basic/anomalous/shadow_stalker
	name = "shadow stalker"
	desc = "A mass of darkness with too many limbs. It seems to absorb the light around it."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "horror_security"
	icon_living = "horror_security"
	icon_dead = "horror_security_dead"
	color = "#222222"
	maxHealth = 65
	health = 65
	movement_cooldown = 2
	natural_weapon = /obj/item/natural_weapon/claws/weak
	attacktext = list("rends")
	attack_sound = 'sounds/hallucinations/wail.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile/evasive
	say_list_type = /datum/say_list/anomalous_shadow_stalker

/mob/living/simple_animal/basic/anomalous/shadow_stalker/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(30))
			H.adjust_sanity(-9, "shadow_stalker")
			to_chat(H, SPAN_WARNING("The darkness clings to you, whispering from just out of sight."))

/mob/living/simple_animal/basic/anomalous/crystal_geode
	name = "crystal geode"
	desc = "A living formation of anomalous crystals. It pulses with an inner light and its edges are razor-sharp."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "lesser_ling"
	icon_living = "lesser_ling"
	icon_dead = "horror_dead"
	color = "#7744cc"
	maxHealth = 130
	health = 130
	movement_cooldown = 5
	natural_weapon = /obj/item/natural_weapon/claws/strong
	attacktext = list("impales")
	attack_sound = 'sounds/hallucinations/growl3.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/anomalous_crystal_geode

/mob/living/simple_animal/basic/anomalous/crystal_geode/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(30))
			H.adjust_sanity(-8, "crystal_geode")
			to_chat(H, SPAN_WARNING("The crystal's resonant chime cuts through your thoughts."))

/mob/living/simple_animal/basic/anomalous/aberrant_hound
	name = "aberrant hound"
	desc = "A quadrupedal creature with too many eyes and a jaw that splits in three. It drools a glowing viscous fluid."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "horror"
	icon_living = "horror"
	icon_dead = "horror_dead"
	color = "#446633"
	maxHealth = 55
	health = 55
	movement_cooldown = 2
	natural_weapon = /obj/item/natural_weapon/bite
	attacktext = list("mauls")
	attack_sound = 'sounds/hallucinations/growl1.ogg'
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/anomalous_aberrant_hound

/mob/living/simple_animal/basic/anomalous/aberrant_hound/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(25))
			H.adjust_sanity(-5, "aberrant_hound")

/mob/living/simple_animal/basic/anomalous/aberrant_hound/alpha
	name = "alpha aberrant hound"
	desc = "An enormous aberrant hound. Its three jaws snap independently and its many eyes track every movement."
	icon = 'icons/mob/simple_animal/nightmaremonsters.dmi'
	icon_state = "abomination"
	icon_living = "abomination"
	icon_dead = "abomination_dead"
	color = "#335522"
	maxHealth = 180
	health = 180
	movement_cooldown = 3
	natural_weapon = /obj/item/natural_weapon/claws
	attacktext = list("savages")
	attack_sound = 'sounds/hallucinations/growl2.ogg'

/mob/living/simple_animal/basic/anomalous/aberrant_hound/alpha/apply_melee_effects(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(45))
			H.adjust_sanity(-10, "alpha_aberrant_hound")
			to_chat(H, SPAN_WARNING("The hound's many eyes lock onto yours, and something behind them notices you."))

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

/datum/say_list/anomalous_thermal_wraith
	emote_hear = list("crackles.", "hisses.", "roars like a furnace.")
	emote_see = list("shimmers with heat.", "warps the air around it.", "leaves scorch marks.")
	say_got_target = list("blazes toward you!")

/datum/say_list/anomalous_shadow_stalker
	emote_hear = list("whispers.", "scrapes.", "giggles from the dark.")
	emote_see = list("flickers.", "melts into shadow.", "reaches with too many limbs.")
	say_got_target = list("lunges from the darkness!")

/datum/say_list/anomalous_crystal_geode
	emote_hear = list("resonates.", "chimes.", "hums with a low vibration.")
	emote_see = list("pulses with inner light.", "grinds its crystal edges.", "sheds glittering shards.")
	say_got_target = list("lumbers forward with a grinding shriek!")

/datum/say_list/anomalous_aberrant_hound
	emote_hear = list("growls.", "snarls.", "drops wetly.")
	emote_see = list("snaps its three jaws.", "tracks you with too many eyes.", "shakes its head.")
	say_got_target = list("howls and charges!")

/proc/spawn_anomalous_fauna(turf/destination, count = 1)
	if(!destination)
		return FALSE
	var/list/fauna_types = list(
		/mob/living/simple_animal/basic/anomalous/void_crawler = 3,
		/mob/living/simple_animal/basic/anomalous/rift_aberration = 1,
		/mob/living/simple_animal/basic/anomalous/hollow_shade = 3,
		/mob/living/simple_animal/basic/anomalous/thermal_wraith = 2,
		/mob/living/simple_animal/basic/anomalous/shadow_stalker = 2,
		/mob/living/simple_animal/basic/anomalous/crystal_geode = 1,
		/mob/living/simple_animal/basic/anomalous/aberrant_hound = 3,
		/mob/living/simple_animal/basic/anomalous/aberrant_hound/alpha = 1,
	)
	for(var/i in 1 to count)
		var/fauna_type = pickweight(fauna_types)
		new fauna_type(destination)
	return TRUE
