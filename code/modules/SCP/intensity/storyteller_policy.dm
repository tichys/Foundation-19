/datum/storyteller_policy
	var/name = "Standard"
	var/description = "Balanced event pacing for a typical site shift."
	var/event_cooldown_multiplier = 1
	var/intensity_bias = 0
	var/breach_chance_multiplier = 1
	var/containment_drain_multiplier = 1
	var/allow_automatic_containment_threats = TRUE
	var/time_pressure_multiplier = 1
	var/feedback_pacing_multiplier = 1
	var/minimum_population = 5
	var/dead_players_threshold = 0.3
	var/alive_antags_threshold = 0.1
	var/latejoin_antag_chance_base = 4
	var/latejoin_antag_chance_want = 20
	var/latejoin_antag_chance_urgent = 40
	var/overwhelming_sec_pop_threshold = 30
	var/overwhelming_sec_multiplier = 2
	var/lane_minor_start = 10 MINUTES
	var/lane_minor_delay_lower = 7 MINUTES
	var/lane_minor_delay_upper = 12 MINUTES
	var/lane_major_start = 30 MINUTES
	var/lane_major_delay_lower = 15 MINUTES
	var/lane_major_delay_upper = 22 MINUTES
	var/lane_spawn_start = 23 MINUTES
	var/lane_spawn_delay_lower = 8 MINUTES
	var/lane_spawn_delay_upper = 12 MINUTES
	var/lane_respawn_start = 23 MINUTES
	var/lane_respawn_delay_lower = 8 MINUTES
	var/lane_respawn_delay_upper = 12 MINUTES

/datum/storyteller_policy/proc/modify_intensity(score)
	return clamp(score + intensity_bias, 0, 100)

/datum/storyteller_policy/proc/get_lane_timing(lane)
	switch(lane)
		if(FOUNDATION_EVENT_LANE_MINOR)
			return list("start" = lane_minor_start, "lower" = lane_minor_delay_lower, "upper" = lane_minor_delay_upper, "enabled" = TRUE)
		if(FOUNDATION_EVENT_LANE_MAJOR)
			return list("start" = lane_major_start, "lower" = lane_major_delay_lower, "upper" = lane_major_delay_upper, "enabled" = TRUE)
		if(FOUNDATION_EVENT_LANE_SPAWN)
			return list("start" = lane_spawn_start, "lower" = lane_spawn_delay_lower, "upper" = lane_spawn_delay_upper, "enabled" = TRUE)
		if(FOUNDATION_EVENT_LANE_RESPAWN)
			return list("start" = lane_respawn_start, "lower" = lane_respawn_delay_lower, "upper" = lane_respawn_delay_upper, "enabled" = TRUE)
		if(FOUNDATION_EVENT_LANE_SPECIAL)
			return list("start" = 0, "lower" = 0, "upper" = 0, "enabled" = TRUE)
		if(FOUNDATION_EVENT_LANE_START)
			return list("start" = 0, "lower" = 0, "upper" = 0, "enabled" = TRUE)
	return list("start" = 0, "lower" = 0, "upper" = 0, "enabled" = FALSE)

/datum/storyteller_policy/proc/get_event_options(tier)
	switch(tier)
		if(INTENSITY_CALM)
			return list("calm")
		if(INTENSITY_TENSION)
			return list("flicker", "false_alarm", "agitation")
		if(INTENSITY_ESCALATION)
			return list("power_fluctuation", "stress_escalation", "single_breach", "anomaly", "fauna", "anomalous_item")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "lockdown_drill", "anomaly", "fauna", "anomalous_item", "stress_escalation", "single_breach")
		if(INTENSITY_CATASTROPHE)
			return list("catastrophe")
	return list("calm")

/datum/storyteller_policy/calm
	name = "Calm"
	description = "Containment RP shift; automatic breaches and containment degradation are disabled."
	event_cooldown_multiplier = 1.6
	intensity_bias = -6
	breach_chance_multiplier = 0
	containment_drain_multiplier = 0
	allow_automatic_containment_threats = FALSE
	time_pressure_multiplier = 0.75
	feedback_pacing_multiplier = 0.5
	latejoin_antag_chance_base = 2
	latejoin_antag_chance_want = 12
	latejoin_antag_chance_urgent = 25
	lane_minor_start = 15 MINUTES
	lane_minor_delay_lower = 10 MINUTES
	lane_minor_delay_upper = 16 MINUTES
	lane_major_start = 40 MINUTES
	lane_major_delay_lower = 20 MINUTES
	lane_major_delay_upper = 30 MINUTES
	lane_spawn_start = 30 MINUTES
	lane_spawn_delay_lower = 10 MINUTES
	lane_spawn_delay_upper = 15 MINUTES
	lane_respawn_start = 30 MINUTES
	lane_respawn_delay_lower = 10 MINUTES
	lane_respawn_delay_upper = 15 MINUTES

/datum/storyteller_policy/calm/get_event_options(tier)
	switch(tier)
		if(INTENSITY_CALM)
			return list("calm")
		if(INTENSITY_TENSION)
			return list("false_alarm")
		if(INTENSITY_ESCALATION)
			return list("flicker", "false_alarm")
		if(INTENSITY_CRISIS)
			return list("flicker", "false_alarm")
		if(INTENSITY_CATASTROPHE)
			return list("false_alarm")
	return list("calm")

/datum/storyteller_policy/chaotic
	name = "Chaotic"
	description = "Fast, high-variance pacing with frequent anomalies and breaches."
	event_cooldown_multiplier = 0.65
	intensity_bias = 5
	breach_chance_multiplier = 1.6
	containment_drain_multiplier = 1.4
	time_pressure_multiplier = 1.1
	feedback_pacing_multiplier = 1.25
	latejoin_antag_chance_base = 6
	latejoin_antag_chance_want = 25
	latejoin_antag_chance_urgent = 50
	overwhelming_sec_multiplier = 1.8
	lane_minor_start = 8 MINUTES
	lane_minor_delay_lower = 5 MINUTES
	lane_minor_delay_upper = 8 MINUTES
	lane_major_start = 25 MINUTES
	lane_major_delay_lower = 12 MINUTES
	lane_major_delay_upper = 18 MINUTES
	lane_spawn_start = 15 MINUTES
	lane_spawn_delay_lower = 6 MINUTES
	lane_spawn_delay_upper = 10 MINUTES
	lane_respawn_start = 15 MINUTES
	lane_respawn_delay_lower = 6 MINUTES
	lane_respawn_delay_upper = 10 MINUTES

/datum/storyteller_policy/chaotic/get_event_options(tier)
	switch(tier)
		if(INTENSITY_CALM)
			return list("calm", "flicker")
		if(INTENSITY_TENSION)
			return list("flicker", "agitation", "anomaly", "anomalous_item")
		if(INTENSITY_ESCALATION)
			return list("power_fluctuation", "single_breach", "anomaly")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "anomaly", "fauna", "single_breach", "stress_escalation")
		if(INTENSITY_CATASTROPHE)
			return list("catastrophe")
	return list("flicker")

/datum/storyteller_policy/siege
	name = "Siege"
	description = "Containment-focused pressure; breaches and security escalations dominate."
	event_cooldown_multiplier = 0.85
	intensity_bias = 6
	breach_chance_multiplier = 2.2
	containment_drain_multiplier = 1.8
	time_pressure_multiplier = 1.2
	feedback_pacing_multiplier = 1.1
	latejoin_antag_chance_base = 5
	latejoin_antag_chance_want = 22
	latejoin_antag_chance_urgent = 45
	lane_minor_start = 8 MINUTES
	lane_minor_delay_lower = 5 MINUTES
	lane_minor_delay_upper = 8 MINUTES
	lane_major_start = 25 MINUTES
	lane_major_delay_lower = 10 MINUTES
	lane_major_delay_upper = 15 MINUTES
	lane_spawn_start = 15 MINUTES
	lane_spawn_delay_lower = 5 MINUTES
	lane_spawn_delay_upper = 8 MINUTES
	lane_respawn_start = 10 MINUTES
	lane_respawn_delay_lower = 4 MINUTES
	lane_respawn_delay_upper = 7 MINUTES

/datum/storyteller_policy/siege/get_event_options(tier)
	switch(tier)
		if(INTENSITY_CALM)
			return list("calm")
		if(INTENSITY_TENSION)
			return list("agitation", "false_alarm")
		if(INTENSITY_ESCALATION)
			return list("single_breach", "stress_escalation")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "lockdown_drill", "single_breach", "stress_escalation")
		if(INTENSITY_CATASTROPHE)
			return list("catastrophe")
	return list("agitation")

/datum/storyteller_policy/research
	name = "Research"
	description = "Anomaly- and behavior-heavy pacing; containment breaches are rarer."
	event_cooldown_multiplier = 1.1
	intensity_bias = -3
	breach_chance_multiplier = 0.8
	containment_drain_multiplier = 0.9
	time_pressure_multiplier = 0.9
	feedback_pacing_multiplier = 0.8
	latejoin_antag_chance_base = 3
	latejoin_antag_chance_want = 15
	latejoin_antag_chance_urgent = 30
	lane_minor_start = 10 MINUTES
	lane_minor_delay_lower = 6 MINUTES
	lane_minor_delay_upper = 10 MINUTES
	lane_major_start = 32 MINUTES
	lane_major_delay_lower = 15 MINUTES
	lane_major_delay_upper = 20 MINUTES
	lane_spawn_start = 20 MINUTES
	lane_spawn_delay_lower = 8 MINUTES
	lane_spawn_delay_upper = 12 MINUTES
	lane_respawn_start = 20 MINUTES
	lane_respawn_delay_lower = 8 MINUTES
	lane_respawn_delay_upper = 12 MINUTES

/datum/storyteller_policy/research/get_event_options(tier)
	switch(tier)
		if(INTENSITY_CALM)
			return list("calm")
		if(INTENSITY_TENSION)
			return list("flicker", "agitation")
		if(INTENSITY_ESCALATION)
			return list("stress_escalation", "anomaly", "anomalous_item", "fauna")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "anomaly", "fauna", "anomalous_item", "stress_escalation")
		if(INTENSITY_CATASTROPHE)
			return list("catastrophe")
	return list("calm")
