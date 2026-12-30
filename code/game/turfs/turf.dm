/turf
	icon = 'icons/turf/floors.dmi'
	level = 1

	layer = TURF_LAYER

	var/turf_flags

	var/holy = 0

	/// starting air in moles; its own list or GAS_STANDARD_AIRMIX. read it with get_initial_gas()
	var/list/initial_gas

	//Properties for airtight tiles (/wall)
	var/thermal_conductivity = 0.05
	var/heat_capacity = 1

	//Properties for both
	var/blocks_air = 0          // Does this turf contain air/let air through?

	// General properties.
	var/icon_old = null
	var/pathweight = 1          // How much does it cost to pathfind over this turf?
	var/blessed = 0             // Has the turf been blessed?

	var/list/decals

	var/movement_delay

	var/fluid_can_pass
	var/obj/effect/flood/flood_object
	var/fluid_blocked_dirs = 0
	var/flooded // Whether or not this turf is absolutely flooded ie. a water source.
	var/height = 0 // Determines if fluids can overflow onto next turf
	var/footstep_type

	var/tmp/changing_turf

	var/pathing_pass_method = TURF_PATHING_PASS_DEFAULT

	/// List of 'dangerous' objs that the turf holds that can cause something bad to happen when stepped on, used for AI mobs.
	var/list/dangerous_objects

	var/list/explosion_throw_details

	/// Reference to the turf fire on the turf
	var/obj/effect/turf_fire/turf_fire

/turf/Initialize(mapload, ...)
	. = ..()
	if(dynamic_lighting)
		luminosity = 0
	else
		luminosity = 1

	RecalculateOpacity()

	if (mapload && permit_ao)
		queue_ao()

	if (z_flags & ZM_MIMIC_BELOW)
		setup_zmimic(mapload)

/turf/on_update_icon()
	update_flood_overlay()
	queue_ao(FALSE)

/turf/proc/update_flood_overlay()
	if(is_flooded(absolute = TRUE))
		if(!flood_object)
			flood_object = new(src)
	else if(flood_object)
		QDEL_NULL(flood_object)

/turf/Destroy()
	if (!changing_turf)
		crash_with("Improper turf qdel. Do not qdel turfs directly.")

	changing_turf = FALSE

	remove_cleanables()
	fluid_update()
	REMOVE_ACTIVE_FLUID_SOURCE(src)

	if (ao_queued)
		SSao.queue -= src
		ao_queued = 0

	if (z_flags & ZM_MIMIC_BELOW)
		cleanup_zmimic()

	if (bound_overlay)
		QDEL_NULL(bound_overlay)

	..()
	return QDEL_HINT_IWILLGC

/turf/ex_act(severity)
	return 0

/turf/proc/is_solid_structure()
	return 1

/turf/attack_hand(mob/user)
	user.setClickCooldown(CLICK_CD_QUICK)

	if(user.restrained())
		return 0
	if (user.pulling)
		if(user.pulling.anchored || !isturf(user.pulling.loc))
			return 0
		if(user.pulling.loc != user.loc && get_dist(user, user.pulling) > 1)
			return 0
		do_pull_click(user, src)

	.=handle_hand_interception(user)
	if (!.)
		return 1

/turf/proc/handle_hand_interception(mob/user)
	var/datum/extension/turf_hand/THE
	for (var/A in src)
		var/datum/extension/turf_hand/TH = get_extension(A, /datum/extension/turf_hand)
		if (istype(TH) && TH.priority > THE?.priority) //Only overwrite if the new one is higher. For matching values, its first come first served
			THE = TH

	if (THE)
		return THE.OnHandInterception(user)

/turf/attack_robot(mob/user)
	if(Adjacent(user))
		attack_hand(user)

/turf/attackby(obj/item/W as obj, mob/user as mob)
	if(istype(W, /obj/item/storage))
		var/obj/item/storage/S = W
		if(S.use_to_pickup && S.collection_mode)
			S.gather_all(src, user)
	return ..()

/turf/Enter(atom/movable/mover as mob|obj, atom/forget as mob|obj|turf|area)

	..()

	if (!mover || !isturf(mover.loc) || isobserver(mover))
		return 1

	//First, check objects to block exit that are not on the border
	for(var/obj/obstacle in mover.loc)
		if(!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (mover != obstacle) && (forget != obstacle))
			if(!obstacle.CheckExit(mover, src))
				mover.Bump(obstacle, 1)
				return 0

	//Now, check objects to block exit that are on the border
	for(var/obj/border_obstacle in mover.loc)
		if((border_obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (mover != border_obstacle) && (forget != border_obstacle))
			if(!border_obstacle.CheckExit(mover, src))
				mover.Bump(border_obstacle, 1)
				return 0

	//Next, check objects to block entry that are on the border
	for(var/obj/border_obstacle in src)
		if(border_obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER)
			if(!border_obstacle.CanPass(mover, mover.loc, 1, 0) && (forget != border_obstacle))
				mover.Bump(border_obstacle, 1)
				return 0

	//Then, check the turf itself
	if (!src.CanPass(mover, src))
		mover.Bump(src, 1)
		return 0

	//Finally, check objects/mobs to block entry that are not on the border
	for(var/atom/movable/obstacle in src)
		if(!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER))
			if(!obstacle.CanPass(mover, mover.loc, 1, 0) && (forget != obstacle))
				mover.Bump(obstacle, 1)
				return 0
	return 1 //Nothing found to block so return success!

// every turf entry hook lives in this one override so a step costs one proc call instead of five;
// keep the sections in this order since it's the order the separate overrides used to run in~
/turf/Entered(atom/movable/AM, atom/old_loc)
	..()

	QUEUE_TEMPERATURE_ATOMS(AM)

	if(!istype(AM))
		return

	if(ismob(AM))
		var/mob/M = AM
		if(!M.check_solid_ground())
			inertial_drift(M)
		else
			M.inertia_dir = 0
		M.update_floating()

	handle_proximity_update(AM)

	if(ishuman(AM))
		var/mob/living/carbon/human/H = AM
		H.handle_footsteps()
		H.step_count++

	// an opaque movable coming in can block light, so the turf rechecks its opacity.
	if(AM.opacity)
		RecalculateOpacity()

	if(!AM.bound_overlay && !AM.no_z_overlay && TURF_IS_MIMICING(above))
		above.update_mimic()

	// loose items lying in contaminating gas get contaminated too; worn ones are handled on the mob~
	if(isitem(AM) && vsc && vsc.plc.CLOTH_CONTAMINATION)
		var/obj/item/I = AM
		if(I.can_contaminate())
			var/datum/gas_mixture/env = return_air(1)
			if(env)
				for(var/g in env.gas)
					if(gas_data.flags[g] & XGM_GAS_CONTAMINANT && env.gas[g] > gas_data.overlay_limit[g] + 1)
						I.contaminate()
						break

#define ENTER_PROXIMITY_LOOP_SANITY 100
/turf/proc/handle_proximity_update(atom/movable/mover)
	if(!(mover.movable_flags & MOVABLE_FLAG_PROXMOVE))
		return
	// No mob type overrides HasProximity(), so a moving mob only needs a spawn
	// for neighbours that carry the flag and can react to it. If a mob type ever
	// overrides HasProximity(), remove this skip or that override will never run.
	var/mover_is_mob = ismob(mover)
	var/objects = 0
	for(var/atom/movable/thing in range(1, src))
		if(objects > ENTER_PROXIMITY_LOOP_SANITY)
			break
		if(thing == mover)
			continue
		if(mover_is_mob && !(thing.movable_flags & MOVABLE_FLAG_PROXMOVE))
			continue
		objects++
		spawn(0)
			if(!QDELETED(mover) && !QDELETED(thing))
				mover.HasProximity(thing, 1)
				if(!QDELETED(mover) && !QDELETED(thing) && (thing.movable_flags & MOVABLE_FLAG_PROXMOVE))
					thing.HasProximity(mover, 1)
#undef ENTER_PROXIMITY_LOOP_SANITY

/turf/proc/adjacent_fire_act(turf/simulated/floor/source, exposed_temperature, exposed_volume)
	return

/turf/proc/is_plating()
	return 0

/turf/proc/protects_atom(atom/A)
	return FALSE

/turf/proc/inertial_drift(atom/movable/A)
	if(!(A.last_move))	return
	if((istype(A, /mob/) && src.x > 2 && src.x < (world.maxx - 1) && src.y > 2 && src.y < (world.maxy-1)))
		var/mob/M = A
		if(M.Allow_Spacemove(1)) //if this mob can control their own movement in space then they shouldn't be drifting
			M.inertia_dir  = 0
			return
		spawn(5)
			if(M && !(M.anchored) && !(M.pulledby) && (M.loc == src))
				if(!M.inertia_dir)
					M.inertia_dir = M.last_move
				step(M, M.inertia_dir)
	return

/turf/proc/levelupdate()
	for(var/obj/O in src)
		O.hide(O.hides_under_flooring() && !is_plating())

/turf/proc/AdjacentTurfs(check_blockage = TRUE)
	. = list()
	for(var/turf/t in (trange(1,src) - src))
		if(check_blockage)
			if(!t.density)
				if(!LinkBlocked(src, t) && !t.contains_dense_objects_whitelist(list(/obj/structure/window)))
					. += t
		else
			. += t

/turf/proc/CardinalTurfs(check_blockage = TRUE)
	. = list()
	for(var/ad in AdjacentTurfs(check_blockage))
		var/turf/T = ad
		if(T.x == src.x || T.y == src.y)
			. += T

/turf/proc/AdjacentTurfsWithWhitelist(list/whitelist, check_blockage = TRUE)
	. = list()
	for(var/turf/t in (trange(1,src) - src))
		if(check_blockage)
			if(!t.density)
				if(!LinkBlocked(src, t, whitelist) && !t.contains_dense_objects_whitelist(whitelist))
					. += t
		else
			. += t

/turf/proc/Distance(turf/t)
	if(get_dist(src,t) == 1)
		var/cost = (src.x - t.x) * (src.x - t.x) + (src.y - t.y) * (src.y - t.y)
		cost *= (pathweight+t.pathweight)/2
		return cost
	else
		return get_dist(src,t)

/turf/proc/AdjacentTurfsSpace()
	var/L[] = new()
	for(var/turf/t in oview(src,1))
		if(!t.density)
			if(!LinkBlocked(src, t) && !t.contains_dense_objects_whitelist(list(/obj/structure/window)))
				L.Add(t)
	return L

/turf/proc/contains_dense_objects()
	if(density)
		return 1
	for(var/atom/A in src)
		if(A.density && !(A.atom_flags & ATOM_FLAG_CHECKS_BORDER))
			return 1
	return 0

/turf/proc/contains_dense_objects_whitelist(list/whitelist) //checks if the turf is dense but ignores objects in whitelist
	for(var/atom/A in contents)
		if(A.density && !is_type_in_list(A, whitelist))
			return TRUE
	return FALSE

/// scrubs the turf with the reagents held by source; i.e; soap; a mop or a rag~
/// needs water or hydroxylsan in source; time is the do_after delay and message is shown to user when done~
/// clean() hides blood so luminol still finds it; every other cleanable decal; i.e; filth and grime; and runes are removed~
/turf/proc/scrub(atom/source, mob/user = null, time = null, message = null)
	if(!source?.reagents || !(source.reagents.has_reagent(/datum/reagent/water, 1) || source.reagents.has_reagent(/datum/reagent/hydroxylsan, 1)))
		if(user)
			to_chat(user, SPAN_WARNING("\The [source] is too dry to wash that."))
		return FALSE
	if(user && time && !do_after(user, time, src, bonus_percentage = 25))
		return FALSE
	clean()
	remove_cleanables(keep_blood = TRUE)
	if(user && message)
		to_chat(user, message)
	source.reagents.trans_to_turf(src, 1, 10) // 10 is the reaction multiplier so the floor gets properly wet~
	return TRUE

/// deletes runes and cleanable decals on the turf; keep_blood leaves blood decals for luminol once clean() has hidden them~
/turf/proc/remove_cleanables(keep_blood = FALSE)
	for(var/obj/effect/O in src)
		if(keep_blood && istype(O, /obj/effect/decal/cleanable/blood))
			continue
		if(istype(O,/obj/effect/rune) || istype(O,/obj/effect/decal/cleanable))
			qdel(O)

/turf/proc/update_blood_overlays()
	return

/turf/proc/remove_decals()
	if(decals && decals.len)
		decals.Cut()
		decals = null

// Called when turf is hit by a thrown object
/turf/hitby(atom/movable/AM as mob|obj, datum/thrownthing/TT)
	if(src.density)
		if(isliving(AM))
			var/mob/living/M = AM
			M.turf_collision(src, TT.speed)
			if(M.pinned.len)
				return

		var/intial_dir = TT.init_dir
		spawn(2)
			step(AM, turn(intial_dir, 180))

/turf/proc/can_engrave()
	return FALSE

/turf/proc/try_graffiti(mob/vandal, obj/item/tool)

	if(!tool.sharp || !can_engrave() || vandal.a_intent != I_HELP)
		return FALSE

	if(jobban_isbanned(vandal, "Graffiti"))
		to_chat(vandal, SPAN_WARNING("You are banned from leaving persistent information across rounds."))
		return

	var/too_much_graffiti = 0
	for(var/obj/effect/decal/writing/W in src)
		too_much_graffiti++
	if(too_much_graffiti >= 5)
		to_chat(vandal, SPAN_WARNING("There's too much graffiti here to add more."))
		return FALSE

	var/message = sanitize(input("Enter a message to engrave.", "Graffiti") as null|text, trim = TRUE)
	if(!message)
		return FALSE

	if(!vandal || vandal.incapacitated() || !Adjacent(vandal) || !tool.loc == vandal)
		return FALSE

	vandal.visible_message(SPAN_WARNING("\The [vandal] begins carving something into \the [src]."))

	if(!do_after(vandal, max(3 SECONDS, length(message)), src, bonus_percentage = 25))
		return FALSE

	vandal.visible_message(SPAN_DANGER("\The [vandal] carves some graffiti into \the [src]."))
	var/obj/effect/decal/writing/graffiti = new(src)
	graffiti.message = message
	graffiti.author = vandal.ckey

	if(lowertext(message) == "elbereth")
		to_chat(vandal, SPAN_NOTICE("You feel much safer."))

	return TRUE

/turf/proc/is_wall()
	return FALSE

/turf/proc/is_phasable()
	return FALSE

/turf/proc/is_open()
	return FALSE

/turf/proc/is_floor()
	return FALSE

/turf/proc/get_roof_turf()
	return

/turf/proc/get_obstruction()
	if (density)
		LAZYADD(., src)
	if (contents.len > 100 || contents.len <= !!lighting_overlay)
		return    // fuck it, too/not-enough much shit here
	for (var/thing in src)
		var/atom/movable/AM = thing
		if (AM.simulated && AM.blocks_airlock())
			LAZYADD(., AM)

/**
 * Returns false if stepping into a tile would cause harm (e.g. open space while unable to fly, water tile while a slime, lava, etc).
 */
/turf/proc/is_safe_to_enter(mob/living/L)
	if(LAZYLEN(dangerous_objects))
		for(var/obj/O in dangerous_objects)
			if(!O.is_safe_to_step(L))
				return FALSE
	return TRUE

/**
 * Tells the turf that it currently contains something that automated movement should consider if planning to enter the tile.
 * This uses lazy list macros to reduce memory footprint since for 99% of turfs the list would've been empty anyway.
 */
/turf/proc/register_dangerous_object(obj/O)
	if(!istype(O))
		return FALSE
	LAZYADD(dangerous_objects, O)

/**
 * Similar to `register_dangerous_object()`, for when the dangerous object stops being dangerous/gets deleted/moved/etc.
 */
/turf/proc/unregister_dangerous_object(obj/O)
	if(!istype(O))
		return FALSE
	LAZYREMOVE(dangerous_objects, O)
	UNSETEMPTY(dangerous_objects) // This nulls the list var if it's empty.

/turf/AllowDrop()
	return TRUE

/**
 * Returns adjacent turfs to this turf that are reachable, in all cardinal directions
 *
 * Arguments:
 * * caller: The movable, if one exists, being used for mobility checks to see what tiles it can reach
 * * ID: An ID card that decides if we can gain access to doors that would otherwise block a turf
 * * simulated_only: Do we only worry about turfs with simulated atmos, most notably things that aren't space?
*/
/turf/proc/reachableAdjacentTurfs(caller, ID, simulated_only, no_id = FALSE)
	var/static/space_type_cache = typecacheof(/turf/space)
	. = list()

	for(var/iter_dir in GLOB.cardinal)
		var/turf/turf_to_check = get_step(src,iter_dir)
		if(!turf_to_check || (simulated_only && space_type_cache[turf_to_check.type]))
			continue
		if(turf_to_check.density || LinkBlockedWithAccess(turf_to_check, caller, ID, no_id = no_id))
			continue
		. += turf_to_check

/turf/proc/IgniteTurf(power, fire_colour, fire_type = /obj/effect/turf_fire)
	return
