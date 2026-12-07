/datum/component/manual_blinking
	var/warn_grace = FALSE
	var/warn_dying = FALSE
	var/last_blink
	var/check_every = 20 SECONDS
	var/grace_period = 6 SECONDS
	var/damage_rate = 1
	var/list/valid_emotes = list("blink", "blink_r")

/datum/component/manual_blinking/Initialize()
	if(!ishuman(parent))
		return ELEMENT_INCOMPATIBLE

	var/mob/living/carbon/human/H = parent
	if(!H.internal_organs_by_name[BP_EYES])
		return ELEMENT_INCOMPATIBLE

	START_PROCESSING(SSdcs, src)
	last_blink = world.time
	to_chat(H, SPAN_NOTICE("You suddenly realize you're blinking manually."))

/datum/component/manual_blinking/Destroy(force, silent)
	STOP_PROCESSING(SSdcs, src)
	to_chat(parent, SPAN_NOTICE("You revert back to automatic blinking."))
	return ..()

/datum/component/manual_blinking/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOB_EMOTE, PROC_REF(check_emote))
	RegisterSignal(parent, COMSIG_LIVING_DEATH, PROC_REF(pause))

/datum/component/manual_blinking/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_MOB_EMOTE, COMSIG_LIVING_DEATH))

/datum/component/manual_blinking/proc/pause()
	SIGNAL_HANDLER
	STOP_PROCESSING(SSdcs, src)

/datum/component/manual_blinking/Process(seconds_per_tick, times_fired)
	var/mob/living/carbon/human/H = parent
	if(QDELETED(H) || H.stat == DEAD)
		STOP_PROCESSING(SSdcs, src)
		return

	if(world.time > (last_blink + check_every + grace_period))
		if(!warn_dying)
			to_chat(H, SPAN_USERDANGER("Your eyes begin to wither, you need to blink!"))
			warn_dying = TRUE

		var/obj/item/organ/internal/eyes/E = H.internal_organs_by_name[BP_EYES]
		if(E && !BP_IS_ROBOTIC(E))
			E.take_internal_damage(damage_rate, silent = TRUE)
			if(E.damage >= E.min_bruised_damage && !warn_grace)
				to_chat(H, SPAN_WARNING("Your eyes hurt badly. Blink or you will go blind!"))
				warn_grace = TRUE
	else if(world.time > (last_blink + check_every))
		if(!warn_grace)
			to_chat(H, SPAN_NOTICE("Your eyes are getting dry."))
			warn_grace = TRUE

/datum/component/manual_blinking/proc/check_emote(mob/source, act, decl/emote/emote)
	SIGNAL_HANDLER
	if(act in valid_emotes)
		last_blink = world.time
		warn_grace = FALSE
		warn_dying = FALSE
