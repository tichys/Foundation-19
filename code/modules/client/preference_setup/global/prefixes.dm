/decl/prefix
	decl_flags = DECL_FLAG_MANDATORY_UID
	var/name
	var/default_key
	var/is_locked = FALSE

/decl/prefix/language
	uid = "prefix_language"
	name = "Language"
	default_key = ","

/decl/prefix/radio_channel_selection
	uid = "prefix_radio_channel_selection"
	name = "Radio, channel selection"
	default_key = ":"
	is_locked = TRUE

/decl/prefix/radio_main_channel
	uid = "prefix_radio_main_channel"
	name = "Radio, main channel"
	default_key = ";"

/decl/prefix/audible_emote
	uid = "prefix_audible_emote"
	name = "Emote, audible"
	default_key = "!"

/decl/prefix/visible_emote
	uid = "prefix_visible_emote"
	name = "Emote, visible"
	default_key = "^"

/decl/prefix/custom_emote
	uid = "prefix_custom_emote"
	name = "Emote, custom"
	default_key = "*"
