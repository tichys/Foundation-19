/obj/effect/gas_bubble
	name = "gas bubble"
	desc = "A large bubble of gas."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	layer = ABOVE_OBJ_LAYER
	mouse_opacity = MOUSE_OPACITY_ICON
	density = FALSE
	anchored = TRUE
	alpha = 160
	var/scale = 1
	var/lifetime = null
	var/datum/gas_mixture/air_contents

/obj/effect/gas_bubble/Initialize(mapload, datum/gas_mixture/gas)
	. = ..()
	if(!gas)
		return INITIALIZE_HINT_QDEL
	air_contents = gas
	air_contents.volume = 500
	air_contents.update_values()
	update_bubble_graphics()
	if(isnull(lifetime))
		lifetime = clamp((6 * scale) ** 2, 2, 30) * rand(9, 11)
	addtimer(CALLBACK(src, PROC_REF(pop)), lifetime)

/obj/effect/gas_bubble/Destroy()
	if(air_contents)
		release_gas(get_turf(src))
	return ..()

/obj/effect/gas_bubble/return_air()
	return air_contents

/obj/effect/gas_bubble/examine(mob/user, distance)
	. = ..()
	if(distance > 1 || !air_contents)
		return
	. += SPAN_NOTICE("It holds [round(air_contents.total_moles, 0.1)] moles of gas at [round(air_contents.temperature, 0.1)] K.")

/obj/effect/gas_bubble/proc/get_gas_color()
	var/static/list/fallback_colors = list(
		GAS_PHORON = "#ff9940",
		GAS_N2O = "#a48bd8",
		GAS_CHLORINE = "#c5f72d",
		GAS_NO2 = "#ca6409",
		GAS_METHANE = "#9fb86a",
		GAS_OXYGEN = "#8fb8ff",
		GAS_NITROGEN = "#b0b0c0",
		GAS_CO2 = "#889090",
		GAS_HYDROGEN = "#d0d0ff",
		GAS_STEAM = "#c8d8e8"
	)
	var/best_gas = null
	var/best_amount = 0
	if(air_contents)
		for(var/gas_id in air_contents.gas)
			if(air_contents.gas[gas_id] > best_amount)
				best_amount = air_contents.gas[gas_id]
				best_gas = gas_id
	if(best_gas)
		if(gas_data.tile_overlay_color[best_gas])
			return gas_data.tile_overlay_color[best_gas]
		if(fallback_colors[best_gas])
			return fallback_colors[best_gas]
	return "#a0c8ff"

/obj/effect/gas_bubble/proc/update_bubble_graphics()
	if(!air_contents)
		return
	scale = clamp(air_contents.return_pressure() / (ONE_ATMOSPHERE * 2), 0.2, 1)
	color = get_gas_color()
	var/matrix/tr = matrix()
	var/display_scale = clamp(0.6 + scale * 0.8, 0.6, 1.6)
	tr.Scale(display_scale, display_scale)
	transform = tr

/obj/effect/gas_bubble/proc/release_gas(turf/T)
	if(!air_contents)
		return
	if(T)
		T.assume_air(air_contents)
	air_contents = null

/obj/effect/gas_bubble/proc/pop()
	if(QDELETED(src))
		return
	var/turf/T = get_turf(src)
	if(scale > 0.5)
		visible_message(SPAN_ALERT("\The [src] bursts and dissipates!"))
	playsound(T || src, 'sounds/effects/bubbles.ogg', 50, 1)
	release_gas(T)
	qdel(src)

/obj/effect/gas_bubble/proc/push_bubble(push_dir)
	if(QDELETED(src) || !push_dir)
		return
	var/turf/current = get_turf(src)
	var/turf/next = get_step(current, push_dir)
	if(!next || next.density || !istype(next, /turf/simulated))
		pop()
		return
	forceMove(next)
	playsound(next, pick('sounds/effects/bubbles.ogg', 'sounds/effects/bubbles2.ogg'), 50, 1)
	release_gas(next)
	qdel(src)

/obj/effect/gas_bubble/Crossed(atom/movable/AM)
	. = ..()
	if(!AM || !isturf(loc))
		return
	if(!AM.density && !istype(AM, /obj/effect/gas_bubble))
		return
	if(prob(30))
		return
	var/push_dir = AM.dir
	if(prob(40))
		push_dir = turn(push_dir, pick(90, -90))
	push_bubble(push_dir)

/obj/effect/gas_bubble/attack_hand(mob/user)
	pop()
	return TRUE

/obj/effect/gas_bubble/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/device/scanner/gas))
		return ..()
	pop()
	return TRUE

/obj/structure/gas_bubble_vent
	name = "gas vent"
	desc = "A natural-looking rock formation belching bubbles of gas from deep below."
	icon = 'icons/atmos/vent_pump.dmi'
	icon_state = "map_vent"
	anchored = TRUE
	density = FALSE
	var/amount = 30
	var/variance = 10
	var/gas_temperature = T20C
	var/spawn_chance = 25
	var/active = TRUE
	var/list/gas_weights = list(GAS_OXYGEN = 1)

/obj/structure/gas_bubble_vent/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/gas_bubble_vent/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/gas_bubble_vent/examine(mob/user, distance)
	. = ..()
	if(distance > 2)
		return
	. += SPAN_NOTICE("It is [active ? "actively belching gas" : "dormant"].")

/obj/structure/gas_bubble_vent/Process()
	if(!active || !prob(spawn_chance))
		return
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/total_weight = 0
	for(var/gas_id in gas_weights)
		total_weight += max(0, gas_weights[gas_id])
	if(total_weight <= 0)
		return
	var/total_amount = max(0, amount + rand(-variance, variance))
	if(total_amount <= 0)
		return
	var/datum/gas_mixture/gas_mix = new /datum/gas_mixture(500, gas_temperature)
	for(var/gas_id in gas_weights)
		var/weight = max(0, gas_weights[gas_id])
		if(weight > 0)
			gas_mix.gas[gas_id] = total_amount * weight / total_weight
	gas_mix.update_values()
	new /obj/effect/gas_bubble(T, gas_mix)

/obj/structure/gas_bubble_vent/phoron
	name = "phoron vent"
	gas_weights = list(GAS_PHORON = 1)

/obj/structure/gas_bubble_vent/oxygen
	name = "oxygen vent"
	gas_weights = list(GAS_OXYGEN = 1)

/obj/structure/gas_bubble_vent/nitrous_oxide
	name = "nitrous oxide vent"
	gas_weights = list(GAS_N2O = 1)

/obj/structure/gas_bubble_vent/methane
	name = "methane vent"
	gas_weights = list(GAS_METHANE = 1)

/obj/structure/gas_bubble_vent/chlorine
	name = "chlorine vent"
	gas_weights = list(GAS_CHLORINE = 1)
