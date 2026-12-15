GLOBAL_DATUM_INIT(emote_panel, /datum/emote_panel, new)

/datum/emote_panel/tgui_state(mob/user)
	return GLOB.always_tgui_state

/datum/emote_panel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EmotePanel", "Emotes", 470, 620)
		ui.open()

/datum/emote_panel/tgui_data(mob/user)
	var/list/data = list()
	if(!user)
		return data
	var/list/emotes = list()
	for(var/key in user.usable_emotes)
		var/decl/emote/emote = user.usable_emotes[key]
		if(!istype(emote))
			continue
		emotes += list(list(
			"key" = emote.key,
			"label" = capitalize(replacetext(emote.key, "_", " ")),
			"audible" = (emote.message_type == AUDIBLE_MESSAGE),
			"targetted" = emote.can_target() ? TRUE : FALSE,
			"restrained" = emote.check_restraints
		))
	data["emotes"] = emotes
	return data

/datum/emote_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action != "emote")
		return FALSE
	var/mob/M = ui?.user || usr
	if(!ismob(M))
		return FALSE
	var/key = params["key"]
	if(!key)
		return FALSE
	var/target = params["target"]
	if(target)
		target = sanitize(target)
	if(target)
		M.emote("[key] [target]")
	else
		M.emote(key)
	return TRUE

/client/verb/open_emote_panel()
	set name = "Emote Panel"
	set category = "IC"
	set desc = "Open a list of the emotes you can perform."
	if(!mob)
		return
	GLOB.emote_panel.tgui_interact(mob)
