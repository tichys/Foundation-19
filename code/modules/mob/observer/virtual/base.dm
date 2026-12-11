var/list/all_virtual_listeners = list()

/mob/observer/virtual
	icon = 'icons/mob/virtual.dmi'
	invisibility = INVISIBILITY_SYSTEM
	see_in_dark = SEE_IN_DARK_DEFAULT
	see_invisible = SEE_INVISIBLE_LIVING
	sight = SEE_SELF
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	virtual_mob = null
	no_z_overlay = TRUE

	var/atom/movable/host
	var/host_type = /atom/movable
	var/abilities = VIRTUAL_ABILITY_HEAR|VIRTUAL_ABILITY_SEE
	var/list/broadcast_methods

	var/static/list/overlay_icons

/mob/observer/virtual/New(location, atom/movable/host)
	..()
	if(!istype(host, host_type))
		CRASH("Received an unexpected host type. Expected [host_type], was [log_info_line(host)].")
	src.host = host
	RegisterSignal(host, COMSIG_MOVED, TYPE_PROC_REF(/atom/movable, move_to_turf_or_null))
	RegisterSignal(host, COMSIG_PARENT_QDELETING, PROC_REF(on_host_deleted))

	all_virtual_listeners += src

	update_icon()

/mob/observer/virtual/proc/on_host_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/mob/observer/virtual/Initialize()
	. = ..()
	STOP_PROCESSING(SSmobs, src)

/mob/observer/virtual/Destroy()
	if(host)
		if(host.virtual_mob == src)
			host.virtual_mob = null
		UnregisterSignal(host, list(COMSIG_MOVED, COMSIG_PARENT_QDELETING))
	all_virtual_listeners -= src
	host = null
	return ..()

/mob/observer/virtual/on_update_icon()
	if(!overlay_icons)
		overlay_icons = list()
		for(var/i_state in icon_states(icon))
			overlay_icons[i_state] = image(icon = icon, icon_state = i_state)
	cut_overlays()

	if(abilities & VIRTUAL_ABILITY_HEAR)
		add_overlay(overlay_icons["hear"])
	if(abilities & VIRTUAL_ABILITY_SEE)
		add_overlay(overlay_icons["see"])

/***********************
* Virtual Mob Creation *
***********************/
/atom/movable
	var/mob/observer/virtual/virtual_mob

/atom/movable/Initialize()
	. = ..()
	if(!follow_repository.excluded_subtypes[type] && follow_repository.followed_subtypes[type])
		follow_repository.add_subject(src)

	if(shall_have_virtual_mob())
		virtual_mob = new virtual_mob(get_turf(src), src)

/atom/movable/proc/shall_have_virtual_mob()
	return ispath(initial(virtual_mob))
