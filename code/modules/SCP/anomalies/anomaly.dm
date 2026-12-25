GLOBAL_LIST_EMPTY(active_anomalies)

/obj/effect/anomaly
	name = "anomaly"
	desc = "An unstable, localized disruption of local reality."
	icon = 'icons/effects/anomalies.dmi'
	icon_state = "anom"
	anchored = TRUE
	density = FALSE

	var/pulse_interval = 5 SECONDS
	var/lifetime = 2 MINUTES
	var/radius = 4
	var/stable = FALSE
	var/spawn_time
	var/pulse_timer
	var/detonate_timer

/obj/effect/anomaly/New()
	. = ..()
	spawn_time = world.time
	GLOB.active_anomalies += src
	pulse_timer = addtimer(CALLBACK(src, PROC_REF(pulse)), pulse_interval, TIMER_LOOP | TIMER_STOPPABLE)
	detonate_timer = addtimer(CALLBACK(src, PROC_REF(detonate)), lifetime, TIMER_STOPPABLE)
	announce_spawn()

/obj/effect/anomaly/Destroy()
	GLOB.active_anomalies -= src
	if(pulse_timer)
		deltimer(pulse_timer)
		pulse_timer = null
	if(detonate_timer)
		deltimer(detonate_timer)
		detonate_timer = null
	return ..()

/obj/effect/anomaly/proc/announce_spawn()
	priority_announcement.Announce("Anomalous activity detected near [get_area(src)]. Containment teams respond.", "Anomaly Alert")

/obj/effect/anomaly/proc/pulse()
	if(QDELETED(src) || stable)
		return
	anomalyEffect()

/obj/effect/anomaly/proc/anomalyEffect()
	return

/obj/effect/anomaly/proc/detonate()
	if(stable || QDELETED(src))
		return
	visible_message(SPAN_DANGER("[src] destabilizes catastrophically!"))
	detonation_effect()
	qdel(src)

/obj/effect/anomaly/proc/detonation_effect()
	return

/obj/effect/anomaly/proc/neutralize(mob/user)
	if(stable)
		return
	stable = TRUE
	if(pulse_timer)
		deltimer(pulse_timer)
		pulse_timer = null
	if(detonate_timer)
		deltimer(detonate_timer)
		detonate_timer = null
	visible_message(SPAN_NOTICE("[src] stabilizes, its energies dispersing harmlessly."))
	if(user)
		to_chat(user, SPAN_NOTICE("You neutralize [src]."))
	goi_notify("anomaly_neutralized", list("user" = user))
	var/turf/core_turf = get_turf(src)
	if(core_turf)
		new /obj/item/anomaly_core(core_turf)
	qdel(src)

/obj/effect/anomaly/examine(mob/user)
	. = ..()
	var/remaining = max(0, round((spawn_time + lifetime - world.time) / 10))
	to_chat(user, SPAN_WARNING("It is unstable and will detonate in approximately [remaining] seconds unless neutralized."))

/obj/effect/anomaly/grav
	name = "gravitational anomaly"
	desc = "A localized gravitational distortion dragging its surroundings inward."
	icon_state = "vortex"

/obj/effect/anomaly/grav/anomalyEffect()
	for(var/atom/movable/M in range(radius, src))
		if(M == src || M.anchored)
			continue
		if(ismob(M))
			var/mob/living/L = M
			if(L.stat == DEAD)
				continue
		step_towards(M, src)

/obj/effect/anomaly/grav/detonation_effect()
	explosion(get_turf(src), 0, 1, 2, 3)

/obj/effect/anomaly/bluespace
	name = "bluespace anomaly"
	desc = "A localized tear in local space, randomly displacing nearby matter."
	icon_state = "anom"

/obj/effect/anomaly/bluespace/anomalyEffect()
	for(var/mob/living/L in range(radius, src))
		if(prob(20))
			var/turf/T = get_step(L, pick(GLOB.alldirs))
			if(T)
				L.forceMove(T)

/obj/effect/anomaly/bluespace/detonation_effect()
	for(var/mob/living/L in range(radius + 2, src))
		var/turf/T = locate(rand(1, world.maxx), rand(1, world.maxy), src.z)
		if(T)
			L.forceMove(T)

/obj/effect/anomaly/flux
	name = "flux anomaly"
	desc = "A crackling electromagnetic anomaly bleeding energy into its surroundings."
	icon_state = "flux"

/obj/effect/anomaly/flux/anomalyEffect()
	for(var/mob/living/L in range(radius, src))
		if(prob(15))
			L.adjustFireLoss(5)
	for(var/obj/machinery/light/L2 in range(radius, src))
		if(prob(20))
			L2.flicker()

/obj/effect/anomaly/flux/detonation_effect()
	explosion(get_turf(src), 0, 1, 2, 3)

/obj/effect/anomaly/pyroclastic
	name = "pyroclastic anomaly"
	desc = "A writhing mass of superheated matter that scorches its surroundings."
	icon_state = "pyroclastic"

/obj/effect/anomaly/pyroclastic/anomalyEffect()
	for(var/mob/living/L in range(radius, src))
		if(prob(20))
			L.adjustFireLoss(8)

/obj/effect/anomaly/pyroclastic/detonation_effect()
	explosion(get_turf(src), 1, 2, 3, 4)

/obj/effect/anomaly/hallucination
	name = "hallucination anomaly"
	desc = "A shimmering distortion that assails the minds of those who look upon it."
	icon_state = "hallucination"

/obj/effect/anomaly/hallucination/anomalyEffect()
	for(var/mob/living/carbon/human/H in range(radius, src))
		if(!H.glasses)
			H.hallucination_power = max(H.hallucination_power, 60)
			H.hallucination_duration = max(H.hallucination_duration, 20 SECONDS)

/obj/effect/anomaly/hallucination/detonation_effect()
	for(var/mob/living/carbon/human/H in range(radius + 2, src))
		H.hallucination_power = max(H.hallucination_power, 200)
		H.hallucination_duration = max(H.hallucination_duration, 3 MINUTES)

/obj/item/anomaly_neutralizer
	name = "anomaly neutralizer"
	desc = "A handheld field-stabiliser used to safely collapse a localized anomaly."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL
	slot_flags = SLOT_BELT
	var/cooldown = 0
	var/cooldown_time = 20 SECONDS

/obj/item/anomaly_neutralizer/afterattack(atom/target, mob/living/user, proximity)
	if(!istype(target, /obj/effect/anomaly))
		return ..()
	if(cooldown > world.time)
		to_chat(user, SPAN_WARNING("[src] is recharging."))
		return
	cooldown = world.time + cooldown_time
	flick("[icon_state]-scan", src)
	var/obj/effect/anomaly/A = target
	user.visible_message(SPAN_NOTICE("[user] aims [src] at [A]."), SPAN_NOTICE("You engage [src] on [A]."))
	addtimer(CALLBACK(A, TYPE_PROC_REF(/obj/effect/anomaly, neutralize), user), 5 SECONDS)
	return ..()

/obj/item/anomaly_core
	name = "anomaly core"
	desc = "A stabilized fragment of a localized anomaly. Research can extract data from it."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL
	var/harvested = FALSE

/obj/item/anomaly_core/attack_self(mob/user)
	if(harvested)
		return
	harvested = TRUE
	if(user)
		to_chat(user, SPAN_NOTICE("You extract research data from \the [src]."))
	scp_systems_award_research(25, "anomaly_core", null)
	goi_notify("anomaly_core_harvested", list("user" = user))
	qdel(src)