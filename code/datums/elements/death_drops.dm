/datum/element/death_drops
	element_flags = ELEMENT_BESPOKE|ELEMENT_DETACH
	id_arg_index = 2
	var/list/loot

/datum/element/death_drops/Attach(datum/target, list/loot)
	. = ..()
	if(!isliving(target))
		return ELEMENT_INCOMPATIBLE
	if(!loot)
		crash_with("death drops element added to [target] with NO LOOT")
		return ELEMENT_INCOMPATIBLE
	if(!src.loot)
		src.loot = loot.Copy()
	RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(on_death))

/datum/element/death_drops/Detach(datum/target)
	. = ..()
	UnregisterSignal(target, COMSIG_LIVING_DEATH)

/datum/element/death_drops/proc/on_death(mob/living/target, gibbed)
	SIGNAL_HANDLER
	for(var/thing_to_spawn in loot)
		var/amount = loot[thing_to_spawn]
		if(!isnum(amount))
			amount = 1
		for(var/i in 1 to amount)
			if(!ispath(thing_to_spawn, /obj/item))
				crash_with("death_drops element on [target]: invalid loot path [thing_to_spawn]")
				break
			var/obj/item/loot_item = new thing_to_spawn(get_turf(target))
			if(!target.anchored && gibbed)
				loot_item.throw_at(pick(orange(target, 1)), 2, 1)
