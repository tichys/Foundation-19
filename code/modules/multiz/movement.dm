/mob/verb/up()
	set name = "Move Upwards"
	set category = "IC"

	move_up()

/mob/verb/down()
	set name = "Move Down"
	set category = "IC"

	SelfMove(DOWN)

/mob/proc/move_up()
	SelfMove(UP)

/mob/living/carbon/human/move_up()
	var/turf/old_loc = loc
	..()
	if(loc != old_loc)
		return

	var/turf/simulated/open/O = GetAbove(src)
	var/atom/climb_target
	if(istype(O))
		for(var/turf/T in trange(1,O))
			if(!isopenspace(T) && T.is_floor())
				climb_target = T
			else
				for(var/obj/I in T)
					if(I.obj_flags & OBJ_FLAG_NOFALL)
						climb_target = I
						break
			if(climb_target)
				break

	if(climb_target)
		climb_up(climb_target)

/mob/proc/zPull(direction)
	//checks and handles pulled items across z levels
	if(!pulling)
		return 0

	var/turf/start = pulling.loc
	var/turf/destination = (direction == UP) ? GetAbove(pulling) : GetBelow(pulling)

	if(!start.CanZPass(pulling, direction))
		to_chat(src, SPAN_WARNING("\The [start] blocked your pulled object!"))
		stop_pulling()
		return 0

	if(!destination.CanZPass(pulling, direction))
		to_chat(src, SPAN_WARNING("The [pulling] you were pulling bumps up against \the [destination]."))
		stop_pulling()
		return 0

	for(var/atom/A in destination)
		if(!A.CanMoveOnto(pulling, start, 1.5, direction))
			to_chat(src, SPAN_WARNING("\The [A] blocks the [pulling] you were pulling."))
			stop_pulling()
			return 0

	pulling.forceMove(destination)
	return 1

/atom/proc/CanMoveOnto(atom/movable/mover, turf/target, height=1.5, direction = 0)
	//Purpose: Determines if the object can move through this
	//Uses regular limitations plus whatever we think is an exception for the purpose of
	//moving up and down z levles
	return CanPass(mover, target, height, 0) || (direction == DOWN && (atom_flags & ATOM_FLAG_CLIMBABLE))

/mob/proc/can_overcome_gravity()
	return FALSE

/mob/living/carbon/human/can_overcome_gravity()
	//First do species check
	if(species && species.can_overcome_gravity(src))
		return 1
	else
		var/turf/T = loc
		if(((T.height + T.get_fluid_depth()) >= FLUID_DEEP) || T.get_fluid_depth() >= FLUID_MAX_DEPTH)
			return can_float()

		for(var/atom/a in src.loc)
			if(a.atom_flags & ATOM_FLAG_CLIMBABLE)
				return 1

		//Last check, list of items that could plausibly be used to climb but aren't climbable themselves
		var/list/objects_to_stand_on = list(
				/obj/item/stool,
				/obj/structure/bed,
			)
		for(var/type in objects_to_stand_on)
			if(locate(type) in src.loc)
				return 1
	return 0

/mob/proc/can_ztravel()
	return 0

/mob/living/carbon/human/can_ztravel()
	if(Allow_Spacemove())
		return 1

	if(Check_Shoegrip())	//scaling hull with magboots
		for(var/turf/simulated/T in trange(1,src))
			if(T.density)
				return 1

/mob/living/silicon/robot/can_ztravel()
	if(Allow_Spacemove()) //Checks for active jetpack
		return 1

	for(var/turf/simulated/T in trange(1,src)) //Robots get "magboots"
		if(T.density)
			return 1

//FALLING STUFF

//Holds fall checks that should not be overriden by children
/atom/movable/proc/fall(lastloc)
	if(!isturf(loc))
		return

	var/turf/below = GetBelow(src)
	if(!below)
		return

	var/turf/T = loc
	if(!T.CanZPass(src, DOWN) || !below.CanZPass(src, DOWN))
		return

	// No gravity in space, apparently.
	var/area/area = get_area(src)
	if(!area.has_gravity())
		return

	if(throwing)
		return

	if(can_fall() && can_fall_to(below))
		begin_falling(lastloc, below)

// We timer(0) here to let the current move operation complete before we start falling. fall() is normally called from
// Entered() which is part of Move(), by spawn()ing we let that complete.  But we want to preserve if we were in client movement
// or normal movement so other move behavior can continue.
/atom/movable/proc/begin_falling(lastloc, below)
	INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, fall_callback), below)

/atom/movable/proc/fall_callback(turf/below)
	var/mob/M = src
	var/is_client_moving = (ismob(M) && M.moving)
	if(is_client_moving) M.moving = 1
	handle_fall(below)
	if(is_client_moving) M.moving = 0

//For children to override
/atom/movable/proc/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	if(!simulated)
		return FALSE

	if(anchored && !anchor_bypass)
		return FALSE

	//Override will make checks from different location used for prediction
	if(location_override)
		var/turf/below = GetBelow(location_override)
		for(var/obj/O in location_override)
			if(!O.CanFallThru(src, below))
				return FALSE
		for(var/atom/A in below)
			if(!A.CanPass(src, location_override))
				return FALSE

		if(location_override.get_fluid_depth() >= FLUID_DEEP)
			if(below == loc) //We are checking above,
				if(!(below.get_fluid_depth() >= 0.95 * FLUID_MAX_DEPTH)) //No salmon skipping up a stream of falling water
					return TRUE
			return !can_float()

	return TRUE

/atom/movable/proc/can_fall_to(turf/landing)
	for(var/obj/O in loc)
		if(!O.CanFallThru(src, landing))
			return FALSE
	return TRUE

/obj/proc/CanFallThru(atom/movable/mover, turf/target)
	if(obj_flags & OBJ_FLAG_NOFALL)
		return FALSE
	return TRUE

/obj/structure/catwalk/CanFallThru(atom/movable/mover, turf/target)
	if((target.z < z) && !hatch_open)
		return FALSE
	if(!isturf(mover.loc))
		return FALSE
	return TRUE

/obj/structure/catwalk/CheckFall(atom/movable/falling_atom)
	return falling_atom.fall_impact(src)

/obj/structure/lattice/CanFallThru(atom/movable/mover, turf/target)
	if(target.z >= z)
		return TRUE
	else if(istype(mover) && mover.checkpass(PASS_FLAG_GRILLE))
		return TRUE
	if(!isturf(mover.loc))
		return FALSE
	return FALSE

/obj/structure/lattice/CheckFall(atom/movable/falling_atom)
	if(istype(falling_atom) && falling_atom.checkpass(PASS_FLAG_GRILLE))
		return FALSE
	return falling_atom.fall_impact(src)

/atom/proc/CheckFall(atom/movable/falling_atom)
	if(density)
		return TRUE

/atom/proc/check_impact(atom/movable/falling_atom)
	if(density)
		return TRUE

/turf/CheckFall(atom/movable/falling_atom)
	return TRUE

/turf/check_impact(atom/movable/falling_atom)
	return TRUE

/turf/simulated/open/CheckFall(atom/movable/falling_atom)
	return FALSE

/turf/simulated/open/check_impact(atom/movable/falling_atom)
	return FALSE

/turf/space/CheckFall(atom/movable/falling_atom)
	return FALSE

/turf/space/check_impact(atom/movable/falling_atom)
	return FALSE

/mob/observer/ghost/CheckFall(atom/movable/falling_atom)
	return FALSE

/mob/observer/ghost/check_impact(atom/movable/falling_atom)
	return FALSE

/atom/movable/openspace/CheckFall(atom/movable/falling_atom)
	return FALSE

/atom/movable/openspace/check_impact(atom/movable/falling_atom)
	return FALSE

/obj/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	return ..(anchor_fall)

/obj/effect/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	return FALSE

/obj/effect/decal/cleanable/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	return TRUE

/obj/item/pipe/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	var/turf/simulated/open/below = loc
	below = below.below

	. = ..()

	if(anchored)
		return FALSE

	if((locate(/obj/structure/disposalpipe/up) in below) || locate(/obj/machinery/atmospherics/pipe/zpipe/up) in below)
		return FALSE

/mob/living/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	if(hovering)
		return FALSE
	return ..()

/mob/living/carbon/human/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	if(..())
		return species.can_fall(src)

/atom/movable/proc/handle_fall(turf/landing)
	var/turf/oldloc = loc
	if(!Move(landing))
		return 1
	if(locate(/obj/structure/stairs) in landing)
		if(isliving(src))
			var/mob/living/L = src
			if(L.pulling)
				L.pulling.forceMove(landing)
		if(ishuman(src))
			var/mob/living/carbon/human/H = src
			if(H.has_footsteps())
				playsound(landing, 'sounds/effects/stairs_step.ogg', 50)
				playsound(landing, 'sounds/effects/stairs_step.ogg', 50)
		return 1
	if(landing.get_fluid_depth() >= FLUID_DEEP)
		visible_message(SPAN_NOTICE("\The [src] falls into the water!"), SPAN_NOTICE("What a splash!"))
		playsound(src,  'sounds/effects/watersplash.ogg', 30, TRUE)
		return 1
	if(istype(src, /obj/item/projectile))
		handle_fall_effect(landing)
		return
	var/atom/A = find_fall_target(oldloc, landing)
	if(special_fall_handle(A) || !A || !A.check_impact(src))
		return
	fall_impact(A)

/atom/movable/proc/special_fall_handle(atom/A)
	return FALSE

/atom/movable/proc/find_fall_target(turf/oldloc, turf/landing)
	if(isopenspace(oldloc))
		oldloc.visible_message(SPAN_NOTICE("\The [src] falls down through \the [oldloc]!"), SPAN_NOTICE("You hear something falling through the air."))
	if(landing.density && landing.CheckFall(src))
		return landing
	for(var/atom/movable/A in landing)
		if(A != src && A.CheckFall(src))
			return A
	if(landing.CheckFall(src))
		return landing

/atom/movable/proc/handle_fall_effect(turf/landing)
	if(istype(landing, /turf/simulated/open))
		visible_message("\The [src] falls through \the [landing]!", "You hear a whoosh of displaced air.")
	else
		visible_message("\The [src] slams into \the [landing]!", "You hear something slam into the deck.")
		if(fall_damage())
			for(var/mob/living/M in landing.contents)
				if(M == src)
					continue
				visible_message("\The [src] hits \the [M.name]!")
				M.take_overall_damage(fall_damage())

/atom/movable/proc/fall_damage()
	return 0

/obj/fall_damage()
	if(w_class == ITEM_SIZE_TINY)
		return 0
	if(w_class == ITEM_SIZE_NO_CONTAINER)
		return 150
	return BASE_STORAGE_COST(w_class)

/atom/movable/proc/fall_impact(atom/hit_atom, damage_min = 0, damage_max = 10, silent = FALSE, planetary = FALSE)
	if(!silent)
		visible_message("\The [src] falls from above and slams into \the [hit_atom]!", "You hear something slam into \the [hit_atom].")
	for(var/atom/movable/A in src.contents)
		A.fall_impact(hit_atom, damage_min, damage_max, silent = TRUE)

/mob/living/fall_impact(atom/hit_atom, damage_min = 0, damage_max = 5, silent = FALSE, planetary = FALSE)
	var/turf/landing = get_turf(hit_atom)
	if(planetary && src.CanParachute())
		if(!silent)
			visible_message(SPAN_WARNING("\The [src] glides in from above and lands on \the [landing]!"), SPAN_DANGER("You land on \the [landing]!"), "You hear something land \the [landing].")
		return
	else if(!planetary && src.softfall)
		if(!silent)
			visible_message(SPAN_WARNING("\The [src] falls from above and lands on \the [landing]!"), SPAN_DANGER("You land on \the [landing]!"), "You hear something land \the [landing].")
		return
	if(!silent)
		if(planetary)
			visible_message(SPAN_DANGER("<font size='3'>\A [src] falls out of the sky and crashes into \the [landing]!</font>"), SPAN_DANGER("<font size='3'>You fall out of the sky and crash into \the [landing]!</font>"), "You hear something slam into \the [landing].")
			explosion(landing, 0, 1, 2)
		else
			visible_message(SPAN_WARNING("\The [src] falls from above and slams into \the [landing]!"), SPAN_DANGER("You fall off and hit \the [landing]!"), "You hear something slam into \the [landing].")
		playsound(src, 'sounds/effects/thud.ogg', 25, 1, -1)
	for(var/i = 1 to 10)
		adjustBruteLoss(rand(damage_min, damage_max))
	Weaken(4)
	updatehealth()

/mob/living/carbon/human/fall_impact(atom/hit_atom, damage_min = 0, damage_max = 5, silent = FALSE, planetary = FALSE)
	if(species && species.handle_fall_special(src, get_turf(hit_atom)))
		return
	..()

/mob/living/carbon/human/special_fall_handle(atom/A)
	return FALSE

/atom/movable
	var/parachute = FALSE
	var/hovering = FALSE
	var/softfall = FALSE
	var/parachuting = FALSE

/atom/movable/proc/isParachute()
	return parachute

/atom/movable/proc/handleParachute()
	return

/atom/movable/proc/CanParachute()
	return parachuting

/mob/living/carbon/human/CanParachute()
	if(back && back.isParachute())
		back.handleParachute()
		return TRUE
	if(s_store && s_store.isParachute())
		s_store.handleParachute()
		return TRUE
	if(belt && belt.isParachute())
		belt.handleParachute()
		return TRUE
	if(wear_suit && wear_suit.isParachute())
		wear_suit.handleParachute()
		return TRUE
	if(w_uniform && w_uniform.isParachute())
		w_uniform.handleParachute()
		return TRUE
	return parachuting


/mob/living/carbon/human/proc/climb_up(atom/A)
	if(!isturf(loc) || !bound_overlay || bound_overlay.destruction_timer || is_physically_disabled())	// This destruction_timer check ideally wouldn't be required, but I'm not awake enough to refactor this to not need it.
		return FALSE

	var/turf/T = get_turf(A)
	var/turf/above = GetAbove(src)
	if(above && T.Adjacent(bound_overlay) && above.CanZPass(src, UP)) //Certain structures will block passage from below, others not
		var/area/location = get_area(loc)
		if(location.has_gravity && !can_overcome_gravity())
			return FALSE

		visible_message(SPAN_NOTICE("[src] starts climbing onto \the [A]!"), SPAN_NOTICE("You start climbing onto \the [A]!"))
		if(do_after(src, 7 SECONDS, A, bonus_percentage = 25))
			visible_message(SPAN_NOTICE("[src] climbs onto \the [A]!"), SPAN_NOTICE("You climb onto \the [A]!"))
			src.Move(T)
		else
			visible_message(SPAN_WARNING("[src] gives up on trying to climb onto \the [A]!"), SPAN_WARNING("You give up on trying to climb onto \the [A]!"))
		return TRUE

/atom/movable/proc/can_float()
	return FALSE

/mob/living/can_float()
	return !is_physically_disabled()

/mob/living/aquatic/can_float()
	return TRUE

/mob/living/carbon/human/can_float()
	return species.can_float(src)

/mob/living/silicon/can_float()
	return FALSE //If they can fly otherwise it will be checked first

/mob/living
	var/atom/movable/z_observer/z_eye

/atom/movable/z_observer
	name = ""
	simulated = FALSE
	anchored = TRUE
	mouse_opacity = FALSE
	var/mob/living/owner

/atom/movable/z_observer/Initialize(mapload, mob/living/user)
	. = ..()
	owner = user
	follow()
	RegisterSignal(owner, COMSIG_MOVED, TYPE_PROC_REF(/atom/movable/z_observer, follow))

/atom/movable/z_observer/proc/follow()

/atom/movable/z_observer/z_up/follow()
	var/turf/target = get_step_multiz(owner, UP)
	if(!target)
		owner.reset_view(null)
		owner.z_eye = null
		qdel(src)
		return
	forceMove(target)
	if(isturf(src.loc))
		var/turf/T = src.loc
		if(T.z_flags & ZM_MIMIC_BELOW)
			return
	owner.reset_view(null)
	owner.z_eye = null
	qdel(src)

/atom/movable/z_observer/z_down/follow()
	var/turf/target = get_step_multiz(owner, DOWN)
	if(!target)
		owner.reset_view(null)
		owner.z_eye = null
		qdel(src)
		return
	forceMove(target)
	var/turf/T = get_turf(owner)
	if(T && (T.z_flags & ZM_MIMIC_BELOW))
		return
	owner.reset_view(null)
	owner.z_eye = null
	qdel(src)

/atom/movable/z_observer/Destroy()
	UnregisterSignal(owner, COMSIG_MOVED)
	owner = null
	. = ..()

/atom/movable/z_observer/can_fall()
	return FALSE

/atom/movable/z_observer/ex_act()
	SHOULD_CALL_PARENT(FALSE)
	return

/atom/movable/z_observer/singularity_act()
	return

/atom/movable/z_observer/singularity_pull()
	return

/atom/movable/z_observer/singuloCanEat()
	return
