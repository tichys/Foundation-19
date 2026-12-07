// Bane: the parent item deals extra damage to a chosen species or mob type.
// Adapted from daedalusdock; F19 has no combat-mode toggle, the extra
// damage applies whenever the check passes.
/datum/element/bane
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/target_type
	var/damage_multiplier = 1
	var/added_damage = 0

/datum/element/bane/Attach(datum/target, target_type, damage_multiplier = 1, added_damage = 0)
	. = ..()
	if(!isitem(target))
		return ELEMENT_INCOMPATIBLE

	if(!ispath(target_type, /mob/living) && !ispath(target_type, /datum/species))
		return ELEMENT_INCOMPATIBLE

	RegisterSignal(target, COMSIG_ITEM_HIT_MOB, PROC_REF(on_hit))
	src.target_type = target_type
	src.damage_multiplier = damage_multiplier
	src.added_damage = added_damage

/datum/element/bane/Detach(datum/source)
	UnregisterSignal(source, COMSIG_ITEM_HIT_MOB)
	return ..()

/datum/element/bane/proc/on_hit(obj/item/source, mob/living/target, mob/living/user, hit_zone)
	SIGNAL_HANDLER
	if(ispath(target_type, /datum/species))
		if(!ishuman(target))
			return
		var/mob/living/carbon/human/H = target
		if(H.species.type != target_type)
			return
	else if(!istype(target, target_type))
		return

	var/damage = source.force * damage_multiplier + added_damage
	target.apply_damage(damage, source.damtype, hit_zone)
	user.visible_message(SPAN_DANGER("[target] recoils from \the [source]!"))
