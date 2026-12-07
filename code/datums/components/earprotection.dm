// Ear protection: items in valid slots reduce soundbang (flashbang) ear
// damage by one step via the mob's COMSIG_MOB_SOUNDBANG signal.
/datum/component/earprotection
	var/list/valid_slots

/datum/component/earprotection/Initialize(valid_slots)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE
	src.valid_slots = valid_slots
	RegisterSignal(parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equip))
	RegisterSignal(parent, COMSIG_ITEM_UNEQUIPPED, PROC_REF(on_unequip))

/datum/component/earprotection/Destroy(force, silent)
	return ..()

/datum/component/earprotection/proc/on_equip(obj/item/source, mob/equipper, slot)
	SIGNAL_HANDLER
	if(!(slot in valid_slots))
		return
	RegisterSignal(equipper, COMSIG_MOB_SOUNDBANG, PROC_REF(reduce_bang), override = TRUE)

/datum/component/earprotection/proc/on_unequip(obj/item/source, mob/former_wearer)
	SIGNAL_HANDLER
	if(former_wearer)
		UnregisterSignal(former_wearer, COMSIG_MOB_SOUNDBANG)

/// The list-ref's first entry is the mob's ear-safety bonus.
/datum/component/earprotection/proc/reduce_bang(datum/source, list/reflist)
	SIGNAL_HANDLER
	reflist[1]++
