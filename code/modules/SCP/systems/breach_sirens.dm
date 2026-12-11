/obj/machinery/breach_siren
	name = "containment breach siren"
	desc = "A heavy-duty siren that activates during containment breach events. Do not tamper."
	density = FALSE
	anchored = TRUE

	var/active = FALSE
	var/siren_type = "breach"
	var/sound_range = 25
	var/cycle_interval = 8 SECONDS
	var/cycle_timerid
	var/zone_type = ""
	var/security_signal_source

/obj/machinery/breach_siren/Initialize()
	. = ..()
	zone_type = scp_zone_of(get_area(src))
	security_signal_source = scp_get_security_state()
	if(security_signal_source)
		RegisterSignal(security_signal_source, COMSIG_SECURITY_LEVEL_CHANGED, TYPE_PROC_REF(/obj/machinery/breach_siren, on_security_level_changed))

/obj/machinery/breach_siren/Destroy()
	if(active)
		deactivate()
	if(security_signal_source)
		UnregisterSignal(security_signal_source, COMSIG_SECURITY_LEVEL_CHANGED)
		security_signal_source = null
	return ..()

/obj/machinery/breach_siren/proc/on_security_level_changed(datum/source, new_level)
	SIGNAL_HANDLER
	switch(new_level)
		if(SEC_LEVEL_GREEN)
			if(active)
				deactivate()
		if(SEC_LEVEL_YELLOW)
			activate_yellow()
		if(SEC_LEVEL_BLUE)
			if(active)
				deactivate()
			activate_yellow()
		if(SEC_LEVEL_NAVY)
			activate("breach")
		if(SEC_LEVEL_RED)
			activate("breach")
		if(SEC_LEVEL_BLACK)
			activate("critical")
		if(SEC_LEVEL_PITCHBLACK)
			activate("critical")
		if(SEC_LEVEL_DELTA)
			activate("critical")

/obj/machinery/breach_siren/proc/activate(new_type)
	if(active)
		return
	active = TRUE
	siren_type = new_type
	visible_message(SPAN_WARNING("[src] winds up with a mechanical whine."))
	begin_cycle()

/obj/machinery/breach_siren/proc/activate_yellow()
	playsound(src, 'sounds/machines/twobeep.ogg', 60, FALSE, sound_range)

/obj/machinery/breach_siren/proc/deactivate()
	active = FALSE
	if(cycle_timerid)
		deltimer(cycle_timerid)
		cycle_timerid = null

/obj/machinery/breach_siren/proc/begin_cycle()
	if(!active)
		return
	play_siren_sound()
	cycle_timerid = addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/breach_siren, begin_cycle)), cycle_interval, TIMER_STOPPABLE)

/obj/machinery/breach_siren/proc/play_siren_sound()
	if(!active)
		deactivate()
		return
	playsound(src, 'sounds/machines/alarm.ogg', 80, FALSE, sound_range)

/obj/machinery/breach_siren/attack_hand(mob/user)
	. = ..()
	if(!active || !ishuman(user))
		return
	deactivate()
	to_chat(user, SPAN_NOTICE("You silence the breach siren."))

/obj/machinery/breach_siren/emp_act(severity)
	. = ..()
	if(active)
		deactivate()

/obj/machinery/breach_siren/lcz
	zone_type = "lcz"

/obj/machinery/breach_siren/hcz
	zone_type = "hcz"

/obj/machinery/breach_siren/ez
	zone_type = "ez"

/obj/machinery/breach_siren/dclass
	zone_type = "dclass"
