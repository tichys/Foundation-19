SUBSYSTEM_DEF(facility_pa)
	name = "Facility PA"
	flags = SS_NO_FIRE

	var/announcement_cooldown = 0
	var/announcement_cooldown_time = 30 SECONDS
	var/last_announcement = ""
	var/announcement_count = 0

/datum/controller/subsystem/facility_pa/proc/broadcast_pa_message(message, mob/sender, zone_name, zone_tag)
	if(world.time < announcement_cooldown)
		return FALSE
	announcement_cooldown = world.time + announcement_cooldown_time
	last_announcement = message
	announcement_count++
	var/header = "FACILITY PA - [zone_name]"
	var/formatted = "<h2 class='alert'>[html_encode(header)]</h2><br><span style='font-size:120%'>[html_encode(message)]</span>"
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.client)
			continue
		if(zone_tag && scp_zone_of(get_area(H)) != zone_tag)
			continue
		to_chat(H, formatted)
	log_game("[key_name(sender)] made a PA announcement to [zone_name]: [message]")
	return TRUE

/datum/controller/subsystem/facility_pa/proc/broadcast_emergency(emergency_type, mob/sender)
	switch(emergency_type)
		if("containment_breach")
			broadcast_pa_message("CONTAINMENT BREACH DETECTED. ALL SECURITY PERSONNEL RESPOND IMMEDIATELY. RESEARCH PERSONNEL SHELTER IN PLACE.", sender, "Facility-Wide", null)
		if("biohazard")
			broadcast_pa_message("BIOLOGICAL HAZARD DETECTED IN CONTAINMENT WING. DON PROTECTIVE EQUIPMENT. PROCEED TO QUARANTINE IF EXPOSED.", sender, "Facility-Wide", null)
		if("power_failure")
			broadcast_pa_message("POWER GRID INSTABILITY DETECTED. BACKUP GENERATORS ENGAGING. ALL PERSONNEL SECURE WORKSTATIONS.", sender, "Facility-Wide", null)
		if("dclass_incident")
			broadcast_pa_message("D-CLASS DISTURBANCE IN PROGRESS. SECURITY RESPOND TO D-CLASS BLOCK. ALL OTHER PERSONNEL AVOID THE AREA.", sender, "Facility-Wide", null)
		if("evacuation")
			broadcast_pa_message("EVACUATION ORDER. ALL NON-ESSENTIAL PERSONNEL PROCEED TO NEAREST EXIT. MTF PERSONNEL MAINTAIN POSTS.", sender, "Facility-Wide", null)
