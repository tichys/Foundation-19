/proc/playsound(atom/source, soundin, vol as num, vary, extrarange as num, falloff, is_global, frequency, is_ambiance = 0, ignore_walls = TRUE, ignore_pressure = FALSE)
	if(isarea(source))
		error("[source] is an area and is trying to make the sound: [soundin]")
		return

	soundin = get_sfx(soundin) // same sound for everyone
	frequency = vary && isnull(frequency) ? get_rand_frequency() : frequency // Same frequency for everybody

	if(isnull(extrarange))
		extrarange = -5
	var/turf/turf_source = get_turf(source)
	if(!turf_source)
		var/atom/loc_check = source
		var/guard = 0
		while(loc_check && loc_check.loc && !isturf(loc_check) && guard < 20)
			loc_check = loc_check.loc
			guard++
		if(istype(loc_check, /turf))
			turf_source = loc_check
	if(!turf_source && !is_global)
		return
	var/maxdistance = (world.view + extrarange) * 2
	var/allow_cross_z = is_global

 	// Looping through the player list has the added bonus of working for mobs inside containers
	var/list/listeners = GLOB.player_list
	if(!ignore_walls) //these sounds don't carry through walls
		if(SSspatial_grid && SSspatial_grid.initialized)
			listeners = listeners & get_hearers_in_view(maxdistance, turf_source)
		else
			listeners = listeners & hearers(maxdistance, turf_source)
		listeners |= get_multiz_hearers(turf_source, maxdistance)

	for(var/P in listeners)
		var/mob/M = P
		if(!M || !M.client || !M.can_hear())
			continue
		if(!is_ambiance || M.get_preference_value(/datum/client_preference/play_ambiance) == GLOB.PREF_YES)
			if(turf_source)
				var/turf/T = get_turf(M)
				if(!T)
					continue
				if(T.z == turf_source.z)
					if(get_dist(M, turf_source) > maxdistance)
						continue
				else if(!allow_cross_z || !can_hear_through_openspace(M, turf_source))
					continue
			M.playsound_local(turf_source, soundin, vol, vary, frequency, falloff, is_global, extrarange, ignore_pressure, source)

var/const/FALLOFF_SOUNDS = 0.5

/mob/proc/playsound_local(turf/turf_source, soundin, vol as num, vary, frequency, falloff, is_global, extrarange, ignore_pressure, atom/Ssource)
	if(!src.client || ear_deaf > 0 || !can_hear(turf_source))
		return
	var/sound/S = soundin
	if(!istype(S))
		soundin = get_sfx(soundin)
		S = sound(soundin)
		S.wait = 0 //No queue
		S.channel = 0 //Any channel
		S.volume = vol
		S.environment = -1
		if(frequency)
			S.frequency = frequency
		else if (vary)
			S.frequency = get_rand_frequency()

	//sound volume falloff with pressure
	var/pressure_factor = 1.0

	S.volume *= get_sound_volume_multiplier()

	var/turf/T = get_turf(src)
	// 3D sounds, the technology is here!
	if(isturf(turf_source))
		var/turf/effective_listener = T
		var/turf/effective_source = turf_source
		if(T && T.z != turf_source.z)
			if(turf_source.z < T.z)
				for(var/turf/OT in get_multiz_overlay_turfs(turf_source))
					if(OT.z == T.z)
						effective_source = OT
						break
			else
				for(var/turf/LT in get_multiz_overlay_turfs(src))
					if(LT.z == turf_source.z)
						effective_listener = LT
						break
		//sound volume falloff with distance
		var/distance = get_dist(effective_listener, effective_source)

		S.volume -= max(distance - (world.view + extrarange), 0) * 2 //multiplicative falloff to add on top of natural audio falloff.

		var/datum/gas_mixture/hearer_env = T.return_air()
		var/datum/gas_mixture/source_env = turf_source.return_air()

		if(!ignore_pressure)
			if (hearer_env && source_env)
				var/pressure = min(hearer_env.return_pressure(), source_env.return_pressure())
				if (pressure < ONE_ATMOSPHERE)
					pressure_factor = max((pressure - SOUND_MINIMUM_PRESSURE)/(ONE_ATMOSPHERE - SOUND_MINIMUM_PRESSURE), 0)
			else //in space
				pressure_factor = 0

			if (distance <= 1)
				pressure_factor = max(pressure_factor, 0.15)	//hearing through contact

		S.volume *= pressure_factor

		if (S.volume <= 0)
			return	//no volume means no sound

		var/dx = effective_source.x - effective_listener.x // Hearing from the right/left
		S.x = dx
		var/dz = effective_source.y - effective_listener.y // Hearing from infront/behind
		S.z = dz
		// The y value is for above your head, but there is no ceiling in 2d spessmens.
		S.y = 1
		S.falloff = (falloff ? falloff : FALLOFF_SOUNDS)

	if(!is_global)

		if(istype(src,/mob/living/))
			var/mob/living/carbon/M = src
			if (istype(M) && M.hallucination_power > 50 && M.chem_effects[CE_HALLUCINATION] < 1)
				S.environment = PSYCHOTIC
			else if (M.has_status_effect(/datum/status_effect/drugginess))
				S.environment = DRUGGED
			else if (M.has_status_effect(/datum/status_effect/drowsiness))
				S.environment = DIZZY
			else if (M.has_status_effect(/datum/status_effect/confusion))
				S.environment = DIZZY
			else if (M.stat == UNCONSCIOUS)
				S.environment = UNDERWATER
			else if (T?.is_flooded(M.lying))
				S.environment = UNDERWATER
			else if (pressure_factor < 0.5)
				S.environment = SPACE
			else
				var/area/A = get_area(src)
				S.environment = A.sound_env

		else if (pressure_factor < 0.5)
			S.environment = SPACE
		else
			var/area/A = get_area(src)
			S.environment = A.sound_env

	sound_to(src, S)
	if(Ssource)
		SEND_SIGNAL(Ssource, COMSIG_OBJECT_SOUND_HEARD, src, soundin)

/client/proc/playtitlemusic()
	if (get_preference_value(/datum/client_preference/play_lobby_music) == GLOB.PREF_YES)
		sound_to(src, GLOB.using_map.lobby_track.get_sound())
		to_chat(src, GLOB.using_map.lobby_track.get_info())

/proc/get_rand_frequency()
	return rand(32000, 55000) //Frequency stuff only works with 45kbps oggs.

/proc/get_sfx(soundin)
	if(istext(soundin))
		soundin = pick(GLOB.sfx_list[soundin])
	return soundin

/client/verb/stop_sounds()
	set name = "Stop All Sounds"
	set desc = "Stop all sounds that are currently playing on your client."
	set category = "OOC"

	sound_to(usr, sound(null))
