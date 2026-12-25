

#define STATE_096_IDLE			(1<<0)
#define STATE_096_SCREAMING		(1<<1)
#define STATE_096_CHASING		(1<<2)
#define STATE_096_SLAUGHTER		(1<<3)
#define STATE_096_STAGGERED		(1<<4)

/// How long the scream phase lasts
#define SCP096_SCREAM_TIME		(15 SECONDS)
/// Grace period after calming down before anyone can re-trigger
#define SCP096_DOCILE_GRACE		(10 SECONDS)
/// Range at which faces can be seen (cameras use it too)
#define SCP096_FACE_RANGE		7

/mob/living/scp096
	name = "????"
	icon = 'icons/SCP/scp-096.dmi'

	icon_state = "scp"
	health = 2000
	maxHealth = 2000

	can_be_buckled = FALSE

	available_maneuvers = list(/decl/maneuver/leap)

	//Config

	ai_controller_type = /datum/ai_controller/scp096

	///View probability when idle
	var/idle_view_prob = 20
	///View probability when chasing
	var/chasing_view_prob = 40
	///How long until we can emote again?
	var/emote_cooldown = 40 SECONDS
	///Speed at which we move at
	var/scp096_speed = 0.2
	///How close we have to be before we can leap at a target
	var/scp096_leap_range = 4
	///Maximium JPS distance. Dont fuck with this unless you know what you're doing.
	var/maxJPSdistance = 240

	//Mechanicial

	///Current Target
	var/mob/living/carbon/human/target
	///Possible targets we can pick from
	var/list/mob/living/carbon/human/targets
	///Individuals who were viewing us
	var/list/weakref/oldViewers

	///Our current AI state
	var/current_state = STATE_096_IDLE
	///Our description to scramblers
	var/scramble_desc
	///Emote Cooldown tracker
	var/emote_cooldown_track = 0
	///096's current pathing path. We store this to avoid calling JPS unnecesarily.
	var/list/current_path
	///Targets previous turf, this is kept in order to avoid calling JPS unnecesarily.
	var/weakref/lastTargetTurf
	///Leaping
	var/decl/maneuver/leap/leapHandler = new /decl/maneuver/leap()
	///How long 096 is staggered for
	var/stagger_counter
	var/seedarkness  =  1
	///When the docile grace period ends (no re-triggers until then)
	var/docile_grace_until = 0
	///Lifetime kill counter
	var/kills_count = 0
	///Lifetime rage activation counter
	var/rage_activations = 0
	///A containment bag is over the face; suppresses triggers until removed.
	var/bagged = FALSE
	///Victims hunted down while enraged
	var/victims_hunted = 0
	///Times 096 has broken into pursuit
	var/containment_escapes = 0
	///Currently covering its face
	var/cowering = FALSE
	///Cower cooldown tracker
	var/cower_cooldown_track = 0
	///Sob cooldown tracker
	var/sob_cooldown_track = 0
	///Temporarily concealed from viewers by SCP-247's illusion
	var/illusion_concealed_until = 0
	var/next_ai_path = 0
	var/next_no_path_log = 0

/mob/living/scp096/verb/toggle_darkness()
	set name = "Toggle Darkness"
	set category = "IC"
	seedarkness = !(seedarkness)
	set_see_invisible(SEE_INVISIBLE_NOLIGHTING)
	to_chat(src, "You [(seedarkness?"now":"no longer")] see darkness.")

/mob/living/scp096/verb/stop_screaming()
	set name = "Stop scream"
	set category = "IC"
	return_to_docile(TRUE)

/mob/living/scp096/verb/cower()
	set name = "Cower"
	set category = "IC"
	if(current_state != STATE_096_IDLE)
		to_chat(src, SPAN_WARNING("You cannot cover your face while enraged."))
		return
	if(world.time < cower_cooldown_track)
		to_chat(src, SPAN_WARNING("You need a moment before cowering again."))
		return
	cower_cooldown_track = world.time + 30 SECONDS
	cowering = TRUE
	visible_message(SPAN_NOTICE("[src] folds in on itself, hiding its face and weeping."))
	to_chat(src, SPAN_NOTICE("You cover your face and weep."))
	playsound(src, 'sounds/scp/096/096-idle.ogg', 80, ignore_walls = TRUE)
	addtimer(CALLBACK(src, PROC_REF(end_cower)), 10 SECONDS)

/mob/living/scp096/proc/end_cower()
	cowering = FALSE

/mob/living/scp096/verb/sob()
	set name = "Sob"
	set category = "IC"
	if(world.time < sob_cooldown_track)
		return
	sob_cooldown_track = world.time + 15 SECONDS
	audible_message(pick("[src] sobs.", "[src] wails softly.", "[src] lets out a broken whimper."))
	playsound(src, 'sounds/scp/096/096-idle.ogg', 60, ignore_walls = TRUE)

/mob/living/scp096/verb/sense_viewers()
	set name = "Sense viewers"
	set category = "IC"
	var/count = 0
	for(var/mob/living/carbon/human/H in viewers(world.view, src))
		if(H == src)
			continue
		if(can_viewer_see_face(H))
			count++
	var/hunt_text = length(targets) ? "You are hunting [length(targets)] target(s)." : "You are not hunting."
	to_chat(src, SPAN_NOTICE("You sense [count] set(s) of eyes upon you. [hunt_text]"))

/mob/living/scp096/verb/status_report()
	set name = "Recall status"
	set category = "IC"
	to_chat(src, SPAN_NOTICE("State: [state_name()] | Targets: [length(targets)] | Kills: [kills_count] | Victim hunts: [victims_hunted] | Rage activations: [rage_activations] | Containment escapes: [containment_escapes]"))

/mob/living/scp096/proc/state_name()
	switch(current_state)
		if(STATE_096_IDLE)
			return "Docile"
		if(STATE_096_SCREAMING)
			return "Screaming"
		if(STATE_096_STAGGERED)
			return "Staggered"
		if(STATE_096_SLAUGHTER)
			return "Slaughter"
		if(STATE_096_CHASING)
			return "Enraged"
	return "Unknown"

/mob/living/scp096/proc/can_viewer_see_face(mob/living/carbon/human/viewer)
	if(!ishuman(viewer))
		return FALSE
	if(bagged || cowering)
		return FALSE
	if(world.time < illusion_concealed_until)
		return FALSE
	if(viewer in GLOB.scramble_hud_users)
		return FALSE
	if(!viewer.can_see(src, TRUE))
		return FALSE
	return (get_dir(viewer, src) & viewer.dir)

/mob/living/scp096/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src, // Ref to actual SCP atom
		"????", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_EUCLID, //Obj Class
		"096", //Numerical Designation
		SCP_MEMETIC
	)

	SCP.memeticFlags = MINSPECT|MPHOTO|MCAMERA
	SCP.memetic_proc = TYPE_PROC_REF(/mob/living/scp096, trigger)
	SCP.compInit()

	leapHandler.stamina_cost = 0
	scramble_desc = "A pale, emanciated figure. It looks almost human, but its limbs are long and skinny, its face is [SPAN_INFO("censored with several flashing squares.")]"
	desc = "A pale white figure, with lengthy arms. You slowly scan the creature bottom up, from its skinny atrophied legs to its...face. Its face. Oh god [SPAN_DANGER("its horrible [SPAN_BOLD("face")]!")]"

	LAZYINITLIST(targets)
	LAZYINITLIST(oldViewers)
	LAZYINITLIST(current_path)

/mob/living/scp096/Destroy()
	target = null
	LAZYCLEARLIST(targets)
	LAZYCLEARLIST(oldViewers)
	LAZYCLEARLIST(current_path)

	..()

//Mechanics

///Triggers 096 on a target
/mob/living/scp096/proc/trigger(mob/living/carbon/human/Ptarget)
	if(!istype(Ptarget) || Ptarget.stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	if(Ptarget in targets)
		return
	if(bagged || cowering)
		return
	if(world.time < illusion_concealed_until)
		return
	if(world.time < docile_grace_until)
		return

	if(istype(Ptarget.client?.eye, /obj/machinery/camera))
		to_chat(Ptarget, SPAN_DANGER("You catch a glimpse of [SPAN_BOLD("its face")] through the monitor!"))

	switch(current_state)
		if(STATE_096_IDLE)
			icon_state = "scp-screaming"
			current_state = STATE_096_SCREAMING
			update_icon()

			target = Ptarget
			targets += Ptarget
			rage_activations++
			hook_scp_breach("096", src)

			playsound(src, 'sounds/scp/096/096-rage.ogg', 100, ignore_walls = TRUE)
			// Distant hearers get the dread without the context.
			for(var/mob/living/carbon/human/H in hearers(25, src))
				if(H == Ptarget || H == src)
					continue
				if(prob(60))
					to_chat(H, SPAN_DANGER("You hear a horrifying scream echoing from somewhere nearby!"))
			// Scream phase: a real timeout before pursuit begins. Targets added
			// mid-scream still queue up (the switch above handles it).
			addtimer(CALLBACK(src, PROC_REF(finish_screaming)), SCP096_SCREAM_TIME)
		if(STATE_096_SCREAMING, STATE_096_CHASING, STATE_096_SLAUGHTER, STATE_096_STAGGERED)
			targets += Ptarget

/mob/living/scp096/proc/finish_screaming()
	containment_escapes++
	current_state = STATE_096_CHASING
	icon_state = "scp-chasing"
	update_icon()
	chase_noise()

/mob/living/scp096/proc/chase_noise()
	if(current_state != STATE_096_CHASING && current_state != STATE_096_SLAUGHTER)
		return
	playsound(src, 'sounds/scp/096/096-chase.ogg', 100, ignore_walls = TRUE)
	addtimer(CALLBACK(src, PROC_REF(chase_noise)), 10 SECONDS)

/mob/living/scp096/proc/return_to_docile(admin_override = FALSE)
	current_state = STATE_096_IDLE
	icon_state = "scp"
	target = null
	LAZYCLEARLIST(targets)
	current_path = null
	docile_grace_until = world.time + SCP096_DOCILE_GRACE
	//This resets the screaming noise for everyone.
	for(var/mob/living/carbon/human/hearer in hearers(world.view, src))
		sound_to(hearer, sound(null))
	update_icon()

// Cross-anomaly influences: stagger the rampage for a short time.
/mob/living/scp096/proc/stagger_for(duration = 5 SECONDS)
	if(current_state == STATE_096_IDLE)
		return FALSE
	current_state = STATE_096_STAGGERED
	stagger_counter = max(stagger_counter, world.time + duration)
	return TRUE

// SCP-999's soothing presence: screaming collapses into docility, otherwise
// the chase is interrupted as the rage loses its edge.
/mob/living/scp096/proc/soothe_rage()
	if(current_state == STATE_096_IDLE)
		return FALSE
	if(current_state == STATE_096_SCREAMING)
		return_to_docile(TRUE)
		return TRUE
	if(current_state == STATE_096_STAGGERED)
		return FALSE
	current_state = STATE_096_STAGGERED
	stagger_counter = max(stagger_counter, world.time + 8 SECONDS)
	return TRUE

/mob/living/scp096/proc/OpenDoor(obj/machinery/door/A)
	if(!istype(A))
		return

	if(!A.density)
		return

	if(!A.Adjacent(src))
		to_chat(src, SPAN_WARNING("\The [A] is too far away."))
		return

	var/open_time = 0.5 SECOND
	if(istype(A, /obj/machinery/door/blast))
		open_time = 2.5 SECONDS

	if(istype(A, /obj/machinery/door/airlock))
		var/obj/machinery/door/airlock/AR = A
		if(AR.locked)
			open_time += 0.5 SECONDS
		if(AR.welded)
			open_time += 0.5 SECONDS
		if(AR.secured_wires)
			open_time += 0.5 SECONDS

	visible_message(SPAN_WARNING("\The [src] begins to pry open \the [A]!"))
	playsound(get_turf(A), 'sounds/machines/airlock_creaking.ogg', 35, 1)
	if(!do_after(src, open_time, A))
		return

	if(istype(A, /obj/machinery/door/blast))
		var/obj/machinery/door/blast/DB = A
		DB.visible_message(SPAN_DANGER("\The [src] forcefully opens \the [DB]!"))
		DB.force_open()
		return

	if(istype(A, /obj/machinery/door/airlock))
		var/obj/machinery/door/airlock/AR = A
		AR.unlock(TRUE) // No more bolting in the SCPs and calling it a day
		AR.welded = FALSE
	A.set_broken(TRUE)
	var/check = A.open(1)
	src.visible_message("\The [src] slices \the [A]'s controls[check ? ", ripping it open!" : ", breaking it!"]")

// AI procs

/mob/living/scp096/proc/process_viewers()
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	var/probability_to_view
	switch(current_state)
		if(STATE_096_IDLE, STATE_096_SCREAMING)
			probability_to_view = idle_view_prob
		if(STATE_096_CHASING, STATE_096_SLAUGHTER, STATE_096_STAGGERED)
			probability_to_view = chasing_view_prob
	for(var/mob/living/carbon/human/viewer in viewers(world.view, src))
		if(viewer in oldViewers)
			continue
		if(!can_viewer_see_face(viewer))
			continue
		var/message = "[SPAN_NOTICE("You notice [src], and instinctively look away ")]"
		if(prob(probability_to_view))
			message += "[SPAN_NOTICE("but you catch a glimpse of")] [SPAN_DANGER("its [SPAN_BOLD("face")]!")]"
			trigger(viewer)
		else
			message += "[SPAN_NOTICE("managing to avoid seeing its face.")]"

		to_chat(viewer, message)
		oldViewers += viewer

	for(var/mob/living/carbon/human/oldViewer in oldViewers)
		if(!can_viewer_see_face(oldViewer))
			oldViewers -= oldViewer

///Handles 096 AI
/mob/living/scp096/proc/handle_AI()
	if(!ai_controller)
		return
	switch(current_state)
		if(STATE_096_IDLE)
			if(prob(5) && ((world.time - emote_cooldown_track) > emote_cooldown))
				audible_message(pick("[src] cries.", "[src] sobs.", "[src] wails."))
				playsound(src, 'sounds/scp/096/096-idle.ogg', 80, ignore_walls = TRUE)
				emote_cooldown_track = world.time
		if(STATE_096_CHASING)
			if(!LAZYLEN(targets))
				return_to_docile()
				return
			for(var/mob/living/carbon/human/Ptarget in targets)
				if(Ptarget && Ptarget.stat != DEAD)
					target = Ptarget
					break
			if(!target || target.stat == DEAD)
				return_to_docile()
				return
			var/turf/target_turf = get_turf(target)
			if(!LAZYLEN(current_path))
				current_path = get_path_to(src, target, maxJPSdistance)
				lastTargetTurf = target_turf
				if(!LAZYLEN(current_path) && world.time >= next_no_path_log)
					next_no_path_log = world.time + 30 SECONDS
					log_and_message_staff("Instance of SCP-[SCP.designation] failed to find paths for targets. Switching to byond pathfinding for current movement.", src, loc)
			else if(target_turf != lastTargetTurf && world.time >= next_ai_path)
				next_ai_path = world.time + 2
				current_path = get_path_to(src, target, maxJPSdistance)
				lastTargetTurf = target_turf
			if(get_dist(src, target) <= 1)
				INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/scp096, UnarmedAttack), target)
				return
			if((get_dist(src, target) <= scp096_leap_range) && leapHandler.can_be_used_by(src, target, TRUE))
				leapHandler.perform(src, target, 5)
				return
			var/turf/next_step = LAZYLEN(current_path) ? current_path[1] : get_step_towards(src, target)
			if(!next_step)
				return
			if(next_step.contains_dense_objects())
				for(var/atom/obstacle in next_step)
					if(!obstacle.density)
						continue
					if(isturf(obstacle) && !istype(obstacle, /turf/simulated/wall))
						continue
					UnarmedAttack(obstacle)
					return
			var/move_result = ai_controller.move_to_turf(next_step)
			if(move_result == MOVEMENT_SUCCESSFUL)
				current_path -= next_step
			else if(move_result == MOVEMENT_FAILED)
				current_path = null
		if(STATE_096_STAGGERED)
			if(world.time > stagger_counter)
				current_state = STATE_096_CHASING

/datum/ai_controller/scp096
	process_interval = 1
	idle_process_interval = 1
	move_interval = 2

/datum/ai_controller/scp096/setup_behavior()
	behavior = new /datum/bt_node/action/scp096_think

/datum/bt_node/action/scp096_think/tick(datum/ai_controller/controller)
	var/mob/living/scp096/sad = controller.get_pawn()
	if(!istype(sad))
		return BT_FAILURE
	sad.process_viewers()
	sad.handle_AI()
	return BT_RUNNING

//Overrides

/mob/living/scp096/Life()
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	process_viewers()
	adjustBruteLoss(-10)

/mob/living/scp096/examine(mob/user, distance, infix, suffix)
	if(user in GLOB.scramble_hud_users)
		to_chat(user, scramble_desc)
		return TRUE
	else
		return ..()

/mob/living/scp096/update_icon()
	switch(current_state)
		if(STATE_096_IDLE)
			icon_state = "scp"
		if(STATE_096_SCREAMING)
			icon_state = "scp-screaming"
		if(STATE_096_CHASING, STATE_096_SLAUGHTER, STATE_096_STAGGERED)
			icon_state = "scp-chasing"
	..()

//Our leap range
/mob/living/scp096/get_jump_distance()
	return scp096_leap_range

/mob/living/scp096/UnarmedAttack(atom/A as obj|mob|turf)
	if(A == src)
		return

	else if(isobj(A) || istype(A, /turf/simulated/wall))
		if(istype(A, /obj/machinery/door))
			INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/scp096, OpenDoor), A)
			return
		else
			A.attack_generic(src, rand(120,350), "smashes")
	else if(ismob(A) && (A != target))
		visible_message(SPAN_DANGER("[src] rips [A] apart trying to get at [target]!"))
		var/mob/obstacle = A
		obstacle.gib()
	else if(A == target)
		current_state = STATE_096_SLAUGHTER

		target.loc = loc
		target.anchored = TRUE //Only humans can use grab so we have to do this ugly shit
		visible_message(SPAN_DANGER("[src] grabs [target] and starts trying to pull [target.p_them()] apart!"))

		playsound(src, 'sounds/scp/096/096-kill.ogg', 100)
		target.emote("scream")

		if(!do_after(src, 2 SECONDS, target))
			target.anchored = FALSE
			current_state = STATE_096_CHASING
			return
		if(QDELETED(target))
			current_state = STATE_096_CHASING
			return

		visible_message(SPAN_DANGER("[src] tears [target] apart!"))
		target.anchored = FALSE
		target.gib()

		log_admin("[target] ([target.ckey]) has been torn apart by an active SCP-[SCP.designation].")
		message_staff("ALERT: [target.real_name] [ADMIN_JMP(target)] has been torn apart by an active SCP-[SCP.designation].")
		kills_count++
		victims_hunted++
		targets -= target
		target = null
		current_path = null
		current_state = STATE_096_CHASING

//Lets us attack after a leap
/mob/living/scp096/post_maneuver()
	if(target && !QDELETED(target) && (get_dist(src, target) <= 1) && (current_state != STATE_096_SLAUGHTER))
		INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/scp096, UnarmedAttack), target)

/mob/living/scp096/bullet_act(obj/item/projectile/Proj)
	if(cowering)
		return
	if(!Proj || Proj.damage <= 0)
		return
	if(Proj.damage < 100)
		visible_message(SPAN_DANGER("[src] is hit by [Proj], but the flesh regenerates and [src] seems unaffected!"))
	else if(current_state != STATE_096_IDLE)
		visible_message(SPAN_DANGER("[src] is hit by [Proj] blowing a large chunk of flesh off! [src] is momentarily staggered!"))
		if(current_state == STATE_096_STAGGERED)
			stagger_counter = stagger_counter + 1 SECOND
		else
			stagger_counter = world.time + 1 SECOND
			current_state = STATE_096_STAGGERED

/mob/living/scp096/adjustBruteLoss(damage)
	if(cowering && damage > 0)
		return
	health = clamp((health - damage), 200, maxHealth)

/mob/living/scp096/ex_act(severity)
	. = ..()
	if(current_state != STATE_096_IDLE)
		visible_message(SPAN_DANGER("[src] is staggered by the explosion!"))
		if(current_state == STATE_096_STAGGERED)
			stagger_counter = stagger_counter + 5 SECOND
		else
			stagger_counter = world.time + 5 SECOND
			current_state = STATE_096_STAGGERED

/mob/living/scp096/movement_delay(decl/move_intent/using_intent = move_intent)
	return -2

/mob/living/scp096/get_status_tab_items()
	. = ..()
	. += "State: [state_name()]"
	. += "Targets Remaining: [length(targets)]"
	. += "Total Kills: [kills_count]"
	. += "Victims Hunted: [victims_hunted]"
	. += "Rage Activations: [rage_activations]"
	. += "Containment Escapes: [containment_escapes]"

/obj/item/photo/scp096/scp096_photo
	name =  "???? photo"

/obj/item/photo/scp096/scp096_photo/examine(mob/living/user)
	. = ..()
	if(!istype(user, /mob/living/scp096))
		var/mob/living/scp096/scp_to_trigger = locate(/mob/living/scp096) in GLOB.SCP_list
		if(!scp_to_trigger)
			return
		if(get_dist(user, src) <= 1 && isliving(user))
			scp_to_trigger.trigger(user)
			to_chat(user, SPAN_DANGER("You catch [scp_to_trigger]"))
		else
			to_chat(user, SPAN_NOTICE("It is too far away."))

/obj/item/scp096_bag
	name = "SCP-096 containment bag"
	desc = "A heavy reinforced bag built to be pulled over SCP-096's face. While bagged, its face cannot be viewed and it cannot be triggered."
	w_class = ITEM_SIZE_LARGE
	slot_flags = SLOT_BELT

/obj/item/scp096_bag/attack(mob/living/scp096/S, mob/living/user)
	if(!istype(S))
		return ..()
	if(S.bagged)
		if(ishuman(user))
			S.bagged = FALSE
			S.docile_grace_until = world.time
			user.visible_message(SPAN_NOTICE("[user] pulls the containment bag off [S], exposing its face."), SPAN_NOTICE("You pull the containment bag off [S]."))
		return TRUE
	if(!ishuman(user))
		return ..()
	if(S.current_state == STATE_096_CHASING || S.current_state == STATE_096_SLAUGHTER)
		to_chat(user, SPAN_WARNING("SCP-096 is thrashing far too violently to bag right now."))
		return TRUE
	S.bagged = TRUE
	S.return_to_docile(TRUE)
	S.docile_grace_until = world.time + 30 MINUTES
	user.visible_message(SPAN_NOTICE("[user] yanks the containment bag down over [S]'s face!"), SPAN_NOTICE("You bag [S]. Its rage quiets."))
	playsound(S, 'sounds/effects/rustle1.ogg', 40, TRUE)
	var/obj/item/card/id/id_card = user.GetIdCard()
	if(id_card && (ACCESS_SECURITY in id_card.access))
		recontain_096(S, user)
	else
		to_chat(user, SPAN_NOTICE("SCP-096 is suppressed. Security can now secure it for containment."))
	return TRUE

/obj/item/scp096_bag/proc/recontain_096(mob/living/scp096/S, mob/user)
	if(!S.SCP || !S.SCP.research)
		return
	S.SCP.research.set_containment_status(SCP_CONTAINED)
	var/area/A = get_area(S)
	var/datum/containment_zone/CZ = A ? A.get_containment_zone() : null
	if(CZ && CZ.zone_area)
		var/list/turfs = list()
		for(var/turf/T in CZ.zone_area)
			turfs += T
		if(length(turfs))
			S.forceMove(pick(turfs))
	hook_scp_recontained("096", S)
	visible_message(SPAN_NOTICE("SCP-096 has been secured and returned to containment."))

#undef STATE_096_IDLE
#undef STATE_096_SCREAMING
#undef STATE_096_CHASING
#undef STATE_096_SLAUGHTER
#undef STATE_096_STAGGERED
#undef SCP096_SCREAM_TIME
#undef SCP096_DOCILE_GRACE
#undef SCP096_FACE_RANGE
