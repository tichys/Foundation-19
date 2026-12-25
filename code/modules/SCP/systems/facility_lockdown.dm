SUBSYSTEM_DEF(facility_lockdown)
	name = "Facility Lockdown"
	flags = SS_NO_FIRE

	var/lockdown_state = "none"
	var/lockdown_reason = ""
	var/lockdown_start_time = 0
	var/saved_security_tag = ""

/datum/controller/subsystem/facility_lockdown/proc/initiate_lockdown(level, reason, mob/initiator, affect_alert = TRUE)
	if(lockdown_state != "none")
		return FALSE
	lockdown_state = level
	lockdown_reason = reason
	lockdown_start_time = world.time
	saved_security_tag = affect_alert ? scp_current_security_tag() : ""
	set_doors_locked(TRUE, level)
	if(affect_alert)
		scp_set_security_level(SEC_LEVEL_RED)
	log_game("Facility lockdown initiated by [initiator ? key_name(initiator) : "automated system"]: [uppertext(level)] - [reason]")
	priority_announcement.Announce("ATTENTION: [uppertext(level)] FACILITY LOCKDOWN INITIATED. Reason: [reason]. All personnel remain at current posts. Bulkheads secured.", "FACILITY LOCKDOWN")
	return TRUE

/datum/controller/subsystem/facility_lockdown/proc/lift_lockdown(mob/user)
	if(lockdown_state == "none")
		return FALSE
	set_doors_locked(FALSE, lockdown_state)
	lockdown_state = "none"
	lockdown_reason = ""
	if(saved_security_tag)
		scp_set_security_level(saved_security_tag)
		saved_security_tag = ""
	log_game("Facility lockdown lifted by [user ? key_name(user) : "automated system"].")
	priority_announcement.Announce("Facility lockdown has been lifted. All systems returning to normal operation.", "LOCKDOWN LIFTED")
	return TRUE

/datum/controller/subsystem/facility_lockdown/proc/set_doors_locked(lock, level)
	var/list/zones = list(SCP_ZONE_LCZ, SCP_ZONE_HCZ)
	if(level == "full")
		zones += SCP_ZONE_EZ
	for(var/obj/machinery/door/airlock/A in SSmachines.machinery)
		if(QDELETED(A))
			continue
		if(!(scp_zone_of(get_area(A)) in zones))
			continue
		if(lock)
			A.lock()
		else
			A.unlock()
