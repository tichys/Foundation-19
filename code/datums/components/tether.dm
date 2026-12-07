// Tether: the parent living mob is leashed to a target atom; walls and
// closed doors stop them at max slack. Ported from daedalusdock; our
// pre-move signal uses the COMPONENT_MOVABLE_BLOCK_PRE_MOVE return.
#define TETHER_COMPONENT_MAX_DIST 4

/datum/component/tether
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	var/atom/tether_target
	var/max_dist
	var/tether_name

/datum/component/tether/Initialize(atom/tether_target, max_dist = TETHER_COMPONENT_MAX_DIST, tether_name)
	if(!isliving(parent) || !istype(tether_target) || !tether_target.loc)
		return COMPONENT_INCOMPATIBLE
	src.tether_target = tether_target
	src.max_dist = max_dist
	src.tether_name = tether_name || "tether"
	RegisterSignal(parent, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(checkTether))

/datum/component/tether/Destroy(force, silent)
	tether_target = null
	return ..()

/datum/component/tether/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_MOVABLE_PRE_MOVE)

/datum/component/tether/proc/checkTether(mob/mover, newloc)
	SIGNAL_HANDLER

	if(get_dist(tether_target, newloc) <= max_dist)
		return

	to_chat(mover, SPAN_USERDANGER("The [tether_name] runs out of slack and prevents you from moving!"))
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

#undef TETHER_COMPONENT_MAX_DIST
