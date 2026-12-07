/datum/mood_event
	var/description
	var/mood_change = 0
	var/timeout = 0
	var/hidden = FALSE
	var/category
	var/special_screen_obj
	var/special_screen_replace = TRUE
	var/mob/owner

/datum/mood_event/New(mob/M, ...)
	owner = M
	var/list/params = args.Copy(2)
	add_effects(arglist(params))

/datum/mood_event/Destroy()
	remove_effects()
	owner = null
	return ..()

/datum/mood_event/proc/add_effects(...)
	return

/datum/mood_event/proc/remove_effects()
	return
