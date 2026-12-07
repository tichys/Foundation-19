// Radiation countdown: warns the target before a minimum-exposure
// irradiation lands, and clears if they leave in time. Adapted from
// daedalusdock for our SSradiation.
#define RADIATION_COUNTDOWN_LIFETIME (10 SECONDS)

/datum/component/radiation_countdown
	var/time_added
	var/minimum_exposure_time

/datum/component/radiation_countdown/Initialize(minimum_exposure_time)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

	src.minimum_exposure_time = minimum_exposure_time
	time_added = world.time

	to_chat(parent, SPAN_USERDANGER("The air around you feels warm... perhaps you should go somewhere else."))

	addtimer(CALLBACK(src, PROC_REF(remove_self)), RADIATION_COUNTDOWN_LIFETIME, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/component/radiation_countdown/proc/remove_self()
	if(QDELETED(src))
		return
	var/mob/living/L = parent
	if(L && world.time - time_added < minimum_exposure_time)
		// Left before the exposure threshold; no irradiation this pulse.
		to_chat(L, SPAN_NOTICE("The warm feeling fades away."))
	qdel(src)

#undef RADIATION_COUNTDOWN_LIFETIME
