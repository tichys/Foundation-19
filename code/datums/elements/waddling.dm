// Waddling: comical waddle animation while moving. Straight port from
// daedalusdock minus the tg-only movement-loop checks.
/datum/element/waddling

/datum/element/waddling/Attach(datum/target)
	. = ..()
	if(!ismovable(target))
		return ELEMENT_INCOMPATIBLE

	RegisterSignal(target, COMSIG_MOVED, PROC_REF(Waddle))

/datum/element/waddling/Detach(datum/source)
	UnregisterSignal(source, COMSIG_MOVED)
	return ..()

/datum/element/waddling/proc/Waddle(atom/movable/moved, atom/old_loc)
	SIGNAL_HANDLER
	if(isliving(moved))
		var/mob/living/L = moved
		if(L.lying)
			return	waddle_animation(moved)

/datum/element/waddling/proc/waddle_animation(atom/movable/target)
	var/matrix/prev_transform = matrix(target.transform)
	animate(target, pixel_z = 4, time = 0)
	animate(pixel_z = 0, transform = turn(target.transform, pick(-12, 0, 12)), time = 2)
	animate(pixel_z = 0, transform = prev_transform, time = 0)
