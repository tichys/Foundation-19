/mob/Logout()
	SEND_SIGNAL(src, COMSIG_MOB_LOGOUT)
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_MOB_LOGIN, src)

	SStgui.on_logout(src)
	GLOB.player_list -= src
	log_access("Logout: [key_name(src)]")
	handle_admin_logout()
	if(my_client)
		my_client.screen -= l_general
		my_client.screen -= l_plane
	QDEL_NULL(l_general)
	QDEL_NULL(l_plane)
	hide_client_images()
	clear_important_client_contents()
	lose_hearing_sensitivity()
	..()

	my_client = null
	return 1

/mob/proc/handle_admin_logout()
	if(GLOB.admin_datums[ckey] && GAME_STATE == RUNLEVEL_GAME) //Only report this stuff if we are currently playing.
		var/datum/admins/holder = GLOB.admin_datums[ckey]
		message_staff("[holder.rank] logout: [key_name(src)]")
		if(!GLOB.admins.len) //Apparently the admin logging out is no longer an admin at this point, so we have to check this towards 0 and not towards 1. Awell.
			send2adminirc("[key_name(src)] logged out - no more admins online.")
			if(config.delist_when_no_admins && config.hub_visible)
				world.update_hub_visibility(FALSE)
				send2adminirc("Updated hub visibility. The server is now invisible.")
