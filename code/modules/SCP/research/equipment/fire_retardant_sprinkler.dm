// Fire-retardant sprinklers

/obj/machinery/fire_retardant_sprinkler
	name = "fire-retardant sprinkler"
	desc = "A ceiling-mounted suppression fixture. Draws from an internal reservoir and sprays water over a wide area when it detects fire conditions. Reservoir must be refilled by hand."
	icon = 'icons/obj/machines/sprinkler.dmi'
	icon_state = ""
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER
	power_channel = ENVIRON
	idle_power_usage = 40
	active_power_usage = 240
	use_power = POWER_USE_IDLE

	/// Squares in every direction the sprinkler covers (Chebyshev radius).
	var/coverage_radius = 3
	/// Water units remaining in the internal reservoir.
	var/reservoir = 200
	/// Maximum reservoir capacity.
	var/reservoir_max = 200
	/// Water units expended per spray pulse.
	var/spray_cost = 6
	/// Air temperature (Kelvin) that triggers the suppression cycle.
	var/trigger_temperature = 423 // ~150C, matches firedoor hot alert
	/// Seconds between spray pulses while triggered.
	var/spray_interval = 2 SECONDS
	/// World.time of the next allowed spray pulse.
	var/next_spray = 0
	var/next_sense = 0
	var/sense_interval = 3 SECONDS
	/// Whether the suppression cycle is currently engaged.
	var/active = FALSE
	/// Consecutive pulses fired this engagement (for status readout).
	var/pulses_fired = 0
	/// Last engagement reason, shown on examine.
	var/last_reason = ""
	/// Automatic heat/flame triggering armed? Screwdriver-toggled.
	var/enabled = TRUE

/obj/machinery/fire_retardant_sprinkler/Initialize()
	. = ..()
	// Opt in to SSmachines processing (base /obj/machinery/Process returns
	// PROCESS_KILL - machines must request ticking).
	START_PROCESSING(SSmachines, src)

/obj/machinery/fire_retardant_sprinkler/Destroy()
	STOP_PROCESSING(SSmachines, src)
	return ..()

/obj/machinery/fire_retardant_sprinkler/on_update_icon()
	cut_overlays()
	if(stat & (NOPOWER|BROKEN) || reservoir <= 0)
		icon_state = "monitor_off"
		return
	if(active)
		icon_state = "monitor"
		var/image/alert_light = image('icons/obj/machines/scp_monitor.dmi', "light_red")
		alert_light.plane = EFFECTS_ABOVE_LIGHTING_PLANE
		add_overlay(alert_light)
		set_light(0.4, 0.2, 2, l_color = "#ff6060")
		return
	icon_state = "monitor"
	var/image/ok_light = image('icons/obj/machines/scp_monitor.dmi', "light_green")
	ok_light.plane = EFFECTS_ABOVE_LIGHTING_PLANE
	add_overlay(ok_light)
	set_light(0)

/obj/machinery/fire_retardant_sprinkler/Process()
	if(stat & (NOPOWER|BROKEN))
		if(active)
			active = FALSE
			update_icon()
		return

	// Emagged: sprays unconditionally on cooldown, draining the reservoir.
	if(emagged)
		if(world.time >= next_spray && reservoir >= spray_cost)
			spray_pulse()
			next_spray = world.time + spray_interval
		else if(reservoir < spray_cost)
			visible_message(SPAN_WARNING("\The [src] sputters dry."))
			emagged = FALSE
		return

	if(!enabled)
		if(active)
			active = FALSE
			pulses_fired = 0
			update_icon()
		return

	var/turf/T = get_turf(src)
	if(!istype(T))
		return

	if(world.time >= next_sense)
		next_sense = world.time + (active ? spray_interval : sense_interval)
		var/reason = detect_fire_conditions(T)
		if(reason)
			if(!active)
				active = TRUE
				visible_message(SPAN_DANGER("\The [src] clicks - [reason]!"))
				update_icon()
		else if(active)
			active = FALSE
			pulses_fired = 0
			visible_message(SPAN_NOTICE("\The [src] clicks off."))
			update_icon()

	if(active && world.time >= next_spray && reservoir >= spray_cost)
		spray_pulse()
		next_spray = world.time + spray_interval

/// Returns a human-readable reason string if suppression should engage, else null.
/obj/machinery/fire_retardant_sprinkler/proc/detect_fire_conditions(turf/T)
	var/datum/gas_mixture/env = T.return_air()
	if(env && env.temperature >= trigger_temperature)
		last_reason = "high temperature detected"
		return last_reason

	var/hot_threshold = trigger_temperature + 100
	var/low_x = max(T.x - coverage_radius, 1)
	var/high_x = min(T.x + coverage_radius, world.maxx)
	var/low_y = max(T.y - coverage_radius, 1)
	var/high_y = min(T.y + coverage_radius, world.maxy)
	for(var/turf/NT in block(locate(low_x, low_y, T.z), locate(high_x, high_y, T.z)))
		if(locate(/obj/effect/scp457_fire) in NT)
			last_reason = "open flame in coverage area"
			return last_reason
		if(!istype(NT, /turf/simulated) || NT.blocks_air)
			continue
		var/datum/gas_mixture/NT_env = NT.return_air()
		if(NT_env && NT_env.temperature >= hot_threshold)
			last_reason = "adjacent fire conditions"
			return last_reason
	return null

/// One spray pulse: water particles + floor wetting in the coverage radius.
/obj/machinery/fire_retardant_sprinkler/proc/spray_pulse()
	reservoir -= spray_cost
	pulses_fired++
	var/turf/T = get_turf(src)
	if(!T)
		return

	playsound(T, 'sounds/effects/extinguish.ogg', 50, TRUE, -5)

	// Wet every floor in coverage - wets block 457's trail and double quench.
	for(var/turf/simulated/ST in range(coverage_radius, T))
		if(istype(ST) && !ST.blocks_air)
			add_wet_floor(ST, 2, 45 SECONDS, 15 SECONDS)

	// Spawn a few visual water particles toward random coverage tiles.
	var/list/valid = list()
	for(var/turf/simulated/ST in range(coverage_radius, T))
		if(!ST.blocks_air)
			valid += ST
	if(length(valid))
		for(var/i in 1 to 3)
			var/turf/target = pick(valid)
			var/obj/effect/effect/water/W = new(get_turf(src))
			W.create_reagents(spray_cost / 2)
			W.reagents.add_reagent(/datum/reagent/water, spray_cost / 2)
			W.set_color()
			W.set_up(target, 4, 3)

	if(reservoir <= 0)
		visible_message(SPAN_WARNING("\The [src] sputters - its reservoir is empty!"))
	update_icon()

// ---------------------------------------------------------------------------
// Refilling - any water container used on the sprinkler tops the reservoir.
// ---------------------------------------------------------------------------

/obj/machinery/fire_retardant_sprinkler/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/reagent_containers))
		var/obj/item/reagent_containers/RC = I
		if(!RC.reagents || !RC.reagents.total_volume)
			to_chat(user, SPAN_WARNING("\The [RC] is empty."))
			return
		var/free = reservoir_max - reservoir
		if(free <= 0)
			to_chat(user, SPAN_NOTICE("\The [src]'s reservoir is already full."))
			return
		var/transferred = min(free, RC.reagents.total_volume)
		if(!RC.reagents.remove_reagent(/datum/reagent/water, transferred) && !RC.reagents.total_volume)
			// Non-pure-water containers still work but at half credit.
			transferred = min(free, RC.reagents.total_volume)
			RC.reagents.remove_any(transferred)
		else
			RC.reagents.remove_reagent(/datum/reagent/water, transferred)
		reservoir = min(reservoir_max, reservoir + transferred)
		to_chat(user, SPAN_NOTICE("You refill \the [src]'s reservoir - [reservoir]/[reservoir_max] units."))
		update_icon()
		return
	if(istype(I, /obj/item/extinguisher))
		var/obj/item/extinguisher/EX = I
		if(EX.reagents.total_volume <= 0)
			to_chat(user, SPAN_WARNING("\The [EX] is empty."))
			return
		var/free = reservoir_max - reservoir
		var/transferred = min(free, EX.reagents.total_volume)
		EX.reagents.remove_reagent(/datum/reagent/water, transferred)
		reservoir = min(reservoir_max, reservoir + transferred)
		to_chat(user, SPAN_NOTICE("You refill \the [src]'s reservoir from \the [EX] - [reservoir]/[reservoir_max] units."))
		update_icon()
		return
	return ..()

/obj/machinery/fire_retardant_sprinkler/examine(mob/user, distance)
	. = ..()
	if(distance > 1)
		return
	// F19 examine returns TRUE, not a list -- build text and to_chat it.
	var/percent = round((reservoir / reservoir_max) * 100)
	var/readout
	switch(percent)
		if(75 to 101)
			readout = "full"
		if(40 to 74)
			readout = "adequate"
		if(1 to 39)
			readout = "low"
		else
			readout = "EMPTY"
	var/list/readout_lines = list()
	readout_lines += SPAN_NOTICE("Reservoir: [reservoir]/[reservoir_max] units ([percent]% - [readout]).")
	readout_lines += SPAN_NOTICE("Automatic suppression: [enabled ? "ARMED" : "DISABLED (screwdriver to re-arm)"].")
	if(active)
		readout_lines += SPAN_DANGER("Suppression cycle engaged[last_reason ? " - [last_reason]" : ""].")
	if(reservoir <= 0)
		readout_lines += SPAN_WARNING("Refill required: use any water container on the fixture.")
	to_chat(user, jointext(readout_lines, "<br>"))

/obj/machinery/fire_retardant_sprinkler/attack_hand(mob/user)
	// Manual test pulse: verifies the grid without a real fire. Automatic
	// triggering is separate and always armed (unless disabled).
	if(stat & (NOPOWER|BROKEN))
		to_chat(user, SPAN_WARNING("\The [src] is unpowered."))
		return
	if(reservoir < spray_cost)
		to_chat(user, SPAN_WARNING("Reservoir empty - refill before testing."))
		return
	if(!enabled)
		to_chat(user, SPAN_WARNING("Automatic suppression is disabled - screwdriver to re-enable."))
		return
	spray_pulse()
	to_chat(user, SPAN_NOTICE("You trigger a manual test pulse on \the [src]."))
	next_spray = world.time + spray_interval

// Screwdriver toggles the automatic trigger - lets engineers silence a
// unit during maintenance without cutting power to the whole zone.
/obj/machinery/fire_retardant_sprinkler/attackby(obj/item/I, mob/user)
	if(isScrewdriver(I))
		enabled = !enabled
		to_chat(user, SPAN_NOTICE("You [enabled ? "re-enable" : "disable"] \the [src]'s automatic suppression trigger."))
		update_icon()
		return
	return ..()

// Emag: saboteurs override the trigger, making it spray CONSTANTLY
// (draining the reservoir in seconds) and never shut off.
/obj/machinery/fire_retardant_sprinkler/emag_act(remaining_charges, mob/user, emag_source)
	if(emagged)
		return EMAG_NO_ACT
	emagged = TRUE
	active = TRUE
	enabled = TRUE
	visible_message(SPAN_DANGER("\The [src] crackles and sprays uncontrollably!"))
	update_icon()
	return remaining_charges > 0 ? 1 : EMAG_NO_ACT
