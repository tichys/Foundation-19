/// Play a screen text on a mob. Queues behind any already-running text.
/mob/proc/play_screen_text(text, alert = /atom/movable/screen/text/screen_text)
	set waitfor = FALSE
	if(!client)
		return

	var/atom/movable/screen/text/screen_text/text_box
	if(ispath(alert))
		text_box = new alert()
	else
		text_box = alert

	if(text)
		text_box.text_to_play = text

	LAZYADD(client.screen_texts, text_box)
	text_box.owner_ref = weakref(client)

	if(LAZYLEN(client.screen_texts) == 1) // one at a time, for readability
		INVOKE_ASYNC(text_box, TYPE_PROC_REF(/atom/movable/screen/text/screen_text, play_to_client))
	return text_box

/atom/movable/screen/text/screen_text
	icon = null
	icon_state = null
	alpha = 255
	plane = HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	maptext_height = 64
	maptext_width = 480
	maptext_x = 0
	maptext_y = 0
	screen_loc = "LEFT,TOP-3"

	/// Weak reference to the client this belongs to.
	var/weakref/owner_ref

	/// Fade-in time as printing starts.
	var/fade_in_time = 0
	/// Delay before fading out once printing is finished.
	var/fade_out_delay = 8 SECONDS
	/// Duration of the fade-out.
	var/fade_out_time = 0.5 SECONDS
	/// Delay between revealing each letter.
	var/play_delay = 1

	/// Opening styling for the message.
	var/style_open = "<span class='maptext' style='font-size:20pt;text-align:center' valign='top'>"
	/// Closing styling for the message.
	var/style_close = "</span>"
	/// The text we will print.
	var/text_to_play
	/// Should this automatically end after playing?
	var/auto_end = TRUE

/atom/movable/screen/text/screen_text/Destroy()
	if(owner_ref)
		remove_from_screen()
	return ..()

/// Print this screen text to its owning client.
/atom/movable/screen/text/screen_text/proc/play_to_client()
	var/client/owner = owner_ref?.resolve()
	if(!owner)
		return

	owner.screen += src

	if(fade_in_time)
		animate(src, alpha = 255, time = fade_in_time)

	var/in_tag = FALSE
	for(var/i = 1 to length_char(text_to_play))
		var/ch = copytext_char(text_to_play, i, i + 1)
		if(ch == "<")
			in_tag = TRUE
		else if(ch == ">")
			in_tag = FALSE
		maptext = "[style_open][copytext_char(text_to_play, 1, i + 1)][style_close]"
		if(QDELETED(src))
			return
		if(!in_tag) // don't waste a tick per HTML tag character
			sleep(play_delay)

	if(auto_end)
		addtimer(CALLBACK(src, PROC_REF(fade_out)), fade_out_delay)

/// Fade out after the configured delay.
/atom/movable/screen/text/screen_text/proc/fade_out()
	if(!fade_out_time)
		end_play()
		return
	animate(src, alpha = 0, time = fade_out_time)
	addtimer(CALLBACK(src, PROC_REF(end_play)), fade_out_time)

/// Finish playing and remove ourselves, starting the next queued text.
/atom/movable/screen/text/screen_text/proc/end_play()
	remove_and_play_next()
	qdel(src)

/// Remove from the client's screen and start the next queued text if present.
/atom/movable/screen/text/screen_text/proc/remove_and_play_next()
	var/client/owner = owner_ref?.resolve()
	if(isnull(owner))
		return

	remove_from_screen()
	if(!LAZYLEN(owner.screen_texts))
		return
	INVOKE_ASYNC(owner.screen_texts[1], PROC_REF(play_to_client))

/atom/movable/screen/text/screen_text/proc/remove_from_screen()
	var/client/owner = owner_ref?.resolve()
	if(isnull(owner))
		return

	owner.screen -= src
	LAZYREMOVE(owner.screen_texts, src)

/atom/movable/screen/text/screen_text/picture
	maptext_x = 0
	maptext_y = 0
	style_open = "<span class='maptext' style='font-size:20pt;text-align:left' valign='top'>"
	style_close = "</span>"

	/// Image shown to the left of the text.
	var/image_file = 'icons/hud/screen_alerts.dmi'
	var/image_state
	var/image_to_play_offset_y = 48
	var/image_to_play_offset_x = 32

/atom/movable/screen/text/screen_text/picture/play_to_client()
	if(image_state)
		overlays += image(image_file, image_state, pixel_y = image_to_play_offset_y, pixel_x = image_to_play_offset_x)
	..()

/atom/movable/screen/text/screen_text/picture/hardsuit_visor
	play_delay = 0.4
	style_open = "<span class='maptext' style='font-size:24pt;text-align:center' valign='top'>"
	style_close = "</span>"
	image_state = "exclamation"

/atom/movable/screen/text/screen_text/admin_announce
	plane = ABOVE_HUD_PLANE
	screen_loc = "RIGHT-3,TOP-3"
	style_open = "<span class='vga' style='font-size:12px;color:white;text-align:center;-dm-text-outline: 1px black;font-style:italic' valign='top'>"
	style_close = "</span>"

	maptext_width = 256
	maptext_height = 256
	maptext_x = -128
	maptext_y = -256
	play_delay = 0.2
	fade_out_delay = 15 SECONDS

/atom/movable/screen/text/screen_text/atom_hud
	screen_loc = "WEST+25%,CENTER+2"
	style_open = "<span class='maptext' style='font-size:20pt;color:#e125257d' valign='top'>"
	style_close = "</span>"

	maptext_width = 128
	maptext_height = 256
	maptext_x = -64
	maptext_y = -192
	play_delay = 0.5
	auto_end = FALSE

// Cinematic red banner shown to the whole crew when the site escalates to a
// severe security level (code red and above).
/atom/movable/screen/text/screen_text/security_alert
	plane = ABOVE_HUD_PLANE
	screen_loc = "CENTER,TOP-2"
	style_open = "<span class='maptext' style='font-size:24pt;text-align:center;color:#e12525;font-weight:bold;-dm-text-outline: 2px black' valign='top'>"
	style_close = "</span>"

	maptext_width = 512
	maptext_height = 64
	maptext_x = -256
	maptext_y = 0
	play_delay = 0.5
	fade_out_delay = 6 SECONDS

// Admin entry point so the screen-text system is usable without custom event
// code: pick a player, a message and one of the available styles.
/client/proc/cmd_admin_screen_text()
	set name = "Show Screen Text"
	set category = "Admin"
	set desc = "Display a cinematic typewriter message to a player."
	if(!check_rights(R_ADMIN, FALSE))
		return
	var/mob/target = input(src, "Who should see this message?", "Screen Text") as null|anything in GLOB.player_list
	if(!target)
		return
	var/text = input(src, "What should it say?", "Screen Text") as null|text
	if(!text)
		return
	var/list/styles = list(
		"Default" = /atom/movable/screen/text/screen_text,
		"Picture" = /atom/movable/screen/text/screen_text/picture,
		"Hardsuit Visor" = /atom/movable/screen/text/screen_text/picture/hardsuit_visor,
		"Admin Announce" = /atom/movable/screen/text/screen_text/admin_announce,
		"Atom HUD (persistent)" = /atom/movable/screen/text/screen_text/atom_hud,
	)
	var/style_choice = input(src, "Which style?", "Screen Text") as null|anything in styles
	if(!style_choice)
		return
	var/atom/movable/screen/text/screen_text/box = target.play_screen_text(text, styles[style_choice])
	if(box && !box.auto_end)
		// Persistent styles (atom_hud) are cleared automatically so they don't
		// linger on the player's screen forever.
		addtimer(CALLBACK(box, TYPE_PROC_REF(/atom/movable/screen/text/screen_text, end_play)), 15 SECONDS)
	to_chat(src, SPAN_NOTICE("Sent screen text to [key_name(target)]."))
	log_admin("[key_name(src)] sent a screen text to [key_name(target)]: [text]")
	message_admins("[key_name_admin(src)] sent a screen text to [key_name_admin(target)].")
