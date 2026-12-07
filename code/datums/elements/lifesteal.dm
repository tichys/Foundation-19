// Lifesteal: heals the wielder (items) or the mob itself (hostile mobs) on
// successful attacks. Adapted from daedalusdock; our gun path hooks
// COMSIG_GUN_FIRED since projectiles don't carry an on-hit signal.
/datum/element/lifesteal
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/flat_heal

/datum/element/lifesteal/Attach(datum/target, flat_heal)
	. = ..()
	if(isitem(target))
		RegisterSignal(target, COMSIG_ITEM_AFTERATTACK, PROC_REF(item_afterattack))
		RegisterSignal(target, COMSIG_ITEM_HIT_MOB, PROC_REF(item_hit))
	else if(ishostile(target))
		RegisterSignal(target, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(hostile_attackingtarget))
	else
		return ELEMENT_INCOMPATIBLE

	src.flat_heal = flat_heal

/datum/element/lifesteal/Detach(datum/source)
	UnregisterSignal(source, list(COMSIG_ITEM_AFTERATTACK, COMSIG_ITEM_HIT_MOB, COMSIG_HOSTILE_POST_ATTACKINGTARGET))
	return ..()

/datum/element/lifesteal/proc/item_hit(obj/item/source, mob/living/target, mob/living/user, hit_zone)
	SIGNAL_HANDLER
	do_lifesteal(user, target)

/datum/element/lifesteal/proc/item_afterattack(obj/item/source, atom/target, mob/user, proximity_flag, click_parameters)
	SIGNAL_HANDLER
	if(proximity_flag && isliving(target))
		do_lifesteal(user, target)

/datum/element/lifesteal/proc/hostile_attackingtarget(mob/living/simple_animal/hostile/attacker, atom/target, success)
	SIGNAL_HANDLER
	if(success && isliving(target))
		do_lifesteal(attacker, target)

/datum/element/lifesteal/proc/do_lifesteal(mob/living/healed, atom/target)
	if(!isliving(healed) || !isliving(target))
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD)
		return
	healed.adjustBruteLoss(-flat_heal)
	healed.adjustFireLoss(-flat_heal)
	healed.adjustOxyLoss(-flat_heal)
