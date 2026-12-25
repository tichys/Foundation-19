// SCP additions: crew apparition hallucinations (G6).

#define CREW_APPARITION_MAX_TTL 5 MINUTES
#define CREW_APPARITION_DEFAULT_TTL 30 SECONDS
#define CREW_APPARITION_HUMAN_RANGE 15
#define CREW_APPARITION_VIEW_RANGE 8

GLOBAL_LIST_INIT(crew_apparition_phrases, list(
	"Where did everyone go?",
	"Don't look at me like that.",
	"Did you hear that too?",
	"You're not supposed to be here.",
	"It's still watching you.",
	"Are you real?",
	"Something is wrong with this place.",
	"We should not have come down here.",
))

/proc/crew_apparition_human_eligible(mob/victim, mob/living/carbon/human/H, search_range = CREW_APPARITION_HUMAN_RANGE)
	if(!victim || !H || QDELETED(H) || H == victim)
		return FALSE
	if(H.stat || H.invisibility)
		return FALSE
	if(H.z != victim.z)
		return FALSE
	if(get_dist(H, victim) > search_range)
		return FALSE
	return TRUE

/proc/crew_apparition_pick_human(mob/victim, search_range = CREW_APPARITION_HUMAN_RANGE)
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in range(search_range, victim))
		if(!crew_apparition_human_eligible(victim, H, search_range))
			continue
		candidates += H
	if(!length(candidates))
		return null
	return pick(candidates)

/proc/crew_apparition_pick_turf(mob/victim, kind = "watcher")
	var/min_dist = 4
	var/max_dist = 7
	switch(kind)
		if("walker")
			min_dist = 4
			max_dist = 8
		if("chatter")
			min_dist = 2
			max_dist = 5
	for(var/i in 1 to 8)
		var/turf/T = get_random_turf_in_range(victim, max_dist, min_dist)
		if(T && !T.density)
			return T
	for(var/turf/T in range(3, victim))
		if(!T.density)
			return T
	return null

/proc/spawn_crew_apparition(mob/living/carbon/human/victim, kind = "watcher", ttl = CREW_APPARITION_DEFAULT_TTL, search_range = CREW_APPARITION_HUMAN_RANGE)
	if(!ishuman(victim))
		return null
	if(!istext(kind))
		kind = "watcher"
	var/mob/living/carbon/human/source = crew_apparition_pick_human(victim, search_range)
	if(!source)
		source = victim
	var/turf/spawn_turf = crew_apparition_pick_turf(victim, kind)
	if(!spawn_turf)
		return null
	var/obj/crew_apparition_actor/humanoid/A = new /obj/crew_apparition_actor/humanoid(spawn_turf)
	if(!A.setup_apparition(victim, source, ttl))
		qdel(A)
		return null
	switch(kind)
		if("walker")
			A.start_walker_behavior()
		if("chatter")
			A.start_chatter_behavior()
		else
			A.start_watcher_behavior()
	return A

/obj/crew_apparition_actor
	name = "apparition"
	icon = null
	icon_state = null
	density = FALSE
	anchored = TRUE
	opacity = 0
	invisibility = 101
	layer = MOB_LAYER + 0.1
	var/mob/living/carbon/human/viewer
	var/mob/living/carbon/human/appearance_source
	var/image/client_image
	var/expiry_time = 0
	var/lifecycle_active = TRUE
	var/lifecycle_generation = 0
	var/dissolving = FALSE
	var/list/timer_ids = list()

/obj/crew_apparition_actor/proc/setup_apparition(mob/living/carbon/human/new_viewer, mob/living/carbon/human/source, ttl = CREW_APPARITION_DEFAULT_TTL)
	if(!ishuman(new_viewer) || !ishuman(source))
		return FALSE
	viewer = new_viewer
	appearance_source = source
	name = source.name
	if(!isnum(ttl) || ttl < 0)
		ttl = CREW_APPARITION_DEFAULT_TTL
	ttl = clamp(ttl, 1, CREW_APPARITION_MAX_TTL)
	expiry_time = world.time + ttl
	if(viewer.client)
		client_image = image(source)
		client_image.loc = get_turf(src)
		client_image.layer = MOB_LAYER + 0.1
		client_image.pixel_x = 0
		client_image.pixel_y = 0
		client_image.transform = null
		client_image.alpha = 230
		client_image.dir = dir
		viewer.client.images += client_image
	add_apparition_timer(ttl, PROC_REF(on_expiry))
	face_target(viewer)
	return TRUE

/obj/crew_apparition_actor/proc/add_apparition_timer(delay, proc_ref, loop = FALSE)
	var/timer_flags = TIMER_STOPPABLE
	if(loop)
		timer_flags |= TIMER_LOOP
	var/id = addtimer(CALLBACK(src, proc_ref), delay, timer_flags)
	timer_ids += id
	return id

/obj/crew_apparition_actor/proc/remove_apparition_timers()
	for(var/id in timer_ids)
		deltimer(id)
	timer_ids.Cut()

/obj/crew_apparition_actor/proc/on_expiry()
	dissolve()

/obj/crew_apparition_actor/proc/remaining_ttl()
	return max(expiry_time - world.time, 0)

/obj/crew_apparition_actor/proc/is_active()
	if(QDELETED(src) || !lifecycle_active || dissolving)
		return FALSE
	if(!viewer || QDELETED(viewer))
		return FALSE
	if(remaining_ttl() <= 0)
		return FALSE
	return TRUE

/obj/crew_apparition_actor/proc/is_visible_to_viewer()
	if(!is_active())
		return FALSE
	if(!viewer.client)
		return TRUE
	if(viewer.z != z)
		return FALSE
	return get_dist(src, viewer) <= CREW_APPARITION_VIEW_RANGE

/obj/crew_apparition_actor/proc/invalidate()
	if(!lifecycle_active)
		return FALSE
	lifecycle_active = FALSE
	lifecycle_generation++
	expiry_time = world.time
	remove_apparition_timers()
	return TRUE

/obj/crew_apparition_actor/proc/cleanup_client_image()
	if(client_image)
		if(viewer && !QDELETED(viewer) && viewer.client)
			viewer.client.images -= client_image
		qdel(client_image)
		client_image = null

/obj/crew_apparition_actor/proc/dissolve()
	if(QDELETED(src) || dissolving)
		return FALSE
	dissolving = TRUE
	invalidate()
	cleanup_client_image()
	qdel(src)
	return TRUE

/obj/crew_apparition_actor/proc/face_target(atom/target)
	if(!is_active() || !target)
		return FALSE
	var/turf/source_turf = get_turf(src)
	var/turf/target_turf = get_turf(target)
	if(!source_turf || !target_turf || source_turf.z != target_turf.z)
		return FALSE
	if(source_turf == target_turf)
		return TRUE
	var/dx = target_turf.x - source_turf.x
	var/dy = target_turf.y - source_turf.y
	var/new_dir
	if(abs(dy) >= abs(dx))
		new_dir = dy > 0 ? NORTH : SOUTH
	else
		new_dir = dx > 0 ? EAST : WEST
	if(new_dir && new_dir != dir)
		dir = new_dir
	if(client_image)
		client_image.dir = dir
	return TRUE

/obj/crew_apparition_actor/proc/say_phrase(phrase = null)
	if(!is_active() || !viewer)
		return FALSE
	if(!is_visible_to_viewer())
		return FALSE
	if(isnull(phrase) || !length(phrase))
		phrase = pick(GLOB.crew_apparition_phrases)
	face_target(viewer)
	to_chat(viewer, SPAN_CLASS("game say", "<span class='name'>[name]</span> [viewer.say_quote(phrase)], <span class='message'><span class='body'>\"[phrase]\"</span></span>"))
	return TRUE

/obj/crew_apparition_actor/attack_hand(mob/user)
	if(user == viewer)
		dissolve()
		return TRUE
	return ..()

/obj/crew_apparition_actor/Destroy()
	invalidate()
	cleanup_client_image()
	viewer = null
	appearance_source = null
	return ..()

/obj/crew_apparition_actor/humanoid
	name = "hallucinated person"
	var/watcher_ticks = 0
	var/walking = FALSE

/obj/crew_apparition_actor/humanoid/proc/start_watcher_behavior()
	if(!is_active())
		return FALSE
	watcher_ticks = 0
	face_target(viewer)
	add_apparition_timer(2 SECONDS, PROC_REF(watcher_tick), TRUE)
	add_apparition_timer(rand(4, 7) SECONDS, PROC_REF(watcher_say_once))
	return TRUE

/obj/crew_apparition_actor/humanoid/proc/watcher_tick()
	if(!is_active())
		dissolve()
		return
	if(viewer.stat == DEAD)
		dissolve()
		return
	face_target(viewer)

/obj/crew_apparition_actor/humanoid/proc/watcher_say_once()
	if(!is_active())
		return
	if(!is_visible_to_viewer())
		return
	say_phrase()

/obj/crew_apparition_actor/humanoid/proc/start_chatter_behavior()
	if(!is_active())
		return FALSE
	if(!is_visible_to_viewer())
		dissolve()
		return FALSE
	say_phrase()
	add_apparition_timer(rand(2, 4) SECONDS, PROC_REF(dissolve))
	return TRUE

/obj/crew_apparition_actor/humanoid/proc/start_walker_behavior()
	if(!is_active())
		return FALSE
	walking = TRUE
	add_apparition_timer(0.6 SECONDS, PROC_REF(walker_step), TRUE)
	return TRUE

/obj/crew_apparition_actor/humanoid/proc/walker_step()
	if(!is_active() || !walking)
		dissolve()
		return
	if(viewer.stat == DEAD || viewer.z != z)
		dissolve()
		return
	face_target(viewer)
	var/turf/target_turf = get_turf(viewer)
	if(!target_turf)
		dissolve()
		return
	if(get_dist(src, target_turf) <= 1)
		say_phrase()
		dissolve()
		return
	step_to(src, target_turf)
	if(client_image)
		client_image.loc = get_turf(src)

/datum/hallucination/crew_apparition
	min_power = 20
	allow_duplicates = 0
	duration = 35 SECONDS
	var/obj/crew_apparition_actor/apparition

/datum/hallucination/crew_apparition/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	return ishuman(C)

/datum/hallucination/crew_apparition/start()
	apparition = spawn_crew_apparition(holder, pick(list("watcher", "walker", "chatter")), rand(20, 35) SECONDS)

/datum/hallucination/crew_apparition/end()
	if(apparition && !QDELETED(apparition))
		apparition.dissolve()
	apparition = null
