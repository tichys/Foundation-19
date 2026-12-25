/obj/item/storage/briefcase/scp1102ru
	name = "old plastic case"
	desc = "A strange plastic case covered in cloth. There seems to be an unusual depth to it."

	w_class = ITEM_SIZE_HUGE

	//Mechanics

	var/obj/structure/ladder/scp1102ladder/enter_point
	var/portal_cooldown = 0
	var/portal_cooldown_time = 30 SECONDS
	var/dimension_stability = 100
	var/max_dimension_stability = 100
	var/dimension_depth = 1
	var/max_dimension_depth = 10
	var/explorations = 0
	var/list/exploration_log = list()

/obj/item/storage/briefcase/scp1102ru/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"old plastic case",
		SCP_SAFE,
		"1102-RU",
	)
	if(SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)

/obj/item/storage/briefcase/scp1102ru/forceMove(atom/dest)
	var/atom/old_loc = loc
	. = ..()
	if(old_loc && istype(old_loc, /obj/structure/scp_containment_safe) && !(istype(loc, /obj/structure/scp_containment_safe)))
		if(SCP && SCP.research)
			SCP.research.set_containment_status(SCP_BREACHED)
	else if(istype(loc, /obj/structure/scp_containment_safe) && SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)

/obj/item/storage/briefcase/scp1102ru/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("The case seems to contain a portal to another dimension."))
	to_chat(user, SPAN_NOTICE("Explorations: [explorations] | Depth: [dimension_depth] | Dimension stability: [round(dimension_stability)]%"))

/obj/item/storage/briefcase/scp1102ru/proc/log_exploration(mob/living/carbon/human/user, action)
	exploration_log += list(
		"time" = world.time,
		"actor" = user?.ckey || user?.real_name,
		"action" = action,
		"depth" = dimension_depth,
	)
	if(length(exploration_log) > 50)
		exploration_log.Cut(1, length(exploration_log) - 49)

/obj/item/storage/briefcase/scp1102ru/proc/apply_dimension_effect(mob/living/carbon/human/subject)
	if(!istype(subject))
		return
	switch(pick("void_whispers", "temporal_drift", "gravity_shift"))
		if("void_whispers")
			to_chat(subject, SPAN_WARNING("You hear whispers from the void..."))
			subject.adjust_drowsiness(2 SECONDS)
			if(subject.sanity)
				subject.sanity.adjust_sanity(-2, "scp1102_void")
		if("temporal_drift")
			to_chat(subject, SPAN_WARNING("Time seems to shift around you..."))
			subject.adjust_stamina(-20)
		if("gravity_shift")
			to_chat(subject, SPAN_WARNING("Gravity fluctuates!"))
			if(prob(50))
				subject.Weaken(30)

//Overrides

/obj/item/storage/briefcase/scp1102ru/open(mob/user)
	if(portal_cooldown > world.time)
		to_chat(user, SPAN_WARNING("The case's portal is still recharging..."))
		return
	if(!enter_point)
		enter_point = locate(/obj/structure/ladder/scp1102ladder) in GLOB.SCP_list
	var/turf/T = get_turf(enter_point)
	if(!T)
		to_chat(user, SPAN_WARNING("The suitcase appears empty!"))
		return
	user.visible_message(SPAN_NOTICE("\The [user] begins to try to climb into [src]!"))
	if(!do_after(user, 2 SECONDS))
		return
	user.drop_from_inventory(src, get_turf(user))
	user.forceMove(T)
	playsound(src, pick(enter_point.climbsounds), 50)
	playsound(enter_point, pick(enter_point.climbsounds), 50)
	visible_message(SPAN_WARNING("The [user] has opened the [src] and climbed down into it!"))
	explorations++
	dimension_depth = 1
	dimension_stability = max(0, dimension_stability - 5)
	portal_cooldown = world.time + portal_cooldown_time
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		log_exploration(H, "entered")
		hook_scp_interaction(H, "1102", "exploration")
		if(dimension_stability < 50 && prob(30))
			to_chat(H, SPAN_WARNING("The dimension feels unstable..."))
			H.adjust_drowsiness(5 SECONDS)
			hook_scp_combat(H, "1102", 0, 5)

//Ladder

/obj/structure/ladder/scp1102ladder
	allowed_directions = UP
	var/obj/item/storage/briefcase/scp1102ru/linked_case
	var/depth_level = 1
	var/visits = 0

/obj/structure/ladder/scp1102ladder/Initialize()
	. = ..()
	SCP = new /datum/scp( //This is here just so we can reference it in the global SCP list
		src, // Ref to actual SCP atom
		"ladder", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_SAFE, //Obj Class
		"1102-RU-1" //Numerical Designation
	)

/obj/structure/ladder/scp1102ladder/proc/get_linked_case()
	if(!linked_case || QDELETED(linked_case))
		linked_case = locate(/obj/item/storage/briefcase/scp1102ru) in GLOB.SCP_list
	return linked_case

/obj/structure/ladder/scp1102ladder/climb(mob/M, obj/item/I = null)
	var/obj/item/storage/briefcase/scp1102ru/case = get_linked_case()
	if(case && case.portal_cooldown > world.time)
		to_chat(M, SPAN_WARNING("The portal is still recharging..."))
		return
	return ..()

/obj/structure/ladder/scp1102ladder/climbLadder(mob/user, target_ladder, obj/item/I = null)
	. = ..()
	if(!. || !ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/storage/briefcase/scp1102ru/case = get_linked_case()
	if(!case)
		return
	visits++
	case.dimension_depth = min(case.max_dimension_depth, case.dimension_depth + 1)
	case.portal_cooldown = world.time + case.portal_cooldown_time
	case.log_exploration(H, "climbed")
	hook_scp_interaction(H, "1102", "exploration")
	if(prob(min(50, 5 + case.dimension_depth * 2)))
		case.apply_dimension_effect(H)
	to_chat(H, SPAN_NOTICE("You climb back up the ladder... Depth level: [case.dimension_depth]"))
	return .

/obj/structure/ladder/scp1102ladder/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("A ladder stretching endlessly into the void. Current depth: [depth_level]"))
	to_chat(user, SPAN_WARNING("Climbing deeper may have consequences."))

//Overrides

/obj/structure/ladder/scp1102ladder/getTargetLadder(mob/M)
	var/obj/item/storage/briefcase/scp1102ru/case = get_linked_case()
	if(!case)
		return null
	return case //Technically a type mismatch but ladders never check so this works without runtimes
