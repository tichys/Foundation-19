/datum/component/manual_breathing
	var/warn_grace = FALSE
	var/warn_dying = FALSE
	var/last_breath
	var/check_every = 12 SECONDS
	var/grace_period = 6 SECONDS
	var/damage_rate = 1
	var/next_breath_key = "gasp"

/datum/component/manual_breathing/Initialize()
	if(!ishuman(parent))
		return ELEMENT_INCOMPATIBLE

	var/mob/living/carbon/human/H = parent
	if(!H.internal_organs_by_name[BP_LUNGS])
		return ELEMENT_INCOMPATIBLE

	START_PROCESSING(SSdcs, src)
	last_breath = world.time
	to_chat(H, SPAN_NOTICE("You suddenly realize you're breathing manually."))

/datum/component/manual_breathing/Destroy(force, silent)
	STOP_PROCESSING(SSdcs, src)
	to_chat(parent, SPAN_NOTICE("You revert back to automatic breathing."))
	return ..()

/datum/component/manual_breathing/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOB_EMOTE, PROC_REF(check_emote))
	RegisterSignal(parent, COMSIG_LIVING_DEATH, PROC_REF(pause))

/datum/component/manual_breathing/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_MOB_EMOTE, COMSIG_LIVING_DEATH))

/datum/component/manual_breathing/proc/pause()
	SIGNAL_HANDLER
	STOP_PROCESSING(SSdcs, src)

/datum/component/manual_breathing/Process(seconds_per_tick, times_fired)
	var/mob/living/carbon/human/H = parent
	if(QDELETED(H) || H.stat == DEAD)
		STOP_PROCESSING(SSdcs, src)
		return

	if(world.time > (last_breath + check_every + grace_period))
		if(!warn_dying)
			to_chat(H, SPAN_USERDANGER("You begin to suffocate, you need to *[next_breath_key]!"))
			warn_dying = TRUE

		var/obj/item/organ/internal/lungs/L = H.internal_organs_by_name[BP_LUNGS]
		if(L && !BP_IS_ROBOTIC(L))
			L.take_internal_damage(damage_rate, silent = TRUE)
		H.losebreath += 1
	else if(world.time > (last_breath + check_every))
		if(!warn_grace)
			to_chat(H, SPAN_WARNING("You feel a need to *[next_breath_key]!"))
			warn_grace = TRUE

/datum/component/manual_breathing/proc/check_emote(mob/source, act, decl/emote/emote)
	SIGNAL_HANDLER

	if(act == next_breath_key)
		if(next_breath_key == "gasp")
			next_breath_key = "cough"
		else
			next_breath_key = "gasp"

		warn_grace = FALSE
		warn_dying = FALSE
		last_breath = world.time
