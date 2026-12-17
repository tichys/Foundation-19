/datum/storyteller_policy
	var/name = "Standard"
	var/description = "Balanced event pacing for a typical site shift."
	var/event_cooldown_multiplier = 1
	var/intensity_bias = 0
	var/breach_chance_multiplier = 1
	var/containment_drain_multiplier = 1

/datum/storyteller_policy/proc/modify_intensity(score)
	return clamp(score + intensity_bias, 0, 100)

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
	description = "Extended quiet periods; anomalies and breaches are rare."
	event_cooldown_multiplier = 1.6
	intensity_bias = -6
	breach_chance_multiplier = 0.5
	containment_drain_multiplier = 0.7

/datum/storyteller_policy/calm/get_event_options(tier)
	switch(tier)
		if(INTENSITY_CALM)
			return list("calm")
		if(INTENSITY_TENSION)
			return list("false_alarm", "agitation")
		if(INTENSITY_ESCALATION)
			return list("flicker", "stress_escalation")
		if(INTENSITY_CRISIS)
			return list("multi_warning", "stress_escalation", "anomaly")
		if(INTENSITY_CATASTROPHE)
			return list("catastrophe")
	return list("calm")

/datum/storyteller_policy/chaotic
	name = "Chaotic"
	description = "Fast, high-variance pacing with frequent anomalies and breaches."
	event_cooldown_multiplier = 0.65
	intensity_bias = 5
	breach_chance_multiplier = 1.6
	containment_drain_multiplier = 1.4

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
