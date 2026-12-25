/mob/living/simple_animal/hostile/retaliate/scp1507
	name = "pink flamingo"
	desc = "A pink plastic flamingo that acts like a real one."
	icon = 'icons/SCP/scp-1507.dmi'
	maxHealth = 100
	health = 100
	icon_state = "flamingo"
	icon_living = "flamingo"
	icon_dead = "dead"
	var/icon_resting = "sleep"
	response_help = "strokes"
	response_disarm = "gently pushes aside"
	response_harm = "hits the"

	harm_intent_damage = 3
	holder_type = /obj/item/holder/flamingo1507
	var/enrage_potency = 4
	var/max_damage = 8
	var/static/spawn_count = 1 //Keeps track of how many have been spawned
	var/next_rain_emote = 0
	var/next_flock_call = 0

	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile/scp1507
	say_list_type = /datum/say_list/scp1507
	natural_weapon = /obj/item/natural_weapon/scp1507

/obj/item/natural_weapon/scp1507
	name = "pink plastic"
	attack_verb = list("pecked", "jabbed", "poked")
	force = 4
	sharp = TRUE
	damtype = BRUTE
	armor_penetration = 100
	hitsound = SFX_SCP1507_ATTACK

/datum/say_list/scp1507
	emote_hear = list("flaps its wings")
	emote_see = list("flaps its wings", "scratches the ground")

/mob/living/simple_animal/hostile/retaliate/scp1507/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"pink plastic flamingo",
		SCP_EUCLID,
		"1507",
		SCP_PLAYABLE
	)
	SCP.min_playercount = 15
	name += " ([spawn_count])"
	spawn_count += 1

/mob/living/simple_animal/hostile/retaliate/scp1507/Life()
	. = ..()
	if(!.)
		return FALSE
	if(is_in_rain())
		if(world.time >= next_rain_emote)
			next_rain_emote = world.time + 6 SECONDS
			audible_emote(pick("shakes rainwater from its plastic feathers", "clatters its beak in displeasure", "huddles tightly as water beads on its plastic body"))
		if(ai_controller)
			ai_controller.clear_blackboard_key(AI_BB_TARGET)
	else if(ai_controller && world.time >= next_flock_call)
		next_flock_call = world.time + 5 SECONDS
		if(ai_controller.get_blackboard_value(AI_BB_TARGET))
			FlockCall()
	return TRUE

/mob/living/simple_animal/hostile/retaliate/scp1507/proc/is_in_rain()
	var/turf/T = get_turf(src)
	if(!T || !T.is_outside())
		return FALSE
	if(!SSweather)
		return FALSE
	var/datum/weather/W = SSweather.get_weather_for_column(T.z)
	if(!W || !W.is_active())
		return FALSE
	return istype(W, /datum/weather/rain) || istype(W, /datum/weather/storm)

/mob/living/simple_animal/hostile/retaliate/scp1507/proc/FlockCall()
	if(!ai_controller)
		return
	var/mob/living/target = ai_controller.get_blackboard_value(AI_BB_TARGET)
	if(!target)
		return
	for(var/mob/living/simple_animal/hostile/retaliate/scp1507/F in range(10, src))
		if(F == src || F.stat)
			continue
		if(F.ai_controller)
			F.ai_controller.set_blackboard_key(AI_BB_TARGET, target)

/mob/living/simple_animal/hostile/retaliate/scp1507/ai_react_to_attack(atom/movable/attacker)
	. = ..()
	if(stat == CONSCIOUS)
		Enrage(enrage_potency)

/mob/living/simple_animal/hostile/retaliate/scp1507/lay_down()
	..()
	icon_state = resting ? icon_resting : icon_living

/mob/living/simple_animal/hostile/retaliate/scp1507/proc/Enrage(potency)
	var/obj/item/W = get_natural_weapon()
	if(W)
		W.force = min((W.force + potency), max_damage)
