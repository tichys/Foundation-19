/mob/living/carbon/human/scp106
	name = "rotting elderly man"
	desc = "A rotting, elderly old man."
	icon = 'icons/SCP/scp-106.dmi'

	icon_state = null
	see_invisible = SEE_INVISIBLE_NOLIGHTING
	see_in_dark = 7
	status_flags = NO_ANTAG | SPECIES_FLAG_NO_EMBED | SPECIES_FLAG_NEED_DIRECT_ABSORB
	ai_controller_type = /datum/ai_controller/scp106

	//Config

	///Our phase cooldown
	var/phase_cooldown_time = 2 SECONDS
	///How long it takes us to phase
	var/phase_time = 2 SECONDS
	///Cooldown on entering our pocket dimension
	var/pocket_dimension_cooldown_time = 20 SECONDS
	///Sound cooldown
	var/sound_cooldown_time = 4 SECONDS

	//Mechanical

	///Our current target
	var/mob/living/target = null

	//Last coordinates before phasing
	var/last_x = -1
	var/last_y = -1
	var/last_z = -1
	///Are we phasing?
	var/phasing = FALSE
	///Our walleye for when we travel through walls
	var/mob/observer/eye/scp106/WallEye
	/// Turf where we were created
	var/turf/spawn_turf = null
	/// Area we spawned in
	var/area/spawn_area = null
	/// Area type of the pocket dimension to look for
	var/pocket_dimension_area_type = /area/pocketdimension
	///Phase cooldown track
	var/phase_cooldown
	///pocket dimension cooldown track
	var/pocket_dimension_cooldown
	///sound cooldown track
	var/sound_cooldown

	roundstart_traits = list()
	/// Cooldown tracker for object corrosion.
	var/corrode_cooldown = 0
	/// How long it takes 106 to melt a held object.
	var/corrode_time = 2 SECONDS
	var/next_corrosion_trail = 0
	var/sense_cooldown = 0
	var/pocket_heal_rate = 5
	var/scp106_ai_phase_busy = FALSE
	var/scp106_ai_pocket_busy = FALSE
	var/scp106_ai_corrode_busy = FALSE
	var/scp106_ai_range = 30
	var/scp106_escape_direction = 0
	var/next_escape_try = 0


/mob/living/carbon/human/scp106/Initialize(mapload, new_species = "SCP-106")
	. = ..()
	SCP = new /datum/scp(
		src, // Ref to actual SCP atom
		"rotting elderly man", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_KETER, //Obj Class
		"106", //Numerical Designation
		SCP_PLAYABLE
	)

	SCP.min_time = 40 MINUTES
	SCP.min_playercount = 25

	spawn_turf = get_turf(src)
	spawn_area = get_area(src)

	add_verb(src, list(
		/mob/living/carbon/human/scp106/verb/enter_pocket_dimension,
		/mob/living/carbon/human/scp106/proc/object_phase,
		/mob/living/carbon/human/scp106/proc/wall_phase,
		/mob/living/carbon/human/scp106/proc/wall_unphase,
		/mob/living/carbon/human/scp106/proc/audible_breathe,
		/mob/living/carbon/human/scp106/proc/audible_laugh,
		/mob/living/carbon/human/scp106/verb/sense_prey,
	))

	add_language(LANGUAGE_EAL, FALSE)
	add_language(LANGUAGE_SKRELLIAN, FALSE)
	add_language(LANGUAGE_GUTTER, FALSE)
	add_language(LANGUAGE_SIGN, FALSE)
	add_language(LANGUAGE_ENGLISH, FALSE)

	WallEye = new(src)
	WallEye.visualnet.add_source(src)
	WallEye.visualnet.add_source(WallEye)

	ADD_TRAIT(src, TRAIT_DISCOORDINATED_TOOL_USER, ROUNDSTART_TRAIT)

/mob/living/carbon/human/scp106/Destroy()
	QDEL_NULL(WallEye)
	target = null
	WallEye = null
	return ..()

/mob/living/carbon/human/scp106/update_icons()
	return

/mob/living/carbon/human/scp106/on_update_icon()
	if(lying || resting)
		var/matrix/M =  matrix()
		transform = M.Turn(90)
	else
		transform = null
	return

/mob/living/carbon/human/scp106/say(message, datum/language/speaking = null, whispering)
	to_chat(src, SPAN_NOTICE("You cannot speak."))
	return 0

/mob/living/carbon/human/scp106/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, damage_flags = 0, obj/used_weapon = null, armor_pen, silent = FALSE, obj/item/organ/external/given_organ = null)
	. = ..()
	if(getBruteLoss() + getFireLoss() + getToxLoss() + getCloneLoss() < 200)
		return
	if(istype(get_area(src), pocket_dimension_area_type))
		return
	to_chat(src, SPAN_DANGER("<i>You flee back to your pocket dimension!</i>"))
	enter_pocket_dimension(TRUE)

/mob/living/carbon/human/scp106/bullet_act(obj/item/projectile/Proj)
	if(!Proj)
		return
	visible_message(SPAN_WARNING("\The [Proj] harmlessly sinks into [src]'s acidic skin!"))
	return FALSE

// Cannot get stunned normally, but we need it for the femur sequence

/mob/living/carbon/human/scp106/handle_stunned()
	if(stunned)
		stunned = max(0, stunned - 1)
	return stunned

// So that he isn't as stealthy anymore

/mob/living/carbon/human/scp106/play_special_footstep_sound(turf/T, volume = 30, range = 1)
	var/play_sound = pick(\
				'sounds/effects/footstep/scp106/step1.ogg',
				'sounds/effects/footstep/scp106/step2.ogg',
				'sounds/effects/footstep/scp106/step3.ogg')
	playsound(T, play_sound, max(20, volume), TRUE, range)
	return TRUE

// This is us attacking

/mob/living/carbon/human/scp106/UnarmedAttack(atom/A, proximity_flag)
	var/mob/living/L = A
	if(!proximity_flag)
		return
	if(istype(L))
		if(L == src)
			return
		if(L.stat == DEAD)
			return
		if(ishuman(L) && wearing_scp_corrosion_coating(L))
			to_chat(src, SPAN_WARNING("\The [L]'s suit resists your corrosive touch!"))
			return
		if(istype(L.buckled, /obj/structure/femur_breaker))
			return
		if(istype(get_area(L), pocket_dimension_area_type))
			do_attack_animation(A)
			playsound(L, pick('sounds/bullets/bullet_impact2.ogg', 'sounds/bullets/bullet_impact3.ogg'), rand(15, 30), TRUE)
			var/mob/living/target = A
			target.apply_damage(rand(15,25), TOX, damage_flags = DAM_BIO)
			return
	else
		if(isobj(A))
			CorrodeObject(A)
			return
		// Turfs (walls, floors) are structural matter - his corrosion
		// doesn't melt load-bearing walls. He phases through them instead.
		if(isturf(A))
			to_chat(src, SPAN_WARNING("Walls are too structural to corrode - phase through them instead."))
			return
		return ..()

	if(L.weakened || !ishuman(L) || !(L.status_flags & CANWEAKEN))
		WarpMob(L)
		return
	L.Weaken(4)
	playsound(L, pick('sounds/bullets/bullet_impact2.ogg', 'sounds/bullets/bullet_impact3.ogg'), rand(15, 30), TRUE)
	visible_message(SPAN_DANGER("\The [src] knocks [L] down!"))

// ---------------------------------------------------------------------------
// Corrosive touch: whatever 106 grabs withers and melts. Objects dissolve
// after a brief hold (with a corrosion pool left behind); sturdy structures
// and machinery take heavy damage instead of instantly vanishing.
// ---------------------------------------------------------------------------

/mob/living/carbon/human/scp106/proc/CorrodeObject(obj/O)
	if(QDELETED(O))
		return
	if(istype(O, /obj/machinery/shieldwall) || istype(O, /obj/machinery/shieldwallgen) || istype(O, /obj/machinery/door/airlock/vault) || istype(O, /obj/structure/femur_breaker) || istype(O, /obj/machinery/apc))
		to_chat(src, SPAN_WARNING("\The [O] resists your corrosion."))
		return
	if(istype(O, /obj/structure/girder) || istype(O, /obj/structure/window) || istype(O, /obj/structure/grille))
		to_chat(src, SPAN_WARNING("\The [O] is structural - your corrosion slides off load-bearing matter."))
		return
	if(world.time < corrode_cooldown)
		to_chat(src, SPAN_WARNING("Your touch needs a moment to build up corrosion again."))
		return
	corrode_cooldown = world.time + 3 SECONDS

	visible_message(SPAN_DANGER("\The [src] grips \the [O] - it begins to hiss and blacken in [src]'s grasp!"))
	playsound(get_turf(O), 'sounds/effects/meatsizzle.ogg', 40, TRUE)

	// Structures and machines are sturdier: heavy damage, not instant deletion.
	var/is_sturdy = isstructure(O) || ismachinery(O)
	var/melt_time = is_sturdy ? corrode_time * 2 : corrode_time

	if(!do_after(src, melt_time, O, bonus_percentage = 25))
		return
	if(QDELETED(O))
		return

	// Leave a corrosion stain where it melted.
	var/turf/T = get_turf(O)
	if(T)
		playsound(T, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 40, TRUE)

	if(is_sturdy)
		// Burn through a large chunk of integrity; several touches kill it.
		if(O.health_max && O.can_damage_health(O.health_max / 2, BURN))
			O.attack_generic(src, O.health_max / 2, "corroded")
			visible_message(SPAN_DANGER("\The [O] sags, half-dissolved by [src]'s touch!"))
			return
	visible_message(SPAN_DANGER("\The [O] crumbles into corrosive sludge in [src]'s hands!"))
	var/datum/effect/effect/system/spark_spread/S = new
	S.set_up(3, 0, get_turf(O))
	S.start()
	qdel(O)

// This is us GETTING attacked

/mob/living/carbon/human/scp106/attack_hand(mob/living/L)
	if(L == src)
		return
	if(ishuman(L) && wearing_scp_corrosion_coating(L))
		to_chat(src, SPAN_WARNING("\The [L]'s suit resists your corrosive touch!"))
		return
	WarpMob(L)

/mob/living/carbon/human/scp106/proc/WarpMob(mob/living/L)
	if(ishuman(L) && wearing_scp_corrosion_coating(L))
		to_chat(src, SPAN_WARNING("\The [L]'s suit resists your corrosive touch!"))
		return
	get_or_create_pocket_dimension(pocket_dimension_area_type)
	var/turf/T = pick_area_turf(pocket_dimension_area_type, list(GLOBAL_PROC_REF(not_turf_contains_dense_objects)))
	if(!istype(T)) // Fail-safe
		T = get_turf(src)
	visible_message(SPAN_DANGER("[L] is warped away!"))
	playsound(L, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 50, TRUE)
	if(L.buckled)
		L.buckled.unbuckle_mob()
	animate_teleport(L)
	L.forceMove(T)
	L.Weaken(2)

/mob/living/carbon/human/scp106/proc/set_last_xyz()
	last_x = x
	last_y = y
	last_z = z

//Util Overrides

/mob/living/carbon/human/scp106/get_pressure_weakness()
	return 0

/mob/living/carbon/human/scp106/handle_breath()
	return TRUE

/mob/living/carbon/human/scp106/movement_delay(decl/move_intent/using_intent = move_intent)
	return 4.0

/* Abilities */
// Apparently verbs can't have variables
/mob/living/carbon/human/scp106/verb/enter_pocket_dimension()
	set name = "Enter Pocket Dimension"
	set category = "SCP"
	set desc = "Enter your pocket dimension."

	enter_pocket_dimension_proc()

/mob/living/carbon/human/scp106/proc/enter_pocket_dimension_proc(forced = FALSE)
	if(phasing)
		return

	var/turf/my_turf = get_turf(src)
	if(istype(get_area(my_turf), pocket_dimension_area_type))
		remove_verb(src, /mob/living/carbon/human/scp106/verb/enter_pocket_dimension)
		add_verb(src, /mob/living/carbon/human/scp106/proc/go_back)
		return FALSE

	if(!forced)
		if(pocket_dimension_cooldown > world.time)
			to_chat(src, SPAN_WARNING("You are not ready to enter pocket dimension just yet."))
			return
		if(incapacitated())
			return FALSE
		pocket_dimension_cooldown = world.time + 50
		if(!do_after(src, 4 SECONDS, my_turf, bonus_percentage = 25))
			return FALSE
	get_or_create_pocket_dimension(pocket_dimension_area_type)
	var/turf/T = pick_area_turf(pocket_dimension_area_type, list(GLOBAL_PROC_REF(not_turf_contains_dense_objects)))
	if(!istype(T))
		return FALSE
	pocket_dimension_cooldown = world.time + pocket_dimension_cooldown_time
	animate(src, alpha = 0, time = 5)
	set_last_xyz()
	sleep(5) // Le cool visual effects
	animate(src, alpha = 255, time = 5)
	forceMove(T)
	remove_verb(src, /mob/living/carbon/human/scp106/verb/enter_pocket_dimension)
	add_verb(src, /mob/living/carbon/human/scp106/proc/go_back)
	return TRUE

/mob/living/carbon/human/scp106/proc/go_back()
	set name = "Return"
	set category = "SCP"
	set desc = "Return to the area you last teleported from."

	if(phasing)
		return

	if(pocket_dimension_cooldown > world.time)
		to_chat(src, SPAN_WARNING("You are not ready to leave pocket dimension just yet."))
		return

	if(!istype(get_area(src), pocket_dimension_area_type))
		add_verb(src, /mob/living/carbon/human/scp106/verb/enter_pocket_dimension)
		remove_verb(src, /mob/living/carbon/human/scp106/proc/go_back)
		return

	if(last_x != -1) // shouldn't be possible but just in case
		alpha = 0
		forceMove(locate(last_x, last_y, last_z))
		stunned = 5
		animate(src, alpha = 255, time = 5)
	remove_verb(src, /mob/living/carbon/human/scp106/proc/go_back)
	add_verb(src, /mob/living/carbon/human/scp106/verb/enter_pocket_dimension)

/mob/living/carbon/human/scp106/proc/object_phase()
	set name = "Phase Through Object"
	set category = "SCP"
	set desc = "Phase through an object in front of you."

	if(world.time < phase_cooldown)
		to_chat(src, "<span class = 'warning'>You can't phase again yet.</span>")
		return

	var/obj/target_object = null
	for(var/obj/O in get_step(src, dir))
		// Things that we will ignore
		if(!isstructure(O) && !ismachinery(O))
			continue

		if(!O.density)
			continue

		// Things that will block our phasing
		if(istype(O, /obj/machinery/door/airlock/vault))
			to_chat(src, SPAN_WARNING("You cannot phase through [O]."))
			return

		if(istype(O, /obj/machinery/shieldwall) || istype(O, /obj/machinery/shieldwallgen))
			to_chat(src, SPAN_WARNING("You cannot phase through [O]."))
			return

		// There can be more than one available dense object, but that doesn't matter
		target_object = O

	if(!istype(target_object))
		to_chat(src, SPAN_WARNING("There's nothing to phase through in that direction."))
		return

	var/turf/target_turf = get_step(target_object, dir)
	if(target_turf.density)
		to_chat(src, SPAN_WARNING("\The [target_turf] is preventing us from phasing in that direction."))
		return

	phase_cooldown = world.time + phase_cooldown_time

	// Object effects
	target_turf.visible_message(SPAN_DANGER("[target_object] corrodes, as something starts to appear from it."))
	var/obj_old_color = target_object.color
	animate(target_object, color = "#555555", time = phase_time)

	// Mob effects
	var/old_layer = layer
	var/anim_x = 0
	var/anim_y = 0
	layer = OBSERVER_LAYER
	alpha = 128

	if(dir in list(NORTH, NORTHEAST, NORTHWEST))
		anim_y = 32
	if(dir in list(SOUTH, SOUTHEAST, SOUTHWEST))
		anim_y = -32
	if(dir in list(EAST, NORTHEAST, SOUTHEAST))
		anim_x = 32
	if(dir in list(WEST, NORTHWEST, SOUTHWEST))
		anim_x = -32
	animate(src, pixel_x = anim_x, pixel_y = anim_y, time = phase_time)

	playsound(target_object, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 35, FALSE)

	if(do_after(src, phase_time, target_object, bonus_percentage = 25))
		forceMove(get_step(src, dir))
		visible_message("<span class = 'danger'>[src] phases through \the [target_object].</span>")

	animate(target_object, color = obj_old_color, time = (20 SECONDS))

	layer = old_layer
	alpha = 255
	pixel_x = 0
	pixel_y = 0

/mob/living/carbon/human/scp106/proc/wall_phase()
	set name = "Enter wall"
	set category = "SCP"
	set desc = "Enter the wall to reappear elsewhere"

	if(phasing)
		return

	if(!WallEye)
		return
	var/turf/step_turf = get_step(src, dir)
	if(!step_turf?.is_phasable())
		return

	var/old_layer = layer
	var/old_color = step_turf.color
	var/anim_x = 0
	var/anim_y = 0
	layer = OBSERVER_LAYER
	alpha = 128

	if(dir in list(NORTH, NORTHEAST, NORTHWEST))
		anim_y = 32
	if(dir in list(SOUTH, SOUTHEAST, SOUTHWEST))
		anim_y = -32
	if(dir in list(EAST, NORTHEAST, SOUTHEAST))
		anim_x = 32
	if(dir in list(WEST, NORTHWEST, SOUTHWEST))
		anim_x = -32

	animate(src, pixel_x = anim_x, pixel_y = anim_y, time = phase_time)
	animate(step_turf, color = "#555555", time = phase_time)
	playsound(step_turf, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 35, FALSE)

	var/anim_duration = 20 SECONDS
	if(do_after(src, phase_time, step_turf, bonus_percentage = 25))
		WallEye.possess(src)
		WallEye.forceMove(step_turf)
		forceMove(WallEye)
		phasing = TRUE
		anim_duration = 2 SECONDS

	animate(step_turf, color = old_color, time = anim_duration)
	alpha = 255
	layer = old_layer
	pixel_x = 0
	pixel_y = 0

/mob/living/carbon/human/scp106/proc/scp106_find_wall_exit(turf/wall_turf, preferred_dir = dir)
	if(!wall_turf)
		return null
	var/turf/preferred = preferred_dir ? get_step(wall_turf, preferred_dir) : null
	if(preferred && isfloor(preferred) && !preferred.density)
		var/preferred_blocked = FALSE
		for(var/atom/movable/AM in preferred)
			if(AM.density)
				preferred_blocked = TRUE
				break
		if(!preferred_blocked)
			return preferred
	var/turf/fallback = null
	for(var/d in GLOB.alldirs)
		var/turf/candidate = get_step(wall_turf, d)
		if(!candidate || candidate.density || !isfloor(candidate))
			continue
		var/blocked = FALSE
		for(var/atom/movable/AM in candidate)
			if(AM.density)
				blocked = TRUE
				break
		if(blocked)
			continue
		if(!fallback)
			fallback = candidate
		if(d == dir)
			return candidate
	return fallback

/mob/living/carbon/human/scp106/proc/wall_unphase(unphase_time = 8 SECONDS)
	set name = "Leave wall"
	set category = "SCP"
	set desc = "Leave the wall to reappear in that location."

	if(!phasing)
		return

	var/turf/wall_turf = get_turf(WallEye)
	if(!wall_turf?.is_phasable())
		return
	var/turf/exit = scp106_find_wall_exit(wall_turf)
	if(!exit)
		exit = pick_turf_in_range(wall_turf, 5, list(GLOBAL_PROC_REF(isfloor)))
	if(!exit)
		return

	var/old_color = wall_turf.color
	playsound(wall_turf, pick('sounds/scp/106/wall_decay.ogg'), 35, FALSE)
	animate(wall_turf, color = "#555555", time = 5 SECONDS)

	if(!do_after(src, unphase_time, WallEye, bonus_percentage = 25))
		animate(wall_turf, color = old_color, time = 2 SECONDS)
		return

	forceMove(exit)
	dir = get_dir(wall_turf, exit)
	WallEye.release(src)
	WallEye.forceMove(src)
	phasing = FALSE
	animate(wall_turf, color = old_color, time = (30 SECONDS))

// Spooky sounds
/mob/living/carbon/human/scp106/proc/audible_breathe()
	set name = "\[Sound\] Breathing"
	set category = "SCP"
	set desc = "Breathe. Creepily."

	if(world.time < sound_cooldown)
		return
	playsound(get_turf(src), 'sounds/scp/106/breathing.ogg', rand(35, 65), TRUE)
	sound_cooldown = world.time + sound_cooldown_time

/mob/living/carbon/human/scp106/proc/audible_laugh()
	set name = "\[Sound\] Laugh"
	set category = "SCP"
	set desc = "Laugh. Creepily."

	if(world.time < sound_cooldown)
		return
	playsound(get_turf(src), 'sounds/scp/106/laugh.ogg', rand(35, 65), TRUE)
	sound_cooldown = world.time + sound_cooldown_time

// Special objects
/obj/scp106_random
	icon = 'icons/mob/screen1.dmi'
	icon_state = "x2"
	anchored = TRUE
	acid_resistance = -1
	simulated = FALSE
	invisibility = 100

/obj/scp106_random/Crossed(mob/living/L)
	if(!istype(L) || isscp106(L))
		return ..()
	// 15% chance of instant death
	if(prob(15))
		L.adjustBrainLoss(1000)
		animate(L, color = "#999999", time = (10 SECONDS))
		return
	// 15% chance of getting back to the station
	if(prob(15))
		var/turf/T = pick_subarea_turf(/area, list(GLOBAL_PROC_REF(is_station_turf), GLOBAL_PROC_REF(not_turf_contains_dense_objects)))
		if(!istype(T))
			return

		visible_message(SPAN_WARNING("[L] is warped away!"))
		playsound(L, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 25, TRUE)
		playsound(T, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 25, TRUE)
		L.forceMove(T)
		return
	// 70% chance of going somewhere in the PD
	if(prob(70))
		var/turf/T = pick_area_turf(/area/pocketdimension, list(GLOBAL_PROC_REF(not_turf_contains_dense_objects)))
		if(!istype(T))
			return

		visible_message(SPAN_WARNING("[L] is warped away!"))
		playsound(L, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 25, TRUE)
		playsound(T, pick('sounds/scp/106/decay1.ogg', 'sounds/scp/106/decay2.ogg', 'sounds/scp/106/decay3.ogg'), 25, TRUE)
		L.alpha = 0
		L.forceMove(T)
		animate(L, alpha = 255, time = (2 SECONDS))
		return

// The femur breaker
GLOBAL_LIST_EMPTY(femur_breakers)

/obj/structure/femur_breaker
	icon = 'icons/obj/femurbreaker.dmi'
	density = TRUE
	anchored = TRUE
	can_buckle = TRUE
	buckle_lying = TRUE
	var/id = 2
	var/spent_mobs = list()
	var/use_cooldown
	var/use_cooldown_time = 90 SECONDS

/obj/structure/femur_breaker/Initialize()
	. = ..()
	GLOB.femur_breakers += src

/obj/structure/femur_breaker/Destroy()
	GLOB.femur_breakers -= src
	return ..()

/obj/structure/femur_breaker/attackby(obj/item/W, mob/user)
	var/obj/item/grab/G = W
	if(!istype(G) || !G.affecting || !ishuman(G.affecting))
		return ..()
	if(buckled_mob)
		to_chat(user, "It is already in use.")
		return

	var/mob/living/carbon/human/target = G.affecting
	if(user == target)
		if(user_buckle_mob(target, user))
			qdel(G)
		return

	visible_message(SPAN_WARNING("[user] starts to put [target] onto the femur breaker..."))
	if(!do_after(user, 5 SECONDS, target, bonus_percentage = 25))
		return

	// TODO: Rework buckling code to avoid copy-pasta
	target.forceMove(get_turf(src))
	target.pixel_x = target.default_pixel_x
	target.pixel_y = target.default_pixel_y
	target.buckled = src
	target.facing_dir = null
	target.setDir(buckle_dir ? buckle_dir : dir)
	target.UpdateLyingBuckledAndVerbStatus()
	target.update_floating()
	buckled_mob = target

	if(target == user)
		target.visible_message(\
			SPAN_NOTICE("\The [target.name] buckles themselves to \the [src]."),\
			SPAN_NOTICE("You buckle yourself to \the [src]."),\
			SPAN_NOTICE("You hear metal clanking."))
	else
		target.visible_message(\
			SPAN_DANGER("\The [target.name] is buckled to \the [src] by \the [user.name]!"),\
			SPAN_DANGER("You are buckled to \the [src] by \the [user.name]!"),\
			SPAN_NOTICE("You hear metal clanking."))

	qdel(G)

/obj/structure/femur_breaker/attack_hand(mob/user)
	if(!buckled_mob || buckled_mob == user)
		return
	if(isscp106(user))
		return
	user_unbuckle_mob(user)

/obj/structure/femur_breaker/proc/Activate()
	set waitfor = FALSE

	if(!buckled_mob)
		return

	var/mob/living/carbon/human/H = buckled_mob
	if(!istype(H))
		return

	// Because monkeys are humans
	if(istype(H.species, /datum/species/monkey))
		return

	// Has to be alive
	if(H.stat == DEAD)
		return

	if(world.time < use_cooldown)
		return

	use_cooldown = world.time + use_cooldown_time

	for(var/mob/M in GLOB.player_list)
		if(!isStationLevel(M.z))
			continue
		M.playsound_local(get_turf(M), 'sounds/scp/machinery/femur_breaker.ogg', 35, FALSE)

	H.Stun(60) // Death

	sleep(3.2 SECONDS)

	playsound(H, SFX_WOUND_CRACK, 75, TRUE)
	for(var/obj/item/organ/external/leg/L in H.organs)
		if(!(L.status & BROKEN))
			L.fracture()
			if(H in spent_mobs)
				return

	sleep(20 SECONDS)
	var/mob/living/carbon/human/scp106/A
	for(var/mob/living/carbon/human/scp106/S in GLOB.SCP_list)
		A = S
		break

	if(H.stat == DEAD)
		return

	if(!istype(A))
		return

	A.pocket_dimension_cooldown = world.time + 60 SECONDS
	sleep(rand(7 SECONDS, 15 SECONDS))
	if(get_area(H) != A.spawn_area) // He ran away
		return

	if(H.stat == DEAD)
		return

	if(A.phasing)
		A.wall_unphase()
	A.alpha = 0
	A.forceMove(get_step(src, EAST))
	animate(A, alpha = 255, time = 2 SECONDS)

	// The murder sequence
	for(var/mob/M in GLOB.player_list)
		if(!isStationLevel(M.z))
			continue
		M.playsound_local(get_turf(M), 'sounds/scp/machinery/femur_breaker_death.ogg', 35, FALSE)
	A.stunned = 20
	sleep(7 SECONDS)
	for(var/obj/item/organ/external/E in H.organs)
		if(E.status & BROKEN)
			continue
		if(prob(75))
			continue
		E.fracture()
	sleep(4 SECONDS)
	for(var/obj/item/organ/external/E in H.organs)
		if(E.status & BROKEN)
			continue
		E.fracture()
		H.adjustBruteLoss(25)
		if(prob(15))
			new /obj/effect/gibspawner/generic(get_turf(H))
		sleep(2)
	H.adjustBruteLoss(rand(500, 1500)) // Big splash
	new /obj/effect/gibspawner/human(get_turf(H))
	sleep(2 SECONDS)
	A.WarpMob(H)
	A.enter_pocket_dimension_proc(TRUE)
	spent_mobs |= H

	sleep(5 SECONDS)

	var/active_shield_generators = 0
	for(var/obj/machinery/shieldwallgen/G in A.spawn_area)
		if(G.active)
			active_shield_generators += 1

	if(active_shield_generators < 4)
		return // failed

	for(var/mob/M in GLOB.player_list)
		if(!isStationLevel(M.z))
			continue
		M.playsound_local(get_turf(M), 'sounds/scp/machinery/magnet_up.ogg', 35, FALSE)

	sleep(9 SECONDS)

	for(var/mob/M in GLOB.player_list)
		if(!isStationLevel(M.z))
			continue
		M.playsound_local(get_turf(M), 'sounds/scp/machinery/femur_breaker_success.ogg', 35, FALSE)

/obj/machinery/button/femur_breaker
	name = "Femur Breaker Button"
	icon = 'icons/obj/objects.dmi'
	id_tag = 2

/obj/machinery/button/femur_breaker/activate(mob/user)
	for(var/obj/structure/femur_breaker/C in GLOB.femur_breakers)
		if(C.id == id_tag)
			C.Activate(user)

/mob/observer/eye/scp106
	name = "SCP-106 presence"
	cooldown = 5
	see_invisible = SEE_INVISIBLE_NOLIGHTING
	see_in_dark = 7

/mob/observer/eye/scp106/New()
	visualnet = new /datum/visualnet/scp106
	return ..()

/mob/observer/eye/scp106/EyeMove(direct)
	var/turf/step = get_turf(get_step(src, direct))
	// get_step off the map edge returns null.
	if(!step || istype(step, /turf/unsimulated)) // Mostly to prevent people from moving into/through mineral rocks
		return
	if(!step.is_phasable())
		return FALSE
	if(direct == UP && !HasAbove(z))
		return FALSE
	if(direct == DOWN && !HasBelow(z))
		return FALSE
	setLoc(step)
	return TRUE

/datum/visualnet/scp106
	valid_source_types =  list(/mob/observer/eye/scp106,/mob/living/carbon/human/scp106) //list(/turf/simulated/wall,/turf/unsimulated/wall)
	chunk_type = /datum/chunk/scp106

/datum/chunk/scp106/acquire_visible_turfs(list/visible)
	for(var/source in sources)
		for(var/turf/T in seen_turfs_in_range(get_turf(source), 16))
			visible[T] = T

/mob/living/carbon/human/scp106/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(istype(get_area(src), pocket_dimension_area_type))
		adjustBruteLoss(-pocket_heal_rate)
		adjustFireLoss(-pocket_heal_rate)
		adjustToxLoss(-pocket_heal_rate)
		adjustOxyLoss(-pocket_heal_rate)
		return
	if(world.time >= next_corrosion_trail)
		next_corrosion_trail = world.time + 3 SECONDS
		leave_corrosion_residue()
	var/turf/my_turf = get_turf(src)
	if(my_turf && my_turf.get_lumcount() > 0.6)
		adjustBruteLoss(0.5)

/mob/living/carbon/human/scp106/proc/leave_corrosion_residue()
	var/turf/T = get_turf(src)
	if(!T || istype(get_area(T), pocket_dimension_area_type))
		return
	if(locate(/obj/effect/scp106_residue) in T)
		return
	new /obj/effect/scp106_residue(T)

/mob/living/carbon/human/scp106/verb/sense_prey()
	set name = "Sense prey"
	set category = "SCP-106"
	set desc = "Reach out and sense living creatures through walls and darkness."
	if(world.time < sense_cooldown)
		to_chat(src, SPAN_WARNING("You must wait before reaching out again."))
		return
	sense_cooldown = world.time + 15 SECONDS
	var/list/found = list()
	for(var/mob/living/carbon/human/H in range(scp106_ai_range, src))
		if(H == src || H.stat == DEAD || H.SCP)
			continue
		found += "[H.real_name] ([get_dist(src, H)] tiles)"
	if(length(found))
		to_chat(src, SPAN_NOTICE("You sense [length(found)] living thing(s) nearby: [jointext(found, ", ")]."))
	else
		to_chat(src, SPAN_NOTICE("You sense no living prey nearby."))

/obj/effect/scp106_residue
	name = "corrosive sludge"
	desc = "A crawling pool of disintegrating black matter."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	layer = TURF_LAYER + 0.1
	anchored = TRUE

/obj/effect/scp106_residue/New()
	..()
	addtimer(CALLBACK(src, PROC_REF(expire)), 15 SECONDS)

/obj/effect/scp106_residue/proc/expire()
	qdel(src)

// ---------------------------------------------------------------------------
// SCP-106 AI
// ---------------------------------------------------------------------------

/mob/living/carbon/human/scp106/is_valid_ai_target(mob/living/target)
	if(!ishuman(target) || target == src || target.SCP)
		return FALSE
	return target.stat != DEAD

/mob/living/carbon/human/scp106/proc/scp106_in_pocket_dimension()
	return istype(get_area(src), pocket_dimension_area_type)

/mob/living/carbon/human/scp106/proc/scp106_total_damage()
	return getBruteLoss() + getFireLoss() + getToxLoss() + getCloneLoss()

/mob/living/carbon/human/scp106/proc/scp106_ai_is_busy()
	return scp106_ai_phase_busy || scp106_ai_pocket_busy || scp106_ai_corrode_busy

/mob/living/carbon/human/scp106/proc/scp106_find_prey(max_range = 30)
	var/mob/living/carbon/human/best
	var/best_score = -INFINITY
	for(var/mob/living/carbon/human/H in range(max_range, src))
		if(!is_valid_ai_target(H))
			continue
		var/dist = get_dist(src, H)
		var/score = max_range - dist
		if(H.health && H.maxHealth && H.health <= H.maxHealth * 0.5)
			score += 5
		if(H.stat != CONSCIOUS)
			score += 10
		if(score > best_score)
			best_score = score
			best = H
	return best

/mob/living/carbon/human/scp106/proc/scp106_can_corrode(obj/O)
	if(QDELETED(O) || !O.density)
		return FALSE
	if(istype(O, /obj/machinery/shieldwall) || istype(O, /obj/machinery/shieldwallgen) || istype(O, /obj/machinery/door/airlock/vault) || istype(O, /obj/structure/femur_breaker) || istype(O, /obj/machinery/apc))
		return FALSE
	if(istype(O, /obj/structure/girder) || istype(O, /obj/structure/window) || istype(O, /obj/structure/grille))
		return FALSE
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_find_corrode_target(atom/target)
	if(!target)
		return null
	var/direction = get_dir(src, target)
	if(!direction)
		return null
	var/turf/next = get_step(src, direction)
	if(!next)
		return null
	for(var/obj/O in next)
		if(scp106_can_corrode(O))
			return O
	return null

/mob/living/carbon/human/scp106/proc/scp106_corrode_object(obj/O)
	if(scp106_ai_corrode_busy || world.time < corrode_cooldown || !scp106_can_corrode(O))
		return FALSE
	scp106_ai_corrode_busy = TRUE
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp106, scp106_ai_run_corrode), O)
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_ai_run_corrode(obj/O)
	CorrodeObject(O)
	scp106_ai_corrode_busy = FALSE

/mob/living/carbon/human/scp106/proc/scp106_can_phase_toward(atom/target)
	if(phasing || scp106_ai_phase_busy || !WallEye || !target || target.z != z)
		return FALSE
	var/direction = get_dir(src, target)
	if(!direction)
		return FALSE
	var/turf/step_turf = get_step(src, direction)
	if(!step_turf || !step_turf.is_phasable())
		return FALSE
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_begin_phase(atom/target)
	if(!scp106_can_phase_toward(target))
		return FALSE
	dir = get_dir(src, target)
	scp106_ai_phase_busy = TRUE
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp106, scp106_ai_run_wall_phase))
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_begin_escape_phase(direction)
	if(phasing || scp106_ai_phase_busy || !WallEye || !direction)
		return FALSE
	var/turf/step_turf = get_step(src, direction)
	if(!step_turf?.is_phasable())
		return FALSE
	dir = direction
	scp106_ai_phase_busy = TRUE
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp106, scp106_ai_run_wall_phase))
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_phase_step_direction(direction)
	if(!phasing || !WallEye || !direction)
		return FALSE
	var/turf/next = get_step(WallEye, direction)
	if(!next || !next.is_phasable())
		return FALSE
	WallEye.EyeMove(direction)
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_ai_run_wall_phase()
	wall_phase()
	scp106_ai_phase_busy = FALSE

/mob/living/carbon/human/scp106/proc/scp106_end_phase()
	if(!phasing || scp106_ai_phase_busy)
		return FALSE
	var/turf/wall_turf = get_turf(WallEye)
	if(!wall_turf || !wall_turf.is_phasable())
		return FALSE
	if(!scp106_find_wall_exit(wall_turf))
		return FALSE
	scp106_ai_phase_busy = TRUE
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp106, scp106_ai_run_wall_unphase))
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_ai_run_wall_unphase()
	wall_unphase(3 SECONDS)
	scp106_ai_phase_busy = FALSE

/mob/living/carbon/human/scp106/proc/scp106_phase_step(atom/target)
	if(!phasing || !WallEye || !target || target.z != z)
		return FALSE
	var/turf/here = get_turf(WallEye)
	var/turf/target_turf = get_turf(target)
	if(!here || !target_turf)
		return FALSE
	var/best_dir
	var/turf/best_turf
	var/direction = get_dir(here, target_turf)
	if(direction)
		var/turf/step = get_step(here, direction)
		if(step && step != here && step.is_phasable())
			best_turf = step
			best_dir = direction
	if(!best_turf)
		var/best_dist = get_dist(here, target_turf)
		for(var/d in GLOB.alldirs)
			var/turf/step = get_step(here, d)
			if(!step || !step.is_phasable())
				continue
			var/dist = get_dist(step, target_turf)
			if(dist < best_dist)
				best_dist = dist
				best_turf = step
				best_dir = d
	if(best_dir)
		WallEye.EyeMove(best_dir)
		return TRUE
	return FALSE

/mob/living/carbon/human/scp106/proc/scp106_ai_enter_pocket()
	if(scp106_in_pocket_dimension() || scp106_ai_pocket_busy || pocket_dimension_cooldown > world.time || incapacitated())
		return FALSE
	scp106_ai_pocket_busy = TRUE
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp106, scp106_ai_run_enter_pocket))
	return TRUE

/mob/living/carbon/human/scp106/proc/scp106_ai_run_enter_pocket()
	enter_pocket_dimension_proc()
	scp106_ai_pocket_busy = FALSE

/mob/living/carbon/human/scp106/proc/scp106_ai_return_from_pocket()
	if(!scp106_in_pocket_dimension() || pocket_dimension_cooldown > world.time || phasing)
		return FALSE
	go_back()
	return TRUE

/datum/bt_node/action/scp106_ai_busy
/datum/bt_node/action/scp106_ai_busy/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(istype(oldman) && oldman.scp106_ai_is_busy())
		return BT_RUNNING
	return BT_FAILURE

/datum/bt_node/action/scp106_phase_think
/datum/bt_node/action/scp106_phase_think/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(!istype(oldman) || !oldman.phasing)
		return BT_FAILURE
	if(oldman.scp106_ai_phase_busy)
		return BT_RUNNING
	var/mob/living/carbon/human/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != oldman.z || !oldman.is_valid_ai_target(target))
		if(oldman.scp106_escape_direction && oldman.scp106_phase_step_direction(oldman.scp106_escape_direction))
			return BT_RUNNING
		oldman.scp106_escape_direction = 0
		oldman.scp106_end_phase()
		return BT_RUNNING
	if(get_dist(get_turf(oldman), target) <= 2)
		oldman.scp106_end_phase()
		return BT_RUNNING
	if(!oldman.scp106_phase_step(target))
		oldman.scp106_end_phase()
	return BT_RUNNING

/datum/bt_node/action/scp106_in_pocket
/datum/bt_node/action/scp106_in_pocket/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(istype(oldman) && oldman.scp106_in_pocket_dimension())
		return BT_SUCCESS
	return BT_FAILURE

/datum/bt_node/action/scp106_pocket_think
/datum/bt_node/action/scp106_pocket_think/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(!istype(oldman) || !oldman.scp106_in_pocket_dimension())
		return BT_FAILURE
	if(oldman.scp106_ai_pocket_busy)
		return BT_RUNNING
	var/mob/living/carbon/human/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(istype(target) && !QDELETED(target) && target.z == oldman.z && oldman.is_valid_ai_target(target) && istype(get_area(target), oldman.pocket_dimension_area_type))
		return BT_FAILURE
	if(oldman.pocket_dimension_cooldown <= world.time && oldman.scp106_total_damage() <= 100)
		oldman.scp106_ai_return_from_pocket()
		return BT_SUCCESS
	return BT_RUNNING

/datum/bt_node/action/scp106_acquire_prey
	var/scan_interval = 4
	var/next_scan = 0

/datum/bt_node/action/scp106_acquire_prey/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(!istype(oldman))
		return BT_FAILURE
	var/mob/living/carbon/human/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(istype(target) && !QDELETED(target) && target.z == oldman.z && get_dist(oldman, target) <= oldman.scp106_ai_range + 2 && oldman.is_valid_ai_target(target))
		controller.set_blackboard_key(AI_BB_LAST_SEEN, get_turf(target))
		return BT_SUCCESS
	if(target && (QDELETED(target) || !oldman.is_valid_ai_target(target)))
		controller.clear_blackboard_key(AI_BB_TARGET)
	if(world.time < next_scan)
		return BT_FAILURE
	next_scan = world.time + scan_interval
	var/mob/living/carbon/human/previous_target = controller.get_blackboard_value(AI_BB_TARGET)
	target = oldman.scp106_find_prey(oldman.scp106_ai_range)
	if(!target)
		var/mob/living/heard = controller.find_heard_target(oldman.scp106_ai_range)
		if(ishuman(heard))
			target = heard
	if(target)
		controller.set_blackboard_key(AI_BB_TARGET, target)
		controller.set_blackboard_key(AI_BB_LAST_SEEN, get_turf(target))
		if(previous_target != target)
			controller.alert_allies(target)
		return BT_SUCCESS
	controller.clear_blackboard_key(AI_BB_TARGET)
	return BT_FAILURE

/datum/bt_node/action/scp106_escape_think
/datum/bt_node/action/scp106_escape_think/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(!istype(oldman) || oldman.stat == DEAD)
		return BT_FAILURE
	if(controller.get_blackboard_value(AI_BB_TARGET) || oldman.scp106_in_pocket_dimension())
		return BT_FAILURE
	if(oldman.phasing || oldman.scp106_ai_is_busy())
		return BT_RUNNING
	if(oldman.spawn_area && get_area(oldman) != oldman.spawn_area)
		oldman.scp106_escape_direction = 0
		return BT_FAILURE
	if(!scp_can_autonomously_breach(oldman))
		oldman.scp106_escape_direction = 0
		return BT_FAILURE
	if(!oldman.scp106_escape_direction && world.time < oldman.next_escape_try)
		return BT_FAILURE
	if(!oldman.scp106_escape_direction)
		oldman.scp106_escape_direction = pick(GLOB.alldirs)
	var/direction = oldman.scp106_escape_direction
	var/turf/next = get_step(oldman, direction)
	if(!next)
		oldman.scp106_escape_direction = 0
		oldman.next_escape_try = world.time + 5
		return BT_FAILURE
	if(next.is_phasable())
		if(oldman.scp106_begin_escape_phase(direction))
			return BT_RUNNING
		oldman.scp106_escape_direction = 0
		oldman.next_escape_try = world.time + 5
		return BT_FAILURE
	for(var/obj/O in next)
		if(oldman.scp106_can_corrode(O) && oldman.scp106_corrode_object(O))
			return BT_RUNNING
	var/move_result = controller.move_to_turf(next)
	if(move_result == MOVEMENT_FAILED)
		oldman.scp106_escape_direction = 0
		oldman.next_escape_try = world.time + 5
	return BT_RUNNING

/datum/bt_node/action/scp106_skill_think
/datum/bt_node/action/scp106_skill_think/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	var/datum/ai_controller/scp106/oldman_ai = controller
	if(!istype(oldman) || !istype(oldman_ai))
		return BT_FAILURE
	if(world.time < oldman_ai.next_skill_time)
		return BT_FAILURE
	oldman_ai.next_skill_time = world.time + 10
	if(oldman_ai.execute_best_skill(oldman))
		return BT_SUCCESS
	return BT_FAILURE

/datum/bt_node/action/scp106_hunt
/datum/bt_node/action/scp106_hunt/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp106/oldman = controller.get_pawn()
	if(!istype(oldman))
		return BT_FAILURE
	if(oldman.phasing || oldman.scp106_ai_is_busy())
		return BT_RUNNING
	var/mob/living/carbon/human/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != oldman.z || !oldman.is_valid_ai_target(target))
		return BT_FAILURE
	if(oldman.Adjacent(target))
		return BT_RUNNING
	if(controller.follow_path(target))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	if(controller.last_blocked_turf && controller.clear_obstacle(oldman, controller.last_blocked_turf))
		return BT_RUNNING
	var/turf/next = get_step_towards(oldman, target)
	if(next)
		var/move_result = controller.move_to_turf(next)
		if(move_result == MOVEMENT_FAILED)
			controller.clear_obstacle(oldman, next)
	return BT_RUNNING

/datum/ai_controller/scp106
	var/target_range = 30
	path_max_distance = 45
	var/list/last_skill_scores = list()
	var/last_skill_used = null
	var/next_skill_time = 0

/datum/ai_controller/scp106/proc/score_skills(mob/living/carbon/human/scp106/oldman)
	var/list/scores = list()
	if(!istype(oldman) || oldman.scp106_ai_is_busy() || oldman.phasing || oldman.scp106_in_pocket_dimension())
		last_skill_scores = scores
		return scores
	var/mob/living/carbon/human/target = get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != oldman.z || !oldman.is_valid_ai_target(target))
		target = null
	if(target && oldman.Adjacent(target))
		scores["strike"] = 100
	var/obj/corrode_target = oldman.scp106_find_corrode_target(target)
	if(corrode_target && world.time >= oldman.corrode_cooldown)
		scores["corrode"] = 60
	if(target && oldman.scp106_can_phase_toward(target))
		scores["phase"] = 55
	if(oldman.pocket_dimension_cooldown <= world.time)
		var/damage = oldman.scp106_total_damage()
		if(damage >= 80)
			scores["pocket"] = 30 + min(damage, 120)
	last_skill_scores = scores
	return scores

/datum/ai_controller/scp106/proc/execute_best_skill(mob/living/carbon/human/scp106/oldman)
	if(!istype(oldman))
		return FALSE
	var/list/scores = score_skills(oldman)
	var/best_key = null
	var/best_score = 0
	for(var/key in scores)
		if(scores[key] > best_score)
			best_score = scores[key]
			best_key = key
	if(!best_key)
		return FALSE
	var/mob/living/carbon/human/target = get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != oldman.z || !oldman.is_valid_ai_target(target))
		target = null
	switch(best_key)
		if("strike")
			if(target && oldman.Adjacent(target))
				oldman.UnarmedAttack(target, TRUE)
				last_skill_used = best_key
				return TRUE
		if("corrode")
			var/obj/corrode_target = oldman.scp106_find_corrode_target(target)
			if(corrode_target && oldman.scp106_corrode_object(corrode_target))
				last_skill_used = best_key
				return TRUE
		if("phase")
			if(target && oldman.scp106_begin_phase(target))
				last_skill_used = best_key
				return TRUE
		if("pocket")
			if(oldman.scp106_ai_enter_pocket())
				last_skill_used = best_key
				return TRUE
	return FALSE

/datum/ai_controller/scp106/setup_behavior()
	var/datum/bt_node/selector/root = new
	root.add_child(new /datum/bt_node/action/scp106_ai_busy)
	root.add_child(new /datum/bt_node/action/scp106_phase_think)
	var/datum/bt_node/sequence/pocket_sequence = new
	pocket_sequence.add_child(new /datum/bt_node/action/scp106_in_pocket)
	pocket_sequence.add_child(new /datum/bt_node/action/scp106_pocket_think)
	root.add_child(pocket_sequence)
	var/datum/bt_node/sequence/hunt_sequence = new
	hunt_sequence.add_child(new /datum/bt_node/action/scp106_acquire_prey)
	var/datum/bt_node/selector/hunt_action = new
	hunt_action.add_child(new /datum/bt_node/action/scp106_skill_think)
	hunt_action.add_child(new /datum/bt_node/action/scp106_hunt)
	hunt_sequence.add_child(hunt_action)
	root.add_child(hunt_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/scp106_escape_think)
	idle.add_child(new /datum/bt_node/action/scp106_skill_think)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root
