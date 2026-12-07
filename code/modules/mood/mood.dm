/datum/mood
	var/mob/living/mob_parent
	var/mood
	var/shown_mood
	var/mood_modifier = 1
	var/mood_level = MOOD_LEVEL_NEUTRAL
	var/atom/movable/screen/mood/mood_screen_object
	var/list/mood_events = list()

/datum/mood/New(mob/living/mob_to_make_moody)
	if(!istype(mob_to_make_moody))
		crash_with("Tried to apply mood to a non-living atom!")
		qdel(src)
		return

	mob_parent = mob_to_make_moody

	RegisterSignal(mob_to_make_moody, COMSIG_MOB_HUD_CREATED, PROC_REF(modify_hud))
	RegisterSignal(mob_to_make_moody, COMSIG_LIVING_REVIVE, PROC_REF(on_revive))
	RegisterSignal(mob_to_make_moody, COMSIG_PARENT_QDELETING, PROC_REF(clear_parent_ref))

	if(mob_to_make_moody.hud_used)
		modify_hud()

/datum/mood/proc/clear_parent_ref()
	SIGNAL_HANDLER

	unmodify_hud()
	UnregisterSignal(mob_parent, list(COMSIG_MOB_HUD_CREATED, COMSIG_LIVING_REVIVE, COMSIG_PARENT_QDELETING))

/datum/mood/Destroy(force)
	QDEL_LIST_ASSOC_VAL(mood_events)
	mob_parent = null
	return ..()

/datum/mood/proc/update_nutrition_moodlets()
	var/mob/living/carbon/carbon_parent = mob_parent
	if(!istype(carbon_parent))
		return FALSE

	switch(carbon_parent.nutrition)
		if(NUTRITION_LEVEL_FULL to INFINITY)
			add_mood_event(MOOD_CATEGORY_NUTRITION, /datum/mood_event/too_wellfed)
		if(NUTRITION_LEVEL_WELL_FED to NUTRITION_LEVEL_FULL)
			add_mood_event(MOOD_CATEGORY_NUTRITION, /datum/mood_event/wellfed)
		if(NUTRITION_LEVEL_FED to NUTRITION_LEVEL_WELL_FED)
			add_mood_event(MOOD_CATEGORY_NUTRITION, /datum/mood_event/fed)
		if(NUTRITION_LEVEL_HUNGRY to NUTRITION_LEVEL_FED)
			clear_mood_event(MOOD_CATEGORY_NUTRITION)
		if(NUTRITION_LEVEL_STARVING to NUTRITION_LEVEL_HUNGRY)
			add_mood_event(MOOD_CATEGORY_NUTRITION, /datum/mood_event/hungry)
		if(0 to NUTRITION_LEVEL_STARVING)
			add_mood_event(MOOD_CATEGORY_NUTRITION, /datum/mood_event/starving)

	return TRUE

/datum/mood/proc/update_hydration_moodlets()
	var/mob/living/carbon/carbon_parent = mob_parent
	if(!istype(carbon_parent))
		return FALSE

	switch(carbon_parent.hydration)
		if(NUTRITION_LEVEL_FULL to INFINITY)
			add_mood_event(MOOD_CATEGORY_HYDRATION, /datum/mood_event/too_wellhydrated)
		if(NUTRITION_LEVEL_WELL_FED to NUTRITION_LEVEL_FULL)
			add_mood_event(MOOD_CATEGORY_HYDRATION, /datum/mood_event/wellhydrated)
		if(NUTRITION_LEVEL_FED to NUTRITION_LEVEL_WELL_FED)
			add_mood_event(MOOD_CATEGORY_HYDRATION, /datum/mood_event/hydrated)
		if(NUTRITION_LEVEL_HUNGRY to NUTRITION_LEVEL_FED)
			clear_mood_event(MOOD_CATEGORY_HYDRATION)
		if(NUTRITION_LEVEL_STARVING to NUTRITION_LEVEL_HUNGRY)
			add_mood_event(MOOD_CATEGORY_HYDRATION, /datum/mood_event/thirsty)
		if(0 to NUTRITION_LEVEL_STARVING)
			add_mood_event(MOOD_CATEGORY_HYDRATION, /datum/mood_event/parched)

	return TRUE

/datum/mood/proc/add_mood_event(category, type, ...)
	if(!ispath(type, /datum/mood_event))
		CRASH("A non path ([type]), was used to add a mood event. This shouldn't be happening.")
	if(!istext(category))
		category = REF(category)

	var/datum/mood_event/the_event
	if(mood_events[category])
		the_event = mood_events[category]
		if(the_event.type != type)
			clear_mood_event(category, update_mood = FALSE)
		else
			if(the_event.timeout)
				addtimer(CALLBACK(src, PROC_REF(clear_mood_event), category), the_event.timeout, (TIMER_UNIQUE|TIMER_OVERRIDE))
			return

	var/list/params = args.Copy(3)
	params.Insert(1, mob_parent)
	the_event = new type(arglist(params))
	if(QDELETED(the_event))
		update_mood(quiet = TRUE)
		return

	the_event.category = category
	mood_events[category] = the_event
	update_mood()

	if(the_event.timeout)
		addtimer(CALLBACK(src, PROC_REF(clear_mood_event), category), the_event.timeout, (TIMER_UNIQUE|TIMER_OVERRIDE))

/datum/mood/proc/clear_mood_event(category, quiet = FALSE, update_mood = TRUE)
	if(!istext(category))
		category = REF(category)

	var/datum/mood_event/event = mood_events[category]
	if(!event)
		return

	mood_events -= category
	qdel(event)
	if(update_mood)
		update_mood(quiet)

/datum/mood/proc/update_mood(quiet)
	if(QDELETED(mob_parent))
		return

	if(mob_parent.stat != CONSCIOUS)
		return

	mood = 0
	shown_mood = 0

	for(var/category in mood_events)
		var/datum/mood_event/the_event = mood_events[category]
		mood += the_event.mood_change
		if(!the_event.hidden)
			shown_mood += the_event.mood_change

	mood *= mood_modifier
	shown_mood *= mood_modifier

	var/old_mood_level = mood_level

	switch(mood)
		if(-INFINITY to MOOD_LEVEL_SAD4)
			mood_level = MOOD_LEVEL_SAD4
		if(MOOD_LEVEL_SAD4 + 1 to MOOD_LEVEL_SAD3)
			mood_level = MOOD_LEVEL_SAD3
		if(MOOD_LEVEL_SAD3 + 1 to MOOD_LEVEL_SAD2)
			mood_level = MOOD_LEVEL_SAD2
		if(MOOD_LEVEL_SAD2 + 1 to MOOD_LEVEL_SAD1)
			mood_level = MOOD_LEVEL_SAD1
		if(MOOD_LEVEL_SAD1 + 1 to MOOD_LEVEL_HAPPY1 - 1)
			mood_level = MOOD_LEVEL_NEUTRAL
		if(MOOD_LEVEL_HAPPY1 to MOOD_LEVEL_HAPPY2 - 1)
			mood_level = MOOD_LEVEL_HAPPY1
		if(MOOD_LEVEL_HAPPY2 to MOOD_LEVEL_HAPPY3 - 1)
			mood_level = MOOD_LEVEL_HAPPY2
		if(MOOD_LEVEL_HAPPY3 to MOOD_LEVEL_HAPPY4 - 1)
			mood_level = MOOD_LEVEL_HAPPY3
		if(MOOD_LEVEL_HAPPY4 to INFINITY)
			mood_level = MOOD_LEVEL_HAPPY4

	if(!quiet)
		if(mood_level > old_mood_level)
			to_chat(mob_parent, SPAN_NOTICE("You have become less stressed."))
		else
			to_chat(mob_parent, SPAN_WARNING("You have become more stressed."))

	update_mood_icon()

/datum/mood/proc/update_mood_icon()
	if(!(mob_parent.client || mob_parent.hud_used))
		return

	if(!mood_screen_object)
		return

	mood_screen_object.cut_overlays()

	if(mob_parent.stat != CONSCIOUS)
		mood_screen_object.color = "#4b96c4"
		mood_screen_object.icon_state = "mood0"
		return

	switch(mood_level)
		if(MOOD_LEVEL_HAPPY4)
			mood_screen_object.color = "#2eeb9a"
		if(MOOD_LEVEL_HAPPY1, MOOD_LEVEL_HAPPY2, MOOD_LEVEL_HAPPY3)
			mood_screen_object.color = "#86d656"
		if(MOOD_LEVEL_NEUTRAL)
			mood_screen_object.color = "#4b96c4"
		if(MOOD_LEVEL_SAD1)
			mood_screen_object.color = "#dfa65b"
		if(MOOD_LEVEL_SAD2, MOOD_LEVEL_SAD3)
			mood_screen_object.color = "#f38943"
		if(MOOD_LEVEL_SAD4)
			mood_screen_object.color = "#f15d36"

	var/list/conflicting_moodies = list()
	var/highest_absolute_mood = 0
	for(var/category in mood_events)
		var/datum/mood_event/the_event = mood_events[category]
		if(!the_event.special_screen_obj)
			continue
		if(!the_event.special_screen_replace)
			mood_screen_object.add_overlay(the_event.special_screen_obj)
		else
			conflicting_moodies += the_event
			var/absmood = abs(the_event.mood_change)
			highest_absolute_mood = absmood > highest_absolute_mood ? absmood : highest_absolute_mood

	if(!conflicting_moodies.len)
		mood_screen_object.icon_state = "mood[mood_level]"
		return

	for(var/datum/mood_event/conflicting_event as anything in conflicting_moodies)
		if(abs(conflicting_event.mood_change) == highest_absolute_mood)
			mood_screen_object.icon_state = "[conflicting_event.special_screen_obj]"
			break

/datum/mood/proc/modify_hud(datum/source)
	SIGNAL_HANDLER

	var/datum/hud/hud = mob_parent.hud_used
	mood_screen_object = new /atom/movable/screen/mood(null, src)
	mood_screen_object.icon = MOOD_SCREEN_ICON
	hud.adding += mood_screen_object
	if(mob_parent.client)
		mob_parent.client.screen += mood_screen_object
	RegisterSignal(hud, COMSIG_PARENT_QDELETING, PROC_REF(unmodify_hud))

/datum/mood/proc/unmodify_hud(datum/source)
	SIGNAL_HANDLER

	if(!mood_screen_object)
		return

	if(mob_parent?.client)
		mob_parent.client.screen -= mood_screen_object
	if(mob_parent?.hud_used)
		mob_parent.hud_used.adding -= mood_screen_object
	QDEL_NULL(mood_screen_object)

/datum/mood/proc/hud_click(datum/source, location, control, params, mob/user)
	if(user != mob_parent)
		return
	print_mood(user)

/datum/mood/proc/print_mood(mob/user)
	var/list/msg = list("<EM>Current feelings:</EM>")

	if(mob_parent.stat != CONSCIOUS)
		msg += "You are asleep."
		to_chat(user, jointext(msg, "<br>"))
		return

	switch(mood_level)
		if(MOOD_LEVEL_SAD4)
			msg += "<b>You wish you were dead.</b>"
		if(MOOD_LEVEL_SAD2, MOOD_LEVEL_SAD3)
			msg += "You are stressed out."
		if(MOOD_LEVEL_NEUTRAL)
			msg += "You feel indifferent."
		if(MOOD_LEVEL_HAPPY2, MOOD_LEVEL_HAPPY3)
			msg += "Everything is going to be okay."
		if(MOOD_LEVEL_HAPPY4)
			msg += "<b>You love life!</b>"

	if(mood_events.len)
		for(var/category in mood_events)
			var/datum/mood_event/event = mood_events[category]
			switch(event.mood_change)
				if(-INFINITY to MOOD_LEVEL_SAD2)
					msg += "<b>[event.description]</b>"
				if(MOOD_LEVEL_SAD2 + 1 to MOOD_LEVEL_SAD1)
					msg += event.description
				if(MOOD_LEVEL_SAD1 + 1 to MOOD_LEVEL_HAPPY1 - 1)
					msg += event.description
				if(MOOD_LEVEL_HAPPY1 to MOOD_LEVEL_HAPPY2 - 1)
					msg += event.description
				if(MOOD_LEVEL_HAPPY2 to INFINITY)
					msg += event.description

	to_chat(user, jointext(msg, "\n"))

/datum/mood/proc/on_revive(datum/source, full_heal)
	SIGNAL_HANDLER

	if(!full_heal)
		return

	remove_temp_moods()
	add_mood_event(MOOD_CATEGORY_REVIVAL, /datum/mood_event/revival)

/datum/mood/proc/remove_temp_moods()
	for(var/category in mood_events)
		var/datum/mood_event/moodlet = mood_events[category]
		if(!moodlet || !moodlet.timeout)
			continue
		mood_events -= moodlet.category
		qdel(moodlet)
	update_mood()

/datum/mood/proc/has_mood_of_category(category)
	for(var/i in mood_events)
		var/datum/mood_event/moodlet = mood_events[i]
		if(moodlet.category == category)
			return TRUE
	return FALSE

/atom/movable/screen/mood
	name = "mood"
	icon = 'icons/hud/screen_gen.dmi'
	icon_state = "mood5"
	screen_loc = ui_mood
	color = "#4b96c4"

/atom/movable/screen/mood/Click(location, control, params)
	if(usr?.mood_datum)
		usr.mood_datum.print_mood(usr)
	return ..()
