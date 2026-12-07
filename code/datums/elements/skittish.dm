// Skittish: conscious mobs panic-dive into the closet they bump into.
// Adapted from daedalusdock; deliberate walking suppresses the panic dive
// via the MOVE_INTENT_DELIBERATE flag.
/datum/element/skittish

/datum/element/skittish/Attach(datum/target)
	. = ..()
	if(!isliving(target))
		return ELEMENT_INCOMPATIBLE

	RegisterSignal(target, COMSIG_MOVABLE_BUMP, PROC_REF(Bump))

/datum/element/skittish/Detach(datum/target)
	UnregisterSignal(target, COMSIG_MOVABLE_BUMP)
	return ..()

/datum/element/skittish/proc/Bump(mob/living/scooby, atom/target)
	SIGNAL_HANDLER
	if(scooby.stat != CONSCIOUS)
		return
	if(istype(scooby.move_intent, /decl/move_intent/walk))
		return

	var/obj/structure/closet/closet = target
	if(!istype(closet))
		return
	if(!closet.open())
		return
	scooby.forceMove(closet)
	scooby.visible_message(SPAN_WARNING("[scooby] dives into \the [closet] in a panic!"))
	closet.close()
