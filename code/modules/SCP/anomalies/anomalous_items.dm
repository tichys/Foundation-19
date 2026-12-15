/obj/item/anomalous
	name = "anomalous object"
	desc = "An object that does not obey conventional physics. Research can study it."
	icon = 'icons/obj/xenoarchaeology.dmi'
	icon_state = "ano30"
	w_class = ITEM_SIZE_SMALL
	var/studied = FALSE
	var/research_points = 25
	var/activation_cooldown = 0
	var/cooldown_time = 5 SECONDS

/obj/item/anomalous/attack_self(mob/user)
	if(world.time < activation_cooldown)
		to_chat(user, SPAN_WARNING("\The [src] is still settling from its last activation."))
		return
	activation_cooldown = world.time + cooldown_time
	activate(user)
	if(!studied)
		studied = TRUE
		scp_systems_award_research(research_points, "anomalous_item", null)
		to_chat(user, SPAN_NOTICE("You record your observations of \the [src] for the Research Division."))

/obj/item/anomalous/proc/activate(mob/user)
	return

/obj/item/anomalous/idol
	name = "whispering idol"
	desc = "A carved statuette that seems to whisper whenever you aren't looking directly at it."
	icon_state = "statuette"
	research_points = 30

/obj/item/anomalous/idol/activate(mob/user)
	to_chat(user, SPAN_WARNING("The idol whispers a name you almost recognise."))
	playsound(src, 'sounds/hallucinations/im_here1.ogg', 50, TRUE)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-15, "whispering_idol")
		H.adjust_drowsiness(20 SECONDS)

/obj/item/anomalous/fragment
	name = "reality fragment"
	desc = "A sliver of something that fell out of the space between spaces. It shimmers at angles that aren't there."
	icon_state = "sliver1"
	research_points = 35

/obj/item/anomalous/fragment/activate(mob/user)
	var/turf/T = get_turf(user)
	if(!T)
		return
	var/list/candidates = list()
	for(var/dir in GLOB.alldirs)
		var/turf/step_turf = get_step(T, dir)
		if(step_turf && !step_turf.density)
			candidates += step_turf
	if(!length(candidates))
		to_chat(user, SPAN_WARNING("\The [src] flickers but nothing happens."))
		return
	user.forceMove(pick(candidates))
	to_chat(user, SPAN_WARNING("Space folds inward and spits you out a few steps away."))

/obj/item/anomalous/relic
	name = "cognitohazardous relic"
	desc = "A tablet covered in markings that refuse to stay in the same place when you blink."
	icon_state = "ano90"
	research_points = 45

/obj/item/anomalous/relic/activate(mob/user)
	to_chat(user, SPAN_DANGER("The markings rearrange into something your mind refuses to parse."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-30, "cognitohazard_relic")
		H.hallucination_power = max(H.hallucination_power, 80)
		H.hallucination_duration = max(H.hallucination_duration, 30 SECONDS)
		if(prob(40))
			H.adjustBrainLoss(10)

/obj/item/anomalous/gravitic_core
	name = "gravitic core"
	desc = "A heavy crystal that tugs at everything around it, as if it remembers being much, much larger."
	icon_state = "ano70"
	research_points = 40

/obj/item/anomalous/gravitic_core/activate(mob/user)
	to_chat(user, SPAN_WARNING("A pulse of gravity ripples outward from the core."))
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/atom/movable/M in range(3, T))
		if(M == src || M == user || M.anchored)
			continue
		if(ismob(M))
			var/mob/living/L = M
			if(L.stat == DEAD)
				continue
		step_towards(M, T)

/proc/spawn_anomalous_item(turf/destination)
	if(!destination)
		return FALSE
	var/list/item_types = list(
		/obj/item/anomalous/idol,
		/obj/item/anomalous/fragment,
		/obj/item/anomalous/relic,
		/obj/item/anomalous/gravitic_core,
	)
	var/item_type = pick(item_types)
	new item_type(destination)
	return TRUE
