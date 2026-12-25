SUBSYSTEM_DEF(input)
	name = "Input"
	wait = 1 //SS_TICKER means this runs every tick
	init_order = SS_INIT_INPUT
	flags = SS_TICKER
	priority = SS_PRIORITY_INPUT
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY

	/// Hard-wired macros with special behaviour; every client gets these
	var/list/core_macro_set
	/// Macros that report the modifier keys; every client gets these. Ctrl is missing because the skin's protected macros report it
	var/list/modifier_set
	/// Lookup of the keys that type nothing, so Focus Chat can bind them
	var/list/unprintables_cache
	/// IDs of skin macros that /client/proc/erase_all_macros() leaves alone
	var/list/protected_macro_ids
	/// Keys that can be bound after a warning; key = reason
	var/list/warn_keys
	/// Keys that can't be bound at all; key = reason
	var/list/blacklisted_keys
	/// Matches the modifiers in a saved key such as CtrlShiftW
	var/regex/modifier_regex

/datum/controller/subsystem/input/Initialize()
	setup_default_macro_sets()

	initialized = TRUE

	refresh_client_macro_sets()
	return ..()

// This is for when macro sets are eventualy datumized
/datum/controller/subsystem/input/proc/setup_default_macro_sets()
	modifier_regex = regex("(Alt|Ctrl|Shift)", "g")
	core_macro_set = list(
		"Back" = "\".winset \\\"outputwindow.input.text=\\\"\\\"\\\"\"",
		"Tab" = "\".winset \\\"outputwindow.input.focus=true ? mapwindow.map.focus=true : outputwindow.input.focus=true\\\"\"",
		"Escape" = "Reset-Held-Keys",
	)
	modifier_set = list(
		"Alt" = "\"KeyDown Alt\"",
		"Alt+UP" = "\"KeyUp Alt\"",
		"Shift" = "\"KeyDown Shift\"",
		"Shift+UP" = "\"KeyUp Shift\"",
	)
	protected_macro_ids = list(
		"PROTECTED-Ctrl",
		"PROTECTED-CtrlUp",
	)
	// every key in core_macro_set belongs here too.
	blacklisted_keys = list(
		"Back" = "It always clears the chat bar.",
		"Tab" = "It always switches between the chat bar and the map.",
		"Escape" = "It always releases every held key.",
	)
	warn_keys = list(
		"C" = "It can stop you from copying text out of the chat.",
		"V" = "It can stop you from pasting text into the chat bar.",
	)
	unprintables_cache = list()
	for(var/key in list(
		"Alt", "Ctrl", "Shift",
		"North", "South", "East", "West",
		"Northwest", "Northeast", "Southwest", "Southeast", "Center",
		"Return", "Escape", "Insert", "Delete", "Pause", "Play", "Help",
		"Select", "Execute", "Snapshot", "Attn", "CrSel", "ExSel", "ErEOF", "Zoom", "PA1", "OEMClear",
		"LWin", "RWin", "Apps",
		"Multiply", "Add", "Separator", "Subtract", "Decimal", "Divide",
	))
		unprintables_cache[key] = TRUE
	for(var/number in 0 to 9)
		unprintables_cache["Numpad[number]"] = TRUE
	for(var/number in 1 to 24)
		unprintables_cache["F[number]"] = TRUE

// strips the modifiers from a saved key; CtrlShiftW gives W and a lone modifier gives an empty string
/datum/controller/subsystem/input/proc/get_base_key(key)
	return replacetext(key, modifier_regex, "")

// turns a saved key into the name the skin expects; CtrlShiftW gives Ctrl+Shift+W
/datum/controller/subsystem/input/proc/get_macro_name(key)
	return get_base_key(key) ? replacetext(key, modifier_regex, "$1+") : key

// TRUE when Focus Chat ignores this key because it types a character
/datum/controller/subsystem/input/proc/is_printable(key)
	var/base_key = get_base_key(key)
	return base_key && !unprintables_cache[base_key]

// Badmins just wanna have fun d
/datum/controller/subsystem/input/proc/refresh_client_macro_sets()
	var/list/clients_list = GLOB.clients
	for(var/client/C in clients_list)
		C.set_macros()

/datum/controller/subsystem/input/fire()
	for(var/client/C in GLOB.clients)
		C.keyLoop()
