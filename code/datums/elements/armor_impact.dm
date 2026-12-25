// plays impact sounds when the armor it is attached to is hit or breaks
/datum/element/armor_impact
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/list/hit_sounds
	var/list/break_sounds
	// a shotgun shell lands every pellet at once, one sound is enough for all of them
	var/last_hit_time
	var/last_hit_ref

/datum/element/armor_impact/Attach(datum/target, material)
	. = ..()
	if(!isitem(target))
		return ELEMENT_INCOMPATIBLE
	if(!hit_sounds)
		switch(material)
			if(ARMOR_MATERIAL_SOFT)
				hit_sounds = SOUNDS_ARMOR_SOFT_HIT
				break_sounds = SOUNDS_ARMOR_SOFT_BREAK
			if(ARMOR_MATERIAL_CERAMIC)
				hit_sounds = SOUNDS_ARMOR_CERAMIC_HIT
				break_sounds = SOUNDS_ARMOR_CERAMIC_BREAK
			else
				hit_sounds = SOUNDS_ARMOR_METAL_HIT
				break_sounds = SOUNDS_ARMOR_METAL_BREAK
	RegisterSignal(target, COMSIG_ITEM_ARMOR_HIT, PROC_REF(on_hit))
	RegisterSignal(target, COMSIG_ITEM_ARMOR_BROKEN, PROC_REF(on_broken))

/datum/element/armor_impact/Detach(datum/source)
	UnregisterSignal(source, list(COMSIG_ITEM_ARMOR_HIT, COMSIG_ITEM_ARMOR_BROKEN))
	return ..()

/datum/element/armor_impact/proc/on_hit(obj/item/source, mob/living/victim, amount)
	SIGNAL_HANDLER
	var/source_ref = "\ref[source]"
	if(last_hit_time == world.time && last_hit_ref == source_ref)
		return
	last_hit_time = world.time
	last_hit_ref = source_ref
	playsound(victim, pick(hit_sounds), 50, TRUE)

/datum/element/armor_impact/proc/on_broken(obj/item/source, mob/living/victim)
	SIGNAL_HANDLER
	playsound(victim, pick(break_sounds), 75, TRUE)
