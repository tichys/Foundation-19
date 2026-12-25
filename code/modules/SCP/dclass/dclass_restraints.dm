// D-Class restraints and escort/escape tracking.

GLOBAL_LIST_EMPTY(dclass_restraint_trackers)

/obj/item/handcuffs/foundation
	name = "Foundation restraints"
	desc = "Heavy-duty zip-tie restraints used for D-Class and prisoner transport."
	icon_state = "handcuff"
	breakouttime = 450
	cuff_type = "Foundation restraints"

/obj/item/storage/box/foundation_restraints
	name = "restraint kit"
	desc = "A box containing Foundation-standard restraints for D-Class transport."
	startswith = list(
		/obj/item/handcuffs/foundation = 4,
	)

/datum/movespeed_modifier/dclass_escorted
	variable = TRUE

/datum/dclass_restraint_tracker
	var/mob/living/carbon/human/dclass
	var/mob/living/carbon/human/escort
	var/escape_attempts = 0
	var/last_escape_attempt = 0
	var/escape_attempt_cooldown = 3 MINUTES
	var/tick_interval = 20 SECONDS
	var/timer_id

/datum/dclass_restraint_tracker/New(mob/living/carbon/human/new_dclass)
	dclass = new_dclass
	timer_id = addtimer(CALLBACK(src, PROC_REF(process_tracker)), tick_interval, TIMER_LOOP | TIMER_STOPPABLE)

/datum/dclass_restraint_tracker/Destroy()
	if(timer_id)
		deltimer(timer_id)
		timer_id = null
	on_escort_lost()
	if(dclass)
		GLOB.dclass_restraint_trackers.Remove("[REF(dclass)]")
	dclass = null
	return ..()

/datum/dclass_restraint_tracker/proc/set_escort(mob/living/carbon/human/new_escort)
	if(escort == new_escort)
		return
	if(escort)
		on_escort_lost()
	escort = new_escort
	if(escort)
		on_escort_gained()

/datum/dclass_restraint_tracker/proc/on_escort_gained()
	if(dclass)
		dclass.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/dclass_escorted, TRUE, 0.5)

/datum/dclass_restraint_tracker/proc/on_escort_lost()
	if(dclass)
		dclass.remove_movespeed_modifier(/datum/movespeed_modifier/dclass_escorted)
	escort = null

/datum/dclass_restraint_tracker/proc/process_tracker()
	if(QDELETED(src) || QDELETED(dclass))
		qdel(src)
		return
	if(dclass.stat == DEAD || !dclass.handcuffed)
		qdel(src)
		return
	if(escort && (QDELETED(escort) || escort.stat == DEAD))
		on_escort_lost()
	attempt_escape()

/datum/dclass_restraint_tracker/proc/attempt_escape()
	if(world.time < last_escape_attempt + escape_attempt_cooldown)
		return FALSE
	last_escape_attempt = world.time
	escape_attempts++
	var/escape_chance = 15
	if(escort && get_dist(dclass, escort) > 3)
		escape_chance += 30
	if(dclass.health < dclass.maxHealth * 0.5)
		escape_chance -= 10
	if(prob(escape_chance))
		on_successful_escape()
		return TRUE
	on_failed_escape()
	return FALSE

/datum/dclass_restraint_tracker/proc/on_successful_escape()
	if(QDELETED(dclass))
		return
	dclass.visible_message(SPAN_DANGER("[dclass] breaks free from the restraints!"), SPAN_NOTICE("You break free from the restraints!"))
	var/obj/item/cuffs = dclass.handcuffed
	if(cuffs)
		dclass.unEquip(cuffs)
	var/datum/dclass_player/DP = SSdclass?.manager?.dclass_players[dclass.ckey]
	if(DP)
		DP.record_escape_attempt(TRUE)
	on_escort_lost()
	qdel(src)

/datum/dclass_restraint_tracker/proc/on_failed_escape()
	if(QDELETED(dclass))
		return
	var/datum/dclass_player/DP = SSdclass?.manager?.dclass_players[dclass.ckey]
	if(DP)
		DP.record_escape_attempt(FALSE)
	dclass.visible_message(SPAN_WARNING("[dclass] struggles against the restraints but fails!"), SPAN_WARNING("You fail to break free!"))
	if(escort)
		to_chat(escort, SPAN_DANGER("[dclass] attempted to escape from restraints!"))

/proc/dclass_on_handcuffed(mob/living/carbon/human/target, mob/living/carbon/human/escort)
	if(!istype(target) || !target.ckey || !SSdclass?.manager)
		return
	var/datum/dclass_player/DP = SSdclass.manager.dclass_players[target.ckey]
	if(!DP)
		var/datum/job/job = target.job ? SSjobs.get_by_title(target.job) : null
		if(!job || job.class != CLASS_D)
			return
		DP = SSdclass.manager.get_or_create_player(target.ckey, target)
	if(!DP)
		return
	var/tracker_key = "[REF(target)]"
	var/datum/dclass_restraint_tracker/T = GLOB.dclass_restraint_trackers[tracker_key]
	if(T && !QDELETED(T))
		T.set_escort(escort)
		return
	T = new /datum/dclass_restraint_tracker(target)
	GLOB.dclass_restraint_trackers[tracker_key] = T
	T.set_escort(escort)
