/datum/unit_test/focus_chat_keybinds_shall_be_unprintable
	name = "INPUT: Focus Chat Default Keybinds Shall Be Unprintable"

/datum/unit_test/focus_chat_keybinds_shall_be_unprintable/start_test()
	var/list/bad_bindings = list()
	for(var/binding_name in GLOB.keybindings_by_name)
		var/datum/keybinding/binding = GLOB.keybindings_by_name[binding_name]
		if(!length(binding.classic_keys))
			bad_bindings += "[binding.type] has no classic_keys"
			continue
		for(var/key in binding.classic_keys)
			if(key != "Unbound" && SSinput.is_printable(key))
				bad_bindings += "[binding.type] uses [key]"

	if(length(bad_bindings))
		fail("[length(bad_bindings)] bad Focus Chat default\s: [jointext(bad_bindings, "; ")]")
	else
		pass("Every Focus Chat default is unprintable or Unbound.")

	return TRUE
