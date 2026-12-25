/// checks through keybindings for outdated unbound keys and updates them
/datum/preferences/proc/check_keybindings()
	if(!client)
		return

	// When loading from savefile key_binding can be null
	// This happens when player had savefile created before new kb system, but hotkeys was not saved
	if(!length(key_bindings))
		key_bindings = deepCopyList(GLOB.hotkey_keybinding_list_by_key) // give them default keybinds too

	var/list/user_binds = list()
	for (var/key in key_bindings)
		for(var/kb_name in key_bindings[key])
			user_binds[kb_name] += list(key)
	var/list/notadded = list()
	for (var/name in GLOB.keybindings_by_name)
		var/datum/keybinding/kb = GLOB.keybindings_by_name[name]
		var/bound = FALSE
		var/bound_to_none = FALSE
		for(var/used_key in user_binds[kb.name])
			if(used_key != "None")
				bound = TRUE
				break
			bound_to_none = TRUE
		if(bound)
			continue
		if(bound_to_none && kb.category != "ROBOT")
			continue
		if(bound_to_none && key_bindings["None"])
			key_bindings["None"] -= kb.name
			if(!length(key_bindings["None"]))
				key_bindings -= "None"
		var/addedbind = FALSE
		var/list/default_keys = hotkeys ? kb.hotkey_keys : kb.classic_keys
		for(var/default_key in default_keys)
			if(default_key == "Unbound" || default_key == "None")
				LAZYADD(key_bindings["None"], kb.name)
				addedbind = TRUE
				continue
			var/can_bind = !length(key_bindings[default_key])
			if(!can_bind)
				can_bind = TRUE
				for(var/existing_name in key_bindings[default_key])
					var/datum/keybinding/existing = GLOB.keybindings_by_name[existing_name]
					if(existing && existing.category == kb.category)
						can_bind = FALSE
						break
			if(can_bind)
				LAZYADD(key_bindings[default_key], kb.name)
				addedbind = TRUE
		if(!addedbind)
			notadded += kb

	if(length(notadded))
		addtimer(CALLBACK(src, PROC_REF(announce_conflict), notadded), 5 SECONDS)

/datum/preferences/proc/announce_conflict(list/notadded)
	to_chat(client, SPAN_DANGER("KEYBINDING CONFLICT.\n\
	There are new keybindings that have defaults bound to keys you already set, They will default to Unbound. You can bind them in Setup Character or Game Preferences\n\
	<a href='byond://?src=\ref[src];preference=tab;tab=3'>Or you can click here to go straight to the keybindings page.</a>"))
	for(var/item in notadded)
		var/datum/keybinding/conflicted = item
		to_chat(client, SPAN_DANGER("[conflicted.category]: [conflicted.full_name] needs updating."))
		LAZYADD(key_bindings["None"], conflicted.name) // set it to unbound to prevent this from opening up again in the future

/datum/category_item/player_setup_item/controls/keybindings
	name = "Keybindings"
	sort_order = 1

/datum/category_item/player_setup_item/controls/keybindings/load_preferences(datum/pref_record_reader/R)
	pref.key_bindings = R.read("key_bindings")

/datum/category_item/player_setup_item/controls/keybindings/sanitize_preferences()
	// the Global category is sanitized before this one; its values are safe to read here.
	pref.hotkeys = (pref.preference_values["HOTKEY_MODE"] != GLOB.PREF_FOCUS_CHAT)
	pref.key_bindings = sanitize_keybindings(pref.key_bindings)
	pref.check_keybindings()

/datum/category_item/player_setup_item/controls/keybindings/save_preferences(datum/pref_record_writer/W)
	W.write("key_bindings", pref.key_bindings)

/datum/category_item/player_setup_item/controls/keybindings/content(mob/user)
	return "<center><h2>Keybindings were moved to their own UI. <a href='byond://?src=\ref[src];open_macro_ui=1'>Open it</a></h2></center>"

/datum/category_item/player_setup_item/controls/keybindings/OnTopic(href, list/href_list, mob/user)
	if(href_list["open_macro_ui"])
		user.client?.prefs.macros.tgui_interact(user)

/proc/sanitize_keybindings(value)
	/// Matches the plus sign that older saves put after each modifier
	var/static/regex/old_separator = regex(@"(Alt|Ctrl|Shift)\+", "g")
	var/list/base_bindings = sanitize_islist(value,list())
	. = list()
	for(var/key in base_bindings)
		var/list/binding_names = base_bindings[key] & GLOB.keybindings_by_name
		if(!length(binding_names))
			continue
		// key presses arrive as CtrlW and Space; Ctrl+W and SPACEBAR never matched them.
		var/fixed_key = replacetext(key, old_separator, "$1")
		fixed_key = GLOB._kbMap[fixed_key] || fixed_key
		LAZYDISTINCTADD(.[fixed_key], binding_names)
