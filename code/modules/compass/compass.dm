#define COMPASS_INTERVAL       3
#define COMPASS_PERIOD        15
#define COMPASS_LABEL_OFFSET 150

/image/compass_marker
	maptext_height = 64
	maptext_width = 128
	maptext_x = -48
	maptext_y = -32

/obj/compass_holder
	icon = null
	icon_state = null
	screen_loc = "CENTER,CENTER"

	var/mob/owner
	var/show_heading = TRUE
	var/image/compass_heading_marker
	var/list/compass_static_labels

	var/static/list/angle_step_to_dir = list(
		"N",
		"NE",
		"E",
		"SE",
		"S",
		"SW",
		"W",
		"NW",
		"N",
	)

/obj/compass_holder/Initialize()
	. = ..()
	compass_heading_marker = new /image/compass_marker
	compass_heading_marker.maptext = "<center><font color = '#00ffffff' size = 2><b>?</b></font></center>"
	compass_heading_marker.filters = filter(type = "drop_shadow", color = "#00ffffaa", size = 2, offset = 1, x = 0, y = 0)
	compass_heading_marker.layer = UNDER_HUD_LAYER
	compass_heading_marker.plane = HUD_PLANE
	for(var/i in 0 to (360 / COMPASS_PERIOD) - 1)
		var/image/I = new /image/compass_marker
		I.loc = src
		var/str
		var/str_col
		if(i % COMPASS_INTERVAL == 0)
			var/angle = i * COMPASS_PERIOD
			str = angle_step_to_dir[clamp(round(angle / 45) + 1, 1, length(angle_step_to_dir))]
			str_col = "#ffffffaa"
		else
			str = "?"
			str_col = "#aaaaaa88"
		I.maptext = "<center><font color = '[str_col]' size = '1px'><b>[str]</b></font></center>"
		var/matrix/M = matrix()
		M.Translate(0, COMPASS_LABEL_OFFSET)
		M.Turn(COMPASS_PERIOD * i)
		I.transform = M
		I.filters = filter(type = "drop_shadow", color = "#77777777", size = 2, offset = 1, x = 0, y = 0)
		I.layer = UNDER_HUD_LAYER
		I.plane = HUD_PLANE
		LAZYADD(compass_static_labels, I)
	update_compass()

/obj/compass_holder/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	compass_heading_marker = null
	compass_static_labels = null
	owner = null
	return ..()

/obj/compass_holder/Process(wait, times_fired, datum/controller/subsystem/processing/subsystem)
	if(!owner || QDELETED(owner))
		return PROCESS_KILL
	update_compass()

/obj/compass_holder/proc/get_heading()
	if(owner)
		return dir2angle(owner.dir)
	return 0

/obj/compass_holder/proc/update_compass()
	if(show_heading)
		var/matrix/M = matrix()
		M.Translate(0, round(COMPASS_LABEL_OFFSET - 35))
		M.Turn(get_heading())
		compass_heading_marker.transform = M
	var/list/new_overlays = list()
	if(compass_static_labels)
		new_overlays |= compass_static_labels
	if(show_heading)
		new_overlays |= compass_heading_marker
	overlays = new_overlays

/mob/verb/toggle_compass()
	set name = "Toggle Compass"
	set category = "OOC"
	set desc = "Show or hide a directional compass on your HUD."

	if(!client)
		return
	var/obj/compass_holder/existing = locate() in client.screen
	if(existing)
		client.screen -= existing
		qdel(existing)
		to_chat(src, SPAN_NOTICE("You disable your compass."))
		return
	var/obj/compass_holder/compass = new(null)
	compass.owner = src
	compass.show_heading = TRUE
	START_PROCESSING(SSprocessing, compass)
	compass.update_compass()
	client.screen += compass
	to_chat(src, SPAN_NOTICE("You enable your compass."))

#undef COMPASS_INTERVAL
#undef COMPASS_PERIOD
#undef COMPASS_LABEL_OFFSET
