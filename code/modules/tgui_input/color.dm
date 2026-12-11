/**
 * Creates a TGUI colour picker input and returns the chosen hex colour.
 *
 * Arguments:
 * * user - The user to show the input to.
 * * message - The body text.
 * * title - The window title.
 * * default - Default colour (hex string).
 * * timeout - Auto-close timeout in deciseconds (0 = none).
 */
/proc/tgui_input_color(mob/user, message, title = "Color", default = "#FFFFFF", timeout = 0)
	if(!user)
		user = usr
	if(!istype(user))
		if(istype(user, /client))
			var/client/client = user
			user = client.mob
		else
			return
	if(user.client.get_preference_value(/datum/client_preference/use_tgui_inputs) == GLOB.PREF_NO)
		return input(user, message, title, default) as color | null
	var/datum/tgui_color_input/input = new(user, message, title, default, timeout)
	input.tgui_interact(user)
	input.wait()
	if(input)
		. = input.choice
		qdel(input)

/datum/tgui_color_input
	var/title
	var/message
	var/default
	var/choice
	var/start_time
	var/timeout
	var/closed

/datum/tgui_color_input/New(mob/user, message, title, default, timeout)
	src.title = title
	src.message = message
	src.default = default
	if(timeout)
		src.timeout = timeout
		start_time = world.time
		QDEL_IN(src, timeout)

/datum/tgui_color_input/Destroy(force, ...)
	SStgui.close_uis(src)
	return ..()

/datum/tgui_color_input/proc/wait()
	while(!choice && !closed)
		stoplag(1)

/datum/tgui_color_input/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ColorPickerModal")
		ui.open()

/datum/tgui_color_input/tgui_close(mob/user)
	. = ..()
	closed = TRUE

/datum/tgui_color_input/tgui_state(mob/user)
	return GLOB.input_modal_tgui_state

/datum/tgui_color_input/tgui_static_data(mob/user)
	var/list/data = list()
	data["modal_id"] = "[REF(src)]"
	data["message"] = message
	data["title"] = title
	data["default"] = default
	data["presets"] = list("#000000", "#FFFFFF", "#FF0000", "#00AA00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF", "#FF8800", "#888888")
	data["large_buttons"] = (user.client.get_preference_value(/datum/client_preference/large_tgui_inputs) == GLOB.PREF_YES)
	data["swapped_buttons"] = (user.client.get_preference_value(/datum/client_preference/swap_tgui_inputs) == GLOB.PREF_YES)
	return data

/datum/tgui_color_input/tgui_data(mob/user)
	var/list/data = list()
	if(timeout)
		data["timeout"] = clamp((timeout - (world.time - start_time) - 1 SECONDS) / (timeout - 1 SECONDS), 0, 1)
	return data

/datum/tgui_color_input/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return
	var/color = params["entry"]
	switch(action)
		if("submit")
			if(!istext(color) || copytext(color, 1, 2) != "#" || (length(color) != 4 && length(color) != 7))
				to_chat(ui?.user || usr, SPAN_WARNING("Enter a hex colour like #RRGGBB."))
				return
			choice = color
			closed = TRUE
			SStgui.close_uis(src)
			return TRUE
		if("cancel")
			closed = TRUE
			SStgui.close_uis(src)
			return TRUE
