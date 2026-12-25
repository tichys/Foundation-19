
/proc/find_scp_atom_by_designation(designation)
	for(var/atom/A in GLOB.SCP_list)
		if(A.SCP && A.SCP.designation == designation)
			return A
	return null

/obj/machinery/scp_recontainment
	name = "recontainment device"
	icon = 'icons/obj/machines/research.dmi'
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 100
	var/target_designation = ""
	var/active = FALSE
	var/active_until = 0
	var/activate_duration = 30 SECONDS
	var/requires_power = TRUE

/obj/machinery/scp_recontainment/Initialize()
	. = ..()
	register_recontainment_device(src)

/obj/machinery/scp_recontainment/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

GLOBAL_LIST_EMPTY(recontainment_devices)

/proc/register_recontainment_device(obj/machinery/scp_recontainment/R)
	GLOB.recontainment_devices |= R

/proc/find_recontainment_device_for(designation)
	for(var/obj/machinery/scp_recontainment/R in GLOB.recontainment_devices)
		if(R.target_designation == designation && !(R.stat & (BROKEN|NOPOWER)))
			return R
	return null

// Process for all devices: finish activation cycles.
/obj/machinery/scp_recontainment/Process()
	if(active && world.time >= active_until)
		finish_activation()

/obj/machinery/scp_recontainment/proc/start_activation(mob/user)
	if(active)
		to_chat(user, SPAN_WARNING("\The [src] is already running a cycle."))
		return
	if(requires_power && (stat & (BROKEN|NOPOWER)))
		to_chat(user, SPAN_WARNING("\The [src] is unpowered or broken."))
		return
	active = TRUE
	var/cycle_duration = activate_duration
	if(GLOB.scp_research_director)
		var/speed_bonus = clamp(GLOB.scp_research_director.get_tech_effect("recontainment_speed"), 0, 0.75)
		if(speed_bonus > 0)
			cycle_duration *= (1 - speed_bonus)
	active_until = world.time + cycle_duration
	on_activation(user)
	update_icon()

/obj/machinery/scp_recontainment/proc/on_activation(mob/user)
	return

/obj/machinery/scp_recontainment/proc/finish_activation()
	active = FALSE
	on_completion()
	update_icon()

/obj/machinery/scp_recontainment/proc/on_completion()
	return

/obj/machinery/scp_recontainment/proc/lure_scp(atom/scp_atom)
	// Pull the SCP toward this device over the activation window.
	if(!scp_atom)
		return
	var/turf/T = get_turf(src)
	var/atom/movable/AM = scp_atom
	if(istype(AM))
		AM.visible_message(SPAN_DANGER("\The [AM] is drawn toward \the [src]!"))
		var/turf/next = get_step_towards(AM, T)
		if(next && next != get_turf(AM))
			AM.forceMove(next)

// ============================================================================
// SCP-106 FEMUR BREAKER

/obj/machinery/scp_recontainment/femur_breaker
	name = "Femur Breaker"
	desc = "A containment device used to lure SCP-106 back to its cell. Requires a human subject."
	icon_state = "protolathe"
	target_designation = "106"
	activate_duration = 75 SECONDS
	var/occupied = FALSE
	var/mob/living/carbon/human/victim
	var/lure_pending = FALSE

/obj/machinery/scp_recontainment/femur_breaker/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpFemurBreaker", "SCP-106 FEMUR BREAKER")
		ui.open()

/obj/machinery/scp_recontainment/femur_breaker/tgui_data(mob/user)
	var/list/data = list()
	data["occupied"] = occupied
	data["active"] = active
	data["victim_name"] = victim ? victim.real_name : "None"
	data["victim_health"] = victim ? round((victim.health / victim.maxHealth) * 100) : 0
	var/atom/movable/scp106 = find_scp_atom_by_designation("106")
	var/status = "unknown"
	if(scp106 && scp106.SCP.research)
		status = scp106.SCP.research.containment_status
	data["scp106_status"] = status
	return data

/obj/machinery/scp_recontainment/femur_breaker/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("enter")
			if(occupied || !ishuman(usr))
				return
			occupied = TRUE
			victim = usr
			usr.forceMove(src)
			usr.visible_message(SPAN_DANGER("[usr] enters the Femur Breaker!"))
			return TRUE
		if("activate")
			if(!occupied || !victim || active)
				return
			start_activation(usr)
			return TRUE
		if("exit")
			if(occupied && victim == usr && !active)
				victim.forceMove(get_turf(src))
				occupied = FALSE
				victim = null
				return TRUE

/obj/machinery/scp_recontainment/femur_breaker/on_activation(mob/user)
	if(!victim)
		return
	// The subject's sacrifice: massive blunt trauma + the lure broadcast.
	victim.apply_damage(80, BRUTE, pick(BP_L_LEG, BP_R_LEG))
	victim.emote("scream")
	visible_message(SPAN_DANGER("The Femur Breaker activates! [victim] screams in agony!"))
	var/atom/movable/scp106 = find_scp_atom_by_designation("106")
	if(scp106 && scp106.SCP && scp106.SCP.research && scp106.SCP.research.containment_status == "breached")
		priority_announcement.Announce("ATTENTION: Femur Breaker protocol activated. SCP-106 is being lured back to containment.", "Containment Protocol")
		lure_pending = TRUE
		lure_scp(scp106)

/obj/machinery/scp_recontainment/femur_breaker/Process()
	// Continuous lure: 106 is dragged toward the breaker while the cycle runs.
	if(active && lure_pending)
		var/atom/movable/scp106 = find_scp_atom_by_designation("106")
		if(scp106 && get_dist(scp106, src) > 1)
			lure_scp(scp106)
		else if(scp106)
			complete_recontainment(scp106)
	..()

/obj/machinery/scp_recontainment/femur_breaker/proc/complete_recontainment(atom/scp106)
	lure_pending = FALSE
	active = FALSE
	if(victim)
		victim.forceMove(get_turf(src))
		occupied = FALSE
		victim = null
	if(scp106 && scp106.SCP && scp106.SCP.research)
		scp106.SCP.research.set_containment_status(SCP_CONTAINED)
		// teleport 106 into its cell if the zone is known
		var/area/scp_area = get_area(scp106)
		var/datum/containment_zone/CZ = scp_area ? scp_area.get_containment_zone() : null
		if(CZ && CZ.zone_area)
			var/list/area_turfs = list()
			for(var/turf/T in CZ.zone_area)
				area_turfs += T
			if(length(area_turfs))
				var/atom/movable/M106 = scp106
				M106.forceMove(pick(area_turfs))
		hook_scp_recontained("106", scp106)
		visible_message(SPAN_NOTICE("SCP-106 has been recontained."))

/obj/machinery/scp_recontainment/femur_breaker/finish_activation()
	..()
	lure_pending = FALSE
	if(victim)
		victim.forceMove(get_turf(src))
		occupied = FALSE
		victim = null

// ============================================================================
// SCP-049 CURE STATION

/obj/machinery/scp_recontainment/cure_station
	name = "SCP-049 Cure Station"
	desc = "An apparatus that broadcasts a 'corrupted cure' signal, luring SCP-049 back for containment treatment."
	icon_state = "chem_disp"
	target_designation = "049"
	activate_duration = 45 SECONDS
	var/lure_pending = FALSE

/obj/machinery/scp_recontainment/cure_station/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpCureStation", "SCP-049 CURE STATION")
		ui.open()

/obj/machinery/scp_recontainment/cure_station/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	var/atom/movable/scp049 = find_scp_atom_by_designation("049")
	var/status = "unknown"
	if(scp049 && scp049.SCP.research)
		status = scp049.SCP.research.containment_status
	data["scp049_status"] = status
	return data

/obj/machinery/scp_recontainment/cure_station/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/cure_station/on_activation(mob/user)
	var/atom/movable/scp049 = find_scp_atom_by_designation("049")
	if(scp049 && scp049.SCP && scp049.SCP.research && scp049.SCP.research.containment_status == "breached")
		priority_announcement.Announce("Cure Station activated. SCP-049 is being lured for containment treatment.", "Containment Protocol")
		lure_pending = TRUE

/obj/machinery/scp_recontainment/cure_station/Process()
	if(active && lure_pending)
		var/atom/movable/scp049 = find_scp_atom_by_designation("049")
		if(scp049 && get_dist(scp049, src) > 1)
			lure_scp(scp049)
		else if(scp049)
			complete_recontainment(scp049)
	..()

/obj/machinery/scp_recontainment/cure_station/proc/complete_recontainment(atom/scp049)
	lure_pending = FALSE
	active = FALSE
	if(scp049 && scp049.SCP.research)
		scp049.SCP.research.set_containment_status(SCP_CONTAINED)
		hook_scp_recontained("049", scp049)
		visible_message(SPAN_NOTICE("SCP-049 has been recontained via curative treatment."))

// ============================================================================
// SCP-457 SUPPRESSION SYSTEM

/obj/machinery/scp_recontainment/suppression
	name = "SCP-457 Suppression System"
	desc = "A fuel-starvation system that forces SCP-457 to contract back to its containment wick."
	icon_state = "atmos_equipment"
	target_designation = "457"
	activate_duration = 40 SECONDS
	var/lure_pending = FALSE

/obj/machinery/scp_recontainment/suppression/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpSuppression", "SCP-457 SUPPRESSION SYSTEM")
		ui.open()

/obj/machinery/scp_recontainment/suppression/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	var/atom/movable/scp457 = find_scp_atom_by_designation("457")
	var/status = "unknown"
	if(scp457 && scp457.SCP.research)
		status = scp457.SCP.research.containment_status
	data["scp457_status"] = status
	return data

/obj/machinery/scp_recontainment/suppression/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/suppression/on_activation(mob/user)
	var/atom/movable/scp457 = find_scp_atom_by_designation("457")
	if(scp457 && scp457.SCP && scp457.SCP.research && scp457.SCP.research.containment_status == "breached")
		priority_announcement.Announce("Suppression system engaged. Fuel starvation protocol luring SCP-457 back.", "Containment Protocol")
		lure_pending = TRUE

/obj/machinery/scp_recontainment/suppression/Process()
	if(active && lure_pending)
		var/atom/movable/scp457 = find_scp_atom_by_designation("457")
		if(scp457 && get_dist(scp457, src) > 1)
			lure_scp(scp457)
		else if(scp457)
			complete_recontainment(scp457)
	..()

/obj/machinery/scp_recontainment/suppression/proc/complete_recontainment(atom/scp457)
	lure_pending = FALSE
	active = FALSE
	if(scp457 && scp457.SCP.research)
		scp457.SCP.research.set_containment_status(SCP_CONTAINED)
		hook_scp_recontained("457", scp457)
		visible_message(SPAN_NOTICE("SCP-457 has been suppressed and recontained."))

// ============================================================================
// SCP-939 SOUND DAMPENER

/obj/machinery/scp_recontainment/dampener
	name = "SCP-939 Sound Dampener"
	desc = "Broadcasts a mimicked pack-call that lures SCP-939 instances back to their pen."
	icon_state = "megaphone"
	target_designation = "939"
	activate_duration = 50 SECONDS
	var/lure_pending = FALSE

/obj/machinery/scp_recontainment/dampener/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpDampener", "SCP-939 SOUND DAMPENER")
		ui.open()

/obj/machinery/scp_recontainment/dampener/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	var/atom/movable/scp939 = find_scp_atom_by_designation("939")
	var/status = "unknown"
	if(scp939 && scp939.SCP.research)
		status = scp939.SCP.research.containment_status
	data["scp939_status"] = status
	return data

/obj/machinery/scp_recontainment/dampener/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/dampener/on_activation(mob/user)
	var/atom/movable/scp939 = find_scp_atom_by_designation("939")
	if(scp939 && scp939.SCP && scp939.SCP.research && scp939.SCP.research.containment_status == "breached")
		priority_announcement.Announce("Sound dampener active. SCP-939 instances are being lured back.", "Containment Protocol")
		lure_pending = TRUE

/obj/machinery/scp_recontainment/dampener/Process()
	if(active && lure_pending)
		var/atom/movable/scp939 = find_scp_atom_by_designation("939")
		if(scp939 && get_dist(scp939, src) > 1)
			lure_scp(scp939)
		else if(scp939)
			complete_recontainment(scp939)
	..()

/obj/machinery/scp_recontainment/dampener/proc/complete_recontainment(atom/scp939)
	lure_pending = FALSE
	active = FALSE
	if(scp939 && scp939.SCP.research)
		scp939.SCP.research.set_containment_status(SCP_CONTAINED)
		hook_scp_recontained("939", scp939)
		visible_message(SPAN_NOTICE("SCP-939 has returned to its pen."))

// ============================================================================
// SCP-008 INCINERATOR

/obj/machinery/scp_recontainment/incinerator
	name = "SCP-008 Decontamination Incinerator"
	desc = "A high-heat incinerator for destroying SCP-008 infected remains. Also functions as a cure-station lure for an active 008 vector."
	icon_state = "incinerator"
	target_designation = "008"
	activate_duration = 35 SECONDS

/obj/machinery/scp_recontainment/incinerator/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpIncinerator", "SCP-008 DECONTAMINATION INCINERATOR")
		ui.open()

/obj/machinery/scp_recontainment/incinerator/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	return data

/obj/machinery/scp_recontainment/incinerator/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/incinerator/on_activation(mob/user)
	visible_message(SPAN_WARNING("\The [src] rumbles to life, interior burners igniting."))
	// Burn anything inside.
	for(var/mob/living/L in src)
		L.adjust_fire_stacks(20)
		L.IgniteMob()

/obj/machinery/scp_recontainment/incinerator/on_completion()
	visible_message(SPAN_NOTICE("\The [src] cycle completes. Interior decontaminated."))

// ============================================================================
// SCP-1507 HANDLER LURE

/obj/machinery/scp_recontainment/speaker
	name = "SCP-1507 Handler Lure"
	desc = "Plays a recorded handler voice from PoI-1507 that draws the flock back toward its enclosure."
	icon_state = "megaphone"
	target_designation = "1507"
	activate_duration = 30 SECONDS

/obj/machinery/scp_recontainment/speaker/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpSpeaker", "SCP-1507 HANDLER LURE")
		ui.open()

/obj/machinery/scp_recontainment/speaker/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	return data

/obj/machinery/scp_recontainment/speaker/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/speaker/on_activation(mob/user)
	var/atom/movable/scp1507 = find_scp_atom_by_designation("1507")
	if(scp1507)
		lure_scp(scp1507)
		visible_message(SPAN_NOTICE("\The [src] plays a calm, familiar voice, and the flock's plastic heads turn toward it."))

/obj/machinery/scp_recontainment/speaker/on_completion()
	var/atom/movable/scp1507 = find_scp_atom_by_designation("1507")
	if(scp1507 && get_dist(scp1507, src) <= 3 && scp1507.SCP.research)
		scp1507.SCP.research.set_containment_status(SCP_CONTAINED)
		hook_scp_recontained("1507", scp1507)

// ============================================================================
// SCP-1048 CONTAINMENT CRATE

/obj/machinery/scp_recontainment/bear_crate
	name = "SCP-1048 Containment Crate"
	desc = "A reinforced toy crate lined with an attractant. Lures SCP-1048 out of hiding and seals it for containment."
	icon_state = "crate"
	target_designation = "1048"
	activate_duration = 40 SECONDS
	var/lure_pending = FALSE

/obj/machinery/scp_recontainment/bear_crate/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpBearCrate", "SCP-1048 CONTAINMENT CRATE")
		ui.open()

/obj/machinery/scp_recontainment/bear_crate/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	var/mob/living/scp/scp1048/bear = find_bear()
	var/status = "unknown"
	if(bear && bear.SCP && bear.SCP.research)
		status = bear.SCP.research.containment_status
	data["scp1048_status"] = status
	return data

/obj/machinery/scp_recontainment/bear_crate/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/bear_crate/proc/find_bear()
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /mob/living/scp/scp1048))
			return A
	return null

/obj/machinery/scp_recontainment/bear_crate/on_activation(mob/user)
	var/mob/living/scp/scp1048/bear = find_bear()
	if(!bear)
		visible_message(SPAN_WARNING("The crate cycles, but nothing answers the attractant."))
		return
	priority_announcement.Announce("SCP-1048 containment crate engaged. Luring the Builder Bear.", "Containment Protocol")
	lure_pending = TRUE

/obj/machinery/scp_recontainment/bear_crate/Process()
	if(active && lure_pending)
		var/mob/living/scp/scp1048/bear = find_bear()
		if(bear)
			if(get_dist(bear, src) > 1)
				lure_scp(bear)
			else
				complete_recontainment(bear)
	..()

/obj/machinery/scp_recontainment/bear_crate/proc/complete_recontainment(mob/living/scp/scp1048/bear)
	lure_pending = FALSE
	active = FALSE
	if(!bear)
		return
	if(bear.SCP && bear.SCP.research)
		bear.SCP.research.set_containment_status(SCP_CONTAINED)
	hook_scp_recontained("1048", bear)
	visible_message(SPAN_NOTICE("SCP-1048 is sealed inside the containment crate and returned to containment."))


// ============================================================================
// SCP-017 LIGHT CONTAINMENT CHAMBER

/obj/machinery/scp_recontainment/light_chamber
	name = "SCP-017 Light Containment Chamber"
	desc = "A reinforced containment unit with adjustable light levels. SCP-017 is kept contained in absolute darkness."
	icon_state = "server"
	target_designation = "017"
	activate_duration = 0
	var/target_light_level = 0
	var/chamber_light_level = 0
	var/emergency_lights = FALSE
	var/containment_integrity = 100
	var/breach_risk = 0
	var/last_light_application = -1

/obj/machinery/scp_recontainment/light_chamber/proc/find_scp017()
	for(var/mob/living/simple_animal/hostile/scp017/S in range(10, src))
		return S
	return null

/obj/machinery/scp_recontainment/light_chamber/proc/apply_chamber_lighting()
	var/lights_on = target_light_level > 2 || emergency_lights
	for(var/obj/machinery/light/L in range(7, src))
		L.seton(lights_on)

/obj/machinery/scp_recontainment/light_chamber/Process()
	if(stat & (BROKEN|NOPOWER))
		return
	if(chamber_light_level < target_light_level)
		chamber_light_level++
	else if(chamber_light_level > target_light_level)
		chamber_light_level--
	if(emergency_lights)
		chamber_light_level = max(chamber_light_level, 1)
	breach_risk = chamber_light_level * 10 + (emergency_lights ? 15 : 0)
	if(breach_risk > 50)
		containment_integrity = max(0, containment_integrity - 0.5)
	else if(chamber_light_level == 0)
		containment_integrity = min(100, containment_integrity + 0.2)
	if(chamber_light_level != last_light_application)
		apply_chamber_lighting()
		last_light_application = chamber_light_level
	var/mob/living/simple_animal/hostile/scp017/target = find_scp017()
	if(containment_integrity <= 0)
		trigger_017_breach(target)
	if(target)
		check_target_containment(target)
	..()

/obj/machinery/scp_recontainment/light_chamber/proc/check_target_containment(mob/living/simple_animal/hostile/scp017/S)
	var/turf/T = get_turf(S)
	if(!T)
		return
	if(chamber_light_level == 0 && is_dark(T, S.shadow_threshold))
		if(S.SCP && S.SCP.research && S.SCP.research.containment_status == SCP_BREACHED)
			S.SCP.research.set_containment_status(SCP_CONTAINED)
			hook_scp_recontained("017", S)
			visible_message(SPAN_NOTICE("SCP-017 settles back into the darkness and is recontained."))

/obj/machinery/scp_recontainment/light_chamber/proc/trigger_017_breach(mob/living/simple_animal/hostile/scp017/target)
	if(target)
		if(target.SCP && target.SCP.research)
			target.SCP.research.set_containment_status(SCP_BREACHED)
		hook_scp_breach("017", target)
	priority_announcement.Announce("CRITICAL: SCP-017 containment failure! Light containment chamber compromised!", "SCP-017 Containment Breach", 'sounds/effects/siren.ogg')
	containment_integrity = 100
	chamber_light_level = 0
	target_light_level = 0
	emergency_lights = FALSE
	last_light_application = -1

/obj/machinery/scp_recontainment/light_chamber/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Scp017Chamber", "SCP-017 LIGHT CHAMBER")
		ui.open()

/obj/machinery/scp_recontainment/light_chamber/tgui_data(mob/user)
	var/list/data = list()
	data["light_level"] = chamber_light_level
	data["target_light"] = target_light_level
	data["emergency_lights"] = emergency_lights ? TRUE : FALSE
	data["containment_integrity"] = round(containment_integrity, 1)
	data["breach_risk"] = breach_risk
	var/mob/living/simple_animal/hostile/scp017/target = find_scp017()
	var/status = "not detected"
	if(target && target.SCP && target.SCP.research)
		status = target.SCP.research.containment_status
	data["scp017_status"] = status
	return data

/obj/machinery/scp_recontainment/light_chamber/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = istype(H) ? H.GetIdCard() : null
	if(!id_card || !(ACCESS_SCIENCE_LVL2 in id_card.access))
		to_chat(usr, SPAN_WARNING("Requires Science access to operate."))
		return TRUE
	switch(action)
		if("set_light")
			target_light_level = clamp(text2num(params["level"]) || 0, 0, 10)
			return TRUE
		if("toggle_emergency")
			emergency_lights = !emergency_lights
			return TRUE
	return FALSE

// ============================================================================
// SCP-263 REMOTE SHUTOFF

/obj/machinery/scp_recontainment/remote_shutoff
	name = "SCP-263 Remote Shutoff"
	desc = "A transmitter that can remotely terminate SCP-263's anomalous broadcast."
	icon_state = "server"
	target_designation = "263"
	activate_duration = 0
	var/cooldown = 0
	var/cooldown_time = 300 SECONDS
	var/last_result = "Standby."

/obj/machinery/scp_recontainment/remote_shutoff/proc/find_scp263()
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /obj/scp263))
			return A
	return null

/obj/machinery/scp_recontainment/remote_shutoff/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpRemoteShutoff", "SCP-263 REMOTE SHUTOFF")
		ui.open()

/obj/machinery/scp_recontainment/remote_shutoff/tgui_data(mob/user)
	var/list/data = list()
	data["cooldown"] = max(0, round((cooldown - world.time) / 10))
	data["last_result"] = last_result
	var/obj/scp263/tv = find_scp263()
	data["tv_found"] = tv ? TRUE : FALSE
	data["tv_active"] = tv ? tv.is_broadcasting() : FALSE
	return data

/obj/machinery/scp_recontainment/remote_shutoff/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action != "activate")
		return FALSE
	if(world.time < cooldown)
		to_chat(usr, SPAN_WARNING("Remote shutoff recharging. Ready in [max(0, round((cooldown - world.time) / 10))] seconds."))
		return TRUE
	var/obj/scp263/tv = find_scp263()
	if(!tv)
		last_result = "No SCP-263 instance detected."
		to_chat(usr, SPAN_WARNING(last_result))
		return TRUE
	if(!tv.shutdown_contest())
		last_result = "SCP-263 is already offline."
		to_chat(usr, SPAN_NOTICE(last_result))
		return TRUE
	cooldown = world.time + cooldown_time
	last_result = "SCP-263 broadcast terminated."
	visible_message(SPAN_NOTICE("[src] transmits a shutoff signal. SCP-263's broadcast cuts to static."))
	hook_scp_recontained("263", tv)
	priority_announcement.Announce("SCP-263 has been remotely deactivated.", "Containment Protocol")
	return TRUE

// ============================================================================
// SCP-076 SEALING TERMINAL

/obj/machinery/scp_recontainment/sealing_terminal
	name = "SCP-076 Sealing Program"
	desc = "A terminal for remotely sealing SCP-076-1's sarcophagus and monitoring SCP-076-2."
	icon_state = "server"
	target_designation = "076"
	activate_duration = 0
	var/last_result = "Standby."

/obj/machinery/scp_recontainment/sealing_terminal/proc/find_sarcophagus()
	for(var/obj/structure/scp076_sarcophagus/S in range(20, src))
		return S
	return null

/obj/machinery/scp_recontainment/sealing_terminal/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Scp076Sealing", "SCP-076 SEALING CONTROL")
		ui.open()

/obj/machinery/scp_recontainment/sealing_terminal/tgui_data(mob/user)
	var/list/data = list()
	var/obj/structure/scp076_sarcophagus/sarc = find_sarcophagus()
	data["sarcophagus_found"] = sarc ? TRUE : FALSE
	data["scp_state"] = "unknown"
	data["respawn_count"] = 0
	if(sarc && sarc.contained_scp)
		var/mob/living/scp076/abel = sarc.contained_scp
		data["scp_state"] = abel.current_state
		data["respawn_count"] = abel.respawn_count
	data["last_result"] = last_result
	return data

/obj/machinery/scp_recontainment/sealing_terminal/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action != "activate")
		return FALSE
	var/obj/structure/scp076_sarcophagus/sarc = find_sarcophagus()
	if(!sarc || !sarc.contained_scp)
		last_result = "No SCP-076-1 sarcophagus detected in range."
		to_chat(usr, SPAN_WARNING(last_result))
		return TRUE
	var/mob/living/scp076/abel = sarc.contained_scp
	if(abel.current_state != "dormant" && abel.current_state != "deceased")
		last_result = "Cannot seal while SCP-076-2 is [abel.current_state]."
		to_chat(usr, SPAN_WARNING(last_result))
		return TRUE
	abel.enter_dormant()
	last_result = "Sarcophagus sealed remotely."
	hook_scp_recontained("076", abel)
	priority_announcement.Announce("SCP-076-1 sarcophagus has been sealed remotely. SCP-076-2 forced into dormant state.", "Containment Protocol")
	return TRUE

/obj/item/stock_parts/circuitboard/scp076_sealing_terminal
	name = "SCP-076 Sealing Program (Computer Board)"
	build_path = /obj/machinery/scp_recontainment/sealing_terminal
