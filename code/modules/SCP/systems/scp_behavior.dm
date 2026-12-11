// C12: SCP behaviour layer, built on the existing /datum/ai_holder state machine
// (not a parallel framework). Adds two emergent behaviours:
//
//  * Breach agitation - when hook_scp_breach() fires for a living SCP, its AI is
//    stirred into a temporary frenzy (wider vision, forced hostility, immediate
//    hunt). hook_scp_recontained() calms it and sends it home to its chamber.
//  * Patrol routes - opt-in looped waypoints via build_scp_patrol()/set_scp_patrol().
//
// Behaviour is driven from the base handle_special_strategical() hook (every ~2s)
// and is entirely inert for non-SCP mobs and player-controlled mobs.

// --- Mob-side state -------------------------------------------------------

/mob/living
	/// world.time until which this SCP is agitated (0 = calm)
	var/scp_agitated_until = 0
	/// Optional looped patrol waypoints
	var/list/scp_patrol_route = null
	var/scp_patrol_index = 0

/mob/living/proc/scp_is_agitated()
	return scp_agitated_until && world.time < scp_agitated_until

/// Stir an SCP's AI into a breach frenzy for the given duration.
/mob/living/proc/scp_set_agitated(duration = 2 MINUTES)
	if(!SCP || !ai_holder)
		return
	scp_agitated_until = max(scp_agitated_until, world.time + duration)
	ai_holder.scp_on_agitated()

/// Calm an SCP back down (called on recontainment).
/mob/living/proc/scp_clear_agitation()
	scp_agitated_until = 0
	if(ai_holder)
		ai_holder.scp_on_calm()

/mob/living/proc/set_scp_patrol(list/turfs)
	scp_patrol_route = turfs
	scp_patrol_index = 0

/// Generate a simple 4-point patrol ring around the mob's current position.
/mob/living/proc/build_scp_patrol(radius = 4)
	radius = clamp(radius, 1, 7)
	var/turf/center = get_turf(src)
	if(!center)
		return
	var/list/route = list()
	var/turf/T
	T = locate(center.x + radius, center.y, center.z)
	if(T) route += T
	T = locate(center.x, center.y + radius, center.z)
	if(T) route += T
	T = locate(center.x - radius, center.y, center.z)
	if(T) route += T
	T = locate(center.x, center.y - radius, center.z)
	if(T) route += T
	set_scp_patrol(route)

// --- AI-holder-side behaviour --------------------------------------------

/datum/ai_holder
	/// True while this holder is in a breach-induced frenzy.
	var/scp_agitated = FALSE
	var/scp_base_hostile = null
	var/scp_base_vision_range = null

/datum/ai_holder/proc/scp_on_agitated()
	if(scp_agitated)
		return
	scp_agitated = TRUE
	scp_base_hostile = hostile
	scp_base_vision_range = vision_range
	hostile = TRUE
	retaliate = TRUE
	vision_range = scp_base_vision_range + 3
	// If it was idling, go straight for a target instead of waiting a cycle.
	if(stance == STANCE_IDLE)
		find_target()

/datum/ai_holder/proc/scp_on_calm()
	if(!scp_agitated)
		return
	scp_agitated = FALSE
	if(!isnull(scp_base_hostile))
		hostile = scp_base_hostile
	if(!isnull(scp_base_vision_range))
		vision_range = scp_base_vision_range

/// Called from handle_special_strategical() every ~2s for every AI holder.
/// Cheap no-op for non-SCPs.
/datum/ai_holder/proc/scp_behavior_update()
	if(!holder)
		return
	// Expire temporary breach agitation.
	if(scp_agitated && (!holder.scp_agitated_until || world.time >= holder.scp_agitated_until))
		scp_on_calm()
	// Patrol only while calm, idle, and with nothing to chase.
	if(holder.scp_patrol_route && !scp_agitated && stance == STANCE_IDLE && !target)
		scp_behavior_patrol()

/datum/ai_holder/proc/scp_behavior_patrol()
	var/list/route = holder.scp_patrol_route
	if(!route || !route.len)
		return FALSE
	holder.scp_patrol_index = (holder.scp_patrol_index % route.len) + 1
	var/turf/next = route[holder.scp_patrol_index]
	if(!next)
		return FALSE
	give_destination(next, 1)
	return TRUE
