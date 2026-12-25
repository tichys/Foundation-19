// If you add a more comprehensive system, just untick this file.
var/list/z_levels = list()// Each bit re... haha just kidding this is a list of bools now

// If the height is more than 1, we mark all contained levels as connected.
/obj/effect/landmark/map_data/New(turf/loc, _height)
	..()
	if(!istype(loc)) // Using loc.z is safer when using the maploader and New.
		return
	if(_height)
		height = _height
	for(var/i = (loc.z - height + 1) to (loc.z-1))
		if (z_levels.len <i)
			z_levels.len = i
		z_levels[i] = TRUE

/obj/effect/landmark/map_data/Initialize()
	..()
	return INITIALIZE_HINT_QDEL

/proc/HasAbove(z)
	if(z >= world.maxz || z < 1 || z > z_levels.len)
		return 0
	return z_levels[z]

/proc/HasBelow(z)
	if(z > world.maxz || z < 2 || (z-1) > z_levels.len)
		return 0
	return z_levels[z-1]

// Thankfully, no bitwise magic is needed here.
/proc/GetAbove(atom/atom)
	var/turf/turf = get_turf(atom)
	if(!turf)
		return null
	return HasAbove(turf.z) ? get_step(turf, UP) : null

/proc/GetBelow(atom/atom)
	var/turf/turf = get_turf(atom)
	if(!turf)
		return null
	return HasBelow(turf.z) ? get_step(turf, DOWN) : null

/proc/GetConnectedZlevels(z)
	if(GLOB.using_map && (z in GLOB.using_map.map_levels))
		return GLOB.using_map.get_map_levels(z, FALSE)
	. = list(z)
	for(var/level = z, HasBelow(level), level--)
		. |= level-1
	for(var/level = z, HasAbove(level), level++)
		. |= level+1

/proc/AreConnectedZLevels(zA, zB)
	return zA == zB || (zB in GetConnectedZlevels(zA))

/proc/get_zstep(ref, dir)
	if(dir == UP)
		. = GetAbove(ref)
	else if (dir == DOWN)
		. = GetBelow(ref)
	else
		. = get_step(ref, dir)


#define NORMAL_LAYER 3

/obj/item/hoist_kit
	name = "hoist kit"
	desc = "A setup kit for a hoist that can be used to lift things. The hoist will deploy in the direction you're facing."
	icon = 'icons/obj/device.dmi'
	icon_state = "modkit"

/obj/item/hoist_kit/attack_self(mob/user)
	new /obj/structure/hoist(get_turf(user), user.dir)
	user.visible_message(SPAN_WARNING("[user] deploys the hoist kit!"), SPAN_NOTICE("You deploy the hoist kit!"), SPAN_NOTICE("You hear the sound of parts snapping into place."))
	qdel(src)

/obj/effect/hoist_hook
	name = "hoist clamp"
	desc = "A clamp used to lift people or things."
	icon = 'icons/obj/device.dmi'
	icon_state = "gripper"
	var/obj/structure/hoist/source_hoist
	can_buckle = 1
	anchored = TRUE

/obj/effect/hoist_hook/attack_hand(mob/living/user)
	return

/obj/effect/hoist_hook/MouseDrop_T(atom/movable/AM, mob/user)
	if(!ishuman(user) || use_check(user))
		return
	if(!AM.simulated || AM.anchored)
		to_chat(user, SPAN_NOTICE("You can't do that."))
		return
	if(source_hoist.hoistee)
		to_chat(user, SPAN_NOTICE("\The [source_hoist.hoistee] is already attached to \the [src]!"))
		return
	source_hoist.attach_hoistee(AM)
	user.visible_message(SPAN_DANGER("[user] attaches \the [AM] to \the [src]."), SPAN_DANGER("You attach \the [AM] to \the [src]."), SPAN_DANGER("You hear something clamp into place."))

/obj/structure/hoist/proc/attach_hoistee(atom/movable/AM)
	if(get_turf(AM) != get_turf(source_hook))
		AM.forceMove(get_turf(source_hook))
	hoistee = AM
	if(ismob(AM))
		source_hook.buckle_mob(AM)
	AM.anchored = TRUE
	source_hook.layer = AM.layer + 0.1

/obj/effect/hoist_hook/MouseDrop(atom/dest)
	..()
	if(!Adjacent(usr) || !dest.Adjacent(usr))
		return
	if(!ishuman(usr))
		return
	if(usr.incapacitated())
		to_chat(usr, SPAN_NOTICE("You can't do that while incapacitated."))
		return
	if(!usr.can_use_hands())
		to_chat(usr, SPAN_NOTICE("You stare cluelessly at \the [src]."))
		return
	if(!source_hoist.hoistee)
		return
	if(!isturf(dest))
		return
	if(!dest.Adjacent(source_hoist.hoistee))
		return
	source_hoist.check_consistency()
	if(!source_hoist.hoistee)
		return
	var/turf/desturf = dest
	source_hoist.hoistee.forceMove(desturf)
	usr.visible_message(SPAN_DANGER("[usr] detaches \the [source_hoist.hoistee] from the hoist clamp."), SPAN_DANGER("You detach \the [source_hoist.hoistee] from the hoist clamp."), SPAN_DANGER("You hear something unclamp."))
	source_hoist.release_hoistee()

/obj/effect/hoist_hook/unbuckle_mob()
	. = ..()
	if(. && !QDELETED(source_hoist))
		var/mob/M = .
		source_hoist.hoistee = null
		M.fall()

/obj/structure/hoist
	icon = 'icons/obj/objects.dmi'
	icon_state = "floor_magnet"
	var/broken = 0
	density = TRUE
	anchored = TRUE
	name = "hoist"
	desc = "A manual hoist, uses a clamp and pulley to hoist things."
	var/atom/movable/hoistee
	var/movedir = UP
	var/obj/effect/hoist_hook/source_hook

/obj/structure/hoist/Initialize(mapload, ndir)
	. = ..()
	dir = ndir
	var/turf/newloc = get_step(src, dir)
	source_hook = new(newloc)
	source_hook.source_hoist = src

/obj/structure/hoist/Destroy()
	if(hoistee)
		release_hoistee()
	QDEL_NULL(src.source_hook)
	return ..()

/obj/effect/hoist_hook/Destroy()
	source_hoist = null
	return ..()

/obj/structure/hoist/proc/check_consistency()
	if(!hoistee)
		return
	if(hoistee.z != source_hook.z)
		release_hoistee()
		return

/obj/structure/hoist/proc/release_hoistee()
	if(ismob(hoistee))
		source_hook.unbuckle_mob()
	else
		hoistee.anchored = FALSE
	hoistee = null
	layer = NORMAL_LAYER

/obj/structure/hoist/proc/break_hoist()
	if(broken)
		return
	broken = 1
	desc += " It looks broken, and the clamp has retracted back into the hoist. Seems like you'd have to re-deploy it to get it to work again."
	if(hoistee)
		release_hoistee()
	QDEL_NULL(source_hook)

/obj/structure/hoist/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			if(prob(50))
				qdel(src)
			else
				visible_message("\The [src] shakes violently, and neatly collapses as its damage sensors go off.")
				collapse_kit()
			return
		if(3.0)
			if(prob(50) && !broken)
				break_hoist()
			return

/obj/effect/hoist_hook/ex_act(severity)
	switch(severity)
		if(1.0)
			source_hoist.break_hoist()
			return
		if(2.0)
			if(prob(50))
				source_hoist.break_hoist()
			return
		if(3.0)
			if(prob(25))
				source_hoist.break_hoist()
			return

/obj/structure/hoist/attack_hand(mob/living/user)
	if(!ishuman(user))
		return
	if(user.incapacitated())
		to_chat(user, SPAN_NOTICE("You can't do that while incapacitated."))
		return
	if(!user.can_use_hands())
		to_chat(user, SPAN_NOTICE("You stare cluelessly at \the [src]."))
		return
	if(broken)
		to_chat(user, SPAN_WARNING("The hoist is broken!"))
		return
	var/can = can_move_dir(movedir)
	var/movtext = movedir == UP ? "raise" : "lower"
	if(!can)
		movedir = movedir == UP ? DOWN : UP
		to_chat(user, SPAN_NOTICE("You switch the direction of the pulley."))
		return
	if(!hoistee)
		user.visible_message(SPAN_NOTICE("[user] begins to [movtext] the clamp."), SPAN_NOTICE("You begin to [movtext] the clamp."), SPAN_NOTICE("You hear the sound of a crank."))
		move_dir(movedir, 0)
		return
	check_consistency()
	if(!hoistee)
		return
	var/size
	if(ismob(hoistee))
		var/mob/M = hoistee
		size = M.mob_size
	else if(isobj(hoistee))
		var/obj/O = hoistee
		size = O.w_class
	user.visible_message(SPAN_NOTICE("[user] begins to [movtext] \the [hoistee]!"), SPAN_NOTICE("You begin to [movtext] \the [hoistee]!"), SPAN_NOTICE("You hear the sound of a crank."))
	if(do_after(user, (1 SECONDS) * size / 4, target = src))
		move_dir(movedir, 1)

/obj/structure/hoist/proc/collapse_kit()
	new /obj/item/hoist_kit(get_turf(src))
	qdel(src)

/obj/structure/hoist/verb/collapse_hoist()
	set name = "Collapse Hoist"
	set category = "Object"
	set src in range(1)
	if(!ishuman(usr))
		return
	if(isobserver(usr) || usr.incapacitated())
		return
	if(!usr.can_use_hands())
		to_chat(usr, SPAN_NOTICE("You stare cluelessly at \the [src]."))
		return
	if(hoistee)
		to_chat(usr, SPAN_NOTICE("You cannot collapse the hoist with \the [hoistee] attached!"))
		return
	collapse_kit()

/obj/structure/hoist/proc/can_move_dir(direction)
	var/turf/dest = direction == UP ? GetAbove(source_hook) : GetBelow(source_hook)
	switch(direction)
		if(UP)
			if(!isopenspace(dest))
				return 0
			if(source_hook in get_step(src, dir))
				return 0
		if(DOWN)
			if(!isopenspace(get_turf(source_hook)))
				return 0
	if(!dest)
		return 0
	return 1

/obj/structure/hoist/proc/move_dir(direction, ishoisting)
	var/can = can_move_dir(direction)
	if(!can)
		return 0
	var/turf/move_dest = direction == UP ? GetAbove(source_hook) : GetBelow(source_hook)
	source_hook.forceMove(move_dest)
	if(!ishoisting)
		return 1
	hoistee.hoist_act(move_dest)
	return 1

/atom/movable/proc/hoist_act(turf/dest)
	forceMove(dest)
	return TRUE

#undef NORMAL_LAYER


/proc/get_multiz_overlay_turfs(atom/source)
	var/list/result = list()
	if(!source)
		return result
	var/turf/source_turf = get_turf(source)
	if(!source_turf)
		return result
	if(istype(source, /atom/movable))
		var/atom/movable/movable_source = source
		for(var/atom/movable/OO in movable_source.get_above_oo())
			var/turf/OT = get_turf(OO)
			if(OT)
				result |= OT
		return result
	var/turf/current = source_turf
	while(TRUE)
		var/turf/above = GetAbove(current)
		if(!TURF_IS_MIMICING(above))
			break
		result |= above
		current = above
	return result

/proc/can_hear_through_openspace(atom/listener, atom/origin, range = world.view)
	var/turf/listener_turf = get_turf(listener)
	var/turf/origin_turf = get_turf(origin)
	if(!listener_turf || !origin_turf || listener_turf.z == origin_turf.z || range <= 0)
		return FALSE
	if(origin_turf.z < listener_turf.z)
		for(var/turf/OT in get_multiz_overlay_turfs(origin))
			if(OT.z == listener_turf.z && get_dist(OT, listener_turf) <= range)
				return TRUE
	else
		for(var/turf/LT in get_multiz_overlay_turfs(listener))
			if(LT.z == origin_turf.z && get_dist(LT, origin_turf) <= range)
				return TRUE
	return FALSE

/proc/get_multiz_mobs_below(atom/source, range = world.view)
	var/turf/source_turf = get_turf(source)
	if(!source_turf)
		return list()
	var/list/result = list()
	for(var/mob/M in GLOB.player_list)
		if(!M || M == source || M.z >= source_turf.z)
			continue
		var/list/overs = M.get_above_oo()
		if(!length(overs))
			continue
		for(var/atom/movable/OO in overs)
			var/turf/OT = get_turf(OO)
			if(OT && OT.z == source_turf.z && get_dist(OT, source_turf) <= range)
				result += M
				break
	return result

/proc/get_multiz_hearers(atom/source, range = world.view)
	var/turf/source_turf = get_turf(source)
	if(!source_turf)
		return list()
	var/list/result = list()
	for(var/mob/M in GLOB.player_list)
		if(!M || M == source || !M.client)
			continue
		var/turf/MT = get_turf(M)
		if(!MT || MT.z == source_turf.z)
			continue
		if(M.can_hear(source_turf))
			result += M
	return result

/proc/broadcast_multiz_audible(atom/source, message, deaf_message, range = world.view, checkghosts = null, list/exclude_objs = null, list/exclude_mobs = null)
	if(!source)
		return
	var/list/seen = list()
	if(istype(source, /atom/movable))
		var/atom/movable/movable_source = source
		for(var/atom/movable/OO in movable_source.get_above_oo())
			var/turf/ST = get_turf(OO)
			if(!ST)
				continue
			var/list/mobs = list()
			var/list/objs = list()
			get_mobs_and_objs_in_view_fast(ST, range, mobs, objs, checkghosts)
			for(var/mob/M in mobs)
				if(M == source || (M in seen))
					continue
				if(exclude_mobs?.len && (M in exclude_mobs))
					continue
				if(get_dist(ST, get_turf(M)) > range)
					continue
				seen += M
				M.show_message(message, AUDIBLE_MESSAGE, deaf_message, VISIBLE_MESSAGE)
			for(var/obj/O in objs)
				if(exclude_objs?.len && (O in exclude_objs))
					continue
				O.show_message(message, AUDIBLE_MESSAGE, deaf_message, VISIBLE_MESSAGE)
	for(var/mob/M in get_multiz_mobs_below(source, range))
		if(M in seen)
			continue
		if(exclude_mobs?.len && (M in exclude_mobs))
			continue
		seen += M
		M.show_message(message, AUDIBLE_MESSAGE, deaf_message, VISIBLE_MESSAGE)


/obj/effect/zone_divider
	name = "zone divider"
	icon = 'icons/mob/screen1.dmi'
	icon_state = "x3"
	invisibility = INVISIBILITY_MAXIMUM
	anchored = TRUE
	density = FALSE
	opacity = FALSE
	atmos_canpass = CANPASS_PROC

/obj/effect/zone_divider/Initialize()
	. = ..()
	var/turf/T = get_turf(src)
	if(T && SSair)
		SSair.mark_for_update(T)
		for(var/d in GLOB.cardinalz)
			var/turf/O = get_step(T, d)
			if(O)
				SSair.mark_for_update(O)

/obj/effect/zone_divider/c_airblock(turf/other)
	return ZONE_BLOCKED
