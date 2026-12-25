SUBSYSTEM_DEF(foundation_events)
	name = "Foundation Events"
	wait = 30 SECONDS
	flags = SS_BACKGROUND

	var/list/active_events = list()
	var/list/completed_events = list()
	var/list/available_events = list()
	var/list/lane_events = list()
	var/list/lane_timings = list()
	var/list/queued_events = list()
	var/next_queue_id = 1
	var/max_concurrent_events = 2
	var/event_check_interval = 30 SECONDS
	var/last_event_check = 0
	var/round_start_time = 0
	var/events_enabled = TRUE
	var/announce_events = TRUE
	var/time_locked = FALSE
	var/minimum_population = 5
	var/alive_antags_threshold = 0.1
	var/dead_players_threshold = 0.3
	var/latejoin_antag_chance_base = 4
	var/latejoin_antag_chance_want = 20
	var/latejoin_antag_chance_urgent = 40
	var/overwhelming_sec_pop_threshold = 30
	var/overwhelming_sec_multiplier = 2
	var/latejoin_antag_event_bonus = 0
	var/feedback_pacing = TRUE
	var/last_dead_players = 0
	var/last_breach_count = 0
	var/last_morale = 0
	var/scp_lowpop_override = FALSE

/datum/controller/subsystem/foundation_events/Initialize()
	round_start_time = world.time
	build_available_events()
	initialize_lane_timings()
	apply_policy(get_current_policy(), TRUE)
	if(SSticker)
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(on_roundstart)))
	log_game("Foundation Events: initialized with [length(available_events)] events across [length(lane_timings)] lanes.")
	return ..()

/datum/controller/subsystem/foundation_events/proc/on_roundstart()
	round_start_time = world.time
	last_event_check = world.time
	active_events.Cut()
	completed_events.Cut()
	queued_events.Cut()
	next_queue_id = 1
	build_available_events()
	apply_policy(get_current_policy(), TRUE)
	last_dead_players = get_dead_player_count()
	last_breach_count = get_current_breach_count()
	last_morale = get_current_morale()
	latejoin_antag_event_bonus = 0
	scp_lowpop_override = FALSE
	process_start_lane()
	update_admin_ui()

/datum/controller/subsystem/foundation_events/fire()
	if(!SSticker || !SSticker.HasRoundStarted())
		return
	if(world.time - last_event_check < event_check_interval)
		return
	last_event_check = world.time
	cleanup_expired_events()
	process_feedback_pacing()
	process_queued_events()
	if(events_enabled && !time_locked)
		for(var/lane in get_auto_lane_keys())
			process_lane(lane)
	update_admin_ui()

/datum/controller/subsystem/foundation_events/proc/get_lane_keys()
	return list(
		FOUNDATION_EVENT_LANE_MAJOR,
		FOUNDATION_EVENT_LANE_MINOR,
		FOUNDATION_EVENT_LANE_SPECIAL,
		FOUNDATION_EVENT_LANE_START,
		FOUNDATION_EVENT_LANE_SPAWN,
		FOUNDATION_EVENT_LANE_RESPAWN,
	)

/datum/controller/subsystem/foundation_events/proc/get_auto_lane_keys()
	return list(
		FOUNDATION_EVENT_LANE_MINOR,
		FOUNDATION_EVENT_LANE_MAJOR,
		FOUNDATION_EVENT_LANE_SPAWN,
		FOUNDATION_EVENT_LANE_RESPAWN,
	)

/datum/controller/subsystem/foundation_events/proc/get_lane_label(lane)
	switch(lane)
		if(FOUNDATION_EVENT_LANE_MAJOR)
			return "Major"
		if(FOUNDATION_EVENT_LANE_MINOR)
			return "Minor"
		if(FOUNDATION_EVENT_LANE_SPECIAL)
			return "Special"
		if(FOUNDATION_EVENT_LANE_START)
			return "Round Start"
		if(FOUNDATION_EVENT_LANE_SPAWN)
			return "Spawn"
		if(FOUNDATION_EVENT_LANE_RESPAWN)
			return "Respawn"
	return "Unknown"

/datum/controller/subsystem/foundation_events/proc/get_lane_automatic(lane)
	return lane != FOUNDATION_EVENT_LANE_SPECIAL && lane != FOUNDATION_EVENT_LANE_START

/datum/controller/subsystem/foundation_events/proc/initialize_lane_timings()
	lane_timings = list()
	for(var/lane in get_lane_keys())
		lane_timings[lane] = list(
			"enabled" = TRUE,
			"start" = 0,
			"lower" = 0,
			"upper" = 0,
			"next" = 0,
			"last" = 0,
			"cycles" = 0,
		)

/datum/controller/subsystem/foundation_events/proc/get_current_policy()
	if(SSintensity_director && SSintensity_director.policy)
		return SSintensity_director.policy
	return new /datum/storyteller_policy

/datum/controller/subsystem/foundation_events/proc/apply_policy(datum/storyteller_policy/new_policy, reset_schedule = FALSE)
	if(!new_policy)
		new_policy = get_current_policy()
	minimum_population = max(0, new_policy.minimum_population)
	dead_players_threshold = clamp(new_policy.dead_players_threshold, 0, 1)
	alive_antags_threshold = clamp(new_policy.alive_antags_threshold, 0, 1)
	latejoin_antag_chance_base = clamp(new_policy.latejoin_antag_chance_base, 0, 100)
	latejoin_antag_chance_want = clamp(new_policy.latejoin_antag_chance_want, 0, 100)
	latejoin_antag_chance_urgent = clamp(new_policy.latejoin_antag_chance_urgent, 0, 100)
	overwhelming_sec_pop_threshold = max(0, new_policy.overwhelming_sec_pop_threshold)
	overwhelming_sec_multiplier = max(0, new_policy.overwhelming_sec_multiplier)
	for(var/lane in get_lane_keys())
		var/list/timing = lane_timings[lane]
		if(!timing)
			timing = list()
			lane_timings[lane] = timing
		var/list/settings = new_policy.get_lane_timing(lane)
		if(!settings)
			continue
		timing["enabled"] = settings["enabled"]
		timing["start"] = max(0, settings["start"])
		timing["lower"] = max(0, settings["lower"])
		timing["upper"] = max(timing["lower"], settings["upper"])
		if(!get_lane_automatic(lane))
			timing["start"] = 0
			timing["lower"] = 0
			timing["upper"] = 0
			timing["next"] = 0
			timing["cycles"] = 0
			timing["last"] = 0
		else if(reset_schedule)
			timing["cycles"] = 0
			timing["last"] = 0
			timing["next"] = timing["start"] > 0 ? round_start_time + timing["start"] : 0
		else if(timing["cycles"] == 0)
			timing["next"] = timing["start"] > 0 ? round_start_time + timing["start"] : 0
	update_admin_ui()

/datum/controller/subsystem/foundation_events/proc/build_available_events()
	available_events = list(
		new /datum/foundation_event/containment_drill(),
		new /datum/foundation_event/research_boost(),
		new /datum/foundation_event/security_sweep(),
		new /datum/foundation_event/facility_wide_scan(),
		new /datum/foundation_event/power_fluctuation(),
		new /datum/foundation_event/containment_degradation(),
		new /datum/foundation_event/power_cascade(),
		new /datum/foundation_event/vent_contamination(),
		new /datum/foundation_event/memetic_outbreak(),
		new /datum/foundation_event/cognitohazard_broadcast(),
		new /datum/foundation_event/pathogen_release(),
		new /datum/foundation_event/equipment_malfunction(),
		new /datum/foundation_event/recontainment_opportunity(),
		new /datum/foundation_event/interdepartmental_meeting(),
		new /datum/foundation_event/goi_sabotage(),
		new /datum/foundation_event/goi_incursion(),
		new /datum/foundation_event/anomalous_fauna_incursion(),
		new /datum/foundation_event/anomalous_object_recovery(),
		new /datum/foundation_event/emergency_medical_resupply(),
		new /datum/foundation_event/antag_recruitment_window(),
		new /datum/foundation_event/site_objective_briefing(),
		new /datum/foundation_event/lockdown_drill(),
		new /datum/foundation_event/stowaway_pod(),
		new /datum/foundation_event/rogue_drones(),
		new /datum/foundation_event/carp_migration(),
		new /datum/foundation_event/airlock_failure(),
		new /datum/foundation_event/atmospheric_leak(),
		new /datum/foundation_event/window_breach(),
		new /datum/foundation_event/security_screening(),
		new /datum/foundation_event/research_funding_grant(),
		new /datum/foundation_event/research_symposium(),
		new /datum/foundation_event/equipment_surplus(),
		new /datum/foundation_event/insight_seminar(),
		new /datum/foundation_event/anomalous_data_windfall(),
		new /datum/foundation_event/containment_audit(),
		new /datum/foundation_event/research_exchange(),
		new /datum/foundation_event/equipment_shortage(),
		new /datum/foundation_event/dclass_riot(),
	)
	lane_events = list()
	for(var/lane in get_lane_keys())
		lane_events[lane] = list()
	for(var/datum/foundation_event/event in available_events)
		if(!event.id)
			event.id = "[event.type]"
		if(!(event.lane in lane_events))
			event.lane = FOUNDATION_EVENT_LANE_MINOR
		lane_events[event.lane] += event

/datum/controller/subsystem/foundation_events/proc/get_player_metrics()
	var/list/metrics = list("total" = 0, "alive" = 0, "dead" = 0, "antags" = 0, "security" = 0)
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client || istype(M, /mob/new_player))
			continue
		metrics["total"]++
		if(M.stat == DEAD)
			metrics["dead"]++
			continue
		metrics["alive"]++
		if(M.mind)
			if(player_is_antag(M.mind))
				metrics["antags"]++
			var/datum/job/J = M.mind.assigned_job
			if(J && (J.department_flag & SEC))
				metrics["security"]++
	return metrics

/datum/controller/subsystem/foundation_events/proc/get_active_player_count()
	var/list/metrics = get_player_metrics()
	return metrics["total"]

/datum/controller/subsystem/foundation_events/proc/get_dead_player_count()
	var/list/metrics = get_player_metrics()
	return metrics["dead"]

/datum/controller/subsystem/foundation_events/proc/get_alive_antag_count()
	var/list/metrics = get_player_metrics()
	return metrics["antags"]

/datum/controller/subsystem/foundation_events/proc/get_dead_player_ratio()
	var/list/metrics = get_player_metrics()
	return metrics["total"] > 0 ? metrics["dead"] / metrics["total"] : 0

/datum/controller/subsystem/foundation_events/proc/get_alive_antag_ratio()
	var/list/metrics = get_player_metrics()
	return metrics["alive"] > 0 ? metrics["antags"] / metrics["alive"] : 0

/datum/controller/subsystem/foundation_events/proc/get_alive_security_count()
	var/list/metrics = get_player_metrics()
	return metrics["security"]

/datum/controller/subsystem/foundation_events/proc/get_alive_security_ratio()
	var/list/metrics = get_player_metrics()
	return metrics["alive"] > 0 ? metrics["security"] / metrics["alive"] : 0

/datum/controller/subsystem/foundation_events/proc/get_current_morale()
	if(SSfacility_morale)
		return SSfacility_morale.global_morale
	return 0

/datum/controller/subsystem/foundation_events/proc/is_overwhelming_security()
	var/list/metrics = get_player_metrics()
	if(metrics["alive"] < overwhelming_sec_pop_threshold || metrics["alive"] <= 0)
		return FALSE
	if(metrics["security"] <= 0 || metrics["antags"] <= 0)
		return FALSE
	var/sec_ratio = metrics["security"] / metrics["alive"]
	var/antag_ratio = metrics["antags"] / metrics["alive"]
	return sec_ratio >= overwhelming_sec_multiplier * antag_ratio

/datum/controller/subsystem/foundation_events/proc/get_latejoin_antag_chance()
	var/list/metrics = get_player_metrics()
	var/antag_ratio = metrics["alive"] > 0 ? metrics["antags"] / metrics["alive"] : 0
	var/chance = latejoin_antag_chance_base
	if(antag_ratio < alive_antags_threshold)
		chance = max(chance, latejoin_antag_chance_want)
	if(metrics["antags"] <= 0)
		chance = max(chance, latejoin_antag_chance_urgent)
	else if(is_overwhelming_security())
		chance = max(chance, latejoin_antag_chance_want)
	return clamp(chance + latejoin_antag_event_bonus, 0, 100)

/datum/controller/subsystem/foundation_events/proc/get_autoantag_next_spawn(initial = FALSE)
	var/list/timing = lane_timings[FOUNDATION_EVENT_LANE_RESPAWN]
	if(!timing)
		return world.time + rand(7 MINUTES, 20 MINUTES)
	if(initial)
		return round_start_time + max(1 MINUTE, timing["start"])
	var/lower = max(1 MINUTE, timing["lower"])
	var/upper = max(lower, timing["upper"])
	return world.time + rand(lower, upper)

/datum/controller/subsystem/foundation_events/proc/should_process_autoantag()
	if(get_active_player_count() < minimum_population)
		return FALSE
	if(get_dead_player_ratio() > dead_players_threshold)
		return FALSE
	return get_alive_antag_ratio() < alive_antags_threshold

/datum/controller/subsystem/foundation_events/proc/try_latejoin_antag(mob/living/carbon/human/character)
	if(!ishuman(character) || QDELETED(character))
		return FALSE
	if(!character.mind || !character.client)
		return FALSE
	if(!events_enabled || time_locked)
		return FALSE
	if(!SSticker || !SSticker.mode)
		return FALSE
	var/datum/game_mode/mode = SSticker.mode
	if(!mode.round_autoantag || !islist(mode.antag_templates) || !length(mode.antag_templates))
		return FALSE
	if(player_is_antag(character.mind) || character.mind.special_role)
		return FALSE
	if(get_active_player_count() < minimum_population)
		return FALSE
	var/list/prefs = character.client.prefs ? character.client.prefs.be_special_role : null
	if(!islist(prefs) || !length(prefs))
		return FALSE
	var/list/datum/antagonist/candidates = list()
	for(var/datum/antagonist/A in mode.antag_templates)
		if(!A || !A.can_late_spawn())
			continue
		if(!(A.id in prefs))
			continue
		if(!A.can_become_antag(character.mind))
			continue
		A.update_current_antag_max(mode)
		if(A.get_active_antag_count() >= A.cur_max)
			continue
		candidates += A
	if(!length(candidates))
		return FALSE
	var/chance = get_latejoin_antag_chance()
	if(chance <= 0 || !prob(chance))
		return FALSE
	var/datum/antagonist/chosen = pick(candidates)
	if(!chosen.add_antagonist(character.mind, 0, 0, 0, 1, 1))
		return FALSE
	log_game("Foundation Events: [key_name(character)] rolled latejoin antagonist [chosen.role_text] ([chance]% chance).")
	message_admins("Event Controller: [key_name_admin(character)] joined late as [chosen.role_text] ([chance]% chance).")
	return TRUE

/datum/controller/subsystem/foundation_events/proc/get_current_breach_count()
	if(SSintensity_director)
		return SSintensity_director.get_active_breach_count()
	return 0

/datum/controller/subsystem/foundation_events/proc/process_feedback_pacing()
	var/dead_players = get_dead_player_count()
	var/breach_count = get_current_breach_count()
	var/morale = get_current_morale()
	var/dead_delta = max(0, dead_players - last_dead_players)
	var/breach_delta = max(0, breach_count - last_breach_count)
	var/morale_delta = morale - last_morale
	last_dead_players = dead_players
	last_breach_count = breach_count
	last_morale = morale
	if(!feedback_pacing)
		return
	var/datum/storyteller_policy/policy = get_current_policy()
	var/mult = policy ? policy.feedback_pacing_multiplier : 1
	if(mult <= 0)
		return
	if(morale_delta >= 5)
		var/calm_bonus = min(1 MINUTE, (morale_delta - 4) * (10 SECONDS)) * mult
		extend_lane_timer(FOUNDATION_EVENT_LANE_MINOR, calm_bonus)
		extend_lane_timer(FOUNDATION_EVENT_LANE_MAJOR, calm_bonus * 0.5)
	var/morale_drop = max(0, -morale_delta)
	if(!dead_delta && !breach_delta && !morale_drop)
		return
	var/minor_shift = min(2 MINUTES, dead_delta * (30 SECONDS) + breach_delta * (1 MINUTE) + morale_drop * (12 SECONDS)) * mult
	var/major_shift = min(1 MINUTE, dead_delta * (15 SECONDS) + breach_delta * (30 SECONDS) + morale_drop * (6 SECONDS)) * mult
	if(minor_shift > 0)
		reduce_lane_timer(FOUNDATION_EVENT_LANE_MINOR, minor_shift)
		reduce_lane_timer(FOUNDATION_EVENT_LANE_SPAWN, minor_shift)
		reduce_lane_timer(FOUNDATION_EVENT_LANE_RESPAWN, minor_shift)
	if(major_shift > 0)
		reduce_lane_timer(FOUNDATION_EVENT_LANE_MAJOR, major_shift)

/datum/controller/subsystem/foundation_events/proc/reduce_lane_timer(lane, amount)
	var/list/timing = lane_timings[lane]
	if(!timing || !timing["next"] || amount <= 0)
		return
	var/minimum_time = world.time + 30 SECONDS
	if(timing["cycles"] == 0 && timing["start"] > 0)
		minimum_time = max(minimum_time, round_start_time + timing["start"])
	timing["next"] = max(minimum_time, timing["next"] - amount)

/datum/controller/subsystem/foundation_events/proc/extend_lane_timer(lane, amount)
	var/list/timing = lane_timings[lane]
	if(!timing || !timing["next"] || amount <= 0)
		return
	timing["next"] += amount

/datum/controller/subsystem/foundation_events/proc/process_queued_events()
	if(!length(queued_events))
		return
	var/list/remaining = list()
	for(var/entry_id in queued_events)
		var/list/entry = queued_events[entry_id]
		if(world.time >= entry["time"])
			if(entry["kind"] == "legacy")
				var/datum/event_meta/EM = entry["event"]
				if(istype(EM) && find_legacy_meta("\ref[EM]"))
					trigger_legacy_event(EM, "scheduled queue")
			else
				var/datum/foundation_event/event = entry["event"]
				if(event && !event.active)
					start_event(event, TRUE)
		else
			remaining[entry_id] = entry
	queued_events = remaining

/datum/controller/subsystem/foundation_events/proc/process_start_lane()
	if(!events_enabled)
		return
	var/datum/foundation_event/event = select_lane_event(FOUNDATION_EVENT_LANE_START)
	if(event)
		start_event(event, TRUE)

/datum/controller/subsystem/foundation_events/proc/process_lane(lane)
	var/list/timing = lane_timings[lane]
	if(!timing || !timing["enabled"])
		return
	if(!length(lane_events[lane]))
		return
	if(!timing["next"])
		if(timing["start"] > 0)
			timing["next"] = round_start_time + timing["start"]
		return
	if(world.time < timing["next"])
		return
	var/cycle_count = timing["cycles"]
	if(cycle_count == 0 && timing["start"] > 0 && world.time < round_start_time + timing["start"])
		timing["next"] = round_start_time + timing["start"]
		return
	timing["cycles"] = cycle_count + 1
	timing["last"] = world.time
	var/lower = max(1 MINUTE, timing["lower"])
	var/upper = max(lower, timing["upper"])
	timing["next"] = world.time + rand(lower, upper)
	var/player_count = get_active_player_count()
	if(player_count < minimum_population)
		message_admins(SPAN_WARNING("Event Controller: skipped a [lane] event; [player_count] active players is below minimum [minimum_population]."))
		return
	if(lane == FOUNDATION_EVENT_LANE_SPAWN)
		if(get_dead_player_ratio() <= dead_players_threshold)
			return
	else if(lane == FOUNDATION_EVENT_LANE_RESPAWN)
		if(!SSticker.mode || !SSticker.mode.round_autoantag)
			return
		if(get_alive_antag_ratio() >= alive_antags_threshold)
			return
	if(length(active_events) >= max_concurrent_events)
		message_admins(SPAN_WARNING("Event Controller: skipped a [lane] event; active event limit reached ([length(active_events)]/[max_concurrent_events])."))
		return
	var/datum/foundation_event/event = select_lane_event(lane)
	if(!event)
		return
	start_event(event)

/datum/controller/subsystem/foundation_events/proc/is_event_allowed_for_policy(datum/foundation_event/event, datum/storyteller_policy/policy)
	if(!event)
		return FALSE
	if(!policy)
		return TRUE
	if(event.containment_threat && !policy.allow_automatic_containment_threats)
		return FALSE
	return TRUE

/datum/controller/subsystem/foundation_events/proc/select_lane_event(lane)
	var/list/candidates = list()
	var/datum/storyteller_policy/policy = get_current_policy()
	for(var/datum/foundation_event/event in lane_events[lane])
		if(!event || !event.is_eligible() || event.weight <= 0)
			continue
		if(event.containment_threat && (scp_lowpop_suppression_active() || get_scp_autonomous_threat_cap() <= 0))
			continue
		if(!is_event_allowed_for_policy(event, policy))
			continue
		candidates[event] = get_event_weight(event)
	if(!length(candidates))
		return null
	return pickweight(candidates)

/datum/controller/subsystem/foundation_events/proc/get_event_weight(datum/foundation_event/event)
	if(!event)
		return 0
	var/result = event.weight
	if(!islist(event.preferred_departments) || !length(event.preferred_departments) || !GLOB.round_metric)
		return result
	var/activity = 0
	for(var/dept in event.preferred_departments)
		activity += GLOB.round_metric.assess_department(dept)
	if(activity > 0)
		activity = min(activity, 100)
		result *= 1 + (activity / 100) * 0.5
	return result

/datum/controller/subsystem/foundation_events/proc/get_metric_snapshot()
	var/datum/metric/metric_datum = GLOB.round_metric
	if(!metric_datum)
		return null
	var/list/department_rows = list()
	for(var/dept in metric_datum.departments)
		department_rows += list(list(
			"name" = dept,
			"activity" = round(metric_datum.assess_department(dept), 0.1),
			"activeCount" = metric_datum.count_people_in_department(dept, 1),
			"count" = metric_datum.count_people_in_department(dept),
		))
	for(var/i = 2 to length(department_rows))
		var/list/current = department_rows[i]
		var/j = i - 1
		while(j >= 1 && department_rows[j]["activity"] < current["activity"])
			department_rows[j + 1] = department_rows[j]
			j--
		department_rows[j + 1] = current
	var/list/region_activity = metric_datum.assess_player_regions()
	var/list/region_rows = list()
	for(var/region in region_activity)
		region_rows += list(list("name" = region, "activity" = round(region_activity[region], 0.1)))
	return list(
		"playerActivity" = metric_datum.assess_all_living_mobs(),
		"ghostActivity" = metric_datum.assess_all_dead_mobs(),
		"antags" = metric_datum.count_all_antags(),
		"departments" = department_rows,
		"regions" = region_rows,
	)

/datum/controller/subsystem/foundation_events/proc/start_event(datum/foundation_event/event, forced = FALSE)
	if(!event || event.active)
		return FALSE
	if(!forced)
		if(!events_enabled || !event.enabled)
			return FALSE
		if(length(active_events) >= max_concurrent_events)
			return FALSE
		if(!event.is_eligible())
			return FALSE
	event.completed = FALSE
	event.active = TRUE
	event.start_time = world.time
	event.last_started = world.time
	event.start_count++
	active_events += event
	event.on_start()
	goi_notify("foundation_event_started", list("event_type" = event.type, "id" = event.id, "name" = event.name))
	log_game("Foundation Event: [event.name] started ([event.lane], forced=[forced]).")
	update_admin_ui()
	return TRUE

/datum/controller/subsystem/foundation_events/proc/cleanup_expired_events()
	var/list/to_remove = list()
	for(var/datum/foundation_event/event in active_events)
		if(event.active && world.time - event.start_time > event.duration)
			event.on_end()
			event.active = FALSE
			event.completed = TRUE
			to_remove += event
			completed_events += event
			goi_notify("foundation_event_completed", list("event_type" = event.type, "id" = event.id, "name" = event.name))
			log_game("Foundation Event: [event.name] ended.")
	for(var/datum/foundation_event/event in to_remove)
		active_events -= event

/datum/controller/subsystem/foundation_events/proc/queue_event(datum/foundation_event/event, fire_time)
	if(!event || !isnum(fire_time))
		return null
	for(var/entry_id in queued_events)
		var/list/entry = queued_events[entry_id]
		if(entry["kind"] != "legacy" && entry["event"] == event)
			entry["time"] = fire_time
			update_admin_ui()
			return entry["id"]
	var/queue_id = next_queue_id
	next_queue_id += 1
	queued_events["[queue_id]"] = list("id" = queue_id, "kind" = "foundation", "event" = event, "time" = fire_time)
	update_admin_ui()
	return queue_id

/datum/controller/subsystem/foundation_events/proc/queue_legacy_event(datum/event_meta/EM, fire_time)
	if(!EM || !isnum(fire_time) || !SSevent)
		return null
	for(var/entry_id in queued_events)
		var/list/entry = queued_events[entry_id]
		if(entry["kind"] == "legacy" && entry["event"] == EM)
			entry["time"] = fire_time
			update_admin_ui()
			return entry["id"]
	var/queue_id = next_queue_id
	next_queue_id += 1
	queued_events["[queue_id]"] = list("id" = queue_id, "kind" = "legacy", "event" = EM, "time" = fire_time)
	update_admin_ui()
	return queue_id

/datum/controller/subsystem/foundation_events/proc/unschedule_event(queue_id)
	var/queue_key = "[queue_id]"
	if(queue_key in queued_events)
		queued_events -= queue_key
		update_admin_ui()
		return TRUE
	return FALSE

/datum/controller/subsystem/foundation_events/proc/find_event_by_id(event_id)
	for(var/datum/foundation_event/event in available_events)
		if(event.id == event_id)
			return event
	return null

/datum/controller/subsystem/foundation_events/proc/announce(message, title, sound)
	if(!announce_events)
		return
	if(sound)
		priority_announcement.Announce(message, title, sound)
	else
		priority_announcement.Announce(message, title)

/datum/controller/subsystem/foundation_events/proc/get_zone_humans(list/zones)
	var/list/out = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || H.stat == DEAD)
			continue
		var/zone = scp_zone_of(get_area(H))
		if(zone && (zone in zones))
			out += H
	return out

/datum/controller/subsystem/foundation_events/proc/get_security_in_zones(list/zones)
	var/list/out = list()
	for(var/mob/living/carbon/human/H in get_zone_humans(zones))
		var/datum/job/J = H.mind?.assigned_job
		if(J && (J.department_flag & SEC))
			out += H
	return out

/datum/controller/subsystem/foundation_events/proc/award_research_to(list/mobs, amount, label)
	if(!length(mobs) || !GLOB.scp_research_director)
		return
	GLOB.scp_research_director.award_pool_points(amount * length(mobs), label)
	for(var/mob/living/carbon/human/H in mobs)
		to_chat(H, SPAN_NOTICE("[label]: the site gained research points for your participation."))

/datum/controller/subsystem/foundation_events/proc/get_status()
	var/list/events_info = list()
	for(var/datum/foundation_event/event in active_events)
		events_info += list(list(
			"id" = event.id,
			"name" = event.name,
			"description" = event.description,
			"lane" = event.lane,
			"remaining" = max(0, event.start_time + event.duration - world.time),
		))
	return list(
		"active" = events_info,
		"completed_count" = length(completed_events),
		"scheduled_count" = length(queued_events),
		"events_enabled" = events_enabled,
	)

/datum/controller/subsystem/foundation_events/proc/update_admin_ui()
	if(SStgui)
		SStgui.update_uis(src)

/datum/foundation_event
	var/id = ""
	var/name = "Unknown Event"
	var/description = ""
	var/duration = 10 MINUTES
	var/lane = FOUNDATION_EVENT_LANE_MINOR
	var/weight = 10
	var/enabled = TRUE
	var/one_shot = FALSE
	var/completed = FALSE
	var/minimum_population = 0
	var/active = FALSE
	var/start_time = 0
	var/last_started = 0
	var/start_count = 0
	var/customizable = FALSE
	var/containment_threat = FALSE
	var/list/preferred_departments = list()

/datum/foundation_event/proc/can_start()
	return TRUE

/datum/foundation_event/proc/get_custom_fields()
	return list()

/datum/foundation_event/proc/set_custom_value(key, value)
	return FALSE

/datum/foundation_event/proc/get_custom_field_descriptor(key)
	for(var/list/field in get_custom_fields())
		if(field["key"] == key)
			return field
	return null

/datum/foundation_event/proc/apply_custom_value(key, value)
	var/list/field = get_custom_field_descriptor(key)
	if(!field)
		return FALSE
	var/field_type = field["type"] || "number"
	var/coerced = value
	switch(field_type)
		if("number")
			var/num_value
			if(isnum(value))
				num_value = value
			else
				num_value = text2num("[value]")
			if(isnull(num_value))
				return FALSE
			coerced = num_value
		if("bool")
			if(isnum(value))
				coerced = (value != 0)
			else if(istext(value))
				coerced = (lowertext(trim(value)) in list("1", "true", "yes", "on"))
			else
				coerced = FALSE
		if("select")
			var/list/options = field["options"]
			if(!islist(options) || !length(options))
				return FALSE
			var/selected = "[value]"
			var/matched = FALSE
			for(var/option in options)
				if(islist(option))
					var/option_value = option["value"]
					if("[option_value]" == selected)
						selected = option_value
						matched = TRUE
						break
				else if("[option]" == selected)
					matched = TRUE
					break
			if(!matched)
				return FALSE
			coerced = selected
		if("string")
			coerced = value == null ? "" : "[value]"
			var/max_length = field["max_length"] || 128
			coerced = copytext(coerced, 1, max_length + 1)
		if("list")
			if(islist(value))
				var/list/value_list = value
				coerced = value_list.Copy()
			else
				var/list/parts = list()
				var/raw_text = value == null ? "" : "[value]"
				for(var/part in splittext(raw_text, ","))
					var/trimmed = trim(part)
					if(length(trimmed))
						parts += trimmed
				coerced = parts
		else
			return FALSE
	return set_custom_value(key, coerced)

/datum/foundation_event/proc/is_eligible()
	if(!enabled || active)
		return FALSE
	if(one_shot && completed)
		return FALSE
	if(minimum_population > 0 && SSfoundation_events.get_active_player_count() < minimum_population)
		return FALSE
	return can_start()

/datum/foundation_event/proc/on_start()
	return

/datum/foundation_event/proc/on_end()
	return

/datum/foundation_event/proc/get_ui_data()
	return list(
		"id" = id,
		"name" = name,
		"description" = description,
		"lane" = lane,
		"weight" = weight,
		"enabled" = enabled,
		"one_shot" = one_shot,
		"customizable" = customizable,
		"custom_fields" = customizable ? get_custom_fields() : list(),
		"eligible" = is_eligible(),
		"active" = active,
		"remaining" = active ? max(0, start_time + duration - world.time) : 0,
	)

/datum/foundation_event/containment_drill
	id = "containment_drill"
	name = "Containment Readiness Drill"
	description = "Facility-wide containment drill. Security personnel earn bonus research for participating."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 10
	var/list/participants = list()

/datum/foundation_event/containment_drill/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Containment Readiness Drill initiated. Security personnel report to containment zones for bonus compensation.", "SECURITY DIVISION")
	participants = SSfoundation_events.get_security_in_zones(list(SCP_ZONE_LCZ, SCP_ZONE_HCZ))

/datum/foundation_event/containment_drill/on_end()
	SSfoundation_events.award_research_to(participants, 10, "Containment Drill")
	participants = list()
	SSfoundation_events.announce("FOUNDATION EVENT: Containment Readiness Drill complete.", "SECURITY DIVISION")

/datum/foundation_event/research_boost
	id = "research_boost"
	name = "Research Acceleration Period"
	description = "Research activities yield enhanced results for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 8
	customizable = TRUE
	var/boost_multiplier = 3

/datum/foundation_event/research_boost/get_custom_fields()
	return list(list("key" = "boost_multiplier", "label" = "Multiplier", "value" = boost_multiplier, "min" = 1, "max" = 5, "step" = 1))

/datum/foundation_event/research_boost/set_custom_value(key, value)
	if(key == "boost_multiplier")
		boost_multiplier = clamp(round(value), 1, 5)
		return TRUE
	return FALSE

/datum/foundation_event/research_boost/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Research Acceleration active. All research yields enhanced results.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.research_boost_multiplier = boost_multiplier

/datum/foundation_event/research_boost/on_end()
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.research_boost_multiplier = 1

/datum/foundation_event/security_sweep
	id = "security_sweep"
	name = "Facility Security Sweep"
	description = "Facility-wide contraband sweep. Security personnel earn bonus research for participating."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 8
	var/list/participants = list()

/datum/foundation_event/security_sweep/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Facility-wide Security Sweep initiated. All personnel should cooperate with security inspection.", "SECURITY DIVISION")
	participants = SSfoundation_events.get_security_in_zones(list(SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_EZ))

/datum/foundation_event/security_sweep/on_end()
	SSfoundation_events.award_research_to(participants, 5, "Security Sweep")
	participants = list()
	SSfoundation_events.announce("FOUNDATION EVENT: Security Sweep complete.", "SECURITY DIVISION")

/datum/foundation_event/facility_wide_scan
	id = "facility_wide_scan"
	name = "Facility-Wide Anomaly Scan"
	description = "A full facility scan reveals hidden SCP behavioural traits."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 6

/datum/foundation_event/facility_wide_scan/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Facility-Wide Containment scan of anomalous activity initiated. Updating anomalous traits from scan...", "RESEARCH DIVISION")
	if(!SSscp_personality)
		return
	for(var/desg in SSscp_personality.active_traits)
		var/list/traits = SSscp_personality.active_traits[desg]
		for(var/datum/scp_personality_trait/trait in traits)
			if(trait.discovery_state == SCP_PERSONALITY_HIDDEN)
				trait.discovery_state = SCP_PERSONALITY_PARTIAL

/datum/foundation_event/power_fluctuation
	id = "power_fluctuation"
	name = "Power Fluctuation"
	description = "Power grid fluctuations threaten containment systems."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 10
	containment_threat = TRUE

/datum/foundation_event/power_fluctuation/on_start()
	SSfoundation_events.announce("POWER ALERT: Grid fluctuations detected. Containment systems at risk. Engineering respond.", "ENGINEERING")
	if(SSfacility_power)
		SSfacility_power.trigger_zone_failure(pick(SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_EZ), 2)

/datum/foundation_event/containment_degradation
	id = "containment_degradation"
	name = "Containment Degradation"
	description = "Multiple containment chambers show signs of degradation."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 10
	containment_threat = TRUE
	customizable = TRUE
	var/damage_amount = 20

/datum/foundation_event/containment_degradation/get_custom_fields()
	return list(list("key" = "damage_amount", "label" = "Damage", "value" = damage_amount, "min" = 5, "max" = 60, "step" = 5))

/datum/foundation_event/containment_degradation/set_custom_value(key, value)
	if(key == "damage_amount")
		damage_amount = clamp(round(value), 5, 60)
		return TRUE
	return FALSE

/datum/foundation_event/containment_degradation/on_start()
	priority_announcement.Announce("CONTAINMENT ALERT: Two anomaly chambers showing evidence of accelerated degradation.", "CONTAINMENT")
	if(SScontainment_integrity)
		SScontainment_integrity.damage_random_scp(damage_amount)
		SScontainment_integrity.damage_random_scp(damage_amount)

/datum/foundation_event/power_cascade
	id = "power_cascade"
	name = "Power Cascade Failure"
	description = "A power cascade threatens facility-wide systems."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 8
	containment_threat = TRUE

/datum/foundation_event/power_cascade/on_start()
	priority_announcement.Announce("POWER ALERT: Cascade power failure detected in either LCZ or HCZ. Engineering respond immediately to the affected zone.", "ENGINEERING")
	if(SSfacility_power)
		SSfacility_power.trigger_cascade_failure(pick(SCP_ZONE_LCZ, SCP_ZONE_HCZ))

/datum/foundation_event/vent_contamination
	id = "vent_contamination"
	name = "Ventilation Contamination"
	description = "Contaminants are spreading through the ventilation network."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 8

/datum/foundation_event/vent_contamination/on_start()
	SSfoundation_events.announce("ATMOSPHERIC ALERT: Contaminants detected in the ventilation network. Purge recommended.", "ENGINEERING")
	if(SSzone_ventilation)
		SSzone_ventilation.report_contamination(pick(VENT_ZONE_LCZ, VENT_ZONE_HCZ, VENT_ZONE_EZ), 40, "foundation_event")

/datum/foundation_event/memetic_outbreak
	id = "memetic_outbreak"
	name = "Memetic Outbreak"
	description = "A memetic signal induces hallucinations across personnel."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 8

/datum/foundation_event/memetic_outbreak/on_start()
	SSfoundation_events.announce("PRIORITY ALERT: MEMETIC SIGNAL DETECTED. Personnel avoid audio transmission equipment.", "MEMETIC SENSOR ARRAY")
	hook_story_arc_corruption("memetic")
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || H.stat == DEAD)
			continue
		var/telekill_level = H.get_telekill_shield_level()
		if(telekill_level >= TELEKILL_SHIELD_FULL)
			continue
		if(telekill_level == TELEKILL_SHIELD_PARTIAL && prob(50))
			continue
		H.adjust_hallucination(30 SECONDS, 4)
		if(H.sanity)
			H.sanity.hallucination_level = min(H.sanity.hallucination_level + 15, 100)
			if(prob(30))
				H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 4)
		to_chat(H, SPAN_DANGER("You hear an indescribable, brain-tearing hum..."))

/datum/foundation_event/cognitohazard_broadcast
	id = "cognitohazard_broadcast"
	name = "Cognitohazard Broadcast"
	description = "An infohazardous broadcast spikes cognitohazard exposure."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 6

/datum/foundation_event/cognitohazard_broadcast/on_start()
	SSfoundation_events.announce("PRIORITY ALERT: COGNITOHAZARD BROADCAST DETECTED. Personnel avoid exposed screens.", "COGNITOHAZARD MONITORING")
	hook_story_arc_corruption("cognitohazard")
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || H.stat == DEAD || !H.sanity)
			continue
		var/telekill_level = H.get_telekill_shield_level()
		if(telekill_level >= TELEKILL_SHIELD_FULL)
			continue
		if(telekill_level == TELEKILL_SHIELD_PARTIAL && prob(50))
			continue
		H.sanity.add_trauma(TRAUMA_SCP_EXPOSURE, 10)
		H.sanity.adjust_sanity(-5, "cognitohazard_broadcast")
		H.sanity.hallucination_level = min(H.sanity.hallucination_level + 20, 100)
		to_chat(H, SPAN_DANGER("The broadcast sears itself into your mind!"))

/datum/foundation_event/pathogen_release
	id = "pathogen_release"
	name = "Pathogen Release"
	description = "An engineered pathogen is released into the facility."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 6
	customizable = TRUE
	var/infected_count = 3

/datum/foundation_event/pathogen_release/get_custom_fields()
	return list(list("key" = "infected_count", "label" = "Infected", "value" = infected_count, "min" = 1, "max" = 8, "step" = 1))

/datum/foundation_event/pathogen_release/set_custom_value(key, value)
	if(key == "infected_count")
		infected_count = clamp(round(value), 1, 8)
		return TRUE
	return FALSE

/datum/foundation_event/pathogen_release/on_start()
	SSfoundation_events.announce("BIOLOGICAL ALERT: Engineered pathogen release detected. Medical personnel initiate BSL-4 response.", "MEDICAL DIVISION")
	hook_story_arc_outbreak()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(!QDELETED(H) && H.client && H.stat != DEAD)
			candidates += H
	shuffle(candidates)
	for(var/i in 1 to min(infected_count, length(candidates)))
		var/mob/living/carbon/human/H = candidates[i]
		var/datum/disease/advance/bsl4/D = new /datum/disease/advance/bsl4()
		H.ForceContractDisease(D)
		to_chat(H, SPAN_DANGER("You feel suddenly... [pick("sick", "feverish", "nauseous")]... But you can't tell why."))

/datum/foundation_event/equipment_malfunction
	id = "equipment_malfunction"
	name = "Equipment Malfunction"
	description = "APC faults cause widespread equipment failure."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 6
	customizable = TRUE
	var/apc_limit = 6

/datum/foundation_event/equipment_malfunction/get_custom_fields()
	return list(list("key" = "apc_limit", "label" = "APCs", "value" = apc_limit, "min" = 1, "max" = 12, "step" = 1))

/datum/foundation_event/equipment_malfunction/set_custom_value(key, value)
	if(key == "apc_limit")
		apc_limit = clamp(round(value), 1, 12)
		return TRUE
	return FALSE

/datum/foundation_event/equipment_malfunction/on_start()
	SSfoundation_events.announce("ENGINEERING ALERT: APC faults detected across the facility. Systems may fail intermittently.", "ENGINEERING")
	var/count = 0
	for(var/obj/machinery/apc/APC in SSmachines.machinery)
		if(QDELETED(APC) || !scp_zone_of(get_area(APC)))
			continue
		APC.energy_fail(rand(30, 90))
		count++
		if(count >= apc_limit)
			break
	priority_announcement.Announce("ENGINEERING ALERT: APC faults detected across the facility. APCs may lose power intermittently. Amount of APCs affected: [count]", "ENGINEERING")

/datum/foundation_event/recontainment_opportunity
	id = "recontainment_opportunity"
	name = "Recontainment Opportunity"
	description = "Containment integrity surges, aiding recontainment efforts."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 5
	customizable = TRUE
	var/repair_amount = 15

/datum/foundation_event/recontainment_opportunity/get_custom_fields()
	return list(list("key" = "repair_amount", "label" = "Repair", "value" = repair_amount, "min" = 5, "max" = 50, "step" = 5))

/datum/foundation_event/recontainment_opportunity/set_custom_value(key, value)
	if(key == "repair_amount")
		repair_amount = clamp(round(value), 5, 50)
		return TRUE
	return FALSE

/datum/foundation_event/recontainment_opportunity/on_start()
	SSfoundation_events.announce("CONTAINMENT ADVISORY: Containment field stabilised - integrity surge detected. Recontainment efforts eased.", "CONTAINMENT")
	if(SScontainment_integrity)
		SScontainment_integrity.repair_all_scps(repair_amount)

/datum/foundation_event/interdepartmental_meeting
	id = "interdepartmental_meeting"
	name = "Interdepartmental Coordination Meeting"
	description = "Cross-department cooperation improves for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 5

/datum/foundation_event/interdepartmental_meeting/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Interdepartmental Coordination Meeting active. Cross-department cooperation is encouraged.", "COMMAND DIVISION")
	if(SSdepartment_reputation)
		for(var/dep in list("Science", "Security", "Medical", "Engineering", "Command"))
			SSdepartment_reputation.adjust_reputation(dep, 3, "interdepartmental_meeting")

/datum/foundation_event/goi_sabotage
	id = "goi_sabotage"
	name = "Group of Interest Interference"
	description = "An external Group of Interest sabotages site containment systems."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 6
	containment_threat = TRUE

/datum/foundation_event/goi_sabotage/can_start()
	return GLOB.goi_manager && length(GLOB.goi_manager.get_hostile_groups())

/datum/foundation_event/goi_sabotage/on_start()
	var/group = GLOB.goi_manager.pick_hostile_group()
	if(!group)
		return
	SSfoundation_events.announce("Security has detected external interference with containment systems. Unauthorized personnel may be operating on site.", "Perimeter Alert", 'sounds/effects/siren.ogg')
	if(SScontainment_integrity)
		SScontainment_integrity.damage_random_scp(25)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("goi_sabotage", -6, "all", 5 MINUTES, 0)
	GLOB.goi_manager.adjust_relation(group, -5)

/datum/foundation_event/goi_incursion
	id = "goi_incursion"
	name = "Group of Interest Incursion"
	description = "A hostile Group of Interest moves against the site."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 4
	containment_threat = TRUE

/datum/foundation_event/goi_incursion/can_start()
	return GLOB.goi_manager && length(GLOB.goi_manager.get_hostile_groups())

/datum/foundation_event/goi_incursion/on_start()
	var/group = GLOB.goi_manager.pick_hostile_group()
	if(!goi_dispatch_squad(group, "foundation event"))
		return
	if(group)
		GLOB.goi_manager.adjust_relation(group, -3)
	hook_story_arc_goi_raid()

/datum/foundation_event/anomalous_fauna_incursion
	id = "anomalous_fauna_incursion"
	name = "Anomalous Fauna Incursion"
	description = "Hostile anomalous fauna manifest across the site, drawn toward personnel."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 8
	containment_threat = TRUE
	customizable = TRUE
	var/incursion_count = 2

/datum/foundation_event/anomalous_fauna_incursion/get_custom_fields()
	return list(list("key" = "incursion_count", "label" = "Spawns", "value" = incursion_count, "min" = 1, "max" = 6, "step" = 1))

/datum/foundation_event/anomalous_fauna_incursion/set_custom_value(key, value)
	if(key == "incursion_count")
		incursion_count = clamp(round(value), 1, 6)
		return TRUE
	return FALSE

/datum/foundation_event/anomalous_fauna_incursion/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Anomalous fauna incursion detected. Armed personnel respond to reported sightings.", "SECURITY DIVISION")
	for(var/i in 1 to incursion_count)
		SSintensity_director.spawn_fauna_near_personnel()

/datum/foundation_event/anomalous_object_recovery
	id = "anomalous_object_recovery"
	name = "Anomalous Object Recovery"
	description = "Anomalous objects manifest across the site. Research personnel recover and study them."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 10
	customizable = TRUE
	var/recovery_count = 2

/datum/foundation_event/anomalous_object_recovery/get_custom_fields()
	return list(list("key" = "recovery_count", "label" = "Spawns", "value" = recovery_count, "min" = 1, "max" = 6, "step" = 1))

/datum/foundation_event/anomalous_object_recovery/set_custom_value(key, value)
	if(key == "recovery_count")
		recovery_count = clamp(round(value), 1, 6)
		return TRUE
	return FALSE

/datum/foundation_event/anomalous_object_recovery/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Anomalous objects reported across the site. Research Division recover and catalogue them.", "RESEARCH DIVISION")
	for(var/i in 1 to recovery_count)
		SSintensity_director.spawn_anomalous_item_near_personnel()

/datum/foundation_event/emergency_medical_resupply
	id = "emergency_medical_resupply"
	name = "Emergency Medical Resupply"
	description = "Medical caches are deployed for surviving personnel while casualties are high."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_SPAWN
	weight = 10
	customizable = TRUE
	var/cache_count = 3

/datum/foundation_event/emergency_medical_resupply/can_start()
	if(!SSfoundation_events)
		return FALSE
	var/list/metrics = SSfoundation_events.get_player_metrics()
	return metrics["alive"] > 0

/datum/foundation_event/emergency_medical_resupply/get_custom_fields()
	return list(list("key" = "cache_count", "label" = "Caches", "value" = cache_count, "min" = 1, "max" = 8, "step" = 1))

/datum/foundation_event/emergency_medical_resupply/set_custom_value(key, value)
	if(key == "cache_count")
		cache_count = clamp(round(value), 1, 8)
		return TRUE
	return FALSE

/datum/foundation_event/emergency_medical_resupply/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Emergency medical resupply detected. Medical personnel locate and distribute the caches.", "MEDICAL DIVISION")
	var/list/targets = list()
	var/list/fallback = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || H.stat == DEAD)
			continue
		fallback += H
		var/datum/job/J = H.mind?.assigned_job
		if(J && (J.department_flag & MED))
			targets += H
	if(!length(targets))
		targets = fallback
	var/spawned = 0
	for(var/mob/living/carbon/human/H in targets)
		if(spawned >= cache_count)
			break
		var/turf/T = SSintensity_director ? SSintensity_director.get_safe_event_turf(H, 2) : get_turf(H)
		if(!T)
			continue
		new /obj/item/storage/firstaid/regular(T)
		new /obj/item/storage/med_pouch/trauma(T)
		new /obj/item/storage/med_pouch/burn(T)
		spawned++
	if(spawned > 0)
		log_game("Foundation Event: Emergency medical resupply deployed [spawned] cache(s).")

/datum/foundation_event/emergency_medical_resupply/on_end()
	SSfoundation_events.announce("FOUNDATION EVENT: Emergency medical resupply concluded.", "MEDICAL DIVISION")

/datum/foundation_event/antag_recruitment_window
	id = "antag_recruitment_window"
	name = "Antagonist Recruitment Window"
	description = "Late arrivals are screened for antagonist placement for the duration."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_RESPAWN
	weight = 10
	customizable = TRUE
	var/latejoin_bonus = 25

/datum/foundation_event/antag_recruitment_window/can_start()
	return SSticker && SSticker.mode && SSticker.mode.round_autoantag

/datum/foundation_event/antag_recruitment_window/get_custom_fields()
	return list(list("key" = "latejoin_bonus", "label" = "Latejoin Bonus %", "value" = latejoin_bonus, "min" = 0, "max" = 100, "step" = 5))

/datum/foundation_event/antag_recruitment_window/set_custom_value(key, value)
	if(key == "latejoin_bonus")
		latejoin_bonus = clamp(round(value), 0, 100)
		return TRUE
	return FALSE

/datum/foundation_event/antag_recruitment_window/on_start()
	SSfoundation_events.latejoin_antag_event_bonus = max(SSfoundation_events.latejoin_antag_event_bonus, latejoin_bonus)
	message_admins("Event Controller: Antagonist recruitment window active (+[latejoin_bonus]% latejoin antag chance for [duration / (1 MINUTES)] minutes).")

/datum/foundation_event/antag_recruitment_window/on_end()
	SSfoundation_events.latejoin_antag_event_bonus = 0

/datum/foundation_event/site_objective_briefing
	id = "site_objective_briefing"
	name = "Shift Objective Briefing"
	description = "Broadcasts the selected site objective and progress requirements at shift start."
	duration = 1 MINUTES
	lane = FOUNDATION_EVENT_LANE_START
	weight = 10

/datum/foundation_event/site_objective_briefing/on_start()
	if(!SSstation_goals)
		return
	if(SSdirectives && SSdirectives.current)
		return
	var/datum/station_goal/goal = SSstation_goals.ensure_goal()
	if(!goal)
		return
	SSfoundation_events.announce("SITE OBJECTIVE: [goal.name] - [goal.description] Requirement: [goal.get_progress_hint()] Reward: [goal.reward_text]", "SITE COMMAND")

/datum/foundation_event/lockdown_drill
	id = "lockdown_drill"
	name = "Site Lockdown Drill"
	description = "Initiates a full facility lockdown drill for the duration. Only runs if no lockdown is active."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_SPECIAL
	weight = 10
	var/drill_active = FALSE

/datum/foundation_event/lockdown_drill/can_start()
	return SSfacility_lockdown && SSfacility_lockdown.lockdown_state == "none"

/datum/foundation_event/lockdown_drill/on_start()
	if(!SSfacility_lockdown || SSfacility_lockdown.lockdown_state != "none")
		return
	drill_active = SSfacility_lockdown.initiate_lockdown("full", "Scheduled site-wide lockdown drill.", null, FALSE)
	if(drill_active)
		log_game("Foundation Event: Site lockdown drill initiated.")

/datum/foundation_event/lockdown_drill/on_end()
	if(drill_active && SSfacility_lockdown && SSfacility_lockdown.lockdown_state != "none")
		SSfacility_lockdown.lift_lockdown(null)
	drill_active = FALSE

/datum/controller/subsystem/foundation_events/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/controller/subsystem/foundation_events/tgui_interact(mob/user, datum/tgui/ui)
	if(!user || !user.client || !check_rights(R_ADMIN, FALSE, user.client))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EventController", "Event Controller")
		ui.open()

/datum/controller/subsystem/foundation_events/tgui_data(mob/user)
	var/list/data = list()
	var/datum/storyteller_policy/policy = get_current_policy()
	var/list/metrics = get_player_metrics()
	data["eventsEnabled"] = events_enabled
	data["announce"] = announce_events
	data["timeLock"] = time_locked
	data["minPopulation"] = minimum_population
	data["aliveAntagonistThreshold"] = alive_antags_threshold
	data["deadPlayersThreshold"] = dead_players_threshold
	data["latejoinAntagBase"] = latejoin_antag_chance_base
	data["latejoinAntagWant"] = latejoin_antag_chance_want
	data["latejoinAntagUrgent"] = latejoin_antag_chance_urgent
	data["overwhelmingSecThreshold"] = overwhelming_sec_pop_threshold
	data["overwhelmingSecMultiplier"] = overwhelming_sec_multiplier
	data["latejoinAntagChance"] = get_latejoin_antag_chance()
	data["overwhelmingSecurity"] = is_overwhelming_security()
	data["morale"] = get_current_morale()
	data["feedbackPacing"] = feedback_pacing
	data["scpLowpopOverride"] = scp_lowpop_override
	data["scpPopulation"] = get_scp_population_count()
	data["scpLowpopThreshold"] = SCP_LOWPOP_THRESHOLD
	data["scpLowpopSuppressed"] = scp_lowpop_suppression_active()
	data["roundStart"] = round_start_time
	data["now"] = world.time
	data["counts"] = list(
		"total" = metrics["total"],
		"alive" = metrics["alive"],
		"dead" = metrics["dead"],
		"antags" = metrics["antags"],
		"security" = metrics["security"],
		"deadPercent" = metrics["total"] > 0 ? round(metrics["dead"] / metrics["total"] * 100, 0.1) : 0,
		"antagPercent" = metrics["alive"] > 0 ? round(metrics["antags"] / metrics["alive"] * 100, 0.1) : 0,
		"securityPercent" = metrics["alive"] > 0 ? round(metrics["security"] / metrics["alive"] * 100, 0.1) : 0,
	)
	data["crewMetrics"] = get_metric_snapshot()
	data["storyTeller"] = list("name" = policy.name, "description" = policy.description)
	if(SSintensity_director)
		var/datum/controller/subsystem/intensity_director/D = SSintensity_director
		var/elapsed_minutes = max(0, (world.time - D.round_start_time) / (1 MINUTES))
		var/list/director_options = D.get_tier_event_options()
		data["director"] = list(
			"enabled" = D.enabled,
			"tierForced" = D.tier_forced,
			"intensityTier" = D.intensity_tier,
			"tierLabel" = D.get_tier_label(),
			"difficultyLabel" = D.get_difficulty_label(),
			"score" = D.intensity_score,
			"breachContribution" = D.breach_contribution,
			"casualtyContribution" = D.casualty_contribution,
			"securityContribution" = D.security_contribution,
			"timeContribution" = D.time_contribution,
			"graceRemaining" = max(0, INTENSITY_GRACE_MINUTES - elapsed_minutes),
			"nextEventIn" = D.next_scheduled_event_time ? max(0, (D.next_scheduled_event_time - world.time) / (1 MINUTES)) : 0,
			"eventCooldown" = D.event_cooldown / (1 MINUTES),
			"eventOptions" = director_options,
			"lastEventAgo" = D.last_event_time ? max(0, (world.time - D.last_event_time) / (1 MINUTES)) : -1,
		)
	else
		data["director"] = null
	var/list/event_data = list()
	for(var/lane in get_lane_keys())
		var/list/timing = lane_timings[lane]
		var/list/event_list = list()
		for(var/datum/foundation_event/event in lane_events[lane])
			event_list += list(event.get_ui_data())
		event_data += list(list(
			"name" = lane,
			"label" = get_lane_label(lane),
			"enabled" = timing["enabled"],
			"automatic" = get_lane_automatic(lane),
			"startTime" = timing["start"] / (1 MINUTES),
			"delayLow" = timing["lower"] / (1 MINUTES),
			"delayHigh" = timing["upper"] / (1 MINUTES),
			"nextEvent" = timing["next"] ? max(0, (timing["next"] - round_start_time) / (1 MINUTES)) : 0,
			"nextIn" = timing["next"] ? max(0, (timing["next"] - world.time) / (1 MINUTES)) : 0,
			"cycleCount" = timing["cycles"],
			"eventList" = event_list,
		))
	data["eventData"] = event_data
	var/list/queued = list()
	for(var/entry_id in queued_events)
		var/list/entry = queued_events[entry_id]
		if(entry["kind"] == "legacy")
			var/datum/event_meta/EM = entry["event"]
			if(!istype(EM))
				continue
			queued += list(list(
				"queueID" = entry["id"],
				"category" = "legacy [lowertext(severity_to_string[EM.severity])]",
				"name" = EM.name,
				"time" = max(0, round((entry["time"] - world.time) / (1 MINUTES), 0.1)),
			))
			continue
		var/datum/foundation_event/event = entry["event"]
		if(!event)
			continue
		queued += list(list(
			"queueID" = entry["id"],
			"category" = event.lane,
			"name" = event.name,
			"time" = max(0, round((entry["time"] - world.time) / (1 MINUTES), 0.1)),
		))
	data["queuedEvents"] = queued
	var/list/active = list()
	for(var/datum/foundation_event/event in active_events)
		active += list(list(
			"id" = event.id,
			"name" = event.name,
			"lane" = event.lane,
			"remaining" = max(0, round((event.start_time + event.duration - world.time) / (1 MINUTES), 0.1)),
		))
	data["activeEvents"] = active
	var/list/legacy_containers = list()
	if(SSevent && SSevent.event_containers)
		for(var/level in SSevent.event_containers)
			var/datum/event_container/EC = SSevent.event_containers[level]
			if(!EC)
				continue
			var/list/legacy_events = list()
			for(var/datum/event_meta/EM in EC.available_events)
				if(!EM)
					continue
				legacy_events += list(list(
					"ref" = "\ref[EM]",
					"name" = EM.name,
					"weight" = EM.weight,
					"enabled" = EM.enabled,
					"one_shot" = EM.one_shot,
				))
			legacy_containers += list(list(
				"severity" = level,
				"label" = severity_to_string[level],
				"enabled" = !EC.delayed,
				"delayModifier" = EC.delay_modifier,
				"nextIn" = EC.next_event_time ? max(0, round((EC.next_event_time - world.time) / (1 MINUTES), 0.1)) : 0,
				"nextEvent" = EC.next_event ? EC.next_event.name : null,
				"eventList" = legacy_events,
			))
	data["legacyEnabled"] = config.allow_random_events ? TRUE : FALSE
	data["legacyContainers"] = legacy_containers
	return data

/datum/controller/subsystem/foundation_events/proc/get_num_param(list/params, key, default_value = 0)
	var/value = params[key]
	if(isnull(value))
		return default_value
	if(isnum(value))
		return value
	var/parsed = text2num("[value]")
	return isnull(parsed) ? default_value : parsed

/datum/controller/subsystem/foundation_events/proc/find_legacy_meta(ref_text)
	if(!ref_text || !SSevent || !SSevent.event_containers)
		return null
	var/datum/event_meta/EM = locate(ref_text)
	if(!istype(EM))
		return null
	var/datum/event_container/EC = SSevent.event_containers[EM.severity]
	if(!EC || !(EM in EC.available_events))
		return null
	return EM

/datum/controller/subsystem/foundation_events/proc/trigger_legacy_event(datum/event_meta/EM, actor_ckey = null)
	if(!EM || !EM.event_type || !SSevent || !SSevent.event_containers)
		return FALSE
	var/datum/event_container/EC = SSevent.event_containers[EM.severity]
	if(!EC)
		return FALSE
	var/triggered_by = actor_ckey ? actor_ckey : (usr ? usr.ckey : "scheduler")
	if(EM in EC.available_events)
		EC.available_events -= EM
	EC.last_event_time[EM] = world.time
	if(EM.one_shot)
		EM.enabled = FALSE
	new EM.event_type(EM)
	log_and_message_staff("EVENT CONTROLLER: [triggered_by] triggered legacy event [EM.name].")
	update_admin_ui()
	return TRUE

/datum/controller/subsystem/foundation_events/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!usr || !usr.client || !check_rights(R_ADMIN, FALSE, usr.client))
		return TRUE
	switch(action)
		if("refresh")
			update_admin_ui()
			return TRUE
		if("set_value")
			var/name = params["name"]
			var/value = params["value"]
			switch(name)
				if("eventsEnabled")
					events_enabled = value ? TRUE : FALSE
					log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [events_enabled ? "enabled" : "disabled"] automatic events.")
				if("announce")
					announce_events = value ? TRUE : FALSE
					log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [announce_events ? "enabled" : "disabled"] event announcements.")
				if("timeLock")
					time_locked = value ? TRUE : FALSE
					log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [time_locked ? "paused" : "resumed"] automatic event timers.")
				if("minPopulation")
					minimum_population = clamp(round(get_num_param(params, "value", minimum_population)), 0, 100)
				if("aliveAntagonistThreshold")
					alive_antags_threshold = clamp(get_num_param(params, "value", alive_antags_threshold), 0, 1)
				if("deadPlayersThreshold")
					dead_players_threshold = clamp(get_num_param(params, "value", dead_players_threshold), 0, 1)
				if("latejoinAntagBase")
					latejoin_antag_chance_base = clamp(round(get_num_param(params, "value", latejoin_antag_chance_base)), 0, 100)
				if("latejoinAntagWant")
					latejoin_antag_chance_want = clamp(round(get_num_param(params, "value", latejoin_antag_chance_want)), 0, 100)
				if("latejoinAntagUrgent")
					latejoin_antag_chance_urgent = clamp(round(get_num_param(params, "value", latejoin_antag_chance_urgent)), 0, 100)
				if("overwhelmingSecThreshold")
					overwhelming_sec_pop_threshold = clamp(round(get_num_param(params, "value", overwhelming_sec_pop_threshold)), 0, 200)
				if("overwhelmingSecMultiplier")
					overwhelming_sec_multiplier = clamp(get_num_param(params, "value", overwhelming_sec_multiplier), 0, 10)
				if("feedbackPacing")
					feedback_pacing = value ? TRUE : FALSE
				if("scpLowpopOverride")
					scp_lowpop_override = value ? TRUE : FALSE
					log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [scp_lowpop_override ? "enabled" : "disabled"] the SCP low-pop override.")
					to_chat(usr, SPAN_NOTICE("SCP low-pop override [scp_lowpop_override ? "ENABLED - unpossessed SCP AI and autonomous breaches bypass population gates this round." : "disabled."]"))
			update_admin_ui()
			return TRUE
		if("set_lane_value")
			var/lane = params["lane"]
			if(!(lane in lane_timings))
				return TRUE
			var/list/timing = lane_timings[lane]
			var/name = params["name"]
			var/value = get_num_param(params, "value", 0)
			switch(name)
				if("enabled")
					timing["enabled"] = value ? TRUE : FALSE
				if("start")
					timing["start"] = clamp(value, 0, 240) MINUTES
					if(timing["cycles"] == 0)
						timing["next"] = timing["start"] > 0 ? round_start_time + timing["start"] : 0
				if("lower")
					timing["lower"] = clamp(value, 1, 240) MINUTES
					if(timing["upper"] < timing["lower"])
						timing["upper"] = timing["lower"]
				if("upper")
					timing["upper"] = max(timing["lower"], clamp(value, 1, 240) MINUTES)
				if("next")
					timing["next"] = round_start_time + max(0, value) MINUTES
			update_admin_ui()
			return TRUE
		if("trigger_event")
			var/datum/foundation_event/event = find_event_by_id(params["id"])
			if(!event)
				return TRUE
			if(event.active)
				to_chat(usr, SPAN_WARNING("[event.name] is already active."))
				return TRUE
			if(start_event(event, TRUE))
				log_and_message_staff("EVENT CONTROLLER: [usr.ckey] triggered [event.name].")
				to_chat(usr, SPAN_NOTICE("Triggered event: [event.name]."))
			update_admin_ui()
			return TRUE
		if("toggle_event")
			var/datum/foundation_event/event = find_event_by_id(params["id"])
			if(!event)
				return TRUE
			event.enabled = !event.enabled
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [event.enabled ? "enabled" : "disabled"] [event.name].")
			update_admin_ui()
			return TRUE
		if("set_event_weight")
			var/datum/foundation_event/event = find_event_by_id(params["id"])
			if(!event)
				return TRUE
			event.weight = clamp(round(get_num_param(params, "value", event.weight)), 1, 1000)
			update_admin_ui()
			return TRUE
		if("set_event_custom")
			var/datum/foundation_event/event = find_event_by_id(params["id"])
			if(!event || !event.customizable)
				return TRUE
			var/custom_key = params["key"]
			if(event.apply_custom_value(custom_key, params["value"]))
				update_admin_ui()
			return TRUE
		if("schedule_event")
			var/datum/foundation_event/event = find_event_by_id(params["id"])
			if(!event)
				return TRUE
			var/current_minute = (world.time - round_start_time) / (1 MINUTES)
			var/target = tgui_input_number(usr, "Schedule '[event.name]' at what round time (minutes)?", "Schedule Event", round(current_minute) + 1, 600, 0)
			if(isnull(target))
				return TRUE
			target = round(get_num_param(list("target" = target), "target", current_minute))
			if(target <= current_minute)
				to_chat(usr, SPAN_WARNING("That time has already passed."))
				return TRUE
			var/queue_id = queue_event(event, round_start_time + target MINUTES)
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] scheduled [event.name] for round minute [target] (queue #[queue_id]).")
			to_chat(usr, SPAN_NOTICE("Scheduled [event.name] for round minute [target]."))
			update_admin_ui()
			return TRUE
		if("unschedule_event")
			var/queue_id = round(get_num_param(params, "queueID", 0))
			if(unschedule_event(queue_id))
				log_and_message_staff("EVENT CONTROLLER: [usr.ckey] unscheduled event queue #[queue_id].")
			return TRUE
		if("storyteller")
			var/choice = tgui_input_list(usr, "Choose storyteller policy:", "Event Controller", list("Standard", "Calm", "Chaotic", "Siege", "Research"))
			if(!choice)
				return TRUE
			var/policy_type
			switch(choice)
				if("Standard")
					policy_type = /datum/storyteller_policy
				if("Calm")
					policy_type = /datum/storyteller_policy/calm
				if("Chaotic")
					policy_type = /datum/storyteller_policy/chaotic
				if("Siege")
					policy_type = /datum/storyteller_policy/siege
				if("Research")
					policy_type = /datum/storyteller_policy/research
			if(!policy_type)
				return TRUE
			SSintensity_director.policy = new policy_type()
			SSintensity_director.enabled = TRUE
			apply_policy(SSintensity_director.policy)
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] set storyteller policy to [choice].")
			to_chat(usr, SPAN_NOTICE("Storyteller policy set to [choice]."))
			update_admin_ui()
			return TRUE
		if("director_toggle")
			if(!SSintensity_director)
				return TRUE
			SSintensity_director.enabled = !SSintensity_director.enabled
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [SSintensity_director.enabled ? "enabled" : "disabled"] the intensity director.")
			update_admin_ui()
			return TRUE
		if("director_set_tier")
			if(!SSintensity_director)
				return TRUE
			var/tier_choice = tgui_input_list(usr, "Set intensity tier:", "Intensity Director", list("Calm", "Tension", "Escalation", "Crisis", "Catastrophe", "Auto"))
			if(!tier_choice)
				return TRUE
			if(SSintensity_director.set_tier_by_label(tier_choice))
				log_and_message_staff("EVENT CONTROLLER: [usr.ckey] set intensity tier to [tier_choice].")
				to_chat(usr, SPAN_NOTICE("Intensity tier set to [tier_choice]."))
			update_admin_ui()
			return TRUE
		if("director_force_event")
			if(!SSintensity_director)
				return TRUE
			var/list/options = SSintensity_director.get_tier_event_options()
			if(!length(options))
				to_chat(usr, SPAN_WARNING("No storyteller tier events are available."))
				return TRUE
			var/event_choice = tgui_input_list(usr, "Choose a storyteller event ([SSintensity_director.get_tier_label()]):", "Force Storyteller Event", options)
			if(!event_choice)
				return TRUE
			if(SSintensity_director.force_tier_event(event_choice))
				log_and_message_staff("EVENT CONTROLLER: [usr.ckey] forced storyteller tier event [event_choice] at [SSintensity_director.get_tier_label()].")
				to_chat(usr, SPAN_NOTICE("Triggered storyteller tier event: [event_choice]."))
			else
				to_chat(usr, SPAN_WARNING("Event [event_choice] had no valid target."))
			update_admin_ui()
			return TRUE
		if("director_random_event")
			if(!SSintensity_director)
				return TRUE
			if(SSintensity_director.force_tier_event())
				log_and_message_staff("EVENT CONTROLLER: [usr.ckey] triggered a random tier event at [SSintensity_director.get_tier_label()].")
				to_chat(usr, SPAN_NOTICE("Triggered a random tier event."))
			else
				to_chat(usr, SPAN_WARNING("No tier event had a valid target."))
			update_admin_ui()
			return TRUE
		if("legacy_toggle_global")
			config.allow_random_events = !config.allow_random_events
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [config.allow_random_events ? "enabled" : "disabled"] legacy random events.")
			update_admin_ui()
			return TRUE
		if("legacy_toggle_container")
			var/level = round(get_num_param(params, "severity", 0))
			var/datum/event_container/EC = (SSevent && SSevent.event_containers) ? SSevent.event_containers[level] : null
			if(!EC)
				return TRUE
			EC.delayed = !EC.delayed
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [EC.delayed ? "paused" : "resumed"] legacy [severity_to_string[level]] events.")
			update_admin_ui()
			return TRUE
		if("legacy_set_delay_modifier")
			var/level = round(get_num_param(params, "severity", 0))
			var/datum/event_container/EC = (SSevent && SSevent.event_containers) ? SSevent.event_containers[level] : null
			if(!EC)
				return TRUE
			EC.delay_modifier = clamp(get_num_param(params, "value", EC.delay_modifier), 0.1, 10)
			update_admin_ui()
			return TRUE
		if("legacy_adjust_next")
			var/level = round(get_num_param(params, "severity", 0))
			var/datum/event_container/EC = (SSevent && SSevent.event_containers) ? SSevent.event_containers[level] : null
			if(!EC)
				return TRUE
			if(!EC.next_event_time)
				EC.set_event_delay()
			EC.next_event_time = max(world.time, EC.next_event_time + get_num_param(params, "delta", 0) MINUTES)
			update_admin_ui()
			return TRUE
		if("legacy_toggle_event")
			var/datum/event_meta/EM = find_legacy_meta(params["ref"])
			if(!EM)
				return TRUE
			EM.enabled = !EM.enabled
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] [EM.enabled ? "enabled" : "disabled"] legacy event [EM.name].")
			update_admin_ui()
			return TRUE
		if("legacy_trigger_event")
			var/datum/event_meta/EM = find_legacy_meta(params["ref"])
			if(!EM)
				return TRUE
			trigger_legacy_event(EM, usr.ckey)
			return TRUE
		if("schedule_legacy_event")
			var/datum/event_meta/EM = find_legacy_meta(params["ref"])
			if(!EM)
				return TRUE
			var/current_minute = (world.time - round_start_time) / (1 MINUTES)
			var/target = tgui_input_number(usr, "Schedule '[EM.name]' at what round time (minutes)?", "Schedule Legacy Event", round(current_minute) + 1, 600, 0)
			if(isnull(target))
				return TRUE
			target = round(get_num_param(list("target" = target), "target", current_minute))
			if(target <= current_minute)
				to_chat(usr, SPAN_WARNING("That time has already passed."))
				return TRUE
			var/queue_id = queue_legacy_event(EM, round_start_time + target MINUTES)
			log_and_message_staff("EVENT CONTROLLER: [usr.ckey] scheduled legacy event [EM.name] for round minute [target] (queue #[queue_id]).")
			to_chat(usr, SPAN_NOTICE("Scheduled legacy event [EM.name] for round minute [target]."))
			update_admin_ui()
			return TRUE
	return FALSE

/client/proc/event_controller()
	set name = "Event Controller"
	set category = "Admin"
	set desc = "Open the storyteller event controller panel."
	if(!check_rights(R_ADMIN))
		return
	if(!SSfoundation_events)
		to_chat(mob, SPAN_WARNING("Event controller is unavailable."))
		return
	SSfoundation_events.tgui_interact(mob)

/client/proc/force_foundation_event()
	set name = "Force Foundation Event"
	set category = "Admin"
	set desc = "Trigger a random foundation event."
	if(!check_rights(R_ADMIN))
		return
	if(!length(SSfoundation_events.available_events))
		to_chat(usr, SPAN_WARNING("No foundation events are available."))
		return
	var/datum/foundation_event/event = pick(SSfoundation_events.available_events)
	SSfoundation_events.start_event(event, TRUE)
	to_chat(usr, SPAN_NOTICE("Triggered foundation event: [event.name]."))


/proc/foundation_zone_label(zone)
	switch(zone)
		if(SCP_ZONE_LCZ)
			return "Light Containment Zone"
		if(SCP_ZONE_HCZ)
			return "Heavy Containment Zone"
		if(SCP_ZONE_EZ)
			return "Entrance Zone"
		if(SCP_ZONE_DCLASS)
			return "D-Class Wing"
		if(SCP_ZONE_SURFACE)
			return "Surface"
	return "Facility"

/datum/controller/subsystem/foundation_events/proc/get_event_spawn_turf(atom/center, range = 5)
	if(!center)
		return null
	if(SSintensity_director)
		var/turf/T = SSintensity_director.get_safe_event_turf(center, range)
		if(T)
			return T
	var/turf/base = get_turf(center)
	if(base && !base.density)
		return base
	return null

/datum/foundation_event/stowaway_pod
	id = "stowaway_pod"
	name = "Stowaway Cryopod"
	description = "An unregistered cryopod appears on site. A ghost can awaken inside as a stowaway."
	duration = 15 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 7
	customizable = TRUE
	var/pod_count = 1
	var/infiltrator_chance = 15
	var/list/spawned_pods = list()

/datum/foundation_event/stowaway_pod/get_custom_fields()
	return list(
		list("key" = "pod_count", "label" = "Cryopods", "value" = pod_count, "min" = 1, "max" = 4, "step" = 1),
		list("key" = "infiltrator_chance", "label" = "Renegade Chance (%)", "value" = infiltrator_chance, "min" = 0, "max" = 100, "step" = 5),
	)

/datum/foundation_event/stowaway_pod/set_custom_value(key, value)
	if(key == "pod_count")
		pod_count = clamp(round(value), 1, 4)
		return TRUE
	if(key == "infiltrator_chance")
		infiltrator_chance = clamp(round(value), 0, 100)
		return TRUE
	return FALSE

/datum/foundation_event/stowaway_pod/can_start()
	var/list/zones = list(SCP_ZONE_EZ, SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_DCLASS, SCP_ZONE_SURFACE)
	return length(SSfoundation_events.get_zone_humans(zones)) > 0

/datum/foundation_event/stowaway_pod/on_start()
	var/list/zones = list(SCP_ZONE_EZ, SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_DCLASS, SCP_ZONE_SURFACE)
	var/list/humans = SSfoundation_events.get_zone_humans(zones)
	if(!length(humans))
		return
	shuffle(humans)
	for(var/i = 1 to pod_count)
		var/mob/living/carbon/human/H = humans[(i - 1) % length(humans) + 1]
		var/turf/T = SSfoundation_events.get_event_spawn_turf(H, 8)
		if(!T)
			continue
		var/obj/structure/ghost_pod/ghost_activated/human/pod = new(T)
		if(prob(infiltrator_chance))
			pod.make_antag = MODE_RENEGADE
			pod.occupant_type = "renegade stowaway"
			pod.spawn_with_emag = TRUE
		spawned_pods += pod
		SSfoundation_events.announce("A cryopod of unknown origin has been detected in [get_area(T)]. Report any unusual activity to Security.", "Cryopod Detection")

/datum/foundation_event/stowaway_pod/on_end()
	for(var/obj/structure/ghost_pod/P in spawned_pods)
		if(!QDELETED(P) && !P.used)
			qdel(P)
	spawned_pods.Cut()

/datum/foundation_event/rogue_drones
	id = "rogue_drones"
	name = "Rogue Maintenance Drones"
	description = "A control fault turns maintenance drones hostile."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 6
	containment_threat = TRUE
	customizable = TRUE
	preferred_departments = list(METRIC_DEPT_SECURITY, METRIC_DEPT_ENGINEERING)
	var/drone_count = 3

/datum/foundation_event/rogue_drones/get_custom_fields()
	return list(list("key" = "drone_count", "label" = "Drones", "value" = drone_count, "min" = 1, "max" = 6, "step" = 1))

/datum/foundation_event/rogue_drones/set_custom_value(key, value)
	if(key == "drone_count")
		drone_count = clamp(round(value), 1, 6)
		return TRUE
	return FALSE

/datum/foundation_event/rogue_drones/on_start()
	SSfoundation_events.announce("SECURITY ALERT: Maintenance drones are malfunctioning and hostile. Personnel avoid maintenance corridors.", "SECURITY DIVISION")
	var/list/zones = list(SCP_ZONE_EZ, SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_DCLASS, SCP_ZONE_SURFACE)
	var/list/humans = SSfoundation_events.get_zone_humans(zones)
	if(!length(humans))
		return
	shuffle(humans)
	for(var/i = 1 to drone_count)
		var/mob/living/carbon/human/H = humans[(i - 1) % length(humans) + 1]
		var/turf/T = SSfoundation_events.get_event_spawn_turf(H, 6)
		if(!T)
			continue
		new /mob/living/simple_animal/hostile/rogue_drone(T)

/datum/foundation_event/carp_migration
	id = "carp_migration"
	name = "Selachian Migration"
	description = "A pack of hostile selachians is drawn toward facility personnel."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 6
	containment_threat = TRUE
	customizable = TRUE
	preferred_departments = list(METRIC_DEPT_SECURITY)
	var/carp_count = 3

/datum/foundation_event/carp_migration/get_custom_fields()
	return list(list("key" = "carp_count", "label" = "Selachians", "value" = carp_count, "min" = 1, "max" = 8, "step" = 1))

/datum/foundation_event/carp_migration/set_custom_value(key, value)
	if(key == "carp_count")
		carp_count = clamp(round(value), 1, 8)
		return TRUE
	return FALSE

/datum/foundation_event/carp_migration/on_start()
	SSfoundation_events.announce("SECURITY ALERT: Hostile selachians have been detected near personnel. Armed personnel respond.", "SECURITY DIVISION")
	var/list/zones = list(SCP_ZONE_EZ, SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_DCLASS, SCP_ZONE_SURFACE)
	var/list/humans = SSfoundation_events.get_zone_humans(zones)
	if(!length(humans))
		return
	shuffle(humans)
	for(var/i = 1 to carp_count)
		var/mob/living/carbon/human/H = humans[(i - 1) % length(humans) + 1]
		var/turf/T = SSfoundation_events.get_event_spawn_turf(H, 6)
		if(!T)
			continue
		new /mob/living/simple_animal/hostile/carp(T)

/datum/foundation_event/airlock_failure
	id = "airlock_failure"
	name = "Airlock Failure"
	description = "Several airlocks jam and drop their safety interlocks."
	duration = 6 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 8
	customizable = TRUE
	preferred_departments = list(METRIC_DEPT_ENGINEERING)
	var/airlock_count = 3
	var/list/affected_airlocks = list()

/datum/foundation_event/airlock_failure/get_custom_fields()
	return list(list("key" = "airlock_count", "label" = "Airlocks", "value" = airlock_count, "min" = 1, "max" = 8, "step" = 1))

/datum/foundation_event/airlock_failure/set_custom_value(key, value)
	if(key == "airlock_count")
		airlock_count = clamp(round(value), 1, 8)
		return TRUE
	return FALSE

/datum/foundation_event/airlock_failure/on_start()
	var/list/airlocks = list()
	for(var/obj/machinery/door/airlock/A in SSmachines.machinery)
		if(QDELETED(A) || A.locked || !scp_zone_of(get_area(A)))
			continue
		airlocks += A
	if(!length(airlocks))
		return
	shuffle(airlocks)
	var/count = min(airlock_count, length(airlocks))
	for(var/i = 1 to count)
		var/obj/machinery/door/airlock/A = airlocks[i]
		if(QDELETED(A))
			continue
		A.lock(TRUE)
		A.set_safeties(FALSE)
		affected_airlocks += A
	SSfoundation_events.announce("ENGINEERING ALERT: Multiple airlocks have jammed and dropped safety interlocks. Engineering respond.", "ENGINEERING")

/datum/foundation_event/airlock_failure/on_end()
	for(var/obj/machinery/door/airlock/A in affected_airlocks)
		if(!QDELETED(A))
			A.unlock(TRUE)
			A.set_safeties(TRUE)
	affected_airlocks.Cut()
	SSfoundation_events.announce("ENGINEERING ADVISORY: Jammed airlocks have been restored to normal operation.", "ENGINEERING")

/datum/foundation_event/atmospheric_leak
	id = "atmospheric_leak"
	name = "Canister Seal Failure"
	description = "Canister seals fail and vent their contents into the facility."
	duration = 8 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 8
	customizable = TRUE
	preferred_departments = list(METRIC_DEPT_ENGINEERING)
	var/leak_count = 1

/datum/foundation_event/atmospheric_leak/get_custom_fields()
	return list(list("key" = "leak_count", "label" = "Canisters", "value" = leak_count, "min" = 1, "max" = 4, "step" = 1))

/datum/foundation_event/atmospheric_leak/set_custom_value(key, value)
	if(key == "leak_count")
		leak_count = clamp(round(value), 1, 4)
		return TRUE
	return FALSE

/datum/foundation_event/atmospheric_leak/on_start()
	var/list/canisters = list()
	for(var/obj/machinery/portable_atmospherics/canister/C in SSmachines.machinery)
		if(QDELETED(C) || C.destroyed || !scp_zone_of(get_area(C)))
			continue
		canisters += C
	if(!length(canisters))
		if(SSzone_ventilation)
			SSzone_ventilation.report_contamination(pick(VENT_ZONE_LCZ, VENT_ZONE_HCZ, VENT_ZONE_EZ), 30, "foundation_event")
		SSfoundation_events.announce("ATMOSPHERIC ALERT: Contaminants detected in the ventilation network. Engineering purge recommended.", "ENGINEERING")
		return
	shuffle(canisters)
	var/count = min(leak_count, length(canisters))
	for(var/i = 1 to count)
		var/obj/machinery/portable_atmospherics/canister/C = canisters[i]
		if(!QDELETED(C))
			C.break_open(null)
	SSfoundation_events.announce("ATMOSPHERIC ALERT: Canister seal failure detected. Hazardous gas release in progress. Engineering respond.", "ENGINEERING")

/datum/foundation_event/window_breach
	id = "window_breach"
	name = "Window Failures"
	description = "Pressure stress shatters windows across a facility zone."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 7
	customizable = TRUE
	preferred_departments = list(METRIC_DEPT_ENGINEERING)
	var/breach_count = 2

/datum/foundation_event/window_breach/get_custom_fields()
	return list(list("key" = "breach_count", "label" = "Windows", "value" = breach_count, "min" = 1, "max" = 6, "step" = 1))

/datum/foundation_event/window_breach/set_custom_value(key, value)
	if(key == "breach_count")
		breach_count = clamp(round(value), 1, 6)
		return TRUE
	return FALSE

/datum/foundation_event/window_breach/on_start()
	var/selected_zone = pick(SCP_ZONE_EZ, SCP_ZONE_LCZ, SCP_ZONE_HCZ)
	var/list/windows = list()
	for(var/area/A in world)
		if(!A || scp_zone_of(A) != selected_zone)
			continue
		for(var/turf/T in A)
			for(var/obj/structure/window/W in T)
				if(!QDELETED(W))
					windows += W
	if(!length(windows))
		return
	shuffle(windows)
	var/count = min(breach_count, length(windows))
	for(var/i = 1 to count)
		var/obj/structure/window/W = windows[i]
		if(!QDELETED(W))
			W.shatter()
	SSfoundation_events.announce("ENGINEERING ALERT: Pressure stress has shattered windows in the [foundation_zone_label(selected_zone)].", "ENGINEERING")

/datum/foundation_event/security_screening
	id = "security_screening"
	name = "Security Screening"
	description = "External oversight requests an interview and screening of selected personnel."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 4
	customizable = TRUE
	preferred_departments = list(METRIC_DEPT_SECURITY, METRIC_DEPT_COMMAND)
	var/screened_count = 1
	var/screening_scope = "non_security"
	var/anonymous = FALSE
	var/list/participants = list()
	var/list/screen_targets = list()

/datum/foundation_event/security_screening/get_custom_fields()
	return list(
		list("key" = "screened_count", "label" = "Screened", "value" = screened_count, "min" = 1, "max" = 4, "step" = 1),
		list("key" = "screening_scope", "label" = "Scope", "type" = "select", "value" = screening_scope, "options" = list("non_security", "all")),
		list("key" = "anonymous", "label" = "Anonymous", "type" = "bool", "value" = anonymous),
	)

/datum/foundation_event/security_screening/set_custom_value(key, value)
	if(key == "screened_count")
		screened_count = clamp(round(value), 1, 4)
		return TRUE
	if(key == "screening_scope")
		var/choice = "[value]"
		if(!(choice in list("non_security", "all")))
			return FALSE
		screening_scope = choice
		return TRUE
	if(key == "anonymous")
		if(isnum(value))
			anonymous = (value != 0)
		else
			anonymous = (lowertext(trim("[value]")) in list("1", "true", "yes", "on"))
		return TRUE
	return FALSE

/datum/foundation_event/security_screening/on_start()
	var/list/zones = list(SCP_ZONE_EZ, SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_SURFACE)
	var/list/humans = SSfoundation_events.get_zone_humans(zones)
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in humans)
		var/datum/job/J = H.mind?.assigned_job
		if(screening_scope == "non_security" && J && (J.department_flag & SEC))
			continue
		candidates += H
	if(!length(candidates))
		return
	shuffle(candidates)
	var/count = min(screened_count, length(candidates))
	var/list/names = list()
	for(var/i = 1 to count)
		var/mob/living/carbon/human/H = candidates[i]
		screen_targets += H
		names += H.real_name
		to_chat(H, SPAN_NOTICE("An external oversight body has requested your screening. Security will be in contact shortly."))
	participants = SSfoundation_events.get_security_in_zones(zones)
	var/screening_text = anonymous ? "selected personnel" : english_list(names)
	SSfoundation_events.announce("SECURITY ADVISEMENT: External oversight has requested screening of [screening_text]. Security coordinate with Command.", "SECURITY DIVISION")

/datum/foundation_event/security_screening/on_end()
	if(length(participants))
		SSfoundation_events.award_research_to(participants, 4, "Security Screening")
	participants.Cut()
	screen_targets.Cut()

/datum/foundation_event/research_funding_grant
	id = "research_funding_grant"
	name = "Research Funding Grant"
	description = "A Foundation grant awards the site research pool a lump sum of funding."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 6
	customizable = TRUE
	var/grant_points = 120
	var/grant_source = "Foundation Research Grants Board"

/datum/foundation_event/research_funding_grant/get_custom_fields()
	return list(
		list("key" = "grant_points", "label" = "Grant Points", "value" = grant_points, "min" = 25, "max" = 300, "step" = 25),
		list("key" = "grant_source", "label" = "Grant Source", "type" = "string", "value" = grant_source, "max_length" = 64),
	)

/datum/foundation_event/research_funding_grant/set_custom_value(key, value)
	if(key == "grant_points")
		grant_points = clamp(round(value), 25, 300)
		return TRUE
	if(key == "grant_source")
		var/new_source = trim("[value]")
		if(!length(new_source))
			new_source = "Foundation Research Grants Board"
		grant_source = copytext(new_source, 1, 65)
		return TRUE
	return FALSE

/datum/foundation_event/research_funding_grant/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Research funding grant received from [grant_source]. Site research pool increased by [grant_points] points.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.award_pool_points(grant_points, "grant:[id]", "BONUS")

/datum/foundation_event/research_symposium
	id = "research_symposium"
	name = "Research Symposium"
	description = "Staff from across the site present findings; research output is boosted for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 6

/datum/foundation_event/research_symposium/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Research Symposium active. Collaborative research output is boosted for the duration.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_site_buff("event_research_symposium", "Research Symposium", "research_multiplier", 0.10, 10 MINUTES)

/datum/foundation_event/equipment_surplus
	id = "equipment_surplus"
	name = "Equipment Surplus"
	description = "A fabrication surplus lowers research fabrication costs for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 5

/datum/foundation_event/equipment_surplus/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Equipment surplus authorized. Research fabrication costs are reduced for the duration.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_site_buff("event_equipment_surplus", "Equipment Surplus", "fabrication_discount", 0.25, 10 MINUTES)

/datum/foundation_event/insight_seminar
	id = "insight_seminar"
	name = "Insight Seminar"
	description = "A focused theory seminar accelerates insight research progress for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 5

/datum/foundation_event/insight_seminar/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Insight Seminar active. Insight research progress is accelerated for the duration.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_site_buff("event_insight_seminar", "Insight Seminar", "insight_progress", 0.25, 10 MINUTES)

/datum/foundation_event/anomalous_data_windfall
	id = "anomalous_data_windfall"
	name = "Anomalous Data Windfall"
	description = "A sudden analysis breakthrough awards bonus research points to a random tracked anomaly."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 6

/datum/foundation_event/anomalous_data_windfall/on_start()
	if(!GLOB.scp_research_tracker)
		return
	var/list/candidates = list()
	for(var/desg in GLOB.scp_research_tracker.research_datums)
		var/datum/scp_research/R = GLOB.scp_research_tracker.research_datums[desg]
		if(R && R.parent)
			candidates += R
	if(!candidates.len)
		return
	var/datum/scp_research/chosen = pick(candidates)
	chosen.add_research_points(35, "event_data_windfall")
	SSfoundation_events.announce("FOUNDATION EVENT: Anomalous Data Windfall. Fresh analysis data boosts SCP-[chosen.designation] research.", "RESEARCH DIVISION")

/datum/foundation_event/containment_audit
	id = "containment_audit"
	name = "Containment Audit"
	description = "A site-wide containment audit rewards safe operations with safety recovery and research funding."
	duration = 5 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 5

/datum/foundation_event/containment_audit/on_start()
	if(!GLOB.scp_research_director)
		return
	var/active_breaches = 0
	if(GLOB.scp_research_tracker)
		active_breaches = length(GLOB.scp_research_tracker.get_active_breaches())
	if(active_breaches > 0)
		SSfoundation_events.announce("FOUNDATION EVENT: Containment Audit underway - active breaches detected, audit review pending.", "RESEARCH DIVISION")
		return
	GLOB.scp_research_director.restore_safety(8)
	var/gain = GLOB.scp_research_director.award_pool_points(60, "containment_audit", "BONUS")
	SSfoundation_events.announce("FOUNDATION EVENT: Containment Audit passed. Safety rating recovered and site pool +[round(gain)] points.", "RESEARCH DIVISION")

/datum/foundation_event/research_exchange
	id = "research_exchange"
	name = "Research Exchange"
	description = "Cross-team knowledge exchange boosts project contributor XP for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 5

/datum/foundation_event/research_exchange/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Research Exchange active. Project contributor XP is boosted for the duration.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_site_buff("event_research_exchange", "Research Exchange", "project_xp", 0.25, 10 MINUTES)

/datum/foundation_event/equipment_shortage
	id = "equipment_shortage"
	name = "Equipment Shortage"
	description = "A fabrication supply shortage reduces available fabrication discounts for the duration."
	duration = 10 MINUTES
	lane = FOUNDATION_EVENT_LANE_MINOR
	weight = 4
	containment_threat = FALSE

/datum/foundation_event/equipment_shortage/on_start()
	SSfoundation_events.announce("FOUNDATION EVENT: Equipment shortage reported. Research fabrication discounts are reduced for the duration.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_site_buff("event_equipment_shortage", "Equipment Shortage", "fabrication_penalty", 0.25, 10 MINUTES)

/datum/foundation_event/dclass_riot
	id = "dclass_riot"
	name = "D-Class Riot"
	description = "Unrest among Class-D personnel over living conditions and testing demands. Security must negotiate or suppress the disturbance."
	duration = 15 MINUTES
	lane = FOUNDATION_EVENT_LANE_MAJOR
	weight = 8
	minimum_population = 10
	containment_threat = FALSE

/datum/foundation_event/dclass_riot/can_start()
	if(!SSdclass_riot)
		return FALSE
	if(SSdclass_riot.current_riot && SSdclass_riot.current_riot.riot_active)
		return FALSE
	if(!SSdclass_riot.can_start_riot())
		return FALSE
	return TRUE

/datum/foundation_event/dclass_riot/on_start()
	if(!SSdclass_riot)
		return
	SSdclass_riot.start_riot(TRUE)

/datum/foundation_event/dclass_riot/on_end()
	if(!SSdclass_riot)
		return
	var/datum/dclass_riot/R = SSdclass_riot.current_riot
	if(R && R.riot_active && R.stage <= DCLASS_RIOT_STAGE_PROTEST)
		R.end_riot(FALSE, "event_timeout")
