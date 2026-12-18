/datum/holomap_holder
	var/image/holomap
	var/atom/movable/parent
	var/offset_x = 0
	var/offset_y = 0
	var/list/viewer_map = list()

/datum/holomap_holder/New(parent, icon/holomap_icon)
	src.parent = parent
	holomap = image(holomap_icon)
	holomap.plane = FULLSCREEN_PLANE
	if(length(GLOB.using_map.holomap_offsets))
		offset_x = GLOB.using_map.holomap_offsets[1]
		offset_y = GLOB.using_map.holomap_offsets[2]
	else
		offset_x = round((HOLOMAP_SIZE - world.maxx) / 2)
		offset_y = round((HOLOMAP_SIZE - world.maxy) / 2)

/datum/holomap_holder/Destroy()
	remove_all_viewers()
	parent = null
	return ..()

/datum/holomap_holder/proc/remove_all_viewers()
	for(var/mob/viewer in viewer_map.Copy())
		remove_viewer(viewer, TRUE)

/datum/holomap_holder/proc/remove_viewer(mob/viewer, immediately)
	if(!(viewer in viewer_map))
		return FALSE

	var/image/holomap_image = viewer_map[viewer]
	viewer_map -= viewer

	UnregisterSignal(viewer, COMSIG_MOB_LOGOUT)

	if(immediately)
		holomap_image.loc = null
		if(viewer.client)
			viewer.client.images -= holomap_image
	else
		animate(holomap_image, alpha = 0, time = 5, easing = LINEAR_EASING)
		addtimer(CALLBACK(src, PROC_REF(remove_image_delayed), viewer, holomap_image), 0.5 SECONDS)

	SEND_SIGNAL(src, COMSIG_HOLOMAP_VIEWER_REMOVED, viewer)
	return TRUE

/datum/holomap_holder/proc/show_to(mob/user)
	if(!user.client)
		return FALSE

	var/image/holomap_image = get_image()
	holomap_image.alpha = 0
	holomap_image.loc = GLOB.global_hud.holomap
	user.client.screen |= GLOB.global_hud.holomap
	user.client.images += holomap_image

	viewer_map[user] = holomap_image

	animate(holomap_image, alpha = 255, time = 5, easing = LINEAR_EASING)
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(viewer_logout))

	SEND_SIGNAL(src, COMSIG_HOLOMAP_VIEWER_GAINED, user)
	return holomap_image

/datum/holomap_holder/proc/viewer_logout(mob/source)
	SIGNAL_HANDLER
	remove_viewer(source, TRUE)

/datum/holomap_holder/proc/remove_image_delayed(mob/viewer, image/holomap_image)
	holomap_image.loc = null

	if(QDELETED(viewer) || !viewer?.client)
		return

	viewer.client.images -= holomap_image

/datum/holomap_holder/proc/get_image() as /image
	var/image/out = image(holomap)
	out.appearance = holomap.appearance
	return out

/datum/holomap_holder/proc/you_are_here(image/map, atom/loc)
	var/turf/T = get_turf(loc)
	if(!T)
		return
	var/image/I = image('icons/hud/holomap/holomap_markers.dmi', "you")
	I.pixel_x = T.x + offset_x - 6
	I.pixel_y = T.y + offset_y - 6
	map.overlays += I

/datum/holomap_holder/station

/datum/holomap_holder/station/New(parent, icon/holomap_icon)
	..()
	var/image/I = image('icons/hud/holomap/holomap_64x64.dmi', "legend")
	I.pixel_x = round(HOLOMAP_SIZE / 6)
	I.pixel_y = round(HOLOMAP_SIZE * 0.75)
	holomap.overlays += I

	I = image('icons/hud/holomap/holomap_64x64.dmi', "youarehere")
	I.pixel_x = round(HOLOMAP_SIZE / 6)
	I.pixel_y = round(HOLOMAP_SIZE * 0.75)
	holomap.overlays += I

/datum/holomap_holder/station/get_image()
	. = ..()
	if(parent)
		you_are_here(., parent)

/datum/holomap_holder/invalid

/datum/holomap_holder/invalid/New(parent, icon/holomap_icon)
	holomap_icon = SSholomap.invalid_holomap_icon
	..()

/datum/holomap_holder/invalid/you_are_here(image/map, atom/loc)
	return
