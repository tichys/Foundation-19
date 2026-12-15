SUBSYSTEM_DEF(facility_pa)
	name = "Facility PA"
	wait = 1 MINUTES
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME

	var/announcement_cooldown = 0
	var/announcement_cooldown_time = 30 SECONDS
	var/last_announcement = ""
	var/announcement_count = 0
	var/next_auto_announce = 0

	var/list/foundation_quotes = list(
		"Reminder: all personnel must display valid identification at all times. Random checks are in effect.",
		"Class-D personnel are reminded that movement beyond designated zones is grounds for immediate termination.",
		"Containment maintenance crews, report to the nearest zone checkpoint for scheduled inspection.",
		"Personnel are reminded that photography within containment zones is prohibited without Level 4 authorization.",
		"All anomaly test proposals require Ethics Committee review prior to approval.",
		"Report any unusual sounds, sights, or thoughts to your assigned psychological liaison.",
		"Eyewash and decontamination stations are located at every zone checkpoint. Know their positions.",
		"A scheduled fire-suppression systems test will occur within the hour. Audible chimes are expected.",
		"Secure. Contain. Protect.",
		"If you see something that should not be there, do not acknowledge it. Report to the nearest checkpoint.",
		"SCP-173 chambers are under observation. Do not break eye contact for any reason.",
		"Personnel who believe they are being watched are correct. This is normal. Resume duties.",
		"Any personnel experiencing deja vu during this announcement should report to Medical.",
		"Do not look directly at the mural. Proceed to your assigned station.",
		"The walls are not listening. Continue working.",
		"This is a routine reminder. There is nothing behind you. Continue working.",
		"We die in the dark so you may live in the light.",
		"The Foundation stands between the normal and the impossible.",
		"No anomaly escapes. No secret leaks. This is our charge.",
		"In the dark, we hold the line.",
		"Some things must be contained so that others may sleep.",
		"Order is maintained one chamber at a time.",
		"Vigilance is the price of an ordinary world.",
		"Anomalies do not rest. Neither do we.",
	)

/datum/controller/subsystem/facility_pa/Initialize()
	. = ..()
	next_auto_announce = world.time + rand(10, 15) MINUTES

/datum/controller/subsystem/facility_pa/fire()
	if(world.time < next_auto_announce)
		return
	if(world.time < announcement_cooldown)
		return
	if(announce_automated())
		next_auto_announce = world.time + rand(10, 15) MINUTES

/datum/controller/subsystem/facility_pa/proc/get_random_quote()
	if(!length(foundation_quotes))
		return null
	return pick(foundation_quotes)

/datum/controller/subsystem/facility_pa/proc/has_awake_personnel()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(!QDELETED(H) && H.stat == CONSCIOUS && H.client)
			return TRUE
	return FALSE

/datum/controller/subsystem/facility_pa/proc/announce_automated()
	var/quote = get_random_quote()
	if(!quote)
		return FALSE
	if(!has_awake_personnel())
		return FALSE
	if(SSintensity_director && SSintensity_director.get_active_breach_count() > 0)
		return FALSE
	if(scp_current_security_tag() in list("navy", "red", "black", "pitchblack", "delta"))
		return FALSE
	return broadcast_pa_message(quote, null, "Facility-Wide", null)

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
	if(sender)
		log_game("[key_name(sender)] made a PA announcement to [zone_name]: [message]")
	else
		log_game("AUTOMATED PA announcement to [zone_name]: [message]")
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
