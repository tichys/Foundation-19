/datum/component/geiger_sound
	var/datum/looping_sound/geiger/sound
	var/last_rad_power = 0
	var/sound_timer

/datum/component/geiger_sound/Initialize(...)
	if(!isatom(parent))
		return ELEMENT_INCOMPATIBLE

/datum/component/geiger_sound/Destroy(force, silent)
	if(sound_timer)
		deltimer(sound_timer)
		sound_timer = null
	QDEL_NULL(sound)
	return ..()

/datum/component/geiger_sound/RegisterWithParent()
	sound = new(parent)
	START_PROCESSING(SSdcs, src)

/datum/component/geiger_sound/UnregisterFromParent()
	STOP_PROCESSING(SSdcs, src)
	QDEL_NULL(sound)

/datum/component/geiger_sound/Process(seconds_per_tick, times_fired)
	set waitfor = FALSE
	var/atom/A = parent
	if(QDELETED(A))
		return

	var/rad_power = SSradiation.get_rads_at_turf(get_turf(A))
	if(rad_power > 0)
		sound.last_rad_power = rad_power
		sound.start()
		if(sound_timer)
			deltimer(sound_timer)
		sound_timer = addtimer(CALLBACK(sound, TYPE_PROC_REF(/datum/looping_sound, stop)), 5 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)
