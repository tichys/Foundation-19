#define SQUISH_SHORT 5/7
#define SQUISH_TALL 7/5

/datum/element/squish
	element_flags = ELEMENT_DETACH

/datum/element/squish/Attach(datum/target, duration = 20 SECONDS, reverse = FALSE)
	. = ..()
	if(!iscarbon(target))
		return ELEMENT_INCOMPATIBLE

	var/mob/living/carbon/C = target
	var/was_lying = C.lying
	addtimer(CALLBACK(src, PROC_REF(detach_squish), C, was_lying, reverse), duration)

	if(reverse)
		C.transform = C.transform.Scale(SQUISH_SHORT, SQUISH_TALL)
	else
		C.transform = C.transform.Scale(SQUISH_TALL, SQUISH_SHORT)

/datum/element/squish/proc/detach_squish(mob/living/carbon/C, was_lying, reverse)
	if(QDELETED(C))
		return

	var/is_lying = C.lying
	if(reverse)
		is_lying = !is_lying

	if(was_lying == is_lying)
		C.transform = C.transform.Scale(SQUISH_SHORT, SQUISH_TALL)
	else
		C.transform = C.transform.Scale(SQUISH_TALL, SQUISH_SHORT)

#undef SQUISH_SHORT
#undef SQUISH_TALL
