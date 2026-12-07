// Firestacker: applies fire stacks on melee hits and throw impacts.
// Adapted from daedalusdock, using our impact signal.
/datum/element/firestacker
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/amount

/datum/element/firestacker/Attach(datum/target, amount = 1)
	. = ..()
	if(!ismovable(target))
		return ELEMENT_INCOMPATIBLE

	src.amount = amount
	RegisterSignal(target, COMSIG_MOVABLE_IMPACT, PROC_REF(impact), override = TRUE)
	if(isitem(target))
		RegisterSignal(target, COMSIG_ITEM_HIT_MOB, PROC_REF(item_hit))

/datum/element/firestacker/Detach(datum/source)
	UnregisterSignal(source, list(COMSIG_MOVABLE_IMPACT, COMSIG_ITEM_HIT_MOB))
	return ..()

/datum/element/firestacker/proc/stack_on(mob/living/target)
	target.adjust_fire_stacks(amount)

/datum/element/firestacker/proc/impact(datum/source, atom/hit_atom, datum/thrownthing/throwing_datum)
	SIGNAL_HANDLER
	if(isliving(hit_atom))
		stack_on(hit_atom)

/datum/element/firestacker/proc/item_hit(obj/item/source, mob/living/target, mob/living/user, hit_zone)
	SIGNAL_HANDLER
	stack_on(target)
