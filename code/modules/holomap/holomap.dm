/obj/machinery/holomap
	name = "station map"
	desc = "A monitor containing a map of the station."
	icon = 'icons/obj/machines/station_map.dmi'
	icon_state = "station_map"
	anchored = TRUE
	density = FALSE
	use_power = POWER_USE_IDLE
	idle_power_usage = 10
	active_power_usage = 500
	layer = ABOVE_WINDOW_LAYER
	uncreated_component_parts = null
	construct_state = /decl/machine_construction/default/panel_closed
	base_type = /obj/machinery/holomap
	light_color = "#64c864"

	var/light_power_on = 1
	var/light_range_on = 2

	var/datum/holomap_holder/holomap
	var/bogus = FALSE
	var/initial_z = null

/obj/machinery/holomap/Initialize()
	. = ..()
	initial_z = z
	if(SSholomap.initialized)
		setup_holomap()
	else
		RegisterSignal(SSdcs, COMSIG_GLOB_HOLOMAPS_READY, PROC_REF(setup_holomap))
	update_icon()

/obj/machinery/holomap/Destroy()
	QDEL_NULL(holomap)
	return ..()

/obj/machinery/holomap/setDir(ndir)
	. = ..()
	switch(dir)
		if(NORTH)
			pixel_y = 32
		if(SOUTH)
			pixel_y = -32
		if(EAST)
			pixel_x = 32
		if(WEST)
			pixel_x = -32
	update_icon()

/obj/machinery/holomap/on_update_icon()
	. = ..()
	cut_overlays()
	var/powered = !inoperable()
	if(powered)
		icon_state = (holomap && length(holomap.viewer_map)) ? "station_map_activate" : "station_map"
		set_light(0.8, 0.1, 2, 2, "#64c864")
	else
		icon_state = "station_map0"
		set_light(0)

	var/image/floor_image = image(icon, "station_map_floor")
	floor_image.dir = dir
	floor_image.pixel_x = -pixel_x
	floor_image.pixel_y = -pixel_y
	add_overlay(floor_image)

	if(powered && !bogus && SSholomap.initialized && initial_z && (initial_z <= length(SSholomap.minimaps)))
		var/list/mini = SSholomap.minimaps[initial_z]
		if(mini && mini["[dir]"])
			add_overlay(mini["[dir]"])

	if(panel_open)
		add_overlay("station_map-panel")

/obj/machinery/holomap/power_change()
	. = ..()
	if(inoperable() && holomap)
		holomap.remove_all_viewers()

/obj/machinery/holomap/interface_interact(mob/user)
	. = TRUE
	if(inoperable() || !holomap)
		return
	if(holomap.viewer_map[user])
		holomap.remove_viewer(user)
		return
	holomap.show_to(user)

/obj/machinery/holomap/proc/setup_holomap(datum/source = null)
	SIGNAL_HANDLER
	UnregisterSignal(SSdcs, COMSIG_GLOB_HOLOMAPS_READY)

	var/icon/I = SSholomap.get_holomap(initial_z)
	if(isnull(I))
		bogus = TRUE
		holomap = new /datum/holomap_holder/invalid(src, null)
	else
		holomap = new(src, I)

	RegisterSignal(holomap, COMSIG_HOLOMAP_VIEWER_REMOVED, PROC_REF(holomap_viewer_gone))
	RegisterSignal(holomap, COMSIG_HOLOMAP_VIEWER_GAINED, PROC_REF(holomap_viewer_gain))
	update_icon()

/obj/machinery/holomap/proc/holomap_viewer_gain(datum/source, mob/viewer)
	SIGNAL_HANDLER
	update_use_power(POWER_USE_ACTIVE)
	update_icon()
	RegisterSignal(viewer, COMSIG_MOVED, PROC_REF(viewer_moved))

/obj/machinery/holomap/proc/holomap_viewer_gone(datum/source, mob/viewer)
	SIGNAL_HANDLER
	if(!length(holomap?.viewer_map))
		update_use_power(POWER_USE_IDLE)
	update_icon()
	UnregisterSignal(viewer, COMSIG_MOVED)

/obj/machinery/holomap/proc/viewer_moved(mob/source)
	SIGNAL_HANDLER
	if(source.z && source.Adjacent(src))
		return
	holomap.remove_viewer(source)
