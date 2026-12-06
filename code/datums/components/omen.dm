
/datum/component/omen
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/permanent = FALSE
	var/next_accident_check = 0
	var/was_lying = FALSE

/datum/component/omen/Initialize(silent = FALSE, _permanent = FALSE)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	permanent = _permanent
	if(!silent)
		var/warning = "You get a bad feeling..."
		if(permanent)
			warning += " A very bad feeling... As if you are surrounded by a twisted aura of pure malevolence..."
		to_chat(parent, SPAN_WARNING(warning))
	START_PROCESSING(SSdcs, src)

/datum/component/omen/Destroy(force, silent)
	STOP_PROCESSING(SSdcs, src)
	if(!silent)
		to_chat(parent, SPAN_NOTICE("You feel a horrible omen lifted off your shoulders!"))
	return ..()

/datum/component/omen/Process()
	if(world.time < next_accident_check)
		return
	next_accident_check = world.time + 5 SECONDS

	var/mob/living/victim = parent
	if(QDELETED(victim) || victim.stat == DEAD)
		qdel(src)
		return

	if(victim.lying && !was_lying && prob(50))
		bonk_head(victim)
		if(!permanent)
			qdel(src)
		return
	was_lying = victim.lying

	if(!prob(15))
		return

	var/turf/T = get_turf(victim)
	if(!T)
		return

	var/obj/machinery/door/airlock/doom_lock = locate(/obj/machinery/door/airlock) in T
	if(doom_lock && !doom_lock.density)
		to_chat(victim, SPAN_WARNING("A malevolent force launches your body to the floor..."))
		victim.Weaken(10)
		INVOKE_ASYNC(doom_lock, TYPE_PROC_REF(/obj/machinery/door, close))
		if(!permanent)
			qdel(src)
		return

	for(var/obj/machinery/light/fixture in range(1, T))
		var/turf/fixture_turf = get_turf(fixture)
		if(!fixture_turf || fixture_turf.z != T.z || get_dist(fixture_turf, T) > 1)
			continue
		to_chat(victim, SPAN_WARNING("A malevolent force tugs at \the [fixture]..."))
		fixture.broken()
		if(ishuman(victim))
			victim.apply_damage(10, BURN, pick(BP_HEAD, BP_CHEST, BP_L_ARM, BP_R_ARM))
		if(!permanent)
			qdel(src)
		return

/datum/component/omen/proc/bonk_head(mob/living/victim)
	playsound(get_turf(victim), 'sounds/effects/thud.ogg', 90, TRUE)
	victim.visible_message(SPAN_DANGER("[victim] hits \his head really badly falling down!"), SPAN_DANGER("You hit your head really badly falling down!"))
	victim.apply_damage(30, BRUTE, BP_HEAD)
	victim.adjustBrainLoss(25)
