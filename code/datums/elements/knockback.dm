// Knockback: hits throw the victim back. Adapted from daedalusdock; guns
// hook COMSIG_GUN_FIRED through the shooter's aim.
/datum/element/knockback
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/throw_distance
	var/throw_gentle

/datum/element/knockback/Attach(datum/target, throw_distance = 1, throw_gentle = FALSE)
	. = ..()
	if(isitem(target))
		RegisterSignal(target, COMSIG_ITEM_HIT_MOB, PROC_REF(item_hit))
	else if(ishostile(target))
		RegisterSignal(target, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(hostile_hit))
	else
		return ELEMENT_INCOMPATIBLE

	src.throw_distance = throw_distance
	src.throw_gentle = throw_gentle

/datum/element/knockback/Detach(datum/source)
	UnregisterSignal(source, list(COMSIG_ITEM_HIT_MOB, COMSIG_HOSTILE_POST_ATTACKINGTARGET))
	return ..()

/datum/element/knockback/proc/item_hit(obj/item/source, mob/living/target, mob/living/user, hit_zone)
	SIGNAL_HANDLER
	do_knockback(target, user, get_dir(source, target))

/datum/element/knockback/proc/hostile_hit(mob/living/simple_animal/hostile/attacker, atom/target, success)
	SIGNAL_HANDLER
	if(success && isliving(target))
		do_knockback(target, attacker, get_dir(attacker, target))

/datum/element/knockback/proc/do_knockback(atom/movable/target, atom/source, knock_dir)
	if(!isliving(target) && !isobj(target))
		return
	var/atom/movable/AM = target
	if(AM.anchored)
		return
	AM.throw_at(get_edge_target_turf(AM, knock_dir), throw_distance, 1, null, TRUE)
