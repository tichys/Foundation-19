#define WEATHER_PHASE_APPROACHING 1
#define WEATHER_PHASE_ACTIVE 2
#define WEATHER_PHASE_CLEARING 3

#define WEATHER_WIND_CALM 0
#define WEATHER_WIND_LIGHT 1
#define WEATHER_WIND_STRONG 2
#define WEATHER_WIND_SEVERE 3

/turf/proc/is_outside()
	if(istype(src, /turf/space))
		return TRUE
	if(istype(src, /turf/simulated/floor/exoplanet))
		return TRUE
	var/area/room = get_area(src)
	if(istype(room, /area/site53/surface/surface))
		return TRUE
	return FALSE

/mob/living/proc/get_weather_protection()
	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		if(H.head)
			return H.head
	return null

/datum/weather
	var/name = "weather"
	var/state_key = "weather"
	var/z = 1
	var/icon_state = "rain"
	var/ambient_sound
	var/phase = WEATHER_PHASE_ACTIVE
	var/phase_end = 0
	var/active_duration = 0
	var/expired = FALSE
	var/warned = FALSE
	var/lightning = FALSE
	var/last_ambient = 0
	var/wind_direction = 0
	var/wind_strength = WEATHER_WIND_CALM
	var/base_wind_strength = WEATHER_WIND_CALM
	var/next_wind_change = 0
	var/dread_per_tick = 0
	var/particle_type = null
	var/temperature_change = 0
	var/list/transitions = list()
	var/min_time = 2 MINUTES
	var/max_time = 6 MINUTES
	var/next_transition = 0
	var/list/cosmetic_messages = list()
	var/list/roof_messages = list()
	var/list/protected_messages = list()
	var/roof_message_chance = 2
	var/protected_message_chance = 3

/datum/weather/New()
	base_wind_strength = wind_strength
	wind_direction = pick(NORTH, SOUTH, EAST, WEST)
	next_wind_change = world.time + rand(20, 45) SECONDS

/datum/weather/proc/is_active()
	return phase == WEATHER_PHASE_ACTIVE

/datum/weather/proc/ambient_dread()
	if(phase == WEATHER_PHASE_ACTIVE)
		return dread_per_tick
	return 0

/datum/weather/proc/mob_effect(mob/living/M)
	if(temperature_change && ishuman(M))
		M.bodytemperature = max(M.bodytemperature + temperature_change, T0C)

/datum/weather/proc/announce(list/mobs, message)
	for(var/mob/living/M in mobs)
		to_chat(M, SPAN_NOTICE(message))

/datum/weather/proc/handle_wind(list/mobs)
	if(wind_strength <= WEATHER_WIND_CALM)
		return
	if(world.time < next_wind_change)
		return
	next_wind_change = world.time + rand(20, 45) SECONDS
	wind_direction = pick(NORTH, SOUTH, EAST, WEST)
	var/new_strength = clamp(base_wind_strength + pick(-1, 0, 0, 1), WEATHER_WIND_LIGHT, WEATHER_WIND_SEVERE)
	var/changed = new_strength != wind_strength
	wind_strength = new_strength
	if(changed)
		for(var/mob/living/M in mobs)
			if(prob(35))
				to_chat(M, SPAN_NOTICE("The wind shifts, now blowing toward the [dir2text(wind_direction)]."))

/datum/weather/proc/wind_gust(list/mobs)
	if(wind_strength <= WEATHER_WIND_CALM || !mobs.len)
		return
	if(!wind_direction)
		wind_direction = pick(NORTH, SOUTH, EAST, WEST)
	var/gust_chance = wind_strength * 3
	for(var/mob/living/M in mobs)
		if(M.stat == DEAD || M.buckled || M.anchored || M.incapacitated())
			continue
		if(!prob(gust_chance))
			continue
		var/turf/current = get_turf(M)
		if(!current)
			continue
		var/turf/next = get_step(current, wind_direction)
		if(!next || next.density || istype(next, /turf/space) || istype(next, /turf/simulated/open))
			continue
		M.Move(next)
		if(prob(20))
			to_chat(M, SPAN_WARNING("The wind shoves you off balance."))

/datum/weather/proc/pick_transition()
	if(!length(transitions))
		return null
	var/list/valid = list()
	for(var/state_type in transitions)
		var/weight = transitions[state_type]
		if(weight > 0 && SSweather.weather_state_supported(z, state_type))
			valid[state_type] = weight
	if(!length(valid))
		return null
	return pickweight(valid)

/datum/weather/proc/process_phase(list/mobs)
	switch(phase)
		if(WEATHER_PHASE_APPROACHING)
			if(!warned)
				warned = TRUE
				announce(mobs, "The sky darkens as [name] approaches...")
			if(phase_end && world.time >= phase_end)
				phase = WEATHER_PHASE_ACTIVE
				phase_end = active_duration ? world.time + active_duration : 0
				next_transition = length(transitions) ? world.time + rand(min_time, max_time) : 0
				announce(mobs, "[name] begins.")
		if(WEATHER_PHASE_ACTIVE)
			if(phase_end && world.time >= phase_end)
				phase = WEATHER_PHASE_CLEARING
				phase_end = world.time + 15 SECONDS
				announce(mobs, "[name] begins to let up...")
		if(WEATHER_PHASE_CLEARING)
			if(world.time >= phase_end)
				expired = TRUE

/datum/weather/proc/send_roof_messages(list/mobs)
	if(!length(roof_messages) || !length(mobs))
		return
	for(var/mob/living/M in mobs)
		if(prob(roof_message_chance))
			to_chat(M, pick(roof_messages))

/datum/weather/proc/tick(list/mobs)
	if(ambient_sound && world.time > last_ambient)
		last_ambient = world.time + 8 SECONDS
		for(var/mob/living/M in mobs)
			playsound(get_turf(M), ambient_sound, 40, TRUE)
	if(lightning && mobs.len && prob(8))
		for(var/mob/living/M in mobs)
			playsound(get_turf(M), 'sounds/effects/weather/thunder.ogg', 60, TRUE)
			to_chat(M, SPAN_WARNING("A flash of lightning splits the sky!"))
	handle_wind(mobs)
	wind_gust(mobs)
	for(var/mob/living/M in mobs)
		var/obj/item/protection = M.get_weather_protection()
		if(protection)
			if(length(protected_messages) && prob(protected_message_chance))
				to_chat(M, SPAN_NOTICE(replacetext(pick(protected_messages), "$ITEM$", "your [protection.name]")))
			continue
		mob_effect(M)

/datum/weather/rain
	name = "Rain"
	state_key = "rain"
	icon_state = "rain"
	ambient_sound = 'sounds/effects/weather/rain.ogg'
	lightning = TRUE
	wind_strength = WEATHER_WIND_LIGHT
	dread_per_tick = 0.05
	particle_type = /particles/weather/rain
	temperature_change = -0.5
	transitions = list(/datum/weather/storm = 100)
	cosmetic_messages = list("Raindrops patter against you.")
	protected_messages = list("Raindrops patter against $ITEM$.")
	roof_messages = list("Rain patters against the roof.", "Rain drums softly on the roof above.")

/datum/weather/rain/mob_effect(mob/living/M)
	..()
	if(prob(3) && ishuman(M))
		to_chat(M, SPAN_NOTICE("Rain patters against you."))

/datum/weather/storm
	name = "Storm"
	state_key = "storm"
	icon_state = "rain"
	ambient_sound = 'sounds/effects/weather/rain_heavy.ogg'
	lightning = TRUE
	wind_strength = WEATHER_WIND_STRONG
	dread_per_tick = 0.15
	particle_type = /particles/weather/storm
	temperature_change = -1
	transitions = list(/datum/weather/rain = 100, /datum/weather/hail = 60)
	cosmetic_messages = list("Sheets of rain lash at you.", "Torrential rain thunders down around you.")
	protected_messages = list("Torrential rain thunders against $ITEM$.")
	roof_messages = list("Torrential rain thunders against the roof.", "Heavy rain drums against the exterior walls.")

/datum/weather/storm/mob_effect(mob/living/M)
	..()
	if(prob(6) && ishuman(M))
		to_chat(M, SPAN_WARNING("Sheets of rain lash at you."))

/datum/weather/hail
	name = "Hail"
	state_key = "hail"
	icon_state = "rain"
	ambient_sound = 'sounds/effects/weather/rain_heavy.ogg'
	wind_strength = WEATHER_WIND_STRONG
	dread_per_tick = 0.18
	particle_type = /particles/weather/hail
	temperature_change = -1
	transitions = list(/datum/weather/storm = 100)
	cosmetic_messages = list("Hail patters around you.", "Ice pellets bounce off the ground.")
	protected_messages = list("Hail patters against $ITEM$.")
	roof_messages = list("Hail clatters loudly on the roof.", "Ice hammers against the roof.")

/datum/weather/hail/mob_effect(mob/living/M)
	..()
	if(ishuman(M) && prob(8))
		M.adjustBruteLoss(rand(1, 2))
		to_chat(M, SPAN_DANGER("Hailstones pelt you!"))
	else if(prob(4))
		to_chat(M, SPAN_WARNING("Hailstones bounce around you."))

/datum/weather/snow
	name = "Snow"
	state_key = "snow"
	icon_state = "snowfall_med"
	ambient_sound = 'sounds/effects/weather/snow.ogg'
	wind_strength = WEATHER_WIND_LIGHT
	dread_per_tick = 0.05
	particle_type = /particles/weather/snow
	temperature_change = -1
	transitions = list(/datum/weather/blizzard = 80)
	cosmetic_messages = list("Snowflakes settle on you and melt.", "Flakes of snow drift gently past.")
	protected_messages = list("Snowflakes collect atop $ITEM$.")
	roof_messages = list("Wind moans softly around the structure.", "Snow taps lightly against the windows.")

/datum/weather/snow/mob_effect(mob/living/M)
	..()
	if(prob(3) && ishuman(M))
		to_chat(M, SPAN_NOTICE("Snowflakes settle on you and melt."))

/datum/weather/blizzard
	name = "Blizzard"
	state_key = "blizzard"
	icon_state = "snowfall_med"
	ambient_sound = 'sounds/effects/weather/snow.ogg'
	wind_strength = WEATHER_WIND_SEVERE
	dread_per_tick = 0.2
	particle_type = /particles/weather/blizzard
	temperature_change = -1.5
	transitions = list(/datum/weather/snow = 100)
	cosmetic_messages = list("Biting wind and snow claw at your face.", "Gusting snow obscures your vision.")
	protected_messages = list("Howling snow blasts against $ITEM$.")
	roof_messages = list("The wind howls around the structure.", "Snow lashes against the exterior walls.")

/datum/weather/blizzard/mob_effect(mob/living/M)
	..()
	if(prob(5) && ishuman(M))
		to_chat(M, SPAN_WARNING("Biting wind and snow claw at your face."))

/datum/weather/ash
	name = "Ashfall"
	state_key = "ash"
	icon_state = "ashfall_light"
	wind_strength = WEATHER_WIND_CALM
	dread_per_tick = 0.15
	particle_type = /particles/weather/ash
	cosmetic_messages = list("Ash drifts down around you, stinging your eyes.", "Drifts of ash fall from the sky.")
	protected_messages = list("Ash collects atop $ITEM$.")
	roof_messages = list("Ash settles quietly on the roof.", "Fine ash dusts the windows.")

/datum/weather/ash/mob_effect(mob/living/M)
	if(prob(3))
		to_chat(M, SPAN_WARNING("Ash drifts down around you, stinging your eyes."))

/datum/weather/sandfall
	name = "Sandfall"
	state_key = "sandfall"
	icon_state = "sandstorm"
	wind_strength = WEATHER_WIND_LIGHT
	dread_per_tick = 0.08
	particle_type = /particles/weather/sandfall
	transitions = list(/datum/weather/sandstorm = 100)
	cosmetic_messages = list("Scattered gusts of sand fall from the sky.", "Fine sand hisses across the ground.")
	protected_messages = list("Sand patters against $ITEM$.")
	roof_messages = list("Sand hisses softly against the exterior walls.", "Wind-driven sand taps at the windows.")

/datum/weather/sandfall/mob_effect(mob/living/M)
	if(prob(3))
		to_chat(M, SPAN_WARNING("Sand whips around you."))

/datum/weather/sandstorm
	name = "Sandstorm"
	state_key = "sandstorm"
	icon_state = "sandstorm"
	ambient_sound = 'sounds/effects/weather/sandstorm.ogg'
	wind_strength = WEATHER_WIND_STRONG
	dread_per_tick = 0.15
	particle_type = /particles/weather/sand
	transitions = list(/datum/weather/sandfall = 100)
	cosmetic_messages = list("Sand whips around you, making it hard to see.", "The wind howls around you.", "Swirling sand obscures your vision.")
	protected_messages = list("$ITEM$ shields you from the howling sandstorm.")
	roof_messages = list("Sand blasts against the exterior walls.", "The wind-driven sand roars outside.")

/datum/weather/sandstorm/mob_effect(mob/living/M)
	..()
	if(prob(5))
		to_chat(M, SPAN_WARNING("Sand whips around you, making it hard to see."))
	if(ishuman(M) && prob(4))
		M.adjustBruteLoss(1)
		to_chat(M, SPAN_DANGER("A gust of stinging sand blasts your skin!"))

/particles/weather
	icon = 'icons/effects/particles.dmi'
	icon_state = "dot"
	width = 512
	height = 512
	count = 220
	spawning = 4
	lifespan = 55
	fade = 20
	fadein = 10
	friction = 0.4
	position = generator("box", list(-256, 256, 0), list(256, -256, 40))

/particles/weather/snow
	color = "#ffffff"
	gravity = list(0.05, -0.25)
	drift = generator("sphere", 0, 1.2)

/particles/weather/blizzard
	color = "#eaf4ff"
	count = 420
	spawning = 10
	gravity = list(0.4, -0.6)
	drift = generator("sphere", 0, 3)

/particles/weather/rain
	color = "#a9c7ff"
	gravity = list(0, -2)
	drift = generator("sphere", 0, 0.3)
	count = 300
	spawning = 8

/particles/weather/storm
	color = "#8fb6ff"
	gravity = list(0.15, -3)
	drift = generator("sphere", 0, 0.6)
	count = 450
	spawning = 12

/particles/weather/hail
	color = "#e8f4ff"
	gravity = list(0.1, -4)
	drift = generator("sphere", 0, 0.4)
	count = 380
	spawning = 14

/particles/weather/ash
	color = "#8a8a8a"
	gravity = list(0.05, -0.15)
	drift = generator("sphere", 0, 0.8)

/particles/weather/sand
	color = "#d8c58a"
	gravity = list(0.6, -0.2)
	drift = generator("sphere", 0, 2)
	count = 380
	spawning = 10

/particles/weather/sandfall
	color = "#d8c58a"
	gravity = list(0.35, -0.3)
	drift = generator("sphere", 0, 1.2)
	count = 220
	spawning = 6

SUBSYSTEM_DEF(weather)
	name = "Weather"
	wait = 3 SECONDS
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY

	var/list/datum/weather/active = list()
	var/list/weather_markers = list()

/datum/controller/subsystem/weather/Initialize()
	return ..()

/obj/effect/weather_marker
	name = "weather marker"
	desc = "A map marker that defines exterior weather on its z-level."
	icon = 'icons/effects/effects.dmi'
	icon_state = "nothing"
	invisibility = 101
	anchored = TRUE
	var/weather_type = /datum/weather/rain
	var/has_water_weather = FALSE
	var/has_icy_weather = FALSE
	var/autostart = FALSE
	var/duration_minutes = 0

/obj/effect/weather_marker/Initialize()
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/effect/weather_marker/LateInitialize()
	. = ..()
	if(SSweather)
		SSweather.register_weather_marker(src)

/obj/effect/weather_marker/Destroy()
	if(SSweather)
		SSweather.weather_markers -= src
	return ..()

/datum/movespeed_modifier/weather_wind
	variable = TRUE

/datum/controller/subsystem/weather/proc/get_weather_for_z(z_level)
	return active["[z_level]"]

/datum/controller/subsystem/weather/proc/get_weather_for_column(z_level)
	var/datum/weather/best = null
	var/best_z = 0
	for(var/z_key in active)
		var/zn = text2num("[z_key]")
		var/datum/weather/W = active[z_key]
		if(!W || !zn)
			continue
		if(zn >= z_level && (!best || zn < best_z))
			best = W
			best_z = zn
	return best

/datum/controller/subsystem/weather/proc/register_weather_marker(obj/effect/weather_marker/marker)
	weather_markers |= marker
	if(marker.autostart && ispath(marker.weather_type, /datum/weather))
		start_weather(marker.z, marker.weather_type, marker.duration_minutes)

/datum/controller/subsystem/weather/proc/weather_state_supported(z_level, state_type)
	if(!ispath(state_type, /datum/weather))
		return FALSE
	var/found_marker = FALSE
	var/allow_water = FALSE
	var/allow_ice = FALSE
	for(var/obj/effect/weather_marker/M in weather_markers)
		if(M.z != z_level)
			continue
		found_marker = TRUE
		if(M.has_water_weather)
			allow_water = TRUE
		if(M.has_icy_weather)
			allow_ice = TRUE
	if(!found_marker)
		return TRUE
	if(state_type in list(/datum/weather/rain, /datum/weather/storm))
		return allow_water
	if(state_type in list(/datum/weather/snow, /datum/weather/blizzard, /datum/weather/hail))
		return allow_ice
	return TRUE

/datum/controller/subsystem/weather/proc/start_weather(z_level, state_type, duration_minutes = 0)
	if(!ispath(state_type, /datum/weather))
		return null
	var/datum/weather/W = new state_type
	W.z = z_level
	W.phase = WEATHER_PHASE_APPROACHING
	W.phase_end = world.time + 30 SECONDS
	W.active_duration = duration_minutes > 0 ? duration_minutes MINUTES : 0
	active["[z_level]"] = W
	return W

/datum/controller/subsystem/weather/proc/transition_weather(z_key, datum/weather/old, new_type)
	if(!ispath(new_type, /datum/weather) || !old)
		return null
	var/datum/weather/NW = new new_type
	NW.z = old.z
	NW.phase = WEATHER_PHASE_ACTIVE
	NW.warned = TRUE
	NW.last_ambient = old.last_ambient
	NW.wind_direction = old.wind_direction
	if(old.phase_end)
		var/remaining = max(0, old.phase_end - world.time)
		NW.active_duration = remaining
		NW.phase_end = old.phase_end
	else
		NW.active_duration = 0
		NW.phase_end = 0
	NW.next_transition = length(NW.transitions) ? world.time + rand(NW.min_time, NW.max_time) : 0
	active[z_key] = NW
	return NW

/datum/controller/subsystem/weather/fire()
	for(var/z_key in active.Copy())
		var/datum/weather/W = active[z_key]
		if(!W)
			continue
		var/list/z_mobs = list()
		var/list/out_mobs = list()
		var/list/roof_mobs = list()
		for(var/mob/living/M in GLOB.player_list)
			if(!M.client || M.z > W.z)
				continue
			if(M.z == W.z)
				z_mobs += M
			var/turf/T = get_turf(M)
			if(T && T.is_outside())
				out_mobs += M
			else if(M.z == W.z)
				roof_mobs += M
		W.process_phase(z_mobs)
		if(W.phase == WEATHER_PHASE_ACTIVE && W.next_transition && world.time >= W.next_transition)
			var/new_type = W.pick_transition()
			if(new_type)
				var/datum/weather/NW = transition_weather(z_key, W, new_type)
				if(NW)
					NW.announce(z_mobs, "The [W.name] shifts into [NW.name].")
					W = NW
		if(W.phase == WEATHER_PHASE_ACTIVE || W.phase == WEATHER_PHASE_CLEARING)
			W.tick(out_mobs)
			W.send_roof_messages(roof_mobs)
		if(W.expired)
			if(z_mobs.len)
				W.announce(z_mobs, "[W.name] has passed.")
			active.Remove(z_key)
	reconcile_particles()

/datum/controller/subsystem/weather/proc/reconcile_particles()
	for(var/mob/living/M in GLOB.player_list)
		if(!M.client)
			continue
		var/datum/weather/W = get_weather_for_column(M.z)
		var/turf/MT = get_turf(M)
		var/is_out = W && MT && MT.is_outside()
		var/want_type = null
		if(is_out && W.particle_type)
			want_type = W.particle_type
		if(want_type)
			if(!M.particles || !istype(M.particles, want_type))
				M.particles = new want_type()
		else if(istype(M.particles, /particles/weather))
			M.particles = null
		if(is_out && W && W.wind_strength >= WEATHER_WIND_STRONG)
			M.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/weather_wind, TRUE, W.wind_strength >= WEATHER_WIND_SEVERE ? 0.35 : 0.2)
		else
			M.remove_movespeed_modifier(/datum/movespeed_modifier/weather_wind)

/datum/controller/subsystem/weather/proc/get_weather_type(weather_name)
	switch(weather_name)
		if("Rain")
			return /datum/weather/rain
		if("Storm")
			return /datum/weather/storm
		if("Hail")
			return /datum/weather/hail
		if("Snow")
			return /datum/weather/snow
		if("Blizzard")
			return /datum/weather/blizzard
		if("Ashfall")
			return /datum/weather/ash
		if("Sandfall")
			return /datum/weather/sandfall
		if("Sandstorm")
			return /datum/weather/sandstorm
	return null

/datum/controller/subsystem/weather/proc/set_weather(z_level, weather_type, duration_minutes = 0)
	if(weather_type == "Clear")
		active.Remove("[z_level]")
		return TRUE
	var/state_type = get_weather_type(weather_type)
	if(!state_type)
		return FALSE
	return start_weather(z_level, state_type, duration_minutes) ? TRUE : FALSE

/datum/controller/subsystem/weather/proc/describe_active()
	if(!active.len)
		return "no active weather"
	var/list/parts = list()
	for(var/z_key in active)
		var/datum/weather/W = active[z_key]
		if(W)
			parts += "z[z_key]: [W.name] (phase [W.phase])"
	return parts.Join(", ")

/client/proc/set_weather_verb()
	set category = "Admin"
	set name = "Set Weather"
	if(!check_rights(R_ADMIN))
		return
	var/z_level = input(src, "Z level (1-[world.maxz]):", "Set Weather", mob ? mob.z : 1) as null|num
	if(!z_level)
		return
	var/weather_type = input(src, "Weather:", "Set Weather") as null|anything in list("Clear", "Rain", "Storm", "Hail", "Snow", "Blizzard", "Ashfall", "Sandfall", "Sandstorm")
	if(!weather_type)
		return
	var/duration = input(src, "Duration in minutes (0 = indefinite):", "Set Weather", 0) as null|num
	SSweather.set_weather(z_level, weather_type, duration)
	var/here = mob ? mob.z : 0
	var/turf/T = mob ? get_turf(mob) : null
	var/clients = 0
	for(var/mob/living/M in GLOB.player_list)
		if(M.client && M.z == z_level)
			clients++
	to_chat(mob, SPAN_NOTICE("Weather on z[z_level] set to [weather_type]. You are on z[here]; [clients] client(s) on z[z_level]; your turf outside: [T ? (T.is_outside() ? "yes" : "no") : "n/a"]."))

/client/proc/weather_status_verb()
	set category = "Admin"
	set name = "Weather Status"
	if(!check_rights(R_ADMIN))
		return
	var/here = mob ? mob.z : 0
	to_chat(mob, SPAN_NOTICE("Weather status. World maxz [world.maxz]; you are on z[here]. Active: [SSweather.describe_active()]."))

/client/proc/_vis_sprite_bad(icon/I, state, list/cache)
	if(isnull(I))
		return TRUE
	if(!state)
		return FALSE
	var/key = "[I]"
	var/list/states = cache[key]
	if(!states)
		states = icon_states(I)
		cache[key] = states
	return !(state in states)

/client/proc/visual_artifact_scan()
	set category = "Admin"
	set name = "Visual Scan"
	if(!check_rights(R_ADMIN) || !mob)
		return
	to_chat(mob, SPAN_WARNING("Visual scan running for ~12 seconds. Hold Run and move around now."))
	var/list/found = list()
	var/list/cache = list()
	addtimer(CALLBACK(src, PROC_REF(_visual_scan_tick), mob, 40, found, cache), 2)

/client/proc/_visual_scan_tick(mob/M, remaining, list/found, list/cache)
	if(QDELETED(M) || !M.client)
		return
	var/client/C = M.client
	for(var/thing in C.images.Copy())
		if(istype(thing, /image))
			var/image/I = thing
			found["img [I.icon] [I.icon_state] bad=[_vis_sprite_bad(I.icon, I.icon_state, cache)] plane=[I.plane] a=[I.alpha] loc=[I.loc]"] = 1
		else
			found["img-nonimage [thing]"] = 1
	for(var/thing in C.screen.Copy())
		if(istype(thing, /atom/movable/screen))
			var/atom/movable/screen/S = thing
			if(_vis_sprite_bad(S.icon, S.icon_state, cache))
				found["screen-bad [S.type] icon=[S.icon] state=[S.icon_state] loc=[S.screen_loc]"] = 1
	for(var/ov in M.overlays.Copy())
		if(istype(ov, /image))
			var/image/O = ov
			if(_vis_sprite_bad(O.icon, O.icon_state, cache))
				found["mob-overlay-bad img [O.icon] [O.icon_state]"] = 1
		else if(ismovable(ov))
			var/atom/movable/A = ov
			if(_vis_sprite_bad(A.icon, A.icon_state, cache))
				found["mob-overlay-bad atom [A.type] [A.icon] [A.icon_state]"] = 1
	if(M.particles)
		found["particles [M.particles.type]"] = 1
	for(var/atom/A in view(2, M))
		if(isturf(A))
			continue
		if(A == M)
			continue
		found["A2 [A.type] [A.icon] [A.icon_state] p=[A.plane] l=[A.layer]"] = 1
	for(var/ov in M.overlays)
		if(istype(ov, /image))
			found["MO [ov:icon] [ov:icon_state] p=[ov:plane] l=[ov:layer] a=[ov:alpha]"] = 1
		else if(ismovable(ov))
			found["MOA [ov:type] [ov:icon_state] [ov:icon]"] = 1
	for(var/uc in M.underlays)
		if(istype(uc, /image))
			found["MU [uc:icon] [uc:icon_state] p=[uc:plane]"] = 1
	if(M.vis_contents && length(M.vis_contents))
		for(var/vc in M.vis_contents)
			found["MVC [vc:type]"] = 1
	if(M.filters && length(M.filters))
		for(var/flt in M.filters)
			if(islist(flt) && flt["type"])
				found["MFLT [flt["type"]]"] = 1
	for(var/thing in C.screen)
		found["SC [thing:type] loc=[thing:screen_loc]"] = 1
	var/turf/MT = get_turf(M)
	if(MT)
		for(var/ov in MT.overlays)
			if(istype(ov, /image))
				found["TO [ov:icon] [ov:icon_state] p=[ov:plane]"] = 1
			else if(ismovable(ov))
				found["TOA [ov:type] [ov:icon_state]"] = 1
		for(var/vc in MT.vis_contents)
			found["TVC [vc:type]"] = 1
	for(var/atom/A in view(3, M))
		if(_vis_sprite_bad(A.icon, A.icon_state, cache))
			found["atom-bad [A.type] icon=[A.icon] state=[A.icon_state] loc=[A.loc]"] = 1
		if(istype(A, /obj/effect))
			found["eff [A.type] [A.icon] [A.icon_state] loc=[A.loc]"] = 1
		if(isturf(A) || istype(A, /obj/effect))
			for(var/ov in A.overlays)
				var/ic = ov:icon
				var/st = ov:icon_state
				if(_vis_sprite_bad(ic, st, cache))
					found["overlay-bad [A.type] icon=[ic] state=[st]"] = 1
	if(remaining <= 1)
		var/list/out = list()
		for(var/k in found)
			out += k
		var/txt = out.len ? jointext(out, " || ") : "nothing captured"
		to_chat(M, SPAN_NOTICE("<b>Visual scan result:</b><br>[txt]"))
		log_world("VISUALSCAN [key_name(M)]: [txt]")
		return
	addtimer(CALLBACK(src, PROC_REF(_visual_scan_tick), M, remaining - 1, found, cache), 2)

/client/proc/toggle_vision_cone()
	set category = "Admin"
	set name = "Toggle Vision Cone"
	if(!check_rights(R_ADMIN))
		return
	var/mob/living/carbon/human/H = mob
	if(!istype(H))
		to_chat(mob, SPAN_WARNING("You are not a human type mob."))
		return
	H.usefov = !H.usefov
	H.update_vision_cone()
	to_chat(H, SPAN_NOTICE("Vision cone: [H.usefov ? "on" : "off"]."))

#undef WEATHER_PHASE_APPROACHING
#undef WEATHER_PHASE_ACTIVE
#undef WEATHER_PHASE_CLEARING
#undef WEATHER_WIND_CALM
#undef WEATHER_WIND_LIGHT
#undef WEATHER_WIND_STRONG
#undef WEATHER_WIND_SEVERE
