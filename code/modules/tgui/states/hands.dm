GLOBAL_DATUM_INIT(hands_tgui_state, /datum/tgui_state/hands_state, new)

/datum/tgui_state/hands_state/can_use_tgui_topic(src_object, mob/user)
	. = user.shared_ui_interaction(src_object)
	if(. > UI_CLOSE)
		return min(., user.hands_can_use_tgui_topic(src_object))

/mob/proc/is_holding(atom/movable/thing)
	return FALSE

/mob/proc/hands_can_use_tgui_topic(src_object)
	return UI_CLOSE

/mob/living/is_holding(atom/movable/thing)
	return thing == get_active_hand() || thing == get_inactive_hand()

/mob/living/hands_can_use_tgui_topic(src_object)
	if(is_holding(src_object))
		return UI_INTERACTIVE
	return UI_CLOSE
