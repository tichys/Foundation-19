/obj/structure/bed/chair/wheelchair
	name = "wheelchair"
	desc = "Now we're getting somewhere."
	icon_state = "wheelchair"
	anchored = FALSE
	movement_handlers = list(/datum/movement_handler/deny_multiz, /datum/movement_handler/delay = list(5), /datum/movement_handler/move_relay_self)
	var/driving = 0
	/// whoever holds the handles, their pulledby is set to us so their moves push the chair (see buckle_relay)
	var/mob/living/pulling = null
	var/bloodiness

/obj/structure/bed/chair/wheelchair/Destroy()
	release_grip()
	return ..()

/obj/structure/bed/chair/wheelchair/on_update_icon()
	return

/obj/structure/bed/chair/wheelchair/setDir()
	..()
	cut_overlays()
	var/image/O = image(icon = 'icons/obj/furniture.dmi', icon_state = "w_overlay", dir = src.dir)
	O.layer = ABOVE_HUMAN_LAYER
	add_overlay(O)

/obj/structure/bed/chair/wheelchair/examine(mob/user, distance)
	. = ..()
	if(buckled_mob)
		to_chat(user, "\The [buckled_mob] is buckled to it.")
	if(pulling)
		to_chat(user, "\The [pulling] is holding its handles.")

/obj/structure/bed/chair/wheelchair/attackby(obj/item/W as obj, mob/user as mob)
	if(isWrench(W) || istype(W,/obj/item/stack) || isWirecutter(W))
		return
	..()

/obj/structure/bed/chair/wheelchair/relaymove(mob/user, direction)
	if(user.stat || user.stunned || user.weakened || user.paralysis || user.lying || user.restrained())
		if(user == pulling)
			release_grip()
		return
	check_grip() // pusher may have been knocked down or moved off since the last push
	if(user != pulling && user != buckled_mob)
		return // pusher just lost the handles, their next move is their own
	if(user == pulling && user.pulling) // pusher grabbed something else
		release_grip()
		return
	if(propelled)
		return
	if(pulling && (get_dir(src.loc, pulling.loc) == direction))
		to_chat(user, SPAN_WARNING("You cannot go there."))
		return
	if(pulling && user == buckled_mob)
		to_chat(user, SPAN_WARNING("You cannot drive while being pushed."))
		return

	// Let's roll
	driving = 1
	var/turf/T = null
	//--1---Move occupant---1--//
	if(buckled_mob)
		buckled_mob.buckled = null
		step(buckled_mob, direction)
		buckled_mob.buckled = src
	//--2----Move driver----2--//
	if(pulling)
		T = pulling.loc
		if(get_dist(src, pulling) >= 1)
			step(pulling, get_dir(pulling.loc, src.loc))
	//--3--Move wheelchair--3--//
	step(src, direction)
	if(buckled_mob) // Make sure it stays beneath the occupant
		Move(buckled_mob.loc)
	setDir(direction)
	if(pulling) // Driver
		if(pulling.loc == src.loc) // We moved onto the wheelchair? Revert!
			pulling.forceMove(T)
		pulling.setDir(get_dir(pulling, src)) // face the wheelchair
	if(bloodiness)
		create_track()
	driving = 0
	check_grip() // pusher got left behind, losing control
	set_move_delay(direction)

/// paces the next move by whoever is moving us, the pusher's own speed when pushed
/// or the occupant's walk speed when they wheel themselves (human movement_delay uses arms for this)
/obj/structure/bed/chair/wheelchair/proc/set_move_delay(direction)
	var/move_delay
	if(pulling)
		move_delay = pulling.movement_delay()
	else if(buckled_mob)
		move_delay = buckled_mob.movement_delay(/decl/move_intent/walk)
	else
		return // keep the default delay
	move_delay = max(1, move_delay)
	if(direction & (direction - 1)) // diagonal, same as mobs
		move_delay *= sqrt(2)
	var/datum/movement_handler/delay/delay = GetMovementHandler(/datum/movement_handler/delay)
	delay.next_move = world.time + move_delay // set directly, SetDelay never goes under the default 5 so a running pusher would get capped
	glide_size = ADJUSTED_GLIDE_SIZE(move_delay)
	if(buckled_mob)
		buckled_mob.glide_size = glide_size
	if(pulling)
		pulling.glide_size = glide_size

/obj/structure/bed/chair/wheelchair/Move()
	. = ..()
	if(driving)
		if(buckled_mob && (src.loc != buckled_mob.loc))
			src.forceMove(buckled_mob.loc) // Failsafe to make sure the wheelchair stays beneath the occupant after driving
		return
	if(buckled_mob && (src.loc != buckled_mob.loc))
		if(propelled)
			for(var/mob/O in src.loc)
				if(O != buckled_mob)
					Bump(O)
		else
			unbuckle_mob()
	check_grip() // chair got pulled or shoved away from the pusher

/obj/structure/bed/chair/wheelchair/attack_hand(mob/living/user as mob)
	if(pulling && user != pulling)
		to_chat(user, SPAN_WARNING("\The [pulling] is holding \the [src]'s handles."))
		return
	user_unbuckle_mob(user)

/obj/structure/bed/chair/wheelchair/CtrlClick(mob/user)
	if(in_range(src, user))
		if(!ishuman(user))	return
		if(user == buckled_mob)
			to_chat(user, SPAN_WARNING("You realize you are unable to push the wheelchair you sit in."))
			return
		if(!pulling)
			take_grip(user)
		else if(user == pulling)
			release_grip(voluntary = TRUE)
		else
			to_chat(user, SPAN_WARNING("\The [pulling] is already holding \the [src]'s handles."))
		return TRUE
	return FALSE

/// takes the handles so the user's moves push us
/obj/structure/bed/chair/wheelchair/proc/take_grip(mob/living/user)
	if(user.stat || user.stunned || user.weakened || user.paralysis || user.lying || user.restrained() || user.buckled || !isturf(user.loc))
		return
	if(user.pulledby)
		to_chat(user, SPAN_WARNING("You can't push \the [src] while \the [user.pulledby] is pulling you."))
		return
	if(user.pulling)
		user.stop_pulling()
	pulling = user
	user.pulledby = src
	RegisterSignal(user, COMSIG_MOVED, PROC_REF(on_pusher_moved))
	user.setDir(get_dir(user, src))
	to_chat(user, SPAN_NOTICE("You grip \the [src]'s handles."))

/// lets go of the handles, tells the pusher they lost their grip unless it was voluntary
/obj/structure/bed/chair/wheelchair/proc/release_grip(voluntary = FALSE, quiet = FALSE)
	if(!pulling)
		return
	var/mob/living/pusher = pulling
	pulling = null
	UnregisterSignal(pusher, COMSIG_MOVED)
	if(pusher.pulledby == src) // someone else might be pulling them now, leave that alone
		pusher.pulledby = null
	if(quiet || QDELETED(pusher))
		return
	if(voluntary)
		to_chat(pusher, SPAN_NOTICE("You let go of \the [src]'s handles."))
		return
	if(buckled_mob)
		to_chat(pusher, SPAN_WARNING("You lose your grip on \the [src] with \the [buckled_mob] in it!"))
		to_chat(buckled_mob, SPAN_WARNING("\The [pusher] loses [pusher.p_their()] grip on \the [src]!"))
	else
		to_chat(pusher, SPAN_WARNING("You lose your grip on \the [src]!"))

/// drops the grip if the pusher cant hold on anymore, returns TRUE if they still have it
/obj/structure/bed/chair/wheelchair/proc/check_grip()
	if(!pulling)
		return FALSE
	if(QDELETED(pulling) || pulling.pulledby != src || !isturf(pulling.loc) || get_dist(src, pulling) > 1 \
		|| pulling.stat || pulling.stunned || pulling.weakened || pulling.paralysis || pulling.lying || pulling.restrained())
		release_grip()
		return FALSE
	return TRUE

/// catches the pusher being moved some other way, like getting thrown, teleported or stuffed in a locker
/obj/structure/bed/chair/wheelchair/proc/on_pusher_moved(mob/living/pusher, atom/old_loc, atom/new_loc)
	SIGNAL_HANDLER
	if(!driving)
		check_grip()

/// the pusher's pulledby is us, so anything calling pulledby.stop_pulling() on them (like throw_at) ends up here
/obj/structure/bed/chair/wheelchair/proc/stop_pulling()
	release_grip()

/obj/structure/bed/chair/wheelchair/Bump(atom/A)
	..()
	if(!buckled_mob)	return

	if(propelled || (pulling && (pulling.a_intent == I_HURT)))
		var/mob/living/occupant = unbuckle_mob()

		if (pulling && (pulling.a_intent == I_HURT))
			occupant.throw_at(A, 3, 3, pulling)
		else if (propelled)
			occupant.throw_at(A, 3, 3)

		var/def_zone = ran_zone()
		var/blocked = 100 * occupant.get_blocked_ratio(def_zone, BRUTE, damage = 10)
		occupant.apply_effect(6, STUN, blocked)
		occupant.apply_effect(6, WEAKEN, blocked)
		occupant.adjust_stutter(6 SECONDS * ((100 - blocked) / 100))
		occupant.apply_damage(10, BRUTE, def_zone)
		playsound(src.loc, 'sounds/weapons/punch1.ogg', 50, 1, -1)
		if(istype(A, /mob/living))
			var/mob/living/victim = A
			def_zone = ran_zone()
			blocked = 100 * victim.get_blocked_ratio(def_zone, BRUTE, damage = 10)
			victim.apply_effect(6, STUN, blocked)
			victim.apply_effect(6, WEAKEN, blocked)
			victim.adjust_stutter(6 SECONDS * ((100 - blocked) / 100))
			victim.apply_damage(10, BRUTE, def_zone)
		if(pulling)
			occupant.visible_message(SPAN_DANGER("[pulling] has thrusted \the [name] into \the [A], throwing \the [occupant] out of it!"))
			admin_attack_log(pulling, occupant, "Crashed their victim into \an [A].", "Was crashed into \an [A].", "smashed into \the [A] using")
		else
			occupant.visible_message(SPAN_DANGER("[occupant] crashed into \the [A]!"))

/obj/structure/bed/chair/wheelchair/proc/create_track()
	var/obj/effect/decal/cleanable/blood/tracks/B = new(loc)
	var/newdir = get_dir(get_step(loc, dir), loc)
	if(newdir == dir)
		B.setDir(newdir)
	else
		newdir = newdir | dir
		if(newdir == 3)
			newdir = 1
		else if(newdir == 12)
			newdir = 4
		B.setDir(newdir)
	bloodiness--

/obj/structure/bed/chair/wheelchair/buckle_mob(mob/M as mob, mob/user as mob)
	if(M == pulling) // pusher sits down in it
		release_grip(quiet = TRUE)
	return ..()

/proc/equip_wheelchair(mob/living/carbon/human/H) //Proc for spawning in a wheelchair if a new character has no legs. Used in new_player.dm
	var/obj/structure/bed/chair/wheelchair/W = new(get_turf(H))
	if(isturf(H.loc))
		W.buckle_mob(H)
