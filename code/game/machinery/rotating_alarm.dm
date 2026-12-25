/obj/spinning_light
	var/spin_rate = 1 SECOND
	var/_size = 48
	var/_factor = 0.5
	var/_ray_dens = 4
	var/_offset = 30
	var/_color = COLOR_ORANGE
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	layer = EYE_GLOW_LAYER
	mouse_opacity = 0


/obj/spinning_light/Initialize()
	. = ..()
	filters = filter(type="rays", size = _size, color = _color, factor = _factor, density = _ray_dens, flags = FILTER_OVERLAY, offset = _offset)

	alpha = 200

	//Rays start rotated which made synchronizing the scaling a bit difficult, so let's move it 45 degrees
	var/matrix/m = new
	var/matrix/test = new
	test.Turn(-45)
	var/matrix/squished = new
	squished.Scale(1, 0.5)
	animate(src, transform = test * m.Turn(90), spin_rate / 4, loop = -1)
	animate(transform = test * m.Turn(90), spin_rate / 4, loop = -1)
	animate(transform = test * m.Turn(90), spin_rate / 4, loop = -1)
	animate(transform = test * matrix(),   spin_rate / 4, loop = -1)


/obj/spinning_light/set_color(_color)
	filters = filter(type="rays", size = _size, color = _color, factor = _factor, density = _ray_dens, flags = FILTER_OVERLAY, offset = _offset)


/obj/machinery/rotating_alarm
	name = "industrial alarm"
	desc = "An industrial rotating alarm light."
	icon = 'icons/obj/structures/rotating_alarm.dmi'
	icon_state = "alarm"
	idle_power_usage = 0
	active_power_usage = 0
	anchored = TRUE

	var/on = FALSE
	var/low_alarm = FALSE
	var/construct_type = /obj/machinery/light_construct

	var/obj/spinning_light/spin_effect = null
	var/spin_color = COLOR_ORANGE

	var/alarm_light_color = COLOR_ORANGE
	/// This is an angle to rotate the colour of alarm and its light. Default is orange, so, a 45 degree angle clockwise will make it green
	var/angle = 0

	/// Reference to the sound player looping sound instance.
	var/sound_loop
	/// Sound file to loop when turned on.
	var/sound_file


/obj/machinery/rotating_alarm/Initialize()
	. = ..()

	//Setup colour
	var/list/color_matrix = color_rotation(angle)

	color = color_matrix

	set_color(alarm_light_color)

	update_direction_offsets(dir) //Set dir again so offsets update correctly


/obj/machinery/rotating_alarm/Destroy()
	set_off()
	QDEL_NULL(spin_effect)
	return ..()


/obj/machinery/rotating_alarm/start_on/Initialize()
	. = ..()
	if (. == INITIALIZE_HINT_QDEL)
		return
	set_on()


/obj/machinery/rotating_alarm/proc/update_direction_offsets(ndir)
	pixel_x = 0
	pixel_y = 0

	switch(ndir)
		if(NORTH)
			pixel_y = -13
		if(SOUTH)
			pixel_y = 28
		if(WEST)
			pixel_x = 20
		if(EAST)
			pixel_x = -20


/obj/machinery/rotating_alarm/proc/ensure_spin_effect()
	if (isnull(spin_effect))
		spin_effect = new /obj/spinning_light()
	return spin_effect


/obj/machinery/rotating_alarm/set_color(new_color)
	if (on && spin_effect)
		vis_contents -= spin_effect
	spin_color = new_color

	if (angle) // only generic alarms rotate hue; security_alarm keeps angle = 0
		var/HSV = RGBtoHSV(new_color)
		alarm_light_color = HSVtoRGB(RotateHue(HSV, angle))
	else
		alarm_light_color = new_color

	if (on)
		var/obj/spinning_light/effect = ensure_spin_effect()
		effect.set_color(spin_color)
		vis_contents += effect
		set_light(0.75, 0.5, 2, null, alarm_light_color) // refresh glow if already on


/obj/machinery/rotating_alarm/proc/set_on()
	if (on)
		return
	var/obj/spinning_light/effect = ensure_spin_effect()
	effect.set_color(spin_color)
	vis_contents += effect
	set_light(0.75, 0.5, 2, null, alarm_light_color)
	on = TRUE
	low_alarm = FALSE
	if (!sound_file)
		return
	sound_loop = GLOB.sound_player.PlayLoopingSound(
		src,
		"\ref[src]",
		sound_file,
		50,
		7
	)


/obj/machinery/rotating_alarm/proc/set_off()
	if (!on)
		return
	vis_contents -= spin_effect
	set_light(0)
	on = FALSE
	low_alarm = FALSE
	if (!sound_loop)
		return
	QDEL_NULL(sound_loop)
