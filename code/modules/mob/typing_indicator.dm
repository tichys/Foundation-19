/*Typing indicators, when a mob uses the F3/F4 keys to bring the say/emote input boxes up this little buddy is
made and follows them around until they are done (or something bad happens), helps tell nearby people that 'hey!
I IS TYPIN'!'
*/

/mob
	var/atom/movable/overlay/typing_indicator/typing_indicator = null

/atom/movable/overlay/typing_indicator
	follow_proc = TYPE_PROC_REF(/atom/movable/overlay/typing_indicator, follow_master)
	icon = 'icons/mob/talk.dmi'
	icon_state = "typing"

/atom/movable/overlay/typing_indicator/Initialize()
	. = ..()
	if(!istype(master, /mob))
		crash_with("Master of typing_indicator has invalid type: [master.type].")

/atom/movable/overlay/typing_indicator/Destroy()
	var/mob/M = master
	if(M)
		M.typing_indicator = null
	. = ..()

/atom/movable/overlay/typing_indicator/SetInitLoc()
	forceMove(get_turf(master))

// borrow the master's glide so the bubble slides with them instead of reaching the next turf first at the default speed
// hidden while inside anything, since the mob is off the map and a carried closet or holder never moves the bubble
/atom/movable/overlay/typing_indicator/proc/follow_master(atom/movable/am, old_loc, new_loc)
	glide_size = am.glide_size
	if(!isturf(new_loc))
		set_invisibility(INVISIBILITY_MAXIMUM)
	move_to_turf_or_null(am, old_loc, new_loc)

/mob/proc/create_typing_indicator()
	if(client && !stat && get_preference_value(/datum/client_preference/show_typing_indicator) == GLOB.PREF_SHOW && !src.is_cloaked() && isturf(src.loc))
		if(!typing_indicator)
			typing_indicator = new(src)
		typing_indicator.set_invisibility(0)
		typing_indicator.update_above()

/mob/proc/remove_typing_indicator() // A bit excessive, but goes with the creation of the indicator I suppose
	if(typing_indicator)
		typing_indicator.set_invisibility(INVISIBILITY_MAXIMUM)
		typing_indicator.update_above()

/mob/set_stat(new_stat)
	. = ..()
	if(.)
		remove_typing_indicator()

/mob/Logout()
	remove_typing_indicator()
	. = ..()

/mob/verb/say_wrapper()
	set name = ".Say"
	set hidden = 1

	create_typing_indicator()
	var/message = input("","say (text)") as text|null
	remove_typing_indicator()
	if(message)
		say_verb(message)

/mob/verb/whisper_wrapper()
	set name = ".Whisper"
	set hidden = 1

	create_typing_indicator()
	var/message = tgui_input_text(src, "Enter a message to whisper.", "Whisper")
	remove_typing_indicator()
	if(message && ishuman(src))
		whisper(message)

/mob/verb/me_wrapper()
	set name = ".Me"
	set hidden = 1

	create_typing_indicator()
	var/message = tgui_input_text(src, "Enter an emote.", "Me")
	remove_typing_indicator()
	if(message)
		me_verb(message)