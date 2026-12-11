/datum/keybinding
	var/list/hotkey_keys
	var/list/classic_keys
	var/name
	var/full_name
	var/description = ""
	var/category = CATEGORY_MISC

/datum/keybinding/New()
	// Default keys to the master "hotkey_keys"
	if(LAZYLEN(hotkey_keys) && !LAZYLEN(classic_keys))
		classic_keys = hotkey_keys.Copy()

/datum/keybinding/proc/down(client/user)
	return FALSE

/datum/keybinding/proc/up(client/user)
	return FALSE

/datum/keybinding/proc/can_use(client/user)
	return TRUE

// Hotkeys Help: a searchable/scrollable reference of the user's bound keys.
GLOBAL_DATUM_INIT(hotkeys_help, /datum/hotkeys_help, new)

/datum/hotkeys_help/tgui_state(mob/user)
	return GLOB.always_tgui_state

/datum/hotkeys_help/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HotkeysHelp")
		ui.open()

/datum/hotkeys_help/tgui_data(mob/user)
	var/list/keys_list = list()
	var/client/C = user.client
	if(!C || !C.prefs)
		return list("hotkeys" = keys_list)
	var/list/key_bindings = C.prefs.key_bindings
	var/list/sorted_keys = list()
	for(var/key in key_bindings)
		if(key == "None" || key == "Unbound")
			continue
		sorted_keys += key
	sortTim(sorted_keys, cmp = GLOBAL_PROC_REF(cmp_text_asc))
	for(var/key in sorted_keys)
		var/list/binding_names = list()
		for(var/kb_name in key_bindings[key])
			var/datum/keybinding/binding = GLOB.keybindings_by_name[kb_name]
			if(!binding)
				continue
			binding_names += list(list(
				"name" = binding.full_name,
				"desc" = binding.description,
			))
		if(!length(binding_names))
			continue
		keys_list += list(list(
			"key" = key,
			"bindings" = binding_names,
		))
	return list("hotkeys" = keys_list)

/client/verb/hotkeys_help()
	set name = "Hotkeys Help"
	set category = "OOC"
	if(!mob)
		return
	GLOB.hotkeys_help.tgui_interact(mob)
