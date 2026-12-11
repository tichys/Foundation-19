/**
 * Creates a TGUI multi-select (checkbox) input and returns the chosen items as a list.
 *
 * Arguments:
 * * user - The user to show the input box to.
 * * message - The content of the input box.
 * * title - The title of the input box.
 * * items - The options that can be chosen.
 * * min_checked - Minimum number of items that must be selected (0 = no minimum).
 * * max_checked - Maximum number of items that can be selected (0 = unlimited).
 * * timeout - Auto-close timeout in deciseconds (0 = none).
 */
/proc/tgui_input_checkboxes(mob/user, message, title = "Select", list/items, min_checked = 0, max_checked = 0, timeout = 0)
	if(!user)
		user = usr
	if(!length(items))
		return
	if(!istype(user))
		if(istype(user, /client))
			var/client/client = user
			user = client.mob
		else
			return
	if(user.client.get_preference_value(/datum/client_preference/use_tgui_inputs) == GLOB.PREF_NO)
		var/single = input(user, message, title) as null|anything in items
		return single ? list(single) : null
	var/datum/tgui_checkbox_input/input = new(user, message, title, items, min_checked, max_checked, timeout)
	input.tgui_interact(user)
	input.wait()
	if(input)
		. = input.choice
		qdel(input)

/datum/tgui_checkbox_input
	var/title
	var/message
	var/list/items
	var/list/items_map
	var/list/choice
	var/min_checked
	var/max_checked
	var/start_time
	var/timeout
	var/closed

/datum/tgui_checkbox_input/New(mob/user, message, title, list/items, min_checked, max_checked, timeout)
	src.title = title
	src.message = message
	src.items = list()
	src.items_map = list()
	src.min_checked = min_checked
	src.max_checked = max_checked
	var/list/repeat_items = list()
	var/static/regex/whitelistedWords = regex(@{"([^\u0020-\u8000]+)"})
	for(var/i in items)
		if(!i)
			continue
		var/string_key = whitelistedWords.Replace("[i]", "")
		string_key = avoid_assoc_duplicate_keys(string_key, repeat_items)
		src.items += string_key
		src.items_map[string_key] = i
	if(timeout)
		src.timeout = timeout
		start_time = world.time
		QDEL_IN(src, timeout)

/datum/tgui_checkbox_input/Destroy(force, ...)
	SStgui.close_uis(src)
	QDEL_NULL(items)
	return ..()

/datum/tgui_checkbox_input/proc/wait()
	while(!choice && !closed)
		stoplag(1)

/datum/tgui_checkbox_input/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CheckboxInputModal")
		ui.open()

/datum/tgui_checkbox_input/tgui_close(mob/user)
	. = ..()
	closed = TRUE

/datum/tgui_checkbox_input/tgui_state(mob/user)
	return GLOB.input_modal_tgui_state

/datum/tgui_checkbox_input/tgui_static_data(mob/user)
	var/list/data = list()
	data["modal_id"] = "[REF(src)]"
	data["items"] = items
	data["message"] = message
	data["title"] = title
	data["min_checked"] = min_checked
	data["max_checked"] = max_checked
	data["large_buttons"] = (user.client.get_preference_value(/datum/client_preference/large_tgui_inputs) == GLOB.PREF_YES)
	data["swapped_buttons"] = (user.client.get_preference_value(/datum/client_preference/swap_tgui_inputs) == GLOB.PREF_YES)
	return data

/datum/tgui_checkbox_input/tgui_data(mob/user)
	var/list/data = list()
	if(timeout)
		data["timeout"] = clamp((timeout - (world.time - start_time) - 1 SECONDS) / (timeout - 1 SECONDS), 0, 1)
	return data

/datum/tgui_checkbox_input/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui?.user || usr
	switch(action)
		if("submit")
			var/list/entries = params["entry"]
			if(!islist(entries))
				entries = list(entries)
			if(length(entries) < min_checked || (max_checked > 0 && length(entries) > max_checked))
				to_chat(user, SPAN_WARNING("You must select between [min_checked] and [max_checked > 0 ? max_checked : "unlimited"] options."))
				return
			var/list/picked = list()
			for(var/key in entries)
				if(key in items_map)
					picked += items_map[key]
			if(!length(picked))
				return
			choice = picked
			closed = TRUE
			SStgui.close_uis(src)
			return TRUE
		if("cancel")
			closed = TRUE
			SStgui.close_uis(src)
			return TRUE
