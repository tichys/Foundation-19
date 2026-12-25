#define SCP1048_MAX_HARVESTS 3

/mob/living/scp/scp1048
	dextrous = TRUE
	name = "SCP-1048"
	desc = "A small, soft teddy bear with button eyes. It looks adorable and harmless."
	icon = 'icons/SCP/scp-1048.dmi'
	icon_state = "scp-1048"
	max_scp_health = 50
	scp_health = 50
	density = FALSE
	scp_designation = "1048"
	scp_class = SCP_KETER
	persistence_id = "SCP-1048"
	ai_enabled = TRUE
	ai_controller_type = /datum/ai_controller/scp1048
	holder_type = /obj/item/holder/scp1048

	var/materials_collected = 0
	var/materials_needed = 5
	var/build_cooldown = 0
	var/build_cooldown_time = 90 SECONDS
	var/collection_range = 5
	var/mob/living/follow_target = null
	var/list/copies_spawned = list()
	var/max_copies = 3
	var/cuddle_cooldown = 0

	var/datum/scp1048_behavior_system/behavior_system
	var/datum/scp1048_collection_system/collection_system

	var/body_parts_harvested = 0
	var/infant_parts = 0

	var/datum/action/innate/scp1048_harvest/harvest_action
	var/datum/action/innate/scp1048_build/build_action
	var/datum/action/innate/scp1048_status/status_action

/mob/living/scp/scp1048/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "Builder Bear", SCP_KETER, "1048", SCP_PLAYABLE)
	SCP.min_playercount = 8
	SCP.min_time = 15 MINUTES
	behavior_system = new /datum/scp1048_behavior_system(src)
	collection_system = new /datum/scp1048_collection_system(src)
	harvest_action = new /datum/action/innate/scp1048_harvest(src)
	build_action = new /datum/action/innate/scp1048_build(src)
	status_action = new /datum/action/innate/scp1048_status(src)
	harvest_action.Grant(src)
	build_action.Grant(src)
	status_action.Grant(src)

/mob/living/scp/scp1048/Destroy()
	copies_spawned = list()
	QDEL_NULL(harvest_action)
	QDEL_NULL(build_action)
	QDEL_NULL(status_action)
	QDEL_NULL(behavior_system)
	QDEL_NULL(collection_system)
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/scp1048/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	if(collection_system)
		collection_system.process_collection()
	if(materials_collected >= materials_needed && world.time >= build_cooldown && length(copies_spawned) < max_copies)
		attempt_build_copy()

/mob/living/scp/scp1048/UnarmedAttack(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(world.time >= cuddle_cooldown)
			cuddle_person(H)
		return
	return ..()

/mob/living/scp/scp1048/attack_hand(mob/living/carbon/human/M)
	if(M && M.a_intent == I_GRAB)
		get_scooped(M)
		return
	. = ..()
	if(M)
		visible_message(SPAN_NOTICE("[src] hugs [M]'s hand affectionately!"))
		to_chat(M, SPAN_NOTICE("[src] feels warm and soft. You feel a bit calmer."))
		hook_scp_interaction("1048", M, "care")

/obj/item/holder/scp1048
	w_class = ITEM_SIZE_SMALL

/mob/living/scp/scp1048/proc/cuddle_person(mob/living/carbon/human/H)
	cuddle_cooldown = world.time + 10 SECONDS
	visible_message(SPAN_NOTICE("[src] hugs [H] affectionately! It seems so innocent and friendly."))
	to_chat(H, SPAN_NOTICE("[src] wraps its tiny arms around you. It's surprisingly warm for a stuffed bear."))
	hook_scp_interaction("1048", H, "care")

/mob/living/scp/scp1048/proc/attempt_build_copy()
	if(length(copies_spawned) >= max_copies)
		return
	build_cooldown = world.time + build_cooldown_time
	materials_collected = 0
	var/copy_type = determine_copy_type()
	if(!copy_type)
		return
	var/turf/T = get_turf(src)
	var/mob/living/scp/scp1048_copy/copy = new copy_type(T)
	copies_spawned += copy
	visible_message(SPAN_DANGER("[src] presents a grotesque copy of itself made from harvested materials!"))
	playsound(src, 'sounds/effects/splat.ogg', 50, TRUE)
	hook_scp_breach("1048", src)
	hook_scp_interaction("1048", src, "copy_built")

/mob/living/scp/scp1048/proc/determine_copy_type()
	var/static/list/copy_types = list(
		/mob/living/scp/scp1048_copy/scp1048_a,
		/mob/living/scp/scp1048_copy/scp1048_b,
		/mob/living/scp/scp1048_copy/scp1048_c
	)
	var/list/available = list()
	for(var/T in copy_types)
		var/found = FALSE
		for(var/mob/living/scp/scp1048_copy/C in copies_spawned)
			if(C.type == T && !QDELETED(C))
				found = TRUE
				break
		if(!found)
			available += T
	if(!length(available))
		return null
	if(infant_parts > 0)
		infant_parts--
		return /mob/living/scp/scp1048_copy/scp1048_b
	if(body_parts_harvested >= 3)
		return /mob/living/scp/scp1048_copy/scp1048_a
	return pick(available)

/datum/scp1048_behavior_system
	var/mob/living/scp/scp1048/parent
	var/wander_timer = 0
	var/hug_timer = 0
	var/next_friend_scan = 0

/datum/scp1048_behavior_system/New(mob/living/scp/scp1048/P)
	parent = P

/datum/scp1048_behavior_system/proc/process_behavior()
	if(!parent || parent.stat == DEAD)
		return
	if(parent.client)
		return
	if(!parent.follow_target || QDELETED(parent.follow_target))
		if(world.time >= next_friend_scan)
			next_friend_scan = world.time + 5
			find_friend()
	else
		follow_friend()
	if(parent.follow_target && get_dist(parent, parent.follow_target) <= 1)
		hug_timer++
		if(hug_timer >= 50 && prob(10))
			parent.visible_message(SPAN_NOTICE("[parent] hugs [parent.follow_target]'s leg!"))
			hug_timer = 0

/datum/scp1048_behavior_system/proc/find_friend()
	if(!parent)
		return
	var/closest_dist = 999
	var/mob/living/carbon/human/closest_friend = null
	for(var/mob/living/carbon/human/H in range(10, parent))
		if(H.stat == DEAD || H.SCP)
			continue
		var/dist = get_dist(parent, H)
		if(dist < closest_dist)
			closest_dist = dist
			closest_friend = H
	parent.follow_target = closest_friend

/datum/scp1048_behavior_system/proc/follow_friend()
	if(!parent || !parent.follow_target)
		return
	var/mob/living/friend = parent.follow_target
	if(get_dist(parent, friend) <= 2)
		return
	if(parent.ai_controller)
		if(parent.ai_controller.follow_path(friend))
			return
		if(parent.ai_controller.path_pending)
			return
		var/turf/next = get_step_towards(parent, friend)
		if(next)
			parent.ai_controller.move_to_turf(next)
	else
		step_towards(parent, friend)

/datum/ai_controller/scp1048
	process_interval = 2
	idle_process_interval = 2

/datum/ai_controller/scp1048/setup_behavior()
	behavior = new /datum/bt_node/action/scp1048_think

/datum/bt_node/action/scp1048_think/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp1048/bear = controller.get_pawn()
	if(!istype(bear) || !bear.behavior_system)
		return BT_FAILURE
	bear.behavior_system.process_behavior()
	return BT_RUNNING

/datum/scp1048_collection_system
	var/mob/living/scp/scp1048/parent
	var/collection_cooldown = 0
	var/collection_delay = 30 SECONDS

/datum/scp1048_collection_system/New(mob/living/scp/scp1048/P)
	parent = P

/datum/scp1048_collection_system/proc/process_collection()
	if(!parent || parent.stat == DEAD)
		return
	if(parent.client)
		return
	if(world.time < collection_cooldown)
		return
	if(parent.materials_collected >= parent.materials_needed)
		return
	var/mob/living/carbon/human/closest_dead = null
	var/closest_dist = parent.collection_range + 1
	for(var/mob/living/carbon/human/H in range(parent.collection_range, parent))
		if(H.stat != DEAD)
			continue
		if(H.scp1048_harvests >= SCP1048_MAX_HARVESTS)
			continue
		var/dist = get_dist(parent, H)
		if(dist < closest_dist)
			closest_dist = dist
			closest_dead = H
	if(closest_dead)
		harvest_from_body(closest_dead)

/datum/scp1048_collection_system/proc/harvest_from_body(mob/living/carbon/human/body)
	if(!parent || !body)
		return
	if(body.scp1048_harvests >= SCP1048_MAX_HARVESTS)
		parent.visible_message(SPAN_WARNING("[parent] picks over [body], but finds nothing usable left."))
		return
	body.scp1048_harvests++
	collection_cooldown = world.time + collection_delay
	parent.materials_collected++
	parent.body_parts_harvested++
	var/list/harvest_messages = list(
		"[parent] quietly removes something from the corpse.",
		"[parent] seems to be examining the body closely.",
		"[parent] reaches into the body with tiny arms."
	)
	var/harvest_message = pick(harvest_messages)
	parent.visible_message(SPAN_WARNING("[harvest_message]"))
	if(prob(30))
		parent.infant_parts++
	hook_scp_interaction("1048", parent, "material_harvested")

/mob/living/scp/scp1048/examine(mob/user)
	. = ..()
	if(ishuman(user))
		to_chat(user, SPAN_NOTICE("A small, adorable teddy bear. It looks completely harmless and seems to want a hug."))
		if(materials_collected > 0)
			to_chat(user, SPAN_NOTICE("Its button eyes seem to watch you carefully..."))

/mob/living/scp/scp1048/death(gibbed)
	visible_message(SPAN_DANGER("[src] falls over, its stuffing spilling out!"))
	hook_scp_recontainment("1048", list())
	return ..()

/mob/living/scp/scp1048/proc/view_build_status()
	var/message = "<h2>SCP-1048 Builder Bear Status</h2>"
	message += "<b>Materials Collected:</b> [materials_collected]/[materials_needed]<br>"
	message += "<b>Body Parts Harvested:</b> [body_parts_harvested]<br>"
	message += "<b>Infant Parts:</b> [infant_parts]<br>"
	message += "<b>Copies Built:</b> [length(copies_spawned)]/[max_copies]<br>"
	if(length(copies_spawned) > 0)
		message += "<h3>Active Copies:</h3>"
		for(var/mob/living/scp/scp1048_copy/C in copies_spawned)
			if(!QDELETED(C))
				message += "- [C.name] ([C.stat == DEAD ? "Dead" : "Active"])<br>"
	to_chat(src, SPAN_NOTICE("[message]"))

/mob/living/scp/scp1048/get_status_tab_items()
	. = ..()
	. += "Materials: [materials_collected]/[materials_needed]"
	. += "Copies: [length(copies_spawned)]/[max_copies]"
	. += "Build Ready: [materials_collected >= materials_needed ? "Yes" : "No"]"
	. += "Body Parts Harvested: [body_parts_harvested]"

/datum/action/innate/scp1048_harvest
	name = "Harvest Corpse"
	desc = "Harvest material from a nearby corpse to build a copy of yourself."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "gib"

/datum/action/innate/scp1048_harvest/IsAvailable(feedback = FALSE)
	return istype(owner, /mob/living/scp/scp1048)

/datum/action/innate/scp1048_harvest/Activate()
	var/mob/living/scp/scp1048/S = owner
	if(!S.collection_system)
		return
	var/mob/living/carbon/human/closest_dead = null
	var/closest_dist = S.collection_range + 1
	for(var/mob/living/carbon/human/H in range(S.collection_range, S))
		if(H.stat != DEAD)
			continue
		if(H.scp1048_harvests >= SCP1048_MAX_HARVESTS)
			continue
		var/dist = get_dist(S, H)
		if(dist < closest_dist)
			closest_dist = dist
			closest_dead = H
	if(!closest_dead)
		to_chat(S, SPAN_WARNING("There is no fresh corpse within reach to harvest."))
		return
	S.collection_system.harvest_from_body(closest_dead)
	to_chat(S, SPAN_NOTICE("You harvest material from [closest_dead]. ([S.materials_collected]/[S.materials_needed])"))

/datum/action/innate/scp1048_build
	name = "Build Copy"
	desc = "Assemble a grotesque copy of yourself from harvested material and corpses."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_project"

/datum/action/innate/scp1048_build/IsAvailable(feedback = FALSE)
	return istype(owner, /mob/living/scp/scp1048)

/datum/action/innate/scp1048_build/Activate()
	var/mob/living/scp/scp1048/S = owner
	if(S.materials_collected < S.materials_needed)
		to_chat(S, SPAN_WARNING("You need more harvested material to build a copy ([S.materials_collected]/[S.materials_needed])."))
		return
	if(world.time < S.build_cooldown)
		to_chat(S, SPAN_WARNING("You are not ready to build another copy yet."))
		return
	if(length(S.copies_spawned) >= S.max_copies)
		to_chat(S, SPAN_WARNING("You have built all the copies you can."))
		return
	S.attempt_build_copy()

/datum/action/innate/scp1048_status
	name = "Build Status"
	desc = "Review your collected materials and active copies."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_view"

/datum/action/innate/scp1048_status/IsAvailable(feedback = FALSE)
	return istype(owner, /mob/living/scp/scp1048)

/datum/action/innate/scp1048_status/Activate()
	var/mob/living/scp/scp1048/S = owner
	S.view_build_status()

/mob/living/scp/scp1048_copy
	dextrous = FALSE
	name = "SCP-1048 Copy"
	desc = "A grotesque copy of SCP-1048, made from harvested body parts. It is hostile."
	icon = 'icons/SCP/scp-1048.dmi'
	icon_state = "scp-1048"
	max_scp_health = 75
	scp_health = 75
	see_in_dark = 8
	see_invisible = SEE_INVISIBLE_LIVING
	scp_designation = "1048"
	scp_class = SCP_EUCLID
	persistence_id = "SCP-1048-Copy"
	ai_enabled = TRUE
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/scp1048_copy
	containment_status = SCP_STATUS_BREACHED

	var/special_ability_cooldown = 0
	var/special_ability_cooldown_time = 30 SECONDS

/mob/living/scp/scp1048_copy/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "SCP-1048 Copy", SCP_EUCLID, "1048", SCP_PLAYABLE)
	SCP.min_playercount = 8
	SCP.min_time = 15 MINUTES

/mob/living/scp/scp1048_copy/UnarmedAttack(atom/A)
	. = ..()
	if(ismob(A))
		var/mob/living/L = A
		if(L.stat != DEAD)
			apply_damage_type(L, 20, DAMAGE_ABSTRACT_ANOMALOUS)
			hook_scp_combat(L, "1048", 20, 0)

/mob/living/scp/scp1048_copy/scp1048_a
	name = "SCP-1048-A"
	desc = "A malformed copy of SCP-1048 constructed entirely from human ears. It writhes and twitches horribly."
	icon = 'icons/SCP/scp-1048-A.dmi'
	icon_state = "scp-1048-A"
	var/scream_range = 7
	var/scream_stun_duration = 40
	var/scream_damage = 5

/mob/living/scp/scp1048_copy/scp1048_a/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	var/mob/living/target = ai_controller ? ai_controller.get_blackboard_value(AI_BB_TARGET) : ai_target
	if(world.time >= special_ability_cooldown && target)
		if(get_dist(src, target) <= scream_range && prob(15))
			perform_scream()

/mob/living/scp/scp1048_copy/scp1048_a/proc/perform_scream()
	special_ability_cooldown = world.time + special_ability_cooldown_time
	visible_message(SPAN_DANGER("[src] emits an earsplitting, inhuman shriek!"))
	playsound(src, 'sounds/effects/screech.ogg', 100, TRUE)
	for(var/mob/living/carbon/human/H in range(scream_range, src))
		if(H == src || H.SCP)
			continue
		H.Stun(scream_stun_duration)
		H.do_jitter_animation(20)
		apply_damage_type(H, scream_damage, DAMAGE_ABSTRACT_ANOMALOUS)
		to_chat(H, SPAN_USERDANGER("A deafening, unnatural scream fills your mind with overwhelming terror!"))
		hook_scp_combat(H, "1048", scream_damage, 0)

/mob/living/scp/scp1048_copy/scp1048_b
	name = "SCP-1048-B"
	desc = "A horrifying copy of SCP-1048 made from the body of a human infant. It moves with violent, jerking motions."
	icon = 'icons/SCP/scp-1048-B.dmi'
	icon_state = "scp-1048-B_dormant"
	max_scp_health = 60
	scp_health = 60

/mob/living/scp/scp1048_copy/scp1048_b/UnarmedAttack(atom/A)
	. = ..()
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(prob(25))
			H.Stun(20)
			visible_message(SPAN_DANGER("[src] tackles [H] to the ground with terrifying force!"))

/mob/living/scp/scp1048_copy/scp1048_c
	name = "SCP-1048-C"
	desc = "A disturbing copy of SCP-1048 made from unidentifiable organic material. Its form seems to shift and pulse."
	icon = 'icons/SCP/scp-1048-C.dmi'
	icon_state = "scp-1048"
	max_scp_health = 100
	scp_health = 100
	var/ability_cooldown = 0
	var/ability_cooldown_time = 45 SECONDS

/mob/living/scp/scp1048_copy/scp1048_c/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	var/mob/living/target = ai_controller ? ai_controller.get_blackboard_value(AI_BB_TARGET) : ai_target
	if(world.time >= ability_cooldown && target)
		if(prob(8))
			perform_special_ability()

/mob/living/scp/scp1048_copy/scp1048_c/proc/perform_special_ability()
	ability_cooldown = world.time + ability_cooldown_time
	visible_message(SPAN_DANGER("[src]'s form ripples and distorts, releasing a wave of nauseating energy!"))
	for(var/mob/living/carbon/human/H in range(5, src))
		if(H.SCP || H == src)
			continue
		apply_damage_type(H, 10, DAMAGE_ABSTRACT_TOXIC)
		H.Stun(15)
		H.do_jitter_animation(15)
		to_chat(H, SPAN_USERDANGER("A wave of sickening energy washes over you from [src]!"))
		hook_scp_combat(H, "1048", 10, 0)

/mob/living/scp/scp1048_copy/death(gibbed)
	visible_message(SPAN_DANGER("[src] collapses into a pile of grotesque organic matter!"))
	playsound(src, 'sounds/effects/splat.ogg', 50, TRUE)
	return ..()

/mob/living/scp/scp1048_copy/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_DANGER("This is not SCP-1048 itself - it is one of its hostile copies."))

/mob/living/scp/scp1048_copy/get_status_tab_items()
	. = ..()
	. += "Type: [name]"

/datum/say_list/scp1048_copy
	emote_hear = list("rustles wetly", "emits a wet, tearing sound", "whimpers", "scrapes across the floor", "lets out a thin, reedy cry")
	emote_see = list("twitches", "shudders violently", "drags itself upright", "stares with its button eyes")
