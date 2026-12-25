GLOBAL_LIST_INIT(ui_data_keybindings, generate_keybind_ui_data())

/proc/generate_keybind_ui_data()
	. = list()
	for (var/name in GLOB.keybindings_by_name)
		var/datum/keybinding/kb = GLOB.keybindings_by_name[name]
		.[kb.category] += list(list(
			"name" = kb.name,
			"full_name" = kb.full_name,
			"hotkey" = kb.hotkey_keys,
			"classic" = kb.classic_keys,
		))

/datum/tgui_macro
	var/client/owner
	var/datum/preferences/prefs

/datum/tgui_macro/New(client/C, datum/preferences/P)
	. = ..()
	owner = C
	if(C)
		INVOKE_ASYNC(C, TYPE_PROC_REF(/client, set_macros))
	prefs = P

/datum/tgui_macro/tgui_data(mob/user)
	. = list()
	.["keybinds"] = prefs.key_bindings

/datum/tgui_macro/tgui_static_data(mob/user)
	. = list()
	.["glob_keybinds"] = GLOB.ui_data_keybindings

/datum/tgui_macro/tgui_state(mob/user)
	return GLOB.always_tgui_state

/datum/tgui_macro/tgui_status(mob/user, datum/tgui_state/state)
	. = ..()
	if(user.client != owner)
		return UI_CLOSE

/datum/tgui_macro/tgui_interact(mob/user, datum/tgui/ui)
	if(user.client != owner)
		return

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "KeyBinds", "Keybind Preference")
		ui.open()

/datum/tgui_macro/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("set_keybind")
			var/kb_name = params["keybind_name"]

			var/list/kbinds = prefs.key_bindings

			var/old_key = params["old_key"]

			var/new_key = params["key"]

			if(!new_key)
				owner.reset_held_keys() // release with the old bindings; the new ones may not know what to undo.
				if(kbinds[old_key])
					kbinds[old_key] -= kb_name
					if(!length(kbinds[old_key]))
						kbinds -= old_key
				INVOKE_ASYNC(owner, TYPE_PROC_REF(/client, set_macros))
				prefs.save_preferences()
				return

			new_key = GLOB._kbMap[new_key] || new_key
			if(SSinput.blacklisted_keys[new_key])
				tgui_alert(owner, "[new_key] can't be bound. [SSinput.blacklisted_keys[new_key]]", "Keybind Error")
				return TRUE
			if(SSinput.warn_keys[new_key] && tgui_alert(owner, "Binding [new_key] can cause problems. [SSinput.warn_keys[new_key]]", "Keybind Warning", list("Bind", "Cancel")) != "Bind")
				return TRUE
			if(!prefs.hotkeys && SSinput.is_printable(new_key) && tgui_alert(owner, "[new_key] will do nothing in Focus Chat mode.", "Keybind Warning", list("Bind", "Cancel")) != "Bind")
				return TRUE
			if(!owner) // they may have left while the alert was open.
				return TRUE
			owner.reset_held_keys()
			kbinds = prefs.key_bindings

			// no separator; keyDown() looks combinations up as CtrlShiftW.
			var/full_key = ""
			for(var/modifier in sortList(params["key_mods"]))
				full_key += GLOB._kbMap[modifier] || modifier
			full_key += new_key

			if(kb_name in kbinds[full_key]) //We pressed the same key combination that was already bound here, so let's remove to re-add and re-sort.
				kbinds[full_key] -= kb_name

			if(kbinds[old_key])
				kbinds[old_key] -= kb_name
				if(!length(kbinds[old_key]))
					kbinds -= old_key

			kbinds[full_key] += list(kb_name)
			kbinds[full_key] = sortList(kbinds[full_key])

			prefs.save_preferences()
			INVOKE_ASYNC(owner, TYPE_PROC_REF(/client, set_macros))
			return TRUE

		if("clear_keybind")
			var/list/kbinds = prefs.key_bindings
			var/kb_name = params["keybinding"]
			var/list/keys = params["key"]
			if(!islist(keys))
				return

			owner.reset_held_keys()
			for(var/key in keys)
				if(kbinds[key])
					kbinds[key] -= kb_name
					if(!length(kbinds[key]))
						kbinds -= key

			prefs.save_preferences()
			INVOKE_ASYNC(owner, TYPE_PROC_REF(/client, set_macros))
			return TRUE

		if("clear_all_keybinds")
			var/choice = tgui_alert(owner, "Would you prefer 'hotkey' or 'classic' defaults?", "Setup keybindings", list("Hotkey", "Classic", "Cancel"))
			if(!owner || !choice || choice == "Cancel")
				return TRUE
			owner.reset_held_keys()
			prefs.key_bindings = (choice == "Hotkey") ? deepCopyList(GLOB.hotkey_keybinding_list_by_key) : deepCopyList(GLOB.classic_keybinding_list_by_key)
			// changing the mode already rebuilds the macros; staying in the same mode doesn't.
			if(!owner.set_preference(/datum/client_preference/hotkey_mode, choice == "Hotkey" ? GLOB.PREF_HOTKEY : GLOB.PREF_FOCUS_CHAT))
				INVOKE_ASYNC(owner, TYPE_PROC_REF(/client, set_macros))
			prefs.save_preferences()
			return TRUE
