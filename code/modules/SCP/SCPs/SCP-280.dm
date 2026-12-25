/mob/living/simple_animal/hostile/scp280
	name = "Dark Mass"
	desc = "A human shaped-like mass of darkness."
	icon = 'icons/SCP/scp-280.dmi'
	icon_state = "scp_280"
	status_flags = NO_ANTAG

	see_invisible = SEE_INVISIBLE_NOLIGHTING
	see_in_dark = 7
	movement_cooldown = 6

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

	maxHealth = 400
	health = 400

	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/scp280
	say_list_type = /datum/say_list/scp017

	natural_weapon = /obj/item/natural_weapon/claws/strong

	var/damage_message_cooldown
	var/spawn_area
	var/containment_alert_cooldown = 60 SECONDS
	var/last_containment_alert = 0

/mob/living/simple_animal/hostile/scp280/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"dark mass",
		SCP_KETER,
		"280"
	)
	spawn_area = get_area(src)

//Mechanics

/mob/living/simple_animal/hostile/scp280/Life()
	. = ..()
	var/turf/our_turf = get_turf(src)
	if(!our_turf)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	var/lumcount = our_turf.get_lumcount()
	if(!is_dark(our_turf))
		adjustBruteLoss(10 * lumcount)
		if((world.time - damage_message_cooldown) > 2 SECONDS)
			visible_message(SPAN_WARNING("[src] is singed by the light!"))
			damage_message_cooldown = world.time

	check_containment_status()

//Overrides

/mob/living/simple_animal/hostile/scp280/bullet_act(obj/item/projectile/Proj)
	if(Proj.damage_type == BRUTE)
		visible_message(SPAN_WARNING("The [Proj] seems to pass right through it!"))
		return PROJECTILE_CONTINUE
	return ..()

/mob/living/simple_animal/hostile/scp280/attack_hand(mob/living/carbon/human/M)
	to_chat(M, SPAN_WARNING("Your hand goes right through [src]!"))

/mob/living/simple_animal/hostile/scp280/attackby(obj/item/O, mob/user)
	to_chat(user, SPAN_WARNING("The [O] goes right through [src]!"))

/mob/living/simple_animal/hostile/scp280/IMove(turf/newloc, safety = TRUE)
	var/area/Tarea = get_area(newloc)
	var/turf/ourTurf = get_turf(src)
	var/list/turf/adjacent_turfs = ourTurf.AdjacentTurfs()

	var/dark_spot_avalible = FALSE
	for(var/turf/Tturf in adjacent_turfs)
		if(is_dark(Tturf))
			dark_spot_avalible = TRUE
			break

	if((!is_dark(newloc) || (Tarea.dynamic_lighting == 0)) && dark_spot_avalible) //We dont go to turfs which are lit unless we have no choice.
		return MOVEMENT_FAILED
	return ..()

/mob/living/simple_animal/hostile/scp280/death(gibbed, deathmessage = "dissapears in a puff of smoke", show_dead_message)
	. = ..()
	var/turf/T = get_turf(src)

	var/datum/effect/effect/system/smoke_spread/S = new/datum/effect/effect/system/smoke_spread()
	S.set_up(3,0,T)
	S.start()

	var/turf/new_target_turf = pick_turf_in_range(src, 100, list(GLOBAL_PROC_REF(isfloor), GLOBAL_PROC_REF(is_dark)))
	if(!new_target_turf)
		ghostize()
		qdel_self()
	else
		forceMove(new_target_turf)
		health = maxHealth
		if(SCP && SCP.research)
			SCP.research.set_containment_status(SCP_BREACHED)
			var/area/relocation_area = get_area(new_target_turf)
			for(var/mob/living/carbon/human/H in GLOB.human_mob_list)
				var/datum/job/job = SSjobs.get_by_title(H.job)
				if(job && (job.department_flag & (COM|SCI|SEC)))
					to_chat(H, SPAN_DANGER("<b>ALERT:</b> SCP-280 has relocated to: [relocation_area ? relocation_area.name : "unknown location"]"))

/mob/living/simple_animal/hostile/scp280/proc/check_containment_status()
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
				"ALERT: SCP-280 has been detected outside its containment zone. All personnel are advised to restore lighting in affected corridors immediately.",
				"SCP-280 Containment Breach",
				'sounds/effects/siren.ogg'
			)
