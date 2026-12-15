/mob/living/simple_animal/hostile/scp017
	name = "shambling void"
	desc = "A weird shambling void. You can see nothing inside."
	icon = 'icons/SCP/scp-017.dmi'

	icon_state = "scp-017"
	response_help = "tries to reach inside"
	response_disarm = "tries to push away"
	response_harm = "tries to punch"

	can_escape = TRUE
	pass_flags = PASS_FLAG_TABLE
	density = FALSE

	meat_type = null
	meat_amount = 0
	skin_material = null
	skin_amount = 0
	bone_material = null
	bone_amount = 0

	maxHealth = 100
	health = 100

	movement_cooldown = 2

	say_list_type = /datum/say_list/scp017
	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile/dark

	can_bleed = FALSE

	var/shadow_threshold = 0.35
	var/spawn_area
	var/light_damage_per_tick = 10
	var/containment_alert_cooldown = 60 SECONDS
	var/last_containment_alert = 0

/mob/living/simple_animal/hostile/scp017/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"shambling void",
		SCP_KETER,
		"017",
	)
	spawn_area = get_area(src)

/mob/living/simple_animal/hostile/scp017/Life()
	. = ..()
	if(!.)
		return
	check_containment_status()
	var/turf/T = get_turf(src)
	if(T && T.luminosity > 0)
		adjustBruteLoss(light_damage_per_tick * (T.luminosity / 10))

/mob/living/simple_animal/hostile/scp017/proc/check_containment_status()
	if(!SCP || !SCP.research)
		return
	var/area/current = get_area(src)
	var/in_containment = (current == spawn_area)
	if(in_containment && SCP.research.containment_status == SCP_BREACHED)
		SCP.research.set_containment_status(SCP_CONTAINED)
	else if(!in_containment && SCP.research.containment_status != SCP_BREACHED)
		SCP.research.set_containment_status(SCP_BREACHED)
		if(world.time > last_containment_alert + containment_alert_cooldown)
			last_containment_alert = world.time
			priority_announcement.Announce(
				"ALERT: SCP-017 has been detected outside its containment zone. All personnel are advised to restore lighting in affected corridors immediately.",
				"SCP-017 Containment Breach",
				'sounds/effects/siren.ogg'
			)

/datum/say_list/scp017
	emote_hear = list("wooshes","whispers")
	emote_see = list("shambles", "shimmers")

//Mob procs
/mob/living/simple_animal/hostile/scp017/IMove(turf/newloc, safety = TRUE)
	var/area/Tarea = get_area(newloc)
	if(!is_dark(newloc, shadow_threshold) || (Tarea.dynamic_lighting == 0))
		return MOVEMENT_FAILED
	return ..()

/mob/living/simple_animal/hostile/scp017/gib()
	return FALSE

/mob/living/simple_animal/hostile/scp017/dust()
	return FALSE


//Death

/mob/living/simple_animal/hostile/scp017/death(gibbed, deathmessage = "dissapears in a puff of smoke", show_dead_message)
	. = ..()
	var/turf/T = get_turf(src)

	var/datum/effect/effect/system/smoke_spread/S = new/datum/effect/effect/system/smoke_spread()
	S.set_up(3,0,T)
	S.start()

	ghostize()
	qdel(src)

/mob/living/simple_animal/hostile/scp017/bullet_act(obj/item/projectile/Proj)
	if(Proj.damage_type == BRUTE)
		visible_message(SPAN_WARNING("The [Proj] seems to pass right through it!"))
		return PROJECTILE_CONTINUE
	return ..()

//Attack

/mob/living/simple_animal/hostile/scp017/UnarmedAttack(atom/A, bypass_checks)
	var/turf/Tturf = get_turf(A)
	if(!bypass_checks)
		if(!ismovable(A) || A.SCP)
			return FALSE
		var/area/Tarea = get_area(A)
		if(!Tturf || !Tarea)
			return FALSE
		if(!is_dark(Tturf, shadow_threshold) || (Tarea.dynamic_lighting == 0))
			return FALSE

	var/datum/effect/effect/system/smoke_spread/S = new/datum/effect/effect/system/smoke_spread()
	S.set_up(3,0,Tturf)
	S.start()

	var/death_message = pick("[A] dissapears into [src]!", "[A] is enveloped by [src]!", "[A] is absorbed by [src]!")
	visible_message(SPAN_DANGER(death_message))

	if(ismob(A))
		var/mob/target = A
		target.ghostize()
		qdel(target)
	else
		qdel(A)

/mob/living/simple_animal/hostile/scp017/attack_target(atom/A)
	return UnarmedAttack(A)

//General Interactions
/mob/living/simple_animal/hostile/scp017/attack_hand(mob/living/carbon/human/M)
	. = ..()
	switch(M.a_intent)
		if(I_HELP)
			if(prob(10))
				UnarmedAttack(M, TRUE)
		if(I_HURT)
			if(prob(80))
				UnarmedAttack(M, TRUE)

/mob/living/simple_animal/hostile/scp017/attackby(obj/item/O, mob/user)
	. = ..()
	UnarmedAttack(O, TRUE)

/mob/living/simple_animal/hostile/scp017/hitby(atom/movable/AM, datum/thrownthing/TT)
	. = ..()
	UnarmedAttack(AM, TRUE)
