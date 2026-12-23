SUBSYSTEM_DEF(foundation_events)
	name = "Foundation Events"
	wait = 60 SECONDS
	flags = SS_BACKGROUND

	var/list/active_events = list()
	var/list/event_schedule = list()
	var/list/completed_events = list()
	var/list/available_events = list()
	var/max_concurrent_events = 2
	var/event_check_interval = 5 MINUTES
	var/last_event_check = 0

/datum/controller/subsystem/foundation_events/Initialize()
	build_available_events()
	generate_schedule()
	log_game("Foundation Events: initialized with [length(available_events)] events.")
	return ..()

/datum/controller/subsystem/foundation_events/fire()
	if(!SSticker || !SSticker.HasRoundStarted())
		return
	if(world.time - last_event_check < event_check_interval)
		return
	last_event_check = world.time
	check_scheduled_events()
	cleanup_expired_events()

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
	)

/datum/controller/subsystem/foundation_events/proc/generate_schedule()
	event_schedule.Cut()
	var/interval = round(45 MINUTES / rand(2, 4))
	var/timer = world.time + interval
	for(var/i in 1 to 3)
		event_schedule += list("time" = timer, "event_idx" = rand(1, max(1, length(available_events))))
		timer += interval

/datum/controller/subsystem/foundation_events/proc/check_scheduled_events()
	if(length(active_events) >= max_concurrent_events)
		return
	for(var/list/scheduled in event_schedule)
		if(world.time >= scheduled["time"])
			var/idx = scheduled["event_idx"]
			if(idx <= length(available_events))
				var/datum/foundation_event/event = available_events[idx]
				if(event && !event.active)
					start_event(event)
			event_schedule -= scheduled
			break

/datum/controller/subsystem/foundation_events/proc/start_event(datum/foundation_event/event)
	if(!event || event.active)
		return
	if(length(active_events) >= max_concurrent_events)
		return
	event.active = TRUE
	event.start_time = world.time
	active_events += event
	event.on_start()
	log_game("Foundation Event: [event.name] started.")

/datum/controller/subsystem/foundation_events/proc/cleanup_expired_events()
	var/list/to_remove = list()
	for(var/datum/foundation_event/event in active_events)
		if(event.active && world.time - event.start_time > event.duration)
			event.on_end()
			event.active = FALSE
			to_remove += event
			completed_events += event
			log_game("Foundation Event: [event.name] ended.")
	for(var/datum/foundation_event/event in to_remove)
		active_events -= event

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
			"name" = event.name,
			"description" = event.description,
			"remaining" = max(0, event.start_time + event.duration - world.time),
		))
	return list("active" = events_info, "completed_count" = length(completed_events), "scheduled_count" = length(event_schedule))

/datum/foundation_event
	var/name = "Unknown Event"
	var/description = ""
	var/duration = 10 MINUTES
	var/active = FALSE
	var/start_time = 0

/datum/foundation_event/proc/on_start()
	return

/datum/foundation_event/proc/on_end()
	return

/datum/foundation_event/containment_drill
	name = "Containment Readiness Drill"
	description = "Facility-wide containment drill. Security personnel earn bonus research for participating."
	duration = 5 MINUTES
	var/list/participants = list()

/datum/foundation_event/containment_drill/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Containment Readiness Drill initiated. Security personnel report to containment zones for bonus compensation.", "SECURITY DIVISION")
	participants = SSfoundation_events.get_security_in_zones(list(SCP_ZONE_LCZ, SCP_ZONE_HCZ))

/datum/foundation_event/containment_drill/on_end()
	SSfoundation_events.award_research_to(participants, 10, "Containment Drill")
	participants = list()
	priority_announcement.Announce("FOUNDATION EVENT: Containment Readiness Drill complete.", "SECURITY DIVISION")

/datum/foundation_event/research_boost
	name = "Research Acceleration Period"
	description = "Research activities yield triple results for the duration."
	duration = 10 MINUTES

/datum/foundation_event/research_boost/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Research Acceleration active. All research yields enhanced results.", "RESEARCH DIVISION")
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.research_boost_multiplier = 3

/datum/foundation_event/research_boost/on_end()
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.research_boost_multiplier = 1

/datum/foundation_event/security_sweep
	name = "Facility Security Sweep"
	description = "Facility-wide contraband sweep. Security personnel earn bonus research for participating."
	duration = 10 MINUTES
	var/list/participants = list()

/datum/foundation_event/security_sweep/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Facility-wide Security Sweep initiated. All personnel should cooperate with security inspection.", "SECURITY DIVISION")
	participants = SSfoundation_events.get_security_in_zones(list(SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_EZ))

/datum/foundation_event/security_sweep/on_end()
	SSfoundation_events.award_research_to(participants, 5, "Security Sweep")
	participants = list()
	priority_announcement.Announce("FOUNDATION EVENT: Security Sweep complete.", "SECURITY DIVISION")

/datum/foundation_event/facility_wide_scan
	name = "Facility-Wide Anomaly Scan"
	description = "A full facility scan reveals hidden SCP behavioural traits."
	duration = 5 MINUTES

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
	name = "Power Fluctuation"
	description = "Power grid fluctuations threaten containment systems."
	duration = 5 MINUTES

/datum/foundation_event/power_fluctuation/on_start()
	priority_announcement.Announce("POWER ALERT: Grid fluctuations detected. Containment systems at risk. Engineering respond.", "ENGINEERING")
	if(SSfacility_power)
		SSfacility_power.trigger_zone_failure(pick(SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_EZ), 2)

/datum/foundation_event/containment_degradation
	name = "Containment Degradation"
	description = "Multiple containment chambers show signs of degradation."
	duration = 10 MINUTES

/datum/foundation_event/containment_degradation/on_start()
	priority_announcement.Announce("CONTAINMENT ALERT: Two anomaly chambers showing evidence of accelerated degradation.", "CONTAINMENT")
	if(SScontainment_integrity)
		SScontainment_integrity.damage_random_scp(20)
		SScontainment_integrity.damage_random_scp(20)

/datum/foundation_event/power_cascade
	name = "Power Cascade Failure"
	description = "A power cascade threatens facility-wide systems."
	duration = 10 MINUTES

/datum/foundation_event/power_cascade/on_start()
	priority_announcement.Announce("POWER ALERT: Cascade power failure detected in either LCZ or HCZ. Engineering respond immediately to the affected zone.", "ENGINEERING")
	if(SSfacility_power)
		SSfacility_power.trigger_cascade_failure(pick(SCP_ZONE_LCZ, SCP_ZONE_HCZ))

/datum/foundation_event/vent_contamination
	name = "Ventilation Contamination"
	description = "Contaminants are spreading through the ventilation network."
	duration = 8 MINUTES

/datum/foundation_event/vent_contamination/on_start()
	priority_announcement.Announce("ATMOSPHERIC ALERT: Contaminants detected in the ventilation network. Purge recommended.", "ENGINEERING")
	if(SSzone_ventilation)
		SSzone_ventilation.report_contamination(pick(VENT_ZONE_LCZ, VENT_ZONE_HCZ, VENT_ZONE_EZ), 40, "foundation_event")

/datum/foundation_event/memetic_outbreak
	name = "Memetic Outbreak"
	description = "A memetic signal induces hallucinations across personnel."
	duration = 5 MINUTES

/datum/foundation_event/memetic_outbreak/on_start()
	priority_announcement.Announce("PRIORITY ALERT: MEMETIC SIGNAL DETECTED. Personnel avoid audio transmission equipment.", "MEMETIC SENSOR ARRAY")
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || H.stat == DEAD)
			continue
		H.adjust_hallucination(30 SECONDS, 4)
		if(H.sanity)
			H.sanity.hallucination_level = min(H.sanity.hallucination_level + 15, 100)
			if(prob(30))
				H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 4)
		to_chat(H, SPAN_DANGER("You hear an indescribable, brain-tearing hum..."))

/datum/foundation_event/cognitohazard_broadcast
	name = "Cognitohazard Broadcast"
	description = "An infohazardous broadcast spikes cognitohazard exposure."
	duration = 5 MINUTES

/datum/foundation_event/cognitohazard_broadcast/on_start()
	priority_announcement.Announce("PRIORITY ALERT: COGNITOHAZARD BROADCAST DETECTED. Personnel avoid exposed screens.", "COGNITOHAZARD MONITORING")
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || H.stat == DEAD || !H.sanity)
			continue
		H.sanity.add_trauma(TRAUMA_SCP_EXPOSURE, 10)
		H.sanity.adjust_sanity(-5, "cognitohazard_broadcast")
		H.sanity.hallucination_level = min(H.sanity.hallucination_level + 20, 100)
		to_chat(H, SPAN_DANGER("The broadcast sears itself into your mind!"))

/datum/foundation_event/pathogen_release
	name = "Pathogen Release"
	description = "An engineered pathogen is released into the facility."
	duration = 10 MINUTES

/datum/foundation_event/pathogen_release/on_start()
	priority_announcement.Announce("BIOLOGICAL ALERT: Engineered pathogen release detected. Medical personnel initiate BSL-4 response.", "MEDICAL DIVISION")
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(!QDELETED(H) && H.client && H.stat != DEAD)
			candidates += H
	shuffle(candidates)
	for(var/i in 1 to min(3, length(candidates)))
		var/mob/living/carbon/human/H = candidates[i]
		var/datum/disease/advance/bsl4/D = new /datum/disease/advance/bsl4()
		H.ForceContractDisease(D)
		to_chat(H, SPAN_DANGER("You feel suddenly... [pick("sick", "feverish", "nauseous")]... But you can't tell why."))

/datum/foundation_event/equipment_malfunction
	name = "Equipment Malfunction"
	description = "APC faults cause widespread equipment failure."
	duration = 5 MINUTES

/datum/foundation_event/equipment_malfunction/on_start()
	var/count = 0
	for(var/obj/machinery/apc/APC in SSmachines.machinery)
		if(QDELETED(APC) || !scp_zone_of(get_area(APC)))
			continue
		APC.energy_fail(rand(30, 90))
		count++
		if(count >= 6)
			break
	priority_announcement.Announce("ENGINEERING ALERT: APC faults detected across the facility. APCs may lose power intermittently. Amount of APCs affected: [count]", "ENGINEERING")

/datum/foundation_event/recontainment_opportunity
	name = "Recontainment Opportunity"
	description = "Containment integrity surges, aiding recontainment efforts."
	duration = 5 MINUTES

/datum/foundation_event/recontainment_opportunity/on_start()
	priority_announcement.Announce("CONTAINMENT ADVISORY: Containment field stabilised - integrity surge detected. Recontainment efforts eased.", "CONTAINMENT")
	if(SScontainment_integrity)
		SScontainment_integrity.repair_all_scps(15)

/datum/foundation_event/interdepartmental_meeting
	name = "Interdepartmental Coordination Meeting"
	description = "Cross-department cooperation improves for the duration."
	duration = 10 MINUTES

/datum/foundation_event/interdepartmental_meeting/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Interdepartmental Coordination Meeting active. Cross-department cooperation is encouraged.", "COMMAND DIVISION")
	if(SSdepartment_reputation)
		for(var/dep in list("Science", "Security", "Medical", "Engineering", "Command"))
			SSdepartment_reputation.adjust_reputation(dep, 3, "interdepartmental_meeting")

/datum/foundation_event/goi_sabotage
	name = "Group of Interest Interference"
	description = "An external Group of Interest sabotages site containment systems."
	duration = 8 MINUTES

/datum/foundation_event/goi_sabotage/on_start()
	var/group = GLOB.goi_manager.pick_hostile_group()
	if(!group)
		return
	priority_announcement.Announce("Security has detected external interference with containment systems. Unauthorized personnel may be operating on site.", "Perimeter Alert", 'sounds/effects/siren.ogg')
	if(SScontainment_integrity)
		SScontainment_integrity.damage_random_scp(25)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("goi_sabotage", -6, "all", 5 MINUTES, 0)
	GLOB.goi_manager.adjust_relation(group, -5)

/datum/foundation_event/goi_incursion
	name = "Group of Interest Incursion"
	description = "A hostile Group of Interest moves against the site."
	duration = 5 MINUTES

/datum/foundation_event/goi_incursion/on_start()
	var/group = GLOB.goi_manager.pick_hostile_group()
	if(!goi_dispatch_squad(group, "foundation event"))
		return
	if(group)
		GLOB.goi_manager.adjust_relation(group, -3)

/datum/foundation_event/anomalous_fauna_incursion
	name = "Anomalous Fauna Incursion"
	description = "Hostile anomalous fauna manifest across the site, drawn toward personnel."
	duration = 8 MINUTES

/datum/foundation_event/anomalous_fauna_incursion/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Anomalous fauna incursion detected. Armed personnel respond to reported sightings.", "SECURITY DIVISION")
	SSintensity_director.spawn_fauna_near_personnel()
	SSintensity_director.spawn_fauna_near_personnel()

/datum/foundation_event/anomalous_object_recovery
	name = "Anomalous Object Recovery"
	description = "Anomalous objects manifest across the site. Research personnel recover and study them."
	duration = 10 MINUTES

/datum/foundation_event/anomalous_object_recovery/on_start()
	priority_announcement.Announce("FOUNDATION EVENT: Anomalous objects reported across the site. Research Division recover and catalogue them.", "RESEARCH DIVISION")
	SSintensity_director.spawn_anomalous_item_near_personnel()
	SSintensity_director.spawn_anomalous_item_near_personnel()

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
	SSfoundation_events.start_event(event)
	to_chat(usr, SPAN_NOTICE("Triggered foundation event: [event.name]."))
