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

/datum/weather
	var/name = "weather"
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
	var/wind_strength = WEATHER_WIND_CALM
	var/dread_per_tick = 0
	var/particle_type = null

/datum/weather/proc/is_active()
	return phase == WEATHER_PHASE_ACTIVE

/datum/weather/proc/ambient_dread()
	if(phase == WEATHER_PHASE_ACTIVE)
		return dread_per_tick
	return 0

/datum/weather/proc/mob_effect(mob/living/M)
	return

/datum/weather/proc/announce(list/mobs, message)
	for(var/mob/living/M in mobs)
		to_chat(M, SPAN_NOTICE(message))

/datum/weather/proc/wind_gust(list/mobs)
	if(wind_strength <= WEATHER_WIND_CALM || !mobs.len)
		return
	var/gust_chance = wind_strength * 3
	var/push_dir = pick(NORTH, SOUTH, EAST, WEST)
	for(var/mob/living/M in mobs)
		if(M.stat == DEAD || M.buckled || M.anchored || M.incapacitated())
			continue
		if(!prob(gust_chance))
			continue
		var/turf/current = get_turf(M)
		if(!current)
			continue
		var/turf/next = get_step(current, push_dir)
		if(!next || next.density || istype(next, /turf/space) || istype(next, /turf/simulated/open))
			continue
		M.Move(next)
		if(prob(20))
			to_chat(M, SPAN_WARNING("The wind shoves you off balance."))

/datum/weather/proc/process_phase(list/mobs)
	switch(phase)
		if(WEATHER_PHASE_APPROACHING)
			if(!warned)
				warned = TRUE
				announce(mobs, "The sky darkens as [name] approaches...")
			if(phase_end && world.time >= phase_end)
				phase = WEATHER_PHASE_ACTIVE
				phase_end = active_duration ? world.time + active_duration : 0
				announce(mobs, "[name] begins.")
		if(WEATHER_PHASE_ACTIVE)
			if(phase_end && world.time >= phase_end)
				phase = WEATHER_PHASE_CLEARING
				phase_end = world.time + 15 SECONDS
				announce(mobs, "[name] begins to let up...")
		if(WEATHER_PHASE_CLEARING)
			if(world.time >= phase_end)
				expired = TRUE

/datum/weather/proc/tick(list/mobs)
	if(ambient_sound && world.time > last_ambient)
		last_ambient = world.time + 8 SECONDS
		for(var/mob/living/M in mobs)
			playsound(get_turf(M), ambient_sound, 40, TRUE)
	if(lightning && mobs.len && prob(8))
		for(var/mob/living/M in mobs)
			playsound(get_turf(M), 'sounds/effects/weather/thunder.ogg', 60, TRUE)
			to_chat(M, SPAN_WARNING("A flash of lightning splits the sky!"))
	wind_gust(mobs)
	for(var/mob/living/M in mobs)
		mob_effect(M)

/datum/weather/rain
	name = "Rain"
	icon_state = "rain"
	ambient_sound = 'sounds/effects/weather/rain.ogg'
	lightning = TRUE
	wind_strength = WEATHER_WIND_LIGHT
	dread_per_tick = 0.05
	particle_type = /particles/weather/rain

/datum/weather/rain/mob_effect(mob/living/M)
	if(prob(3) && ishuman(M))
		to_chat(M, SPAN_NOTICE("Rain patters against you."))
		M.bodytemperature = max(M.bodytemperature - 0.5, T0C)

/datum/weather/storm
	name = "Storm"
	icon_state = "rain"
	ambient_sound = 'sounds/effects/weather/rain_heavy.ogg'
	lightning = TRUE
	wind_strength = WEATHER_WIND_STRONG
	dread_per_tick = 0.15
	particle_type = /particles/weather/storm

/datum/weather/storm/mob_effect(mob/living/M)
	if(prob(6) && ishuman(M))
		to_chat(M, SPAN_WARNING("Sheets of rain lash at you."))
		M.bodytemperature = max(M.bodytemperature - 1, T0C)

/datum/weather/snow
	name = "Snow"
	icon_state = "snowfall_med"
	ambient_sound = 'sounds/effects/weather/snow.ogg'
	wind_strength = WEATHER_WIND_LIGHT
	dread_per_tick = 0.05
	particle_type = /particles/weather/snow

/datum/weather/snow/mob_effect(mob/living/M)
	if(prob(3) && ishuman(M))
		to_chat(M, SPAN_NOTICE("Snowflakes settle on you and melt."))
		M.bodytemperature = max(M.bodytemperature - 1, T0C)

/datum/weather/blizzard
	name = "Blizzard"
	icon_state = "snowfall_med"
	ambient_sound = 'sounds/effects/weather/snow.ogg'
	wind_strength = WEATHER_WIND_SEVERE
	dread_per_tick = 0.2
	particle_type = /particles/weather/blizzard

/datum/weather/blizzard/mob_effect(mob/living/M)
	if(prob(5) && ishuman(M))
		to_chat(M, SPAN_WARNING("Biting wind and snow claw at your face."))
		M.bodytemperature = max(M.bodytemperature - 1.5, T0C)

/datum/weather/ash
	name = "Ashfall"
	icon_state = "ashfall_light"
	wind_strength = WEATHER_WIND_CALM
	dread_per_tick = 0.15
	particle_type = /particles/weather/ash

/datum/weather/ash/mob_effect(mob/living/M)
	if(prob(3))
		to_chat(M, SPAN_WARNING("Ash drifts down around you, stinging your eyes."))

/datum/weather/sandstorm
	name = "Sandstorm"
	icon_state = "sandstorm"
	ambient_sound = 'sounds/effects/weather/sandstorm.ogg'
	wind_strength = WEATHER_WIND_STRONG
	dread_per_tick = 0.15
	particle_type = /particles/weather/sand

/datum/weather/sandstorm/mob_effect(mob/living/M)
	if(prob(5))
		to_chat(M, SPAN_WARNING("Sand whips around you, making it hard to see."))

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

SUBSYSTEM_DEF(weather)
	name = "Weather"
	wait = 3 SECONDS
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY

	var/list/datum/weather/active = list()

/datum/controller/subsystem/weather/Initialize()
	return ..()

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

/datum/controller/subsystem/weather/fire()
	for(var/z_key in active.Copy())
		var/datum/weather/W = active[z_key]
		if(!W)
			continue
		var/list/z_mobs = list()
		var/list/out_mobs = list()
		for(var/mob/living/M in GLOB.player_list)
			if(!M.client || M.z > W.z)
				continue
			if(M.z == W.z)
				z_mobs += M
			var/turf/T = get_turf(M)
			if(T && T.is_outside())
				out_mobs += M
		W.process_phase(z_mobs)
		if(W.phase == WEATHER_PHASE_ACTIVE || W.phase == WEATHER_PHASE_CLEARING)
			W.tick(out_mobs)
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
		var/want_type = null
		if(W && W.particle_type)
			var/turf/MT = get_turf(M)
			if(MT && MT.is_outside())
				want_type = W.particle_type
		if(want_type)
			if(!M.particles || !istype(M.particles, want_type))
				M.particles = new want_type()
		else if(istype(M.particles, /particles/weather))
			M.particles = null

/datum/controller/subsystem/weather/proc/set_weather(z_level, weather_type, duration_minutes = 0)
	if(weather_type == "Clear")
		active.Remove("[z_level]")
		return TRUE
	var/datum/weather/W
	switch(weather_type)
		if("Rain")
			W = new /datum/weather/rain
		if("Storm")
			W = new /datum/weather/storm
		if("Snow")
			W = new /datum/weather/snow
		if("Blizzard")
			W = new /datum/weather/blizzard
		if("Ashfall")
			W = new /datum/weather/ash
		if("Sandstorm")
			W = new /datum/weather/sandstorm
	if(!W)
		return FALSE
	W.z = z_level
	W.phase = WEATHER_PHASE_APPROACHING
	W.phase_end = world.time + 30 SECONDS
	W.active_duration = duration_minutes > 0 ? duration_minutes MINUTES : 0
	active["[z_level]"] = W
	return TRUE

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
	var/weather_type = input(src, "Weather:", "Set Weather") as null|anything in list("Clear", "Rain", "Storm", "Snow", "Blizzard", "Ashfall", "Sandstorm")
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
