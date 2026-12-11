GLOBAL_DATUM_INIT(hold_or_view_tgui_state, /datum/tgui_state/hold_or_view_state, new)

/datum/tgui_state/hold_or_view_state/can_use_tgui_topic(src_object, mob/user)
	if(!user.client)
		return UI_CLOSE
	if((user in viewers(user.client.view, src_object)) || user.is_holding(src_object))
		return UI_INTERACTIVE
	return UI_CLOSE
