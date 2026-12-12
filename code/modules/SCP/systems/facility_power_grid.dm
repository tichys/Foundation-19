#define FACILITY_POWER_ACTIVE "active"
#define FACILITY_POWER_FAILING "failing"
#define FACILITY_POWER_CRITICAL "critical"
#define FACILITY_POWER_OFFLINE "offline"

/datum/facility_power_zone
	var/name
	var/zone_tag
	var/list/zone_apcs = list()
	var/power_status = FACILITY_POWER_ACTIVE
	var/power_integrity = 100
	var/emergency_generator = FALSE
	var/emergency_fuel = 0

/datum/facility_power_zone/proc/update_status()
	var/functional_apcs = 0
	var/total_apcs = length(zone_apcs)
	if(!total_apcs)
		power_status = FACILITY_POWER_OFFLINE
		power_integrity = 0
		return
	for(var/obj/machinery/power/apc/A as anything in zone_apcs)
		if(A && !QDELETED(A) && !(A.stat & NOPOWER))
			functional_apcs++
	var/ratio = functional_apcs / total_apcs
	power_integrity = round(ratio * 100)
	if(ratio >= 0.9)
		power_status = FACILITY_POWER_ACTIVE
	else if(ratio >= 0.5)
		power_status = FACILITY_POWER_FAILING
	else if(ratio > 0)
		power_status = FACILITY_POWER_CRITICAL
	else
		power_status = FACILITY_POWER_OFFLINE

/datum/facility_power_zone/proc/get_living_mobs()
	var/list/mobs = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H))
			continue
		if(H.stat == DEAD || !H.client)
			continue
		if(scp_zone_of(get_area(H)) == zone_tag)
			mobs += H
	return mobs

SUBSYSTEM_DEF(facility_power)
	name = "Facility Power"
	wait = 200
	var/list/power_zones = list()
	var/total_grid_integrity = 100
	var/cascade_failure_active = FALSE

/datum/controller/subsystem/facility_power/Initialize()
	initialize_power_zones()
	return ..()

/datum/controller/subsystem/facility_power/fire(resumed = 0)
	if(cascade_failure_active)
		process_cascade_failure()
	for(var/zone_key in power_zones)
		var/datum/facility_power_zone/zone = power_zones[zone_key]
		zone.update_status()
		if(zone.emergency_generator && zone.emergency_fuel > 0)
			zone.emergency_fuel = max(0, zone.emergency_fuel - 0.5)
			if(zone.emergency_fuel <= 0)
				zone.emergency_generator = FALSE
				for(var/obj/machinery/power/apc/A as anything in zone.zone_apcs)
					if(A && !QDELETED(A))
						A.energy_fail(rand(30, 60))
	update_grid_integrity()

/datum/controller/subsystem/facility_power/proc/initialize_power_zones()
	var/list/zone_defs = list(
		SCP_ZONE_LCZ = "Light Containment",
		SCP_ZONE_HCZ = "Heavy Containment",
		SCP_ZONE_EZ = "Entrance Zone",
		SCP_ZONE_SURFACE = "Surface",
	)
	for(var/tag in zone_defs)
		var/datum/facility_power_zone/zone = new()
		zone.name = zone_defs[tag]
		zone.zone_tag = tag
		power_zones[tag] = zone
	for(var/obj/machinery/power/apc/A in SSmachines.machinery)
		var/datum/facility_power_zone/Z = get_zone_for_apc(A)
		if(Z)
			Z.zone_apcs += A
	flags &= ~SS_NO_FIRE

/datum/controller/subsystem/facility_power/proc/get_zone_for_apc(obj/machinery/power/apc/apc)
	if(!istype(apc))
		return null
	var/area/A = get_area(apc)
	if(!A)
		return null
	return power_zones[scp_zone_of(A)]

/datum/controller/subsystem/facility_power/proc/check_zone_status(zone_tag)
	var/datum/facility_power_zone/zone = power_zones[zone_tag]
	if(!zone)
		return FACILITY_POWER_OFFLINE
	return zone.power_status

/datum/controller/subsystem/facility_power/proc/trigger_zone_failure(zone_tag, severity)
	var/datum/facility_power_zone/zone = power_zones[zone_tag]
	if(!zone)
		return
	switch(severity)
		if(1)
			var/list/apcs = shuffle(zone.zone_apcs.Copy())
			var/count = max(1, round(length(apcs) * 0.25))
			for(var/i in 1 to count)
				var/obj/machinery/power/apc/A = apcs[i]
				if(A && !QDELETED(A))
					A.energy_fail(rand(10, 30))
			for(var/mob/living/carbon/human/H in zone.get_living_mobs())
				if(prob(40))
					to_chat(H, SPAN_WARNING("The lights flicker momentarily..."))
					if(H.sanity)
						H.sanity.adjust_sanity(-2, "power_flicker")
		if(2)
			var/list/apcs = shuffle(zone.zone_apcs.Copy())
			var/count = round(length(apcs) * 0.5)
			for(var/i in 1 to count)
				var/obj/machinery/power/apc/A = apcs[i]
				if(A && !QDELETED(A))
					A.energy_fail(rand(30, 90))
			for(var/mob/living/carbon/human/H in zone.get_living_mobs())
				to_chat(H, SPAN_DANGER("Emergency lighting activates as power fails across the zone!"))
				if(H.sanity)
					H.sanity.adjust_sanity(-5, "power_failure")
		if(3)
			for(var/obj/machinery/power/apc/A as anything in zone.zone_apcs)
				if(A && !QDELETED(A))
					A.energy_fail(rand(60, 120))
			for(var/mob/living/carbon/human/H in zone.get_living_mobs())
				to_chat(H, SPAN_USERDANGER("Total power failure! All systems offline!"))
				if(H.sanity)
					H.sanity.adjust_sanity(-10, "total_power_failure")
	zone.update_status()

/datum/controller/subsystem/facility_power/proc/trigger_cascade_failure(starting_zone)
	if(cascade_failure_active)
		return
	cascade_failure_active = TRUE
	var/datum/facility_power_zone/zone = power_zones[starting_zone]
	if(!zone)
		cascade_failure_active = FALSE
		return
	trigger_zone_failure(starting_zone, 3)
	priority_announcement.Announce("CRITICAL: Cascade power failure originating in [zone.name]. Adjacent zones at risk. All engineering personnel respond immediately.", "POWER GRID CASCADE")
	var/list/adjacent_zones = get_adjacent_zones(starting_zone)
	var/delay = 200
	for(var/adj_tag in adjacent_zones)
		addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/controller/subsystem/facility_power, cascade_spread), adj_tag, 2), delay)
		delay += 200
	addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/controller/subsystem/facility_power, end_cascade_failure)), delay + 100)

/datum/controller/subsystem/facility_power/proc/cascade_spread(zone_tag, severity)
	trigger_zone_failure(zone_tag, severity)
	var/datum/facility_power_zone/zone = power_zones[zone_tag]
	if(zone)
		priority_announcement.Announce("Cascade failure has spread to [zone.name]. Power integrity compromised.", "POWER GRID CASCADE")

/datum/controller/subsystem/facility_power/proc/end_cascade_failure()
	cascade_failure_active = FALSE

/datum/controller/subsystem/facility_power/proc/process_cascade_failure()
	for(var/zone_key in power_zones)
		var/datum/facility_power_zone/zone = power_zones[zone_key]
		if(zone.power_status == FACILITY_POWER_OFFLINE || zone.power_status == FACILITY_POWER_CRITICAL)
			if(prob(5))
				var/list/adjacent = get_adjacent_zones(zone.zone_tag)
				if(length(adjacent))
					var/spread_to = pick(adjacent)
					trigger_zone_failure(spread_to, 1)

/datum/controller/subsystem/facility_power/proc/get_adjacent_zones(zone_tag)
	var/list/adjacency = list(
		SCP_ZONE_LCZ = list(SCP_ZONE_HCZ, SCP_ZONE_EZ),
		SCP_ZONE_HCZ = list(SCP_ZONE_LCZ, SCP_ZONE_EZ, SCP_ZONE_SURFACE),
		SCP_ZONE_EZ = list(SCP_ZONE_HCZ, SCP_ZONE_LCZ, SCP_ZONE_SURFACE),
		SCP_ZONE_SURFACE = list(SCP_ZONE_EZ, SCP_ZONE_HCZ),
	)
	return adjacency[zone_tag] || list()

/datum/controller/subsystem/facility_power/proc/restore_zone(zone_tag)
	var/datum/facility_power_zone/zone = power_zones[zone_tag]
	if(!zone)
		return
	for(var/obj/machinery/power/apc/A as anything in zone.zone_apcs)
		if(A && !QDELETED(A))
			A.charging = 1
			A.stat &= ~NOPOWER
	zone.power_status = FACILITY_POWER_ACTIVE
	zone.power_integrity = 100
	zone.emergency_generator = FALSE
	zone.emergency_fuel = 0
	update_grid_integrity()
	for(var/mob/living/carbon/human/H in zone.get_living_mobs())
		to_chat(H, SPAN_NOTICE("Power has been restored to the zone. Systems coming back online."))
		if(H.sanity)
			H.sanity.adjust_sanity(5, "power_restored")

/datum/controller/subsystem/facility_power/proc/activate_emergency_generator(zone_tag)
	var/datum/facility_power_zone/zone = power_zones[zone_tag]
	if(!zone)
		return FALSE
	if(zone.emergency_generator)
		return FALSE
	if(zone.emergency_fuel <= 0)
		zone.emergency_fuel = 100
	zone.emergency_generator = TRUE
	var/list/apcs = shuffle(zone.zone_apcs.Copy())
	var/count = max(1, round(length(apcs) * 0.4))
	for(var/i in 1 to count)
		var/obj/machinery/power/apc/A = apcs[i]
		if(A && !QDELETED(A))
			A.charging = 1
			A.stat &= ~NOPOWER
	priority_announcement.Announce("Emergency generator activated in [zone.name]. Limited power restored. Fuel reserves: [zone.emergency_fuel]%.", "EMERGENCY POWER")
	return TRUE

/datum/controller/subsystem/facility_power/proc/update_grid_integrity()
	var/total = 0
	var/count = 0
	for(var/zone_key in power_zones)
		var/datum/facility_power_zone/zone = power_zones[zone_key]
		total += zone.power_integrity
		count++
	if(count)
		total_grid_integrity = round(total / count)
	else
		total_grid_integrity = 0
