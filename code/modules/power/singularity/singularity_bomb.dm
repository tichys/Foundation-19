#define SINGULO_BOMB_UNWRENCHED 0
#define SINGULO_BOMB_WRENCHED 1
#define SINGULO_BOMB_WELDED 2

/obj/machinery/the_singularitybomb
	name = "\improper Singularity Bomb"
	desc = "A WMD that creates a singularity."
	icon = 'icons/obj/power.dmi'
	icon_state = "portgen0"
	anchored = FALSE
	density = TRUE
	var/state = SINGULO_BOMB_UNWRENCHED
	var/timing = FALSE
	var/time = 30
	var/last_tick = null
	var/mob/activator = null

/obj/machinery/the_singularitybomb/on_update_icon()
	..()
	if(timing)
		icon_state = "portgen2"
	else if(state == SINGULO_BOMB_WELDED)
		icon_state = "portgen1"
	else
		icon_state = "portgen0"

/obj/machinery/the_singularitybomb/attackby(obj/item/W, mob/user)
	add_fingerprint(user)
	if(isWrench(W))
		if(timing)
			to_chat(user, SPAN_WARNING("Stop the countdown first."))
			return
		if(state == SINGULO_BOMB_UNWRENCHED)
			state = SINGULO_BOMB_WRENCHED
			anchored = TRUE
			playsound(loc, 'sounds/items/Ratchet.ogg', 75, 1)
			to_chat(user, SPAN_NOTICE("You secure the external reinforcing bolts to the floor."))
		else if(state == SINGULO_BOMB_WRENCHED)
			state = SINGULO_BOMB_UNWRENCHED
			anchored = FALSE
			playsound(loc, 'sounds/items/Ratchet.ogg', 75, 1)
			to_chat(user, SPAN_NOTICE("You undo the external reinforcing bolts."))
		else
			to_chat(user, SPAN_WARNING("\The [src] needs to be unwelded from the floor first."))
		update_icon()
		return
	if(isWelder(W))
		if(timing)
			to_chat(user, SPAN_WARNING("Stop the countdown first."))
			return
		var/obj/item/weldingtool/WT = W
		if(state == SINGULO_BOMB_WRENCHED)
			if(!WT.remove_fuel(1, user))
				return
			to_chat(user, SPAN_NOTICE("You start welding \the [src] to the floor..."))
			if(!do_after(user, 5 SECONDS, src))
				return
			state = SINGULO_BOMB_WELDED
			anchored = TRUE
			to_chat(user, SPAN_NOTICE("You weld \the [src] to the floor."))
			update_icon()
			return
		else if(state == SINGULO_BOMB_WELDED)
			if(!WT.remove_fuel(1, user))
				return
			to_chat(user, SPAN_NOTICE("You start cutting \the [src] free from the floor..."))
			if(!do_after(user, 5 SECONDS, src))
				return
			state = SINGULO_BOMB_WRENCHED
			activator = null
			to_chat(user, SPAN_NOTICE("You cut \the [src] free from the floor."))
			update_icon()
			return
	to_chat(user, SPAN_WARNING("You hit \the [src] with \the [W]!"))
	return ..()

/obj/machinery/the_singularitybomb/interface_interact(mob/user)
	. = TRUE
	if(state != SINGULO_BOMB_WELDED)
		to_chat(user, SPAN_WARNING("\The [src] needs to be firmly secured to the floor first."))
		return
	if(user.stat || user.restrained() || user.lying)
		return
	var/list/options = list("Prime countdown", "Abort countdown", "Set timer")
	var/choice = tgui_input_list(user, "Timer: [time] seconds ([timing ? "running" : "idle"])", name, options)
	if(!choice)
		return
	switch(choice)
		if("Prime countdown")
			if(timing)
				to_chat(user, SPAN_WARNING("\The [src] is already primed!"))
			else
				prime(user)
		if("Abort countdown")
			if(timing)
				abort(user)
			else
				to_chat(user, SPAN_WARNING("\The [src] is already deactivated!"))
		if("Set timer")
			if(timing)
				to_chat(user, SPAN_WARNING("You can't change the time while the timer is engaged!"))
				return
			var/new_time = tgui_input_number(user, "Detonation delay in seconds ([30]-[600]):", name, time, 600, 30)
			if(isnum(new_time))
				time = between(30, round(new_time), 600)
				to_chat(user, SPAN_NOTICE("You set the timer to [time] seconds."))

/obj/machinery/the_singularitybomb/proc/prime(mob/user)
	timing = TRUE
	last_tick = world.time
	activator = user
	update_icon()
	message_admins("[key_name(user)] activated [name] ([time] seconds) at [loc.x],[loc.y],[loc.z].")
	log_game("[key_name(user)] activated [name] ([time] seconds) at [loc.x],[loc.y],[loc.z].")

/obj/machinery/the_singularitybomb/proc/abort(mob/user)
	timing = FALSE
	last_tick = null
	update_icon()
	message_admins("[key_name(user)] deactivated [name] at [loc.x],[loc.y],[loc.z].")
	log_game("[key_name(user)] deactivated [name] at [loc.x],[loc.y],[loc.z].")

/obj/machinery/the_singularitybomb/Process()
	if(!timing)
		return
	if(last_tick == null)
		last_tick = world.time
		return
	var/passed_time = round(max(world.time - last_tick, 10) / 10)
	last_tick = world.time
	time = max(0, time - passed_time)
	if(time > 0)
		return
	timing = FALSE
	last_tick = null
	detonate()

/obj/machinery/the_singularitybomb/proc/detonate()
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/mob/M in range(7, T))
		shake_camera(M, 5, 16)
		to_chat(M, SPAN_DANGER("The containment field on \the [src] fails completely!"))
	message_admins("A [name][activator ? " (primed by [key_name(activator)])" : ""] detonates at [T.x],[T.y],[T.z].")
	log_game("A [name][activator ? " (primed by [key_name(activator)])" : ""] detonates at [T.x],[T.y],[T.z].")
	new /obj/singularity(T, rand(1600, 2400))
	qdel(src)

#undef SINGULO_BOMB_UNWRENCHED
#undef SINGULO_BOMB_WRENCHED
#undef SINGULO_BOMB_WELDED
