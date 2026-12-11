GLOBAL_DATUM_INIT(standing_tgui_state, /datum/tgui_state/standing_state, new)

/datum/tgui_state/standing_state/can_use_tgui_topic(src_object, mob/user)
	if(isliving(user))
		var/mob/living/living_user = user
		if(living_user.lying)
			return UI_DISABLED
	return GLOB.not_incapacitated_tgui_state.can_use_tgui_topic(src_object, user)
