/proc/scp_alert_speed_modifier()
	switch(scp_current_security_tag())
		if(SEC_LEVEL_RED)
			return -0.5
		if(SEC_LEVEL_DELTA)
			return -1.0
	return 0

/proc/scp_alert_research_modifier()
	switch(scp_current_security_tag())
		if(SEC_LEVEL_RED)
			return 0.8
		if(SEC_LEVEL_DELTA)
			return 0.5
	return 1.0

/proc/scp_alert_containment_drain_mult()
	var/base = 1.0
	switch(scp_current_security_tag())
		if(SEC_LEVEL_RED)
			base = 1.3
		if(SEC_LEVEL_DELTA)
			base = 1.6
	var/policy_mult = (SSintensity_director && SSintensity_director.policy) ? SSintensity_director.policy.containment_drain_multiplier : 1
	return base * policy_mult

/proc/scp_alert_breach_chance_mult()
	var/base = 1.0
	switch(scp_current_security_tag())
		if(SEC_LEVEL_BLUE)
			base = 1.1
		if(SEC_LEVEL_RED)
			base = 1.4
		if(SEC_LEVEL_DELTA)
			base = 2.0
	var/policy_mult = (SSintensity_director && SSintensity_director.policy) ? SSintensity_director.policy.breach_chance_multiplier : 1
	return base * policy_mult

/obj/machinery/alert_status_display
	name = "Alert Status Display"
	desc = "A wall-mounted display showing the current facility alert level and its effects."
	density = FALSE
	anchored = TRUE

/obj/machinery/alert_status_display/attack_hand(mob/user)
	show_status(user)

/obj/machinery/alert_status_display/examine(mob/user)
	. = ..()
	show_status(user)

/obj/machinery/alert_status_display/proc/show_status(mob/user)
	var/decl/security_state/state = scp_get_security_state()
	var/level_name = "unknown"
	if(state && state.current_security_level)
		level_name = state.current_security_level.name
	to_chat(user, SPAN_NOTICE("Alert Level: [uppertext(level_name)]"))
	to_chat(user, SPAN_NOTICE("Mobility: [scp_alert_speed_modifier()]  Research: x[scp_alert_research_modifier()]  Containment Drain: x[scp_alert_containment_drain_mult()]  Breach Risk: x[scp_alert_breach_chance_mult()]"))
