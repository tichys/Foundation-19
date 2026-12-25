// Set a client's focus to an object and override these procs on that object to let it handle keypresses

/datum/proc/key_down(key, client/user) // Called when a key is pressed down initially
	return
/datum/proc/key_up(key, client/user) // Called when a key is released
	return
/datum/proc/keyLoop(client/user) // Called once every frame
	set waitfor = FALSE
	return

// removes all the existing macros
/client/proc/erase_all_macros()
	var/erase_output = ""
	var/list/macro_set = params2list(winget(src, "default.*", "command")) // The third arg doesnt matter here as we're just removing them all
	for(var/k in 1 to length(macro_set))
		var/list/split_name = splittext(macro_set[k], ".")
		if(split_name[2] in SSinput.protected_macro_ids)
			continue
		var/macro_name = "[split_name[1]].[split_name[2]]" // [3] is "command"
		erase_output = "[erase_output];[macro_name].parent=null"
	winset(src, null, erase_output)

// rebuilds this client's macros; a call made during a rebuild queues one more pass instead of overlapping it.
/client/proc/set_macros()
	set waitfor = FALSE

	if(macro_update_running)
		macro_update_queued = TRUE
		return

	macro_update_running = TRUE
	do
		macro_update_queued = FALSE
		apply_macros() // a runtime in here only ends this call; the flag below still gets cleared.
	while(macro_update_queued)
	macro_update_running = FALSE

// only set_macros() should call this.
/client/proc/apply_macros()
	if(!SSinput.initialized || !prefs?.key_bindings)
		return // too early; SSinput or /client/New() calls again once both are ready.

	reset_held_keys()
	erase_all_macros()

	for(var/key in SSinput.core_macro_set)
		winset(src, "core-\ref[key]", "parent=default;name=[key];command=[SSinput.core_macro_set[key]]")
	for(var/key in SSinput.modifier_set)
		winset(src, "modifier-\ref[key]", "parent=default;name=[key];command=[SSinput.modifier_set[key]]")

	var/list/masked_keys = list()
	var/list/added_macros = list()
	for(var/key in prefs.key_bindings)
		var/base_key = SSinput.get_base_key(key)
		if(!base_key || base_key == "None" || base_key == "Unbound" || SSinput.core_macro_set[base_key])
			continue
		if(!prefs.hotkeys && SSinput.is_printable(key))
			masked_keys += key
			continue
		if(is_communication_key(key))
			continue // update_special_keybinds() gives it a macro of its own.

		// one macro covers every combination of its key; a key that opens chat needs them spelled out.
		var/macro_name = is_communication_key(base_key) ? SSinput.get_macro_name(key) : base_key
		if(added_macros[macro_name])
			continue
		added_macros[macro_name] = TRUE
		var/macro_id = "personal-[length(added_macros)]"
		winset(src, macro_id, list("parent" = "default", "name" = macro_name, "command" = "KeyDown [base_key]"))
		winset(src, "[macro_id]-UP", list("parent" = "default", "name" = "[base_key]+UP", "command" = "KeyUp [base_key]"))

	winset(src, null, "input.focus=true")
	update_special_keybinds()

	if(length(masked_keys) && get_preference_value(/datum/client_preference/focus_chat_warning) == GLOB.PREF_YES)
		to_chat(src, SPAN_WARNING("Focus Chat is on, so these keybinds won't work: [jointext(masked_keys, ", ")]."))

// TRUE when this exact key opens one of the chat prompts.
/client/proc/is_communication_key(key)
	for(var/binding_name in prefs.key_bindings[key])
		if(binding_name in list("Say", "OOC", "LOOC", "Me"))
			return TRUE
	return FALSE

// byond bug ID:2694120
/client/verb/reset_macros_wrapper()
	set category = "OOC"
	set name = "Fix Keybindings"

	reset_macros()

/client/proc/reset_macros(skip_alert = FALSE)
	var/ans
	if(!skip_alert)
		ans = alert(src, "Change your keyboard language to ENG and press Ok", "Reset macros")

	if(skip_alert || ans == "Ok")
		prefs?.check_keybindings()
		set_macros()
		to_chat(src, SPAN_NOTICE("Keybindings were fixed.")) // not yet but set_macros works fast enough

/**
 * Manually clears any held keys, in case due to lag or other undefined behavior a key gets stuck.
 *
 * Hardcoded to the ESC key.
 */
/client/verb/reset_held_keys()
	set name = "Reset Held Keys"
	set hidden = TRUE

	for(var/key in keys_held)
		keyUp(key)

	//In case one got stuck and the previous loop didn't clean it, somehow.
	for(var/key in key_combos_held)
		keyUp(key)
