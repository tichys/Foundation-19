SUBSYSTEM_DEF(scp_chain_breach)
	name = "SCP Chain Breach"
	wait = 30 SECONDS
	var/list/chain_breaches = list()
	var/list/applied_effects = list()
	var/check_counter = 0
	var/round_active_since = 0
	var/startup_grace = 2 MINUTES
	var/next_announce = 0
	var/announce_cooldown = 90 SECONDS

/datum/controller/subsystem/scp_chain_breach/Initialize()
	initialize_chain_breaches()
	round_active_since = 0
	check_counter = 0
	applied_effects = list()
	next_announce = 0
	return ..()

/datum/controller/subsystem/scp_chain_breach/proc/announce_once(title, message)
	if(world.time < next_announce)
		return
	next_announce = world.time + announce_cooldown
	priority_announcement.Announce(message, title)

/datum/controller/subsystem/scp_chain_breach/fire(resumed = 0)
	if(!SSticker || !SSticker.HasRoundStarted())
		round_active_since = 0
		return
	if(!round_active_since)
		round_active_since = world.time
	if(world.time - round_active_since < startup_grace)
		return
	check_counter++
	for(var/datum/scp_chain_breach/CB in chain_breaches)
		if(CB.check_trigger())
			CB.trigger_breach()
	if(check_counter >= 3)
		check_counter = 0
		for(var/datum/scp_chain_breach/CB in chain_breaches)
			if(CB.triggered && !CB.effects_applied)
				CB.apply_delayed_effects()

/datum/scp_chain_breach
	var/breach_id
	var/list/trigger_conditions = list()
	var/list/breach_effects = list()
	var/triggered = FALSE
	var/effects_applied = FALSE
	var/trigger_time = 0
	var/description = ""

/datum/scp_chain_breach/proc/check_trigger()
	if(triggered)
		return FALSE
	for(var/condition in trigger_conditions)
		if(!evaluate_condition(condition))
			return FALSE
	return TRUE

/datum/scp_chain_breach/proc/count_breached()
	var/count = 0
	for(var/atom/A in GLOB.SCP_list)
		if(QDELETED(A) || !A.SCP)
			continue
		var/designation = "[A.SCP.designation]"
		if(findtext(designation, "-"))
			continue
		var/breached = FALSE
		if(SSscp_persistence && SSscp_persistence.manager && SSscp_persistence.manager.scp_instances)
			var/datum/scp_instance/SI = SSscp_persistence.manager.scp_instances[designation]
			if(SI && SI.containment_status == SCP_STATUS_BREACHED)
				breached = TRUE
		if(!breached && A.SCP.research && A.SCP.research.containment_status == SCP_BREACHED)
			breached = TRUE
		if(breached)
			count++
	return count

/datum/scp_chain_breach/proc/count_unpowered_apcs()
	var/failed = 0
	for(var/obj/machinery/apc/APC in SSmachines.machinery)
		if(QDELETED(APC))
			continue
		if(!scp_zone_of(get_area(APC)))
			continue
		if(!(APC.stat & NOPOWER))
			continue
		var/obj/item/cell/C = APC.get_cell()
		if(!C || C.charge <= 0)
			failed++
	return failed

/datum/scp_chain_breach/proc/average_containment_integrity()
	var/total = 0
	var/count = 0
	for(var/atom/A in GLOB.SCP_list)
		if(QDELETED(A) || !A.SCP)
			continue
		if(findtext("[A.SCP.designation]", "-"))
			continue
		var/integrity = 100
		if(istype(A, /mob/living/scp))
			var/mob/living/scp/S = A
			integrity = S.containment_integrity
		else if(ismob(A))
			var/mob/living/L = A
			integrity = L.maxHealth ? round((L.health / L.maxHealth) * 100) : 100
		total += integrity
		count++
	if(!count)
		return 100
	return total / count

/datum/scp_chain_breach/proc/evaluate_condition(condition)
	switch(condition)
		if("multi_breach")
			return count_breached() >= 2
		if("containment_critical")
			return count_breached() >= 1
		if("power_failure")
			return count_unpowered_apcs() >= 3
		if("time_elapsed_30min")
			var/datum/controller/subsystem/scp_chain_breach/SS = SSscp_chain_breach
			if(!SS || !SS.round_active_since)
				return FALSE
			return (world.time - SS.round_active_since) >= 30 MINUTES
		if("personnel_casualties_5")
			var/dead_count = 0
			for(var/mob/living/carbon/human/H in GLOB.player_list)
				if(!QDELETED(H) && H.stat == DEAD)
					dead_count++
			return dead_count >= 5
		if("containment_integrity_low")
			return average_containment_integrity() < 30
	return FALSE

/datum/scp_chain_breach/proc/trigger_breach()
	if(triggered)
		return
	triggered = TRUE
	trigger_time = world.time
	for(var/effect in breach_effects)
		apply_effect(effect)

/datum/scp_chain_breach/proc/apply_delayed_effects()
	effects_applied = TRUE

/datum/scp_chain_breach/proc/apply_effect(effect)
	var/datum/controller/subsystem/scp_chain_breach/SS = SSscp_chain_breach
	if(!SS || (effect in SS.applied_effects))
		return
	SS.applied_effects += effect
	switch(effect)
		if("cascade_containment_failure")
			if(SSscp_persistence && SSscp_persistence.manager && SSscp_persistence.manager.scp_instances)
				for(var/scp_id in SSscp_persistence.manager.scp_instances)
					var/datum/scp_instance/SI = SSscp_persistence.manager.scp_instances[scp_id]
					if(SI && SI.containment_health > 0)
						SI.containment_health = max(0, SI.containment_health - 15)
			SS.announce_once("CRITICAL ALERT", "CASCADE CONTAINMENT FAILURE DETECTED. ALL SCP CONTAINMENT SYSTEMS COMPROMISED.")
		if("facility_lockdown")
			SS.announce_once("LOCKDOWN ALERT", "FACILITY-WIDE LOCKDOWN RECOMMENDED. ALL PERSONNEL REMAIN AT CURRENT POSTS.")
		if("power_cascade_effect")
			var/count = 0
			for(var/obj/machinery/apc/APC in SSmachines.machinery)
				if(QDELETED(APC))
					continue
				if(!scp_zone_of(get_area(APC)))
					continue
				APC.charging = 0
				count++
				if(count >= 10)
					break
			SS.announce_once("POWER ALERT", "POWER CASCADE DETECTED. APC SYSTEMS FAILING ACROSS [count] UNITS.")
		if("security_level_escalation")
			SS.announce_once("SECURITY ADVISORY", "SECURITY PERSONNEL TO HEIGHTENED READINESS. AWAIT COMMAND AUTHORIZATION.")
		if("scp_agitation_boost")
			if(SSscp_persistence && SSscp_persistence.manager && SSscp_persistence.manager.scp_instances)
				for(var/scp_id in SSscp_persistence.manager.scp_instances)
					var/datum/scp_instance/SI = SSscp_persistence.manager.scp_instances[scp_id]
					if(SI && SI.containment_status == SCP_STATUS_BREACHED)
						SI.containment_health = max(0, SI.containment_health - 5)
			SS.announce_once("ANOMALY ALERT", "ANOMALOUS ENERGY SURGE DETECTED. BREACHED SCP ENTITIES SHOWING INCREASED AGITATION.")
		if("emergency_broadcast")
			SS.announce_once("CASCADE WARNING", "CHAIN BREACH CASCADE WARNING. MULTIPLE CONTAINMENT FAILURES CONFIRMED. ALL PERSONNEL ACTIVATE EMERGENCY PROTOCOLS.")

/proc/initialize_chain_breaches()
	var/datum/controller/subsystem/scp_chain_breach/SS = SSscp_chain_breach
	if(!SS)
		return
	SS.chain_breaches = list()

	var/datum/scp_chain_breach/cascade = new()
	cascade.breach_id = "cascade_failure"
	cascade.trigger_conditions = list("multi_breach")
	cascade.breach_effects = list("cascade_containment_failure", "facility_lockdown")
	cascade.description = "Multiple breaches triggered cascade failure."
	SS.chain_breaches += cascade

	var/datum/scp_chain_breach/power_cascade = new()
	power_cascade.breach_id = "power_cascade"
	power_cascade.trigger_conditions = list("power_failure", "containment_critical")
	power_cascade.breach_effects = list("cascade_containment_failure", "power_cascade_effect")
	power_cascade.description = "Power failure compromised containment integrity."
	SS.chain_breaches += power_cascade

	var/datum/scp_chain_breach/casualty_cascade = new()
	casualty_cascade.breach_id = "casualty_cascade"
	casualty_cascade.trigger_conditions = list("personnel_casualties_5", "containment_critical")
	casualty_cascade.breach_effects = list("emergency_broadcast", "security_level_escalation")
	casualty_cascade.description = "Heavy personnel casualties during active containment breach."
	SS.chain_breaches += casualty_cascade

	var/datum/scp_chain_breach/integrity_cascade = new()
	integrity_cascade.breach_id = "integrity_cascade"
	integrity_cascade.trigger_conditions = list("containment_integrity_low")
	integrity_cascade.breach_effects = list("cascade_containment_failure", "power_cascade_effect")
	integrity_cascade.description = "Overall containment integrity dropped to critical levels."
	SS.chain_breaches += integrity_cascade

	var/datum/scp_chain_breach/late_cascade = new()
	late_cascade.breach_id = "late_round_cascade"
	late_cascade.trigger_conditions = list("time_elapsed_30min", "multi_breach")
	late_cascade.breach_effects = list("facility_lockdown", "scp_agitation_boost", "emergency_broadcast")
	late_cascade.description = "Late-round multi-breach triggered facility emergency protocols."
	SS.chain_breaches += late_cascade
