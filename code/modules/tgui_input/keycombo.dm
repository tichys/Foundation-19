/**
 * Creates a TGUI key-combo input and returns a string like "Ctrl+Shift+K".
 *
 * Arguments:
 * * user - The user to show the input to.
 * * message - The body text.
 * * title - The window title.
 * * timeout - Auto-close timeout in deciseconds (0 = none).
 */
/proc/tgui_input_keycombo(mob/user, message, title = "Key", timeout = 0)
	if(!user)
		user = usr
	if(!istype(user))
		if(istype(user, /client))
			var/client/client = user
			user = client.mob
		else
			return
	if(user.client.get_preference_value(/datum/client_preference/use_tgui_inputs) == GLOB.PREF_NO)
		return input(user, message, title) as text | null
	var/datum/tgui_keycombo_input/input = new(user, message, title, timeout)
	input.tgui_interact(user)
	input.wait()
	if(input)
		. = input.choice
		qdel(input)

/datum/tgui_keycombo_input
	var/title
	var/message
	var/choice
	var/start_time
	var/timeout
	var/closed

/datum/tgui_keycombo_input/New(mob/user, message, title, timeout)
	src.title = title
	src.message = message
	if(timeout)
		src.timeout = timeout
		start_time = world.time
		QDEL_IN(src, timeout)

/datum/tgui_keycombo_input/Destroy(force, ...)
	SStgui.close_uis(src)
	return ..()

/datum/tgui_keycombo_input/proc/wait()
	while(!choice && !closed)
		stoplag(1)

/datum/tgui_keycombo_input/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "KeyComboModal")
		ui.open()

/datum/tgui_keycombo_input/tgui_close(mob/user)
	. = ..()
	closed = TRUE

/datum/tgui_keycombo_input/tgui_state(mob/user)
	return GLOB.input_modal_tgui_state

/datum/tgui_keycombo_input/tgui_static_data(mob/user)
	var/list/data = list()
	data["modal_id"] = "[REF(src)]"
	data["message"] = message
	data["title"] = title
	data["large_buttons"] = (user.client.get_preference_value(/datum/client_preference/large_tgui_inputs) == GLOB.PREF_YES)
	data["swapped_buttons"] = (user.client.get_preference_value(/datum/client_preference/swap_tgui_inputs) == GLOB.PREF_YES)
	return data

/datum/tgui_keycombo_input/tgui_data(mob/user)
	var/list/data = list()
	if(timeout)
		data["timeout"] = clamp((timeout - (world.time - start_time) - 1 SECONDS) / (timeout - 1 SECONDS), 0, 1)
	return data

/datum/tgui_keycombo_input/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return
	switch(action)
		if("submit")
			var/key = params["entry"]
			if(!istext(key) || !length(key))
				return
			choice = key
			closed = TRUE
			SStgui.close_uis(src)
			return TRUE
		if("cancel")
			closed = TRUE
			SStgui.close_uis(src)
			return TRUE
