// SCP zone lighting profiles and ambient sound projectors.

GLOBAL_LIST_EMPTY(zone_lighting_controllers)

/proc/scp_zone_lighting_bucket(area/A)
	var/zone = scp_zone_of(A)
	if(zone)
		return zone
	if(!A)
		return ""
	var/t = "[A.type]"
	var/prefix = "/" + "area/"
	if(findtext(t, "[prefix]site53/") || findtext(t, "[prefix]chapel") || findtext(t, "[prefix]quartermaster/") || findtext(t, "[prefix]vacant/"))
		return "facility"
	return ""

/datum/zone_lighting_controller
	var/zone_id
	var/current_color
	var/target_color
	var/current_brightness
	var/target_brightness
	var/current_range
	var/target_range
	var/transition_steps_left = 0
	var/active = FALSE
	var/breach_mode = FALSE
	var/breach_phase = 1
	var/sequence_interval = 15 SECONDS
	var/next_sequence_step = 0

/datum/zone_lighting_controller/New(zone)
	zone_id = zone
	current_color = get_default_color()
	target_color = current_color
	current_brightness = get_default_brightness()
	target_brightness = current_brightness
	current_range = get_default_range()
	target_range = current_range

/datum/zone_lighting_controller/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/datum/zone_lighting_controller/proc/get_default_color()
	switch(zone_id)
		if("lcz")
			return "#d4e4ff"
		if("hcz")
			return "#8a7a5a"
		if("ez")
			return "#fffee0"
		if("dclass")
			return "#a09060"
		if("surface")
			return "#ffffff"
		if("facility")
			return "#fffee0"
	return "#fffee0"

/datum/zone_lighting_controller/proc/get_default_brightness()
	switch(zone_id)
		if("lcz")
			return 0.7
		if("hcz")
			return 0.45
		if("ez")
			return 0.65
		if("dclass")
			return 0.4
		if("surface")
			return 0.7
		if("facility")
			return 0.65
	return 0.7

/datum/zone_lighting_controller/proc/get_default_range()
	switch(zone_id)
		if("lcz")
			return 7
		if("hcz")
			return 6
		if("ez")
			return 7
		if("dclass")
			return 5
		if("surface")
			return 7
		if("facility")
			return 7
	return 6

/datum/zone_lighting_controller/proc/get_security_light_profile(tag)
	var/base_color = get_default_color()
	var/base_brightness = get_default_brightness()
	var/base_range = get_default_range()
	switch(tag)
		if(SEC_LEVEL_YELLOW)
			return list("color" = base_color, "brightness" = base_brightness * 0.85, "range" = base_range)
		if(SEC_LEVEL_BLUE)
			return list("color" = base_color, "brightness" = base_brightness * 0.8, "range" = base_range)
		if(SEC_LEVEL_NAVY)
			return list("color" = base_color, "brightness" = base_brightness * 0.75, "range" = base_range)
		if(SEC_LEVEL_RED)
			return list("color" = "#8b0000", "brightness" = 0.35, "range" = 5)
		if(SEC_LEVEL_BLACK)
			return list("color" = "#6b0000", "brightness" = 0.3, "range" = 5)
		if(SEC_LEVEL_PITCHBLACK, SEC_LEVEL_DELTA)
			return list("color" = "#4a0000", "brightness" = 0.25, "range" = 4)
	return list("color" = base_color, "brightness" = base_brightness, "range" = base_range)

/datum/zone_lighting_controller/proc/apply_security_level(tag)
	if(breach_mode)
		return FALSE
	var/list/profile = get_security_light_profile(tag)
	snap_color(profile["color"], profile["brightness"], profile["range"])
	return TRUE

/datum/zone_lighting_controller/proc/snap_color(new_color, new_brightness = null, new_range = null)
	if(!new_color)
		return
	target_color = new_color
	if(!isnull(new_brightness))
		target_brightness = new_brightness
	if(!isnull(new_range))
		target_range = new_range
	current_color = target_color
	current_brightness = target_brightness
	current_range = target_range
	transition_steps_left = 0
	apply_color_to_lights()

/datum/zone_lighting_controller/proc/set_color(new_color, new_brightness = null, new_range = null)
	if(!new_color)
		return
	target_color = new_color
	if(!isnull(new_brightness))
		target_brightness = new_brightness
	if(!isnull(new_range))
		target_range = new_range
	transition_steps_left = 3
	if(!active)
		active = TRUE
		START_PROCESSING(SSprocessing, src)

/datum/zone_lighting_controller/proc/start_breach_sequence()
	breach_mode = TRUE
	breach_phase = 1
	next_sequence_step = world.time + sequence_interval
	set_color("#8b0000", 0.35, 5)

/datum/zone_lighting_controller/proc/restore_default()
	breach_mode = FALSE
	transition_steps_left = 3
	target_color = get_default_color()
	target_brightness = get_default_brightness()
	target_range = get_default_range()
	if(!active)
		active = TRUE
		START_PROCESSING(SSprocessing, src)

/datum/zone_lighting_controller/proc/transition_color(from_color, to_color, steps)
	var/from_r = GetRedPart(from_color)
	var/from_g = GetGreenPart(from_color)
	var/from_b = GetBluePart(from_color)
	var/to_r = GetRedPart(to_color)
	var/to_g = GetGreenPart(to_color)
	var/to_b = GetBluePart(to_color)
	var/divisor = max(steps, 1)
	return rgb(round(from_r + ((to_r - from_r) / divisor)), round(from_g + ((to_g - from_g) / divisor)), round(from_b + ((to_b - from_b) / divisor)))

/datum/zone_lighting_controller/proc/apply_color_to_lights()
	for(var/area/A in world)
		if(!A || scp_zone_lighting_bucket(A) != zone_id)
			continue
		for(var/obj/machinery/light/L in A)
			if(QDELETED(L) || !L.lightbulb)
				continue
			L.lightbulb.b_colour = current_color
			L.lightbulb.b_max_bright = current_brightness
			L.lightbulb.b_outer_range = current_range
			L.update_icon(0)

/datum/zone_lighting_controller/Process()
	if(!active)
		return PROCESS_KILL
	if(breach_mode && world.time >= next_sequence_step)
		breach_phase = (breach_phase % 2) + 1
		target_color = breach_phase == 1 ? "#8b0000" : "#4a0000"
		transition_steps_left = 1
		next_sequence_step = world.time + sequence_interval
	var/changed = FALSE
	if(current_color != target_color)
		if(transition_steps_left > 0)
			current_color = transition_color(current_color, target_color, transition_steps_left)
			transition_steps_left--
		else
			current_color = target_color
		changed = TRUE
	if(current_brightness != target_brightness)
		current_brightness = target_brightness
		changed = TRUE
	if(current_range != target_range)
		current_range = target_range
		changed = TRUE
	if(changed)
		apply_color_to_lights()
	if(!breach_mode && current_color == target_color && current_brightness == target_brightness && current_range == target_range)
		active = FALSE
		return PROCESS_KILL

/proc/get_zone_lighting_controller(zone)
	if(!GLOB.zone_lighting_controllers)
		GLOB.zone_lighting_controllers = list()
	if(!GLOB.zone_lighting_controllers[zone])
		GLOB.zone_lighting_controllers[zone] = new /datum/zone_lighting_controller(zone)
	return GLOB.zone_lighting_controllers[zone]

/proc/init_zone_lighting_controllers()
	GLOB.zone_lighting_controllers = list()
	for(var/zone in list("lcz", "hcz", "ez", "dclass", "surface", "facility"))
		GLOB.zone_lighting_controllers[zone] = new /datum/zone_lighting_controller(zone)

/proc/set_zone_emergency_lighting(zone, enable = TRUE)
	var/datum/zone_lighting_controller/C = get_zone_lighting_controller(zone)
	if(!C)
		return
	if(enable)
		C.set_color("#8b0000", 0.3, 5)
	else
		C.restore_default()

/proc/trigger_zone_breach_lighting(zone)
	var/datum/zone_lighting_controller/C = get_zone_lighting_controller(zone)
	if(C)
		C.start_breach_sequence()

/proc/restore_zone_lighting(zone)
	if(!zone)
		return
	if(!GLOB.zone_lighting_controllers)
		GLOB.zone_lighting_controllers = list()
	var/datum/zone_lighting_controller/C = get_zone_lighting_controller(zone)
	if(!C)
		return
	C.breach_mode = FALSE
	C.breach_phase = 1
	C.apply_security_level(scp_current_security_tag())

/proc/apply_zone_security_lighting(tag)
	if(!tag)
		tag = scp_current_security_tag()
	if(!GLOB.zone_lighting_controllers || !length(GLOB.zone_lighting_controllers))
		init_zone_lighting_controllers()
	for(var/zone in GLOB.zone_lighting_controllers)
		var/datum/zone_lighting_controller/C = GLOB.zone_lighting_controllers[zone]
		if(C)
			C.apply_security_level(tag)

/obj/machinery/ambient_generator
	name = "ambient sound projector"
	desc = "A concealed speaker system that projects atmospheric audio throughout the area."
	icon = 'icons/obj/stock_parts.dmi'
	icon_state = "capacitor"
	density = FALSE
	anchored = TRUE
	invisibility = INVISIBILITY_OBSERVER
	use_power = POWER_USE_IDLE
	idle_power_usage = 20
	active_power_usage = 50

	var/zone_type = "lcz"
	var/sound_file = 'sounds/ambience/ambigen2.ogg'
	var/sound_volume = 25
	var/sound_range = 12
	var/loop_interval = 180 SECONDS
	var/list/tracked_mobs = list()
	var/last_play = 0
	var/loop_timerid

/obj/machinery/ambient_generator/Initialize()
	. = ..()
	detect_zone_type()
	start_ambient_loop()

/obj/machinery/ambient_generator/Destroy()
	stop_ambient()
	if(loop_timerid)
		deltimer(loop_timerid)
		loop_timerid = null
	tracked_mobs = null
	return ..()

/obj/machinery/ambient_generator/proc/detect_zone_type()
	var/area/A = get_area(src)
	var/zone = scp_zone_of(A)
	switch(zone)
		if("lcz")
			zone_type = "lcz"
			sound_file = 'sounds/ambience/ambigen2.ogg'
			sound_volume = 25
		if("hcz")
			zone_type = "hcz"
			sound_file = 'sounds/ambience/ambicha1.ogg'
			sound_volume = 20
		if("ez")
			zone_type = "ez"
			sound_file = 'sounds/ambience/ambigen1.ogg'
			sound_volume = 30
		if("surface")
			zone_type = "surface"
			sound_file = 'sounds/ambience/ambigen3.ogg'
			sound_volume = 30
		if("dclass")
			zone_type = "dclass"
			sound_file = 'sounds/ambience/ambiatm1.ogg'
			sound_volume = 20

/obj/machinery/ambient_generator/proc/start_ambient_loop()
	if(QDELETED(src) || (stat & BROKEN) || !powered())
		return
	play_ambient()
	last_play = world.time
	loop_timerid = addtimer(CALLBACK(src, PROC_REF(start_ambient_loop)), loop_interval, TIMER_STOPPABLE)

/obj/machinery/ambient_generator/proc/play_ambient()
	if(QDELETED(src) || !powered() || (stat & BROKEN))
		return
	tracked_mobs = list()
	for(var/mob/M in hearers(sound_range, src))
		if(!M.client)
			continue
		M.playsound_local(get_turf(src), sound(sound_file, repeat = 1, wait = 0, volume = sound_volume, channel = GLOB.ambience_sound_channel))
		tracked_mobs += M

/obj/machinery/ambient_generator/proc/stop_ambient()
	for(var/mob/M in tracked_mobs)
		if(!QDELETED(M) && M.client)
			sound_to(M, sound(null, channel = GLOB.ambience_sound_channel))
	tracked_mobs = list()

/obj/machinery/ambient_generator/lcz
	zone_type = "lcz"
	sound_file = 'sounds/ambience/ambigen2.ogg'
	sound_volume = 25

/obj/machinery/ambient_generator/hcz
	zone_type = "hcz"
	sound_file = 'sounds/ambience/ambicha1.ogg'
	sound_volume = 20

/obj/machinery/ambient_generator/ez
	zone_type = "ez"
	sound_file = 'sounds/ambience/ambigen1.ogg'
	sound_volume = 30

/obj/machinery/ambient_generator/surface
	zone_type = "surface"
	sound_file = 'sounds/ambience/ambigen3.ogg'
	sound_volume = 30

/obj/machinery/ambient_generator/dclass
	zone_type = "dclass"
	sound_file = 'sounds/ambience/ambiatm1.ogg'
	sound_volume = 20

/proc/scp_zone_has_active_breach(zone)
	if(!zone)
		return FALSE
	for(var/atom/A in GLOB.SCP_list)
		if(QDELETED(A) || !A.SCP || !A.SCP.research)
			continue
		if(A.SCP.research.containment_status != SCP_BREACHED)
			continue
		if(scp_zone_of(get_area(A)) == zone)
			return TRUE
	return FALSE

/proc/conditional_restore_zone_lighting(zone)
	if(!zone)
		return
	if(!scp_zone_has_active_breach(zone))
		restore_zone_lighting(zone)

SUBSYSTEM_DEF(zone_ambience)
	name = "Zone Ambience"
	flags = SS_BACKGROUND
	wait = 30 SECONDS
	var/list/ambient_by_zone = list(
		"lcz" = list("file" = 'sounds/ambience/ambigen2.ogg', "volume" = 25),
		"hcz" = list("file" = 'sounds/ambience/ambicha1.ogg', "volume" = 20),
		"ez" = list("file" = 'sounds/ambience/ambigen1.ogg', "volume" = 30),
		"surface" = list("file" = 'sounds/ambience/ambigen3.ogg', "volume" = 30),
		"dclass" = list("file" = 'sounds/ambience/ambiatm1.ogg', "volume" = 20),
	)
	var/list/client_zone = list()

/datum/controller/subsystem/zone_ambience/fire()
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client || !M.ckey)
			continue
		var/zone = scp_zone_of(get_area(M))
		var/previous = client_zone[M.ckey]
		if(previous == zone)
			continue
		if(previous)
			sound_to(M, sound(null, channel = GLOB.ambience_sound_channel))
		if(zone && ambient_by_zone[zone])
			var/list/info = ambient_by_zone[zone]
			M.playsound_local(get_turf(M), sound(info["file"], repeat = 1, wait = 0, volume = info["volume"], channel = GLOB.ambience_sound_channel))
		client_zone[M.ckey] = zone

SUBSYSTEM_DEF(zone_lighting)
	name = "Zone Lighting"
	flags = SS_NO_FIRE
	var/decl/security_state/security_signal_source

/datum/controller/subsystem/zone_lighting/Initialize()
	init_zone_lighting_controllers()
	. = ..()
	try_register_security_signal()
	return .

/datum/controller/subsystem/zone_lighting/proc/try_register_security_signal()
	if(security_signal_source)
		return TRUE
	var/decl/security_state/state = scp_get_security_state()
	if(!state)
		addtimer(CALLBACK(src, PROC_REF(try_register_security_signal)), 5 SECONDS, TIMER_UNIQUE | TIMER_STOPPABLE)
		return FALSE
	security_signal_source = state
	RegisterSignal(security_signal_source, COMSIG_SECURITY_LEVEL_CHANGED, PROC_REF(on_security_level_changed))
	return TRUE

/datum/controller/subsystem/zone_lighting/proc/on_security_level_changed(datum/source, new_level)
	SIGNAL_HANDLER
	apply_zone_security_lighting(new_level)

/datum/controller/subsystem/zone_lighting/Destroy()
	if(security_signal_source)
		UnregisterSignal(security_signal_source, COMSIG_SECURITY_LEVEL_CHANGED)
		security_signal_source = null
	return ..()
