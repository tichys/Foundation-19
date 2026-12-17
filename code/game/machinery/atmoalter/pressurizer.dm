#define FAN_OFF 0
#define FAN_ON_INLET 1
#define FAN_ON_OUTLET 2
#define PROCESS_OFF 0
#define PROCESS_ACTIVE 1
#define PROCESS_PAUSED 2
#define MIN_BLAST_DELAY (5 SECONDS)
#define MAX_BLAST_DELAY (30 SECONDS)
#define BLAST_EFFECT_RATIO 0.7
#define PORTABLE_ATMOS_MIN_RELEASE_PRESSURE 0
#define PORTABLE_ATMOS_MAX_RELEASE_PRESSURE (10 * ONE_ATMOSPHERE)

/obj/machinery/portable_atmospherics/pressurizer
	name = "Extreme-Pressure Pressurization Device"
	desc = "Some kind of nightmare contraption to make a lot of noise or pressurize rooms."
	icon = 'icons/obj/atmos.dmi'
	icon_state = "psiphon:0"
	density = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 0
	power_channel = ENVIRON
	stat_immune = 0
	volume = 750

	var/fan_state = FAN_OFF
	var/process_materials = PROCESS_OFF
	var/blast_delay = 5 SECONDS
	var/blast_armed = FALSE
	var/blast_key = null
	var/min_blast_ratio = 0.2
	var/material_progress = 0
	var/obj/item/target_material = null
	var/list/whitelist = list(
		MATERIAL_HYDROGEN = GAS_HYDROGEN,
		MATERIAL_DEUTERIUM = GAS_DEUTERIUM
	)
	var/list/blacklist = list(
		MATERIAL_PHORON = GAS_PHORON,
		MATERIAL_TRITIUM = GAS_TRITIUM
	)
	var/release_pressure = ONE_ATMOSPHERE
	var/process_rate = 2
	var/powconsumption = 0
	var/last_power_draw = 0

/obj/machinery/portable_atmospherics/pressurizer/Destroy()
	eject()
	target_material = null
	return ..()

/obj/machinery/portable_atmospherics/pressurizer/on_update_icon()
	cut_overlays()
	if(fan_state != FAN_OFF || process_materials)
		icon_state = "psiphon:1"
	else
		icon_state = "psiphon:0"
	if(holding)
		add_overlay("siphon-open")
	if(connected_port)
		add_overlay("siphon-connector")
	if(blast_armed)
		add_overlay("hazardstripesoverlay")

/obj/machinery/portable_atmospherics/pressurizer/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("The fan is [fan_state == FAN_OFF ? "off" : (fan_state == FAN_ON_INLET ? "pulling air in" : "pushing air out")], and it holds [round(air_contents.return_pressure(), 0.1)] kPa.")
	if(blast_armed)
		. += SPAN_WARNING("Its pressure release is armed!")
	if(length(contents))
		. += SPAN_NOTICE("It contains [length(contents)] item(s), with [material_progress]% progress on the current one.")

/obj/machinery/portable_atmospherics/pressurizer/interface_interact(mob/user)
	if(stat & BROKEN)
		return TRUE
	open_menu(user)
	return TRUE

/obj/machinery/portable_atmospherics/pressurizer/proc/open_menu(mob/user)
	while(TRUE)
		var/list/menu = list(
			"Fan: [fan_state == FAN_OFF ? "Off" : (fan_state == FAN_ON_INLET ? "Inlet" : "Outlet")]",
			"Release pressure: [round(release_pressure, 0.1)] kPa",
			"Blast delay: [blast_delay / 10] s",
			"Process rate: [process_rate]",
			blast_armed ? "Disarm blast" : "Arm blast",
			"Eject materials",
			"Finish"
		)
		var/choice = tgui_input_list(user, name, name, menu)
		if(!choice || choice == "Finish" || !user.Adjacent(src))
			break
		if(stat & BROKEN)
			break
		if(findtext(choice, "Fan:"))
			fan_state = (fan_state + 1) % 3
			update_icon()
		else if(findtext(choice, "Release pressure"))
			var/pressure = tgui_input_number(user, "Release pressure in kPa ([PORTABLE_ATMOS_MIN_RELEASE_PRESSURE] - [PORTABLE_ATMOS_MAX_RELEASE_PRESSURE]):", name, release_pressure, PORTABLE_ATMOS_MAX_RELEASE_PRESSURE, PORTABLE_ATMOS_MIN_RELEASE_PRESSURE)
			if(isnum(pressure))
				set_release_pressure(pressure)
		else if(findtext(choice, "Blast delay"))
			var/seconds = tgui_input_number(user, "Blast delay in seconds ([MIN_BLAST_DELAY / 10] - [MAX_BLAST_DELAY / 10]):", name, blast_delay / 10, MAX_BLAST_DELAY / 10, MIN_BLAST_DELAY / 10)
			if(isnum(seconds))
				set_arm_delay(seconds SECONDS)
		else if(findtext(choice, "Process rate"))
			var/rate = tgui_input_number(user, "Material processing rate (1 - [emagged ? 5 : 3]):", name, process_rate, emagged ? 5 : 3, 1)
			if(isnum(rate))
				set_process_rate(rate)
		else if(findtext(choice, "Arm blast"))
			if(air_contents.return_pressure() < (maximum_pressure * min_blast_ratio) || !is_air_safe())
				to_chat(user, SPAN_WARNING("\The [src] is not ready for a pressure release!"))
			else
				arm_blast()
				update_icon()
		else if(findtext(choice, "Disarm blast"))
			disarm_blast()
			update_icon()
		else if(findtext(choice, "Eject materials"))
			eject()

/obj/machinery/portable_atmospherics/pressurizer/attackby(obj/item/I, mob/user)
	if(stat & BROKEN)
		return TRUE
	if(isWrench(I) || istype(I, /obj/item/device/scanner/gas))
		return ..()
	if(istype(I, /obj/item/tank))
		return ..()
	if(istype(I, /obj/item/grab))
		to_chat(user, SPAN_WARNING("That won't fit!"))
		return TRUE
	if(I.w_class > ITEM_SIZE_LARGE)
		to_chat(user, SPAN_WARNING("That won't fit!"))
		return TRUE
	if(!user.unEquip(I, src))
		return TRUE
	user.visible_message("[user.name] places \the [I] into \the [src].", "You place \the [I] into \the [src].")
	return TRUE

/obj/machinery/portable_atmospherics/pressurizer/proc/eject()
	var/atom/drop_location = loc
	if(drop_location)
		for(var/atom/movable/AM in contents.Copy())
			AM.forceMove(drop_location)
	material_progress = 0
	target_material = null
	process_materials = PROCESS_OFF
	update_icon()

/obj/machinery/portable_atmospherics/pressurizer/proc/is_air_safe()
	var/total_moles = max(air_contents.total_moles, 1)
	return (air_contents.gas[GAS_PHORON] / total_moles < 0.01) && (air_contents.gas[GAS_CO2] / total_moles < 0.05) && (air_contents.temperature < PHORON_MINIMUM_BURN_TEMPERATURE)

/obj/machinery/portable_atmospherics/pressurizer/proc/process_fan()
	var/datum/gas_mixture/environment = loc.return_air()
	if(!environment)
		return
	switch(fan_state)
		if(FAN_ON_OUTLET)
			var/pressure_delta = release_pressure - environment.return_pressure()
			if(pressure_delta > 0 && air_contents.temperature > 0)
				var/transfer_moles = pressure_delta * environment.volume / (air_contents.temperature * R_IDEAL_GAS_EQUATION)
				var/datum/gas_mixture/removed = air_contents.remove(transfer_moles)
				if(removed)
					loc.assume_air(removed)
		if(FAN_ON_INLET)
			if(air_contents.return_pressure() < maximum_pressure)
				var/transfer_ratio = clamp(200 / max(environment.volume, 1), 0, 1)
				var/datum/gas_mixture/removed = environment.remove_ratio(transfer_ratio)
				if(removed)
					air_contents.merge(removed)

/obj/machinery/portable_atmospherics/pressurizer/proc/process_raw_materials()
	if(stat & NOPOWER)
		return
	if(!target_material)
		material_progress = 0
		if(length(contents))
			target_material = pick(contents)
			if(istype(target_material, /obj/item/stack))
				var/obj/item/stack/S = target_material
				if(S.amount > 1)
					S.split(S.amount - 1)
			else if(!istype(target_material, /obj/item))
				target_material = null
				return
		else
			process_materials = PROCESS_OFF
			return
	if(air_contents.return_pressure() > maximum_pressure * 2)
		process_materials = PROCESS_PAUSED
		return
	process_materials = PROCESS_ACTIVE
	powconsumption = 500 * process_rate ** 2
	var/matname = target_material.get_material_name()
	if(!matname || !(matname in whitelist))
		playsound(src.loc, 'sounds/machines/buzz-two.ogg', 20, 1)
		target_material.forceMove(loc)
		target_material = null
		material_progress = 0
		process_materials = PROCESS_OFF
		return
	if(material_progress < 100)
		var/progress = min(process_rate * 5, 100 - material_progress)
		var/gas_id = whitelist[matname]
		var/gas_amount = (matname == MATERIAL_PHORON || matname == MATERIAL_TRITIUM) ? 500 : 1000
		var/datum/gas_mixture/GM = new /datum/gas_mixture
		GM.temperature = T20C
		GM.gas[gas_id] = gas_amount * progress / 100
		GM.update_values()
		air_contents.merge(GM)
		material_progress = clamp(material_progress + progress, 0, 100)
		use_power_oneoff(powconsumption)
		last_power_draw = powconsumption
	else
		qdel(target_material)
		target_material = null
		material_progress = 0

/obj/machinery/portable_atmospherics/pressurizer/Process()
	..()
	if(!isturf(loc))
		return
	process_fan()
	if(length(contents) && !process_materials)
		process_materials = PROCESS_ACTIVE
	if(process_materials)
		process_raw_materials()
	update_icon()

/obj/machinery/portable_atmospherics/pressurizer/proc/set_release_pressure(pressure)
	release_pressure = clamp(pressure, PORTABLE_ATMOS_MIN_RELEASE_PRESSURE, PORTABLE_ATMOS_MAX_RELEASE_PRESSURE)
	return TRUE

/obj/machinery/portable_atmospherics/pressurizer/proc/set_arm_delay(delay)
	blast_delay = clamp(delay, MIN_BLAST_DELAY, MAX_BLAST_DELAY)
	return TRUE

/obj/machinery/portable_atmospherics/pressurizer/proc/set_process_rate(rate)
	process_rate = clamp(round(rate), 1, emagged ? 5 : 3)
	return TRUE

/obj/machinery/portable_atmospherics/pressurizer/proc/arm_blast()
	if(blast_armed)
		return
	blast_armed = TRUE
	blast_key = rand()
	var/armed_key = blast_key
	addtimer(CALLBACK(src, PROC_REF(try_blast), armed_key), blast_delay)

/obj/machinery/portable_atmospherics/pressurizer/proc/disarm_blast()
	blast_armed = FALSE
	blast_key = null

/obj/machinery/portable_atmospherics/pressurizer/proc/try_blast(armed_key)
	if(QDELETED(src) || !blast_armed || blast_key != armed_key)
		return
	if(!is_air_safe())
		disarm_blast()
		update_icon()
		return
	blast_release()

/obj/machinery/portable_atmospherics/pressurizer/proc/blast_visual_effects(pressure)
	if(pressure > maximum_pressure * BLAST_EFFECT_RATIO)
		var/orig_x = pixel_x
		var/orig_y = pixel_y
		animate(src, pixel_x = orig_x, pixel_y = orig_y, time = 0.01 SECONDS)
		for(var/i in 1 to 3)
			animate(src, pixel_x = orig_x + rand(-2, 2), pixel_y = orig_y + rand(-2, 2), time = 0.1 SECONDS)
		animate(src, pixel_x = orig_x, pixel_y = orig_y)

/obj/machinery/portable_atmospherics/pressurizer/proc/blast_release()
	var/pressure = air_contents.return_pressure()
	blast_visual_effects(pressure)
	var/volume = clamp(pressure / 206000 * 35, 15, 70)
	playsound(src, 'sounds/effects/explosionfar.ogg', volume, 1)
	var/turf/T = get_turf(src)
	if(istype(T, /turf/simulated))
		var/datum/gas_mixture/temp = air_contents.remove_ratio(1)
		if(temp)
			T.assume_air(temp)
	if(pressure > (maximum_pressure * BLAST_EFFECT_RATIO) && T)
		for(var/mob/living/HH in hearers(8, T))
			if(HH.stat == DEAD)
				continue
			var/checkdist = get_dist(HH, T)
			if(checkdist > 7)
				continue
			to_chat(HH, SPAN_ALERT("<b>You hear an extremely loud noise!</b>"))
			var/ear_damage = max(0, 3 - checkdist)
			var/ear_tempdeaf = max(0, 5 - checkdist)
			var/stamina = clamp(30 * (7 - checkdist), 0, 120)
			if(!issilicon(HH))
				if(ear_damage > 0)
					HH.ear_damage += ear_damage
				if(ear_tempdeaf > 0)
					HH.ear_deaf = max(HH.ear_deaf, ear_tempdeaf)
			HH.adjust_stamina(-stamina)
			if(checkdist <= 2)
				HH.Stun(2)
	blast_armed = FALSE
	blast_key = null
	update_icon()

/obj/machinery/portable_atmospherics/pressurizer/emag_act(remaining_charges, mob/user, emag_source)
	if(emagged)
		return FALSE
	emagged = TRUE
	if(user)
		to_chat(user, SPAN_WARNING("You short out the material processor on \the [src]."))
	audible_message(SPAN_DANGER("<b>[src] buzzes oddly!</b>"))
	playsound(src.loc, 'sounds/effects/sparks1.ogg', 50, 1)
	for(var/mat in blacklist)
		whitelist[mat] = blacklist[mat]
	return TRUE

/obj/machinery/portable_atmospherics/pressurizer/proc/demag(mob/user)
	if(!emagged)
		return FALSE
	if(user)
		to_chat(user, SPAN_NOTICE("You repair \the [src]'s material processor."))
	emagged = FALSE
	process_rate = min(process_rate, 3)
	whitelist = initial(whitelist)
	return TRUE

#undef FAN_OFF
#undef FAN_ON_INLET
#undef FAN_ON_OUTLET
#undef PROCESS_OFF
#undef PROCESS_ACTIVE
#undef PROCESS_PAUSED
#undef MIN_BLAST_DELAY
#undef MAX_BLAST_DELAY
#undef BLAST_EFFECT_RATIO
#undef PORTABLE_ATMOS_MIN_RELEASE_PRESSURE
#undef PORTABLE_ATMOS_MAX_RELEASE_PRESSURE
