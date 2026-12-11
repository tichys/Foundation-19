// Lightweight native weather. Applies ambient sound + flavour to players on
// "outside" turfs of a given z-level. Admin-controlled via Set Weather.
// Phases: approaching -> active -> clearing -> gone.

#define WEATHER_PHASE_APPROACHING 1
#define WEATHER_PHASE_ACTIVE 2
#define WEATHER_PHASE_CLEARING 3

/turf/proc/is_outside()
	if(istype(src, /turf/space))
		return TRUE
	var/turf/above = GetAbove(src)
	if(!above)
		return TRUE
	if(istype(above, /turf/space))
		return TRUE
	if(istype(above, /turf/simulated/open))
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

/datum/weather/proc/mob_effect(mob/living/M)
	return

/datum/weather/proc/announce(list/mobs, message)
	for(var/mob/living/M in mobs)
		to_chat(M, SPAN_NOTICE(message))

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
	for(var/mob/living/M in mobs)
		mob_effect(M)

/datum/weather/rain
	name = "Rain"
	icon_state = "rain"
	ambient_sound = 'sounds/effects/weather/rain.ogg'
	lightning = TRUE

/datum/weather/rain/mob_effect(mob/living/M)
	if(prob(3) && ishuman(M))
		to_chat(M, SPAN_NOTICE("Rain patters against you."))
		M.bodytemperature = max(M.bodytemperature - 0.5, T0C)

/datum/weather/snow
	name = "Snow"
	icon_state = "snowfall_med"
	ambient_sound = 'sounds/effects/weather/snow.ogg'

/datum/weather/snow/mob_effect(mob/living/M)
	if(prob(3) && ishuman(M))
		to_chat(M, SPAN_NOTICE("Snowflakes settle on you and melt."))
		M.bodytemperature = max(M.bodytemperature - 1, T0C)

/datum/weather/ash
	name = "Ashfall"
	icon_state = "ashfall_light"

/datum/weather/ash/mob_effect(mob/living/M)
	if(prob(3))
		to_chat(M, SPAN_WARNING("Ash drifts down around you, stinging your eyes."))

/datum/weather/sandstorm
	name = "Sandstorm"
	icon_state = "sandstorm"
	ambient_sound = 'sounds/effects/weather/sandstorm.ogg'

/datum/weather/sandstorm/mob_effect(mob/living/M)
	if(prob(5))
		to_chat(M, SPAN_WARNING("Sand whips around you, making it hard to see."))

SUBSYSTEM_DEF(weather)
	name = "Weather"
	wait = 3 SECONDS
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY

	var/list/datum/weather/active = list()

/datum/controller/subsystem/weather/Initialize()
	return ..()

/datum/controller/subsystem/weather/fire()
	for(var/z_key in active.Copy())
		var/datum/weather/W = active[z_key]
		if(!W)
			active -= z_key
			continue
		var/list/z_mobs = list()
		var/list/out_mobs = list()
		for(var/mob/living/M in GLOB.player_list)
			if(!M.client || M.z != W.z)
				continue
			z_mobs += M
			var/turf/T = get_turf(M)
			if(T && T.is_outside())
				out_mobs += M
		W.process_phase(z_mobs)
		if(W.phase == WEATHER_PHASE_ACTIVE || W.phase == WEATHER_PHASE_CLEARING)
			W.tick(out_mobs)
		if(W.expired)
			active -= z_key

/datum/controller/subsystem/weather/proc/set_weather(z_level, weather_type, duration_minutes = 0)
	active -= z_level
	if(weather_type == "Clear")
		return TRUE
	var/datum/weather/W
	switch(weather_type)
		if("Rain")
			W = new /datum/weather/rain
		if("Snow")
			W = new /datum/weather/snow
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
	active[z_level] = W
	return TRUE

/client/proc/set_weather_verb()
	set category = "Admin"
	set name = "Set Weather"
	if(!check_rights(R_ADMIN))
		return
	var/z_level = input(src, "Z level (1-[world.maxz]):", "Set Weather") as null|num
	if(!z_level)
		return
	var/weather_type = input(src, "Weather:", "Set Weather") as null|anything in list("Clear", "Rain", "Snow", "Ashfall", "Sandstorm")
	if(!weather_type)
		return
	var/duration = input(src, "Duration in minutes (0 = indefinite):", "Set Weather", 0) as null|num
	SSweather.set_weather(z_level, weather_type, duration)
	to_chat(mob, SPAN_NOTICE("Weather on z[z_level] set to [weather_type]."))

#undef WEATHER_PHASE_APPROACHING
#undef WEATHER_PHASE_ACTIVE
#undef WEATHER_PHASE_CLEARING
