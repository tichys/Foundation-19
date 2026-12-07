#define DELAY_BETWEEN_RADIATION_PULSES (3 SECONDS)

/datum/element/radioactive
	element_flags = ELEMENT_DETACH

	var/list/radioactive_objects = list()

/datum/element/radioactive/Attach(datum/target)
	. = ..()
	if(!isatom(target))
		return ELEMENT_INCOMPATIBLE
	radioactive_objects[target] = world.time
	addtimer(CALLBACK(src, PROC_REF(radiation_tick)), DELAY_BETWEEN_RADIATION_PULSES, TIMER_LOOP)

/datum/element/radioactive/Detach(datum/source, ...)
	radioactive_objects -= source
	return ..()

/datum/element/radioactive/proc/radiation_tick()
	for(var/radioactive_object in radioactive_objects)
		if(world.time - radioactive_objects[radioactive_object] < DELAY_BETWEEN_RADIATION_PULSES)
			continue

		radioactive_objects[radioactive_object] = world.time
		var/atom/rad_source = radioactive_object
		if(QDELETED(rad_source))
			radioactive_objects -= radioactive_object
			continue

		SSradiation.radiate(rad_source, 3)

#undef DELAY_BETWEEN_RADIATION_PULSES
