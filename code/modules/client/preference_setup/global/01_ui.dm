/datum/preferences
	var/clientfps = 60
	var/ooccolor = "#010000" //Whatever this is set to acts as 'reset' color and is thus unusable as an actual custom color

	var/UI_style = "Midnight"
	var/UI_style_color = "#ffffff"
	var/UI_style_alpha = 255
	// Custom base font color for tgui windows ("" = theme default).
	var/tgui_font_color = ""

/datum/category_item/player_setup_item/player_global/ui
	name = "UI"
	sort_order = 1

/datum/category_item/player_setup_item/player_global/ui/load_preferences(datum/pref_record_reader/R)
	pref.UI_style = R.read("UI_style")
	pref.UI_style_color = R.read("UI_style_color")
	pref.UI_style_alpha = R.read("UI_style_alpha")
	pref.ooccolor = R.read("ooccolor")
	pref.clientfps = R.read("clientfps")
	pref.tgui_font_color = R.read("tgui_font_color")
	pref.screentips_enabled = R.read("screentips_enabled")
	pref.screentip_color = R.read("screentip_color")

/datum/category_item/player_setup_item/player_global/ui/save_preferences(datum/pref_record_writer/W)
	W.write("UI_style", pref.UI_style)
	W.write("UI_style_color", pref.UI_style_color)
	W.write("UI_style_alpha", pref.UI_style_alpha)
	W.write("ooccolor", pref.ooccolor)
	W.write("clientfps", pref.clientfps)
	W.write("tgui_font_color", pref.tgui_font_color)
	W.write("screentips_enabled", pref.screentips_enabled)
	W.write("screentip_color", pref.screentip_color)

/datum/category_item/player_setup_item/player_global/ui/sanitize_preferences()
	pref.UI_style			= sanitize_inlist(pref.UI_style, all_ui_styles, initial(pref.UI_style))
	pref.UI_style_color		= sanitize_hexcolor(pref.UI_style_color, initial(pref.UI_style_color))
	pref.UI_style_alpha		= sanitize_integer(pref.UI_style_alpha, 0, 255, initial(pref.UI_style_alpha))
	pref.ooccolor			= sanitize_hexcolor(pref.ooccolor, initial(pref.ooccolor))
	pref.clientfps	   		= sanitize_integer(pref.clientfps, CLIENT_MIN_FPS, CLIENT_MAX_FPS, initial(pref.clientfps))
	pref.screentips_enabled	= sanitize_inlist(pref.screentips_enabled, list(SCREENTIP_PREFERENCE_DISABLED, SCREENTIP_PREFERENCE_ENABLED, SCREENTIP_PREFERENCE_CONTEXT_ONLY), SCREENTIP_PREFERENCE_ENABLED)
	pref.screentip_color	= sanitize_hexcolor(pref.screentip_color, "#ffffff")
	// Empty string = "use theme default"; otherwise require a #hex color.
	if(!istext(pref.tgui_font_color))
		pref.tgui_font_color = ""
	else if(length(pref.tgui_font_color) && copytext(pref.tgui_font_color, 1, 2) != "#")
		pref.tgui_font_color = ""

/datum/category_item/player_setup_item/player_global/ui/get_setup_data(mob/user)
	var/list/data = list()
	data["UI_style"] = pref.UI_style
	data["UI_style_color"] = pref.UI_style_color
	data["UI_style_alpha"] = pref.UI_style_alpha
	data["ooccolor"] = pref.ooccolor
	data["ooccolor_is_default"] = (pref.ooccolor == initial(pref.ooccolor))
	data["can_select_ooc_color"] = can_select_ooc_color(user)
	data["clientfps"] = pref.clientfps
	data["tgui_font_color"] = pref.tgui_font_color
	data["UI_styles"] = all_ui_styles
	data["screentips_enabled"] = pref.screentips_enabled
	data["screentip_color"] = pref.screentip_color
	return data

/datum/category_item/player_setup_item/player_global/ui/act_setup(action, list/params, mob/user)

	if(action == "select_style")
		var/UI_style_new = input(user, "Choose UI style.", CHARACTER_PREFERENCE_INPUT_TITLE, pref.UI_style) as null|anything in all_ui_styles
		if(!UI_style_new || !CanUseTopic(user)) return FALSE
		pref.UI_style = UI_style_new
		return TRUE

	else if(action == "select_color")
		var/UI_style_color_new = input(user, "Choose UI color, dark colors are not recommended!", "Global Preference", pref.UI_style_color) as color|null
		if(isnull(UI_style_color_new) || !CanUseTopic(user)) return FALSE
		pref.UI_style_color = UI_style_color_new
		return TRUE

	else if(action == "select_alpha")
		var/UI_style_alpha_new = input(user, "Select UI alpha (transparency) level, between 50 and 255.", "Global Preference", pref.UI_style_alpha) as num|null
		if(isnull(UI_style_alpha_new) || (UI_style_alpha_new < 50 || UI_style_alpha_new > 255) || !CanUseTopic(user)) return FALSE
		pref.UI_style_alpha = UI_style_alpha_new
		return TRUE

	else if(action == "select_ooc_color")
		var/new_ooccolor = input(user, "Choose OOC color:", "Global Preference") as color|null
		if(new_ooccolor && can_select_ooc_color(user) && CanUseTopic(user))
			pref.ooccolor = new_ooccolor
			return TRUE
		return FALSE

	else if(action == "toggle_screentips")
		var/list/modes = list(SCREENTIP_PREFERENCE_DISABLED, SCREENTIP_PREFERENCE_ENABLED, SCREENTIP_PREFERENCE_CONTEXT_ONLY)
		var/index = modes.Find(pref.screentips_enabled)
		pref.screentips_enabled = modes[(index % modes.len) + 1]
		return TRUE

	else if(action == "select_screentip_color")
		var/new_color = input(user, "Choose screentip color:", "Global Preference", pref.screentip_color) as color|null
		if(isnull(new_color) || !CanUseTopic(user)) return FALSE
		pref.screentip_color = new_color
		return TRUE

	else if(action == "select_font_color")
		var/new_font_color = input(user, "Choose TGUI font color (applies to all tgui windows):", "Global Preference", pref.tgui_font_color || "#c8c8c8") as color|null
		if(isnull(new_font_color) || !CanUseTopic(user)) return FALSE
		pref.tgui_font_color = new_font_color
		return TRUE

	else if(action == "select_fps")
		var/version_message
		if(user.client && user.client.byond_version < 511)
			version_message = "\nYou need to be using byond version 511 or later to take advantage of this feature, your version of [user.client.byond_version] is too low"
		if(world.byond_version < 511)
			version_message += "\nThis server does not currently support client side fps. You can set now for when it does."
		var/new_fps = input(user, "Choose your desired fps.[version_message]\n(0 = synced with server tick rate (currently:[world.fps]))", "Global Preference") as num|null
		if(isnum(new_fps) && CanUseTopic(user))
			pref.clientfps = Clamp(new_fps, CLIENT_MIN_FPS, CLIENT_MAX_FPS)
			var/mob/target_mob = preference_mob()
			if(target_mob && target_mob.client)
				target_mob.client.apply_fps(pref.clientfps)
			return TRUE
		return FALSE

	else if(action == "reset")
		switch(params["reset"])
			if("ui") pref.UI_style_color = initial(pref.UI_style_color)
			if("alpha") pref.UI_style_alpha = initial(pref.UI_style_alpha)
			if("ooc") pref.ooccolor = initial(pref.ooccolor)
			if("fontcolor") pref.tgui_font_color = ""
		return TRUE

	return FALSE

/datum/category_item/player_setup_item/player_global/ui/content(mob/user)
	. += "<b>UI Settings</b><br>"
	. += "<b>UI Style:</b> <a href='byond://?src=\ref[src];select_style=1'><b>[pref.UI_style]</b></a><br>"
	. += "<b>Custom UI</b> (recommended for White UI):<br>"
	. += "-Color: <a href='byond://?src=\ref[src];select_color=1'><b>[pref.UI_style_color]</b></a> <table style='display:inline;' bgcolor='[pref.UI_style_color]'><tr><td>__</td></tr></table> <a href='byond://?src=\ref[src];reset=ui'>reset</a><br>"
	. += "-Alpha(transparency): <a href='byond://?src=\ref[src];select_alpha=1'><b>[pref.UI_style_alpha]</b></a> <a href='byond://?src=\ref[src];reset=alpha'>reset</a><br>"
	. += "<b>TGUI Font Color:</b> "
	if(pref.tgui_font_color)
		. += "<a href='byond://?src=\ref[src];select_font_color=1'><b>[pref.tgui_font_color]</b></a> <table style='display:inline;' bgcolor='[pref.tgui_font_color]'><tr><td>__</td></tr></table> <a href='byond://?src=\ref[src];reset=fontcolor'>reset</a><br>"
	else
		. += "<a href='byond://?src=\ref[src];select_font_color=1'><b>Theme Default</b></a><br>"
	if(can_select_ooc_color(user))
		. += "<b>OOC Color:</b> "
		if(pref.ooccolor == initial(pref.ooccolor))
			. += "<a href='byond://?src=\ref[src];select_ooc_color=1'><b>Using Default</b></a><br>"
		else
			. += "<a href='byond://?src=\ref[src];select_ooc_color=1'><b>[pref.ooccolor]</b></a> <table style='display:inline;' bgcolor='[pref.ooccolor]'><tr><td>__</td></tr></table> <a href='byond://?src=\ref[src];reset=ooc'>reset</a><br>"
	. += "<b>Client FPS:</b> <a href='byond://?src=\ref[src];select_fps=1'><b>[pref.clientfps]</b></a><br>"

/datum/category_item/player_setup_item/player_global/ui/OnTopic(href,list/href_list, mob/user)
	if(href_list["select_style"])
		var/UI_style_new = input(user, "Choose UI style.", CHARACTER_PREFERENCE_INPUT_TITLE, pref.UI_style) as null|anything in all_ui_styles
		if(!UI_style_new || !CanUseTopic(user)) return TOPIC_NOACTION
		pref.UI_style = UI_style_new
		return TOPIC_REFRESH

	else if(href_list["select_color"])
		var/UI_style_color_new = input(user, "Choose UI color, dark colors are not recommended!", "Global Preference", pref.UI_style_color) as color|null
		if(isnull(UI_style_color_new) || !CanUseTopic(user)) return TOPIC_NOACTION
		pref.UI_style_color = UI_style_color_new
		return TOPIC_REFRESH

	else if(href_list["select_alpha"])
		var/UI_style_alpha_new = input(user, "Select UI alpha (transparency) level, between 50 and 255.", "Global Preference", pref.UI_style_alpha) as num|null
		if(isnull(UI_style_alpha_new) || (UI_style_alpha_new < 50 || UI_style_alpha_new > 255) || !CanUseTopic(user)) return TOPIC_NOACTION
		pref.UI_style_alpha = UI_style_alpha_new
		return TOPIC_REFRESH

	else if(href_list["select_ooc_color"])
		var/new_ooccolor = input(user, "Choose OOC color:", "Global Preference") as color|null
		if(new_ooccolor && can_select_ooc_color(user) && CanUseTopic(user))
			pref.ooccolor = new_ooccolor
			return TOPIC_REFRESH

	else if(href_list["select_font_color"])
		var/new_font_color = input(user, "Choose TGUI font color (applies to all tgui windows):", "Global Preference", pref.tgui_font_color || "#c8c8c8") as color|null
		if(isnull(new_font_color) || !CanUseTopic(user)) return TOPIC_NOACTION
		pref.tgui_font_color = new_font_color
		return TOPIC_REFRESH

	else if(href_list["select_fps"])
		var/version_message
		if (user.client && user.client.byond_version < 511)
			version_message = "\nYou need to be using byond version 511 or later to take advantage of this feature, your version of [user.client.byond_version] is too low"
		if (world.byond_version < 511)
			version_message += "\nThis server does not currently support client side fps. You can set now for when it does."
		var/new_fps = input(user, "Choose your desired fps.[version_message]\n(0 = synced with server tick rate (currently:[world.fps]))", "Global Preference") as num|null
		if (isnum(new_fps) && CanUseTopic(user))
			pref.clientfps = Clamp(new_fps, CLIENT_MIN_FPS, CLIENT_MAX_FPS)

			var/mob/target_mob = preference_mob()
			if(target_mob && target_mob.client)
				target_mob.client.apply_fps(pref.clientfps)
			return TOPIC_REFRESH

	else if(href_list["reset"])
		switch(href_list["reset"])
			if("ui")
				pref.UI_style_color = initial(pref.UI_style_color)
			if("alpha")
				pref.UI_style_alpha = initial(pref.UI_style_alpha)
			if("ooc")
				pref.ooccolor = initial(pref.ooccolor)
			if("fontcolor")
				pref.tgui_font_color = ""
		return TOPIC_REFRESH

	return ..()

/proc/can_select_ooc_color(mob/user)
	return config.allow_admin_ooccolor && check_rights(R_ADMIN, 0, user)
