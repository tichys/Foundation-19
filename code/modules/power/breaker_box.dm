// Updated version of old powerswitch by Atlantis
// Has better texture, and is now considered electronic device
// AI has ability to toggle it in 5 seconds
// Humans need 30 seconds (AI is faster when it comes to complex electronics)
// Used for advanced grid control (read: Substations)

/obj/machinery/power/breakerbox
	name = "Breaker Box"
	icon = 'icons/obj/power.dmi'
	icon_state = "bbox_off"
	//directwired = 0
	var/icon_state_on = "bbox_on"
	var/icon_state_off = "bbox_off"
	density = TRUE
	anchored = TRUE
	var/on = 0
	/// Whoever is switching the box right now
	var/mob/switching_user
	/// Set when switching_user clicks the box again; stops the switch
	var/switch_cancelled = FALSE
	/// How long after starting a switch before another click can cancel it, so a double-click doesn't
	var/cancel_delay_time = 3 SECONDS
	COOLDOWN_DECLARE(cancel_delay)
	var/directions = list(1,2,4,8,5,6,9,10)
	var/RCon_tag = "NO_TAG"
	/// How long the box stays locked after being switched
	var/update_lock_time = 15 SECONDS
	COOLDOWN_DECLARE(update_lock)

/obj/machinery/power/breakerbox/Destroy()
	..()
	for(var/datum/nano_module/rcon/R in world)
		R.FindDevices()

/obj/machinery/power/breakerbox/activated
	icon_state = "bbox_on"

	// Enabled on server startup. Used in substations to keep them in bypass mode.
/obj/machinery/power/breakerbox/activated/Initialize()
	set_state(1)
	. = ..()

/obj/machinery/power/breakerbox/examine(mob/user)
	. = ..()
	to_chat(user, "Large machine with heavy duty switching circuits used for advanced grid control")
	if(on)
		to_chat(user, SPAN_GOOD("It seems to be online."))
	else
		to_chat(user, SPAN_WARNING("It seems to be offline."))

/obj/machinery/power/breakerbox/attack_ai(mob/user)
	if(!COOLDOWN_FINISHED(src, update_lock))
		to_chat(user, SPAN_WARNING("System locked. Please try again later."))
		return

	if(check_busy(user))
		return

	switching_user = user
	switch_cancelled = FALSE
	COOLDOWN_START(src, cancel_delay, cancel_delay_time)
	to_chat(user, SPAN_GOOD("Updating power settings.."))
	if(do_after(user, 6 SECONDS, src, extra_checks = CALLBACK(src, PROC_REF(can_keep_switching)), bonus_percentage = 25))
		set_state(!on)
		to_chat(user, SPAN_GOOD("Update Completed. New setting:[on ? "on": "off"]"))
		COOLDOWN_START(src, update_lock, update_lock_time)
	switching_user = null


/obj/machinery/power/breakerbox/physical_attack_hand(mob/user)
	if(!COOLDOWN_FINISHED(src, update_lock))
		to_chat(user, SPAN_WARNING("System locked. Please try again later."))
		return TRUE

	if(check_busy(user))
		return TRUE

	switching_user = user
	switch_cancelled = FALSE
	COOLDOWN_START(src, cancel_delay, cancel_delay_time)
	for(var/mob/O in viewers(user))
		O.show_message(text(SPAN_WARNING("\The [user] started reprogramming \the [src]!")), 1)

	if(do_after(user, 6 SECONDS, src, extra_checks = CALLBACK(src, PROC_REF(can_keep_switching)), bonus_percentage = 25))
		set_state(!on)
		user.visible_message(\
		SPAN_NOTICE("[user.name] [on ? "enabled" : "disabled"] the breaker box!"),\
		SPAN_NOTICE("You [on ? "enabled" : "disabled"] the breaker box!"))
		COOLDOWN_START(src, update_lock, update_lock_time)
	switching_user = null
	return TRUE

// Returns TRUE if the box is already being switched. A second click from the same user cancels it, since an AI can't walk away to stop.
/obj/machinery/power/breakerbox/proc/check_busy(mob/user)
	if(!switching_user)
		return FALSE
	if(user != switching_user)
		to_chat(user, SPAN_WARNING("System is busy. Please wait until current operation is finished before changing power settings."))
	else if(!COOLDOWN_FINISHED(src, cancel_delay))
		to_chat(user, SPAN_WARNING("Wait a minute."))
	else if(!switch_cancelled)
		switch_cancelled = TRUE
		to_chat(user, SPAN_NOTICE("You cancel the switching of \the [src]."))
	return TRUE

/obj/machinery/power/breakerbox/proc/can_keep_switching()
	return !switch_cancelled

/obj/machinery/power/breakerbox/attackby(obj/item/W as obj, mob/user as mob)
	if(isMultitool(W))
		var/newtag = input(user, "Enter new RCON tag. Use \"NO_TAG\" to disable RCON or leave empty to cancel.", "SMES RCON system") as text
		if(newtag)
			RCon_tag = newtag
			to_chat(user, SPAN_NOTICE("You changed the RCON tag to: [newtag]"))





/obj/machinery/power/breakerbox/proc/set_state(state)
	on = state
	if(on)
		icon_state = icon_state_on
		var/list/connection_dirs = list()
		for(var/direction in directions)
			for(var/obj/structure/cable/C in get_step(src,direction))
				if(C.d1 == turn(direction, 180) || C.d2 == turn(direction, 180))
					connection_dirs += direction
					break

		for(var/direction in connection_dirs)
			var/obj/structure/cable/C = new/obj/structure/cable(src.loc)
			C.d1 = 0
			C.d2 = direction
			C.icon_state = "[C.d1]-[C.d2]"
			C.breaker_box = src

			var/datum/powernet/PN = new()
			PN.add_cable(C)

			C.mergeConnectedNetworks(C.d2)
			C.mergeConnectedNetworksOnTurf()

			if(C.d2 & (C.d2 - 1))// if the cable is layed diagonally, check the others 2 possible directions
				C.mergeDiagonalsNetworks(C.d2)

	else
		icon_state = icon_state_off
		for(var/obj/structure/cable/C in src.loc)
			qdel(C)

// Used by RCON to toggle the breaker box.
/obj/machinery/power/breakerbox/proc/auto_toggle()
	if(COOLDOWN_FINISHED(src, update_lock))
		set_state(!on)
		COOLDOWN_START(src, update_lock, update_lock_time)
