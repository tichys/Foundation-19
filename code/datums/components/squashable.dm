
/datum/component/squashable
	var/squash_chance = 50
	var/squash_damage = 5
	var/squash_flags = NONE

/datum/component/squashable/Initialize(squash_chance, squash_damage, squash_flags)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	if(!isnull(squash_chance))
		src.squash_chance = squash_chance
	if(!isnull(squash_damage))
		src.squash_damage = squash_damage
	if(squash_flags)
		src.squash_flags = squash_flags

	var/atom/movable/AM = parent
	var/turf/T = get_turf(AM)
	if(T)
		RegisterSignal(T, COMSIG_ENTERED, PROC_REF(on_entered))
	RegisterSignal(AM, COMSIG_MOVED, PROC_REF(on_moved))

/datum/component/squashable/UnregisterFromParent()
	// We subscribe to ENTERED on the *turf*, not the parent, so clear it there.
	var/turf/T = get_turf(parent)
	if(T)
		UnregisterSignal(T, COMSIG_ENTERED)
	UnregisterSignal(parent, COMSIG_MOVED)

/datum/component/squashable/proc/on_moved(datum/source, atom/old_loc)
	SIGNAL_HANDLER
	// Resubscribe to the new turf's ENTERED signal.
	var/atom/movable/AM = parent
	var/turf/T = get_turf(AM)
	UnregisterSignal(old_loc, COMSIG_ENTERED)
	if(T)
		// Old loc can be a non-turf (container/vehicle) or the same turf, so clear
		// the target first to avoid a duplicate registration warning.
		UnregisterSignal(T, COMSIG_ENTERED)
		RegisterSignal(T, COMSIG_ENTERED, PROC_REF(on_entered))

/datum/component/squashable/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(arrived == parent)
		return
	var/mob/living/squasher = arrived
	if(!isliving(squasher) || squasher.lying)
		return
	// Tiny mobs don't squash anything.
	if(squasher.mob_size <= MOB_SMALL)
		return

	var/mob/living/victim = parent
	if(!prob(squash_chance))
		return
	victim.visible_message(SPAN_WARNING("[squasher] squashes [victim] flat!"))
	victim.damage_health(squash_damage, BRUTE)
