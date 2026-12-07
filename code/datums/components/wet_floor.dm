// Wet floor component: multi-strength floor wetness with per-source drying
// timers. Adapted from daedalusdock's wet_floor; ours keeps the existing turf
// `wet` var in sync (legacy slip logic in turf/simulated/Entered handles the
// actual slipping). Strength tiers: 1 = damp, 2 = wet, 3 = lube-level; these
// map to legacy turf.wet values 1 / 2 / 16 (legacy lube threshold is > 15).
#define WET_FLOOR_DRY 0
#define WET_FLOOR_DAMP 1
#define WET_FLOOR_WET 2
#define WET_FLOOR_LUBE 3

/datum/component/wet_floor
	var/highest_strength = WET_FLOOR_DRY
	/// "strength" (text key, since numeric assoc keys would be positional
	/// indices) -> remaining deciseconds; each source dries independently
	var/list/time_left_list = list()
	var/last_process = 0

/datum/component/wet_floor/Initialize(strength = WET_FLOOR_DAMP, duration_minimum = 0, duration_add = 0, duration_maximum = 0, permanent = FALSE)
	if(!isturf(parent))
		return COMPONENT_INCOMPATIBLE

	last_process = world.time
	add_wet(strength, duration_minimum, duration_add, duration_maximum)
	if(!permanent)
		START_PROCESSING(SSdcs, src)

/datum/component/wet_floor/Destroy(force, silent)
	STOP_PROCESSING(SSdcs, src)
	return ..()

/datum/component/wet_floor/proc/add_wet(strength, duration_minimum, duration_add, duration_maximum)
	if(strength <= WET_FLOOR_DRY)
		return
	strength = min(strength, WET_FLOOR_LUBE)
	var/duration = duration_minimum + (duration_add ? rand(0, duration_add) : 0)
	if(duration_maximum)
		duration = min(duration, duration_maximum)
	var/key = "[strength]"
	time_left_list[key] = max(time_left_list[key] || 0, duration)
	highest_strength = max(highest_strength, strength)
	sync_turf()

/datum/component/wet_floor/Process()
	var/elapsed = world.time - last_process
	last_process = world.time

	var/dried_any = FALSE
	for(var/key in time_left_list)
		var/remaining = time_left_list[key] - elapsed
		if(remaining <= 0)
			time_left_list -= key
			dried_any = TRUE
		else
			time_left_list[key] = remaining

	if(dried_any)
		sync_turf()

	if(!length(time_left_list))
		qdel(src)

/datum/component/wet_floor/proc/sync_turf()
	var/turf/simulated/T = parent
	if(!istype(T))
		return
	var/new_strength = WET_FLOOR_DRY
	for(var/key in time_left_list)
		new_strength = max(new_strength, text2num(key))

	var/wet_val = 0
	switch(new_strength)
		if(WET_FLOOR_DAMP)
			wet_val = 1
		if(WET_FLOOR_WET)
			wet_val = 2
		if(WET_FLOOR_LUBE)
			wet_val = 16

	if(wet_val > T.wet)
		var/was_dry = T.wet == 0
		T.wet = wet_val
		if(was_dry)
			T.wet_overlay = image('icons/effects/water.dmi', T, "wet_floor")
			T.add_overlay(T.wet_overlay)
	else if(wet_val == WET_FLOOR_DRY)
		T.wet = 0
		if(T.wet_overlay)
			T.cut_overlay(T.wet_overlay)
			T.wet_overlay = null

/datum/component/wet_floor/proc/dry()
	time_left_list.Cut()
	sync_turf()
	qdel(src)

#undef WET_FLOOR_DRY
#undef WET_FLOOR_DAMP
#undef WET_FLOOR_WET
#undef WET_FLOOR_LUBE
