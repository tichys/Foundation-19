/mob/living/proc/is_bleeding()
	return FALSE

/mob/living/carbon/human/is_bleeding()
	for(var/obj/item/organ/external/E in organs)
		if(E.status & ORGAN_BLEEDING)
			return TRUE
		for(var/datum/wound/W in E.wounds)
			if(W.bleeding())
				return TRUE
	return FALSE

/mob/living/proc/apply_staunch(amount = 20)
	return 0

/mob/living/carbon/human/apply_staunch(amount = 20)
	var/reduced = 0
	for(var/obj/item/organ/external/E in organs)
		var/changed = FALSE
		for(var/datum/wound/W in E.wounds)
			if(!W.bleeding())
				continue
			var/old_timer = W.bleed_timer
			W.bleed_timer = max(0, W.bleed_timer - amount)
			if(W.bleed_timer < old_timer)
				reduced += old_timer - W.bleed_timer
				changed = TRUE
		if(changed)
			E.update_damages()
	return reduced

/mob/living/proc/staunch_bleeding(mob/living/target)
	if(!target || !istype(target, /mob/living))
		return
	if(!target.is_bleeding())
		to_chat(src, SPAN_NOTICE("[target == src ? "You are" : "\The [target] is"] not bleeding."))
		return
	if(incapacitated())
		to_chat(src, SPAN_WARNING("You cannot do that right now."))
		return
	if(target.being_staunched)
		to_chat(src, SPAN_WARNING("[target == src ? "You are" : "Someone is"] already putting pressure on [target == src ? "your" : "[target]'s"] wounds!"))
		return
	target.add_fingerprint(src)
	target.being_staunched = TRUE
	src.visible_message(
		SPAN_NOTICE("[src] puts pressure on [target == src ? "their" : "[target]'s"] wounds, trying to stop the bleeding!"),
		SPAN_NOTICE("You put pressure on [target == src ? "your" : "[target]'s"] wounds, trying to stop the bleeding!"))
	if(target != src)
		to_chat(target, SPAN_NOTICE("[src] puts pressure on your wounds, trying to stop the bleeding!"))
	var/continued = do_after(src, 10 SECONDS, target, bonus_percentage = 25)
	target.being_staunched = FALSE
	if(QDELETED(src) || QDELETED(target))
		return
	if(!continued)
		to_chat(src, SPAN_WARNING("You stop putting pressure on [target == src ? "your" : "[target]'s"] wounds."))
		return
	if(target.stat == DEAD)
		to_chat(src, SPAN_WARNING("It is too late for [target]."))
		return
	var/was_bleeding = target.is_bleeding()
	var/reduced = target.apply_staunch(rand(15, 30))
	var/still_bleeding = target.is_bleeding()
	var/list/result_messages = list()
	if(!was_bleeding || !still_bleeding)
		result_messages = list(
			SPAN_NOTICE("[src] stops [target == src ? "their" : "[target]'s"] bleeding!"),
			SPAN_NOTICE("You stop [target == src ? "your" : "[target]'s"] bleeding!"))
	else if(reduced > 0)
		var/verb_text = reduced >= 10 ? "slows" : "barely slows"
		result_messages = list(
			SPAN_NOTICE("[src] [verb_text] [target == src ? "their" : "[target]'s"] bleeding."),
			SPAN_NOTICE("You [verb_text] [target == src ? "your" : "[target]'s"] bleeding."))
	else
		result_messages = list(
			SPAN_NOTICE("[src] fails to stop [target == src ? "their" : "[target]'s"] bleeding!"),
			SPAN_NOTICE("You fail to stop [target == src ? "your" : "[target]'s"] bleeding!"))
	src.visible_message(result_messages[1], result_messages[2])
	if(target != src)
		to_chat(target, result_messages[1])

/mob/living/carbon/human/verb/staunch_bleeding_verb()
	set name = "Staunch Bleeding"
	set category = "IC"
	set src = usr
	var/mob/living/user = usr
	if(!istype(user) || user.incapacitated())
		return
	user.staunch_bleeding(src)
