// Boomerang: thrown items fly back at the thrower after hitting their
// target or landing. Adapted from daedalusdock; ours hooks the tg-derived
// throw signals we emit from throw_at / throw_impact / thrownthing.finalize.
#define BOOMERANG_REBOUND_INTERVAL (1 SECONDS)

/datum/component/boomerang
	/// How far the boomerang travels when returning to the thrower.
	var/boomerang_throw_range = 3
	/// Guards the impact + landed signals from double-triggering a rebound.
	var/last_boomerang_throw = 0

/datum/component/boomerang/Initialize(boomerang_throw_range)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE

	if(boomerang_throw_range)
		src.boomerang_throw_range = boomerang_throw_range

/datum/component/boomerang/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOVABLE_IMPACT, PROC_REF(return_hit_throw))
	RegisterSignal(parent, COMSIG_MOVABLE_THROW_LANDED, PROC_REF(return_missed_throw))

/datum/component/boomerang/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_MOVABLE_IMPACT, COMSIG_MOVABLE_THROW_LANDED))

/datum/component/boomerang/proc/return_hit_throw(datum/source, atom/hit_atom, datum/thrownthing/init_throwing_datum)
	SIGNAL_HANDLER
	if(world.time < last_boomerang_throw)
		return
	var/obj/item/true_parent = parent
	aerodynamic_swing(init_throwing_datum, true_parent)

/datum/component/boomerang/proc/return_missed_throw(datum/source, datum/thrownthing/throwing_datum)
	SIGNAL_HANDLER
	if(world.time < last_boomerang_throw)
		return
	var/obj/item/true_parent = parent
	aerodynamic_swing(throwing_datum, true_parent)

/datum/component/boomerang/proc/aerodynamic_swing(datum/thrownthing/throwing_datum, obj/item/true_parent)
	var/mob/thrown_by = throwing_datum.thrower
	if(!thrown_by || QDELETED(thrown_by))
		return
	addtimer(CALLBACK(true_parent, TYPE_PROC_REF(/atom/movable, throw_at), thrown_by, boomerang_throw_range, throwing_datum.speed, null, TRUE), 1)
	last_boomerang_throw = world.time + BOOMERANG_REBOUND_INTERVAL
	true_parent.visible_message(SPAN_DANGER("[true_parent] is flying back at [thrown_by]!"))

#undef BOOMERANG_REBOUND_INTERVAL
