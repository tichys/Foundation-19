/datum/computer_file/program/site_command
	filename = "site_cmd"
	filedesc = "Site Command Dashboard"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "A consolidated command dashboard showing site-wide containment, morale, research, and post-breach status."
	size = 6
	requires_ntnet = 0
	available_on_ntnet = 1
	available_on_syndinet = 0
	required_access = ACCESS_SECURITY_LVL2
	tgui_id = "SiteCommand"

/datum/computer_file/program/site_command/tgui_data(mob/user)
	var/list/data = get_header_data()

	var/tier_name = "CALM"
	if(SSintensity_director)
		data["intensity_score"] = SSintensity_director.intensity_score
		data["intensity_tier"] = SSintensity_director.intensity_tier
		data["breaches"] = SSintensity_director.get_active_breach_count()
		switch(SSintensity_director.intensity_tier)
			if(2)
				tier_name = "TENSION"
			if(3)
				tier_name = "ESCALATION"
			if(4)
				tier_name = "CRISIS"
			if(5)
				tier_name = "CATASTROPHE"
	data["tier_name"] = tier_name
	data["anomalies"] = GLOB.active_anomalies ? length(GLOB.active_anomalies) : 0

	if(SSfacility_morale)
		data["morale"] = SSfacility_morale.global_morale
		data["morale_label"] = SSfacility_morale.get_morale_label()
		var/list/zones = list()
		for(var/z in SSfacility_morale.zone_morale)
			zones += list(list("zone" = z, "value" = SSfacility_morale.zone_morale[z]))
		data["zones"] = zones

	if(SSdepartment_reputation)
		var/list/rep = list()
		for(var/d in SSdepartment_reputation.department_reputation)
			var/value = SSdepartment_reputation.department_reputation[d]
			rep += list(list("name" = d, "value" = value, "label" = SSdepartment_reputation.get_reputation_label(value)))
		data["reputation"] = rep

	if(GLOB.scp_research_director)
		data["research_pool"] = GLOB.scp_research_director.get_pool()
		data["research_projects"] = length(GLOB.scp_research_director.projects)
	else
		data["research_pool"] = 0
		data["research_projects"] = 0

	if(SSbreach_aftermath)
		var/list/aft = list()
		for(var/id in SSbreach_aftermath.active_aftermaths)
			var/list/a = SSbreach_aftermath.active_aftermaths[id]
			aft += list(list(
				"scp_id" = a["scp_id"],
				"zone" = a["zone"],
				"structural" = a["structural_damage"],
				"contamination" = a["contamination_level"],
				"casualties" = a["personnel_casualties"],
			))
		data["aftermaths"] = aft

	data["station_goal"] = SSstation_goals ? SSstation_goals.get_ui_data() : null

	return data

/datum/computer_file/program/site_command/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	return FALSE


/datum/computer_file/program/hvac_control
	filename = "hvac_control"
	filedesc = "HVAC Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Monitor zone air quality, contamination, and filter integrity, and trigger purges or emergency ventilation."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ENGINE
	tgui_id = "HvacControl"

/datum/computer_file/program/hvac_control/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/zones = list()
	var/air_total = 0
	var/cont_total = 0
	var/count = 0
	if(SSzone_ventilation)
		for(var/list/Z in SSzone_ventilation.ventilation_zones)
			zones += list(list(
				"name" = Z["name"],
				"zone" = Z["zone"],
				"air_quality" = round(Z["air_quality"]),
				"contamination" = round(Z["contamination"]),
				"filter_integrity" = round(Z["filter_integrity"]),
				"purge_active" = Z["purge_active"],
				"emergency_vent" = Z["emergency_vent"],
			))
			air_total += Z["air_quality"]
			cont_total += Z["contamination"]
			count++
	data["zones"] = zones
	data["overall_air"] = count ? round(air_total / count) : 100
	data["overall_contamination"] = count ? round(cont_total / count) : 0
	return data

/datum/computer_file/program/hvac_control/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ENGINE in id_card.access) || (ACCESS_ATMOSPHERICS in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Engineering or Atmospherics access."))
		return TRUE
	if(!SSzone_ventilation)
		return TRUE
	var/zone_id = text2num(params["zone"])
	switch(action)
		if("start_purge")
			SSzone_ventilation.start_purge(zone_id)
			. = TRUE
		if("emergency_vent")
			SSzone_ventilation.emergency_vent(zone_id)
			. = TRUE
		if("replace_filter")
			SSzone_ventilation.replace_filter(zone_id, 25)
			. = TRUE
	return TRUE


/datum/computer_file/program/facility_lockdown
	filename = "facility_lockdown"
	filedesc = "Facility Lockdown"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Initiate or lift a partial or full facility lockdown, securing zone bulkheads and escalating to code red."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ADMIN_LVL3
	tgui_id = "FacilityLockdown"

/datum/computer_file/program/facility_lockdown/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["state"] = "none"
	data["reason"] = ""
	data["duration"] = 0
	if(SSfacility_lockdown)
		data["state"] = SSfacility_lockdown.lockdown_state
		data["reason"] = SSfacility_lockdown.lockdown_reason
		if(SSfacility_lockdown.lockdown_start_time)
			data["duration"] = round((world.time - SSfacility_lockdown.lockdown_start_time) / 10)
	return data

/datum/computer_file/program/facility_lockdown/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ADMIN_LVL3 in id_card.access) || (ACCESS_SECURITY_LVL2 in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Command or Security access."))
		return TRUE
	if(!SSfacility_lockdown)
		return TRUE
	var/reason = params["reason"]
	if(!reason)
		reason = "Command directive"
	switch(action)
		if("partial")
			SSfacility_lockdown.initiate_lockdown("partial", reason, H)
			. = TRUE
		if("full")
			SSfacility_lockdown.initiate_lockdown("full", reason, H)
			. = TRUE
		if("lift")
			SSfacility_lockdown.lift_lockdown(H)
			. = TRUE
	return TRUE


/datum/computer_file/program/hcz_gas
	filename = "hcz_gas"
	filedesc = "HCZ Gas Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Release or halt gas agents in the Heavy Containment Zone for containment of SCP-008, SCP-457, and biological breaches."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ADMIN_LVL3
	tgui_id = "HczGasControl"

/datum/computer_file/program/hcz_gas/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["gases"] = list(
		list("id" = HCZ_GAS_SLEEPING, "name" = "Sleeping Agent"),
		list("id" = HCZ_GAS_SUPPRESSANT, "name" = "Fire Suppressant"),
		list("id" = HCZ_GAS_NEUROTOXIN, "name" = "Neurotoxin"),
		list("id" = HCZ_GAS_MEMETIC_SCRUBBER, "name" = "Memetic Scrubber"),
		list("id" = HCZ_GAS_AMNESTIC_VAPOR, "name" = "Class-A Amnestic Vapor"),
	)
	data["gas_type"] = SShcz_gas ? SShcz_gas.gas_type : 0
	data["gas_name"] = SShcz_gas ? SShcz_gas.get_gas_name(SShcz_gas.gas_type) : "None"
	data["active"] = SShcz_gas ? SShcz_gas.gas_active : FALSE
	data["remaining"] = SShcz_gas ? SShcz_gas.gas_remaining : 0
	data["max_gas"] = SShcz_gas ? SShcz_gas.max_gas : 300
	data["on_cooldown"] = SShcz_gas ? (SShcz_gas.vent_cooldown > world.time) : FALSE
	return data

/datum/computer_file/program/hcz_gas/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ADMIN_LVL3 in id_card.access) || (ACCESS_SECURITY_LVL2 in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Command or Security access."))
		return TRUE
	if(!SShcz_gas)
		return TRUE
	switch(action)
		if("select_gas")
			if(!SShcz_gas.gas_active)
				var/new_type = text2num(params["gas"])
				if(new_type >= HCZ_GAS_NONE && new_type <= HCZ_GAS_AMNESTIC_VAPOR)
					SShcz_gas.gas_type = new_type
			. = TRUE
		if("release")
			SShcz_gas.release_gas(SShcz_gas.gas_type, H)
			. = TRUE
		if("stop")
			SShcz_gas.stop_gas()
			. = TRUE
	return TRUE


/datum/computer_file/program/facility_pa
	filename = "facility_pa"
	filedesc = "Facility PA"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Compose zone-scoped public address announcements or trigger canned emergency pages."
	size = 3
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_ADMIN_LVL1
	tgui_id = "FacilityPA"

	var/selected_zone_tag = SCP_ZONE_LCZ

/datum/computer_file/program/facility_pa/proc/get_zone_name(tag)
	switch(tag)
		if(SCP_ZONE_LCZ)
			return "Light Containment Zone"
		if(SCP_ZONE_HCZ)
			return "Heavy Containment Zone"
		if(SCP_ZONE_EZ)
			return "Entrance Zone"
		if(SCP_ZONE_SURFACE)
			return "Surface"
	return "Facility-Wide"

/datum/computer_file/program/facility_pa/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["zones"] = list(
		list("tag" = SCP_ZONE_LCZ, "name" = "Light Containment Zone"),
		list("tag" = SCP_ZONE_HCZ, "name" = "Heavy Containment Zone"),
		list("tag" = SCP_ZONE_EZ, "name" = "Entrance Zone"),
		list("tag" = SCP_ZONE_SURFACE, "name" = "Surface"),
	)
	data["selected"] = selected_zone_tag
	data["cooldown"] = SSfacility_pa ? max(0, round((SSfacility_pa.announcement_cooldown - world.time) / 10)) : 0
	data["last_announcement"] = SSfacility_pa ? SSfacility_pa.last_announcement : ""
	data["count"] = SSfacility_pa ? SSfacility_pa.announcement_count : 0
	data["presets"] = list(
		list("id" = "containment_breach", "name" = "Containment Breach"),
		list("id" = "biohazard", "name" = "Biohazard"),
		list("id" = "power_failure", "name" = "Power Failure"),
		list("id" = "dclass_incident", "name" = "D-Class Incident"),
		list("id" = "evacuation", "name" = "Evacuation"),
	)
	return data

/datum/computer_file/program/facility_pa/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_ADMIN_LVL1 in id_card.access) || (ACCESS_COM_COMMS in id_card.access) || (ACCESS_SECURITY in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Command or Security access."))
		return TRUE
	if(!SSfacility_pa)
		return TRUE
	switch(action)
		if("select_zone")
			var/zt = params["zone"]
			if(zt in list(SCP_ZONE_LCZ, SCP_ZONE_HCZ, SCP_ZONE_EZ, SCP_ZONE_SURFACE))
				selected_zone_tag = zt
			. = TRUE
		if("compose")
			if(world.time < SSfacility_pa.announcement_cooldown)
				to_chat(H, SPAN_WARNING("PA system recharging."))
				return TRUE
			var/message = input(H, "Enter PA announcement:", "Facility PA") as text|null
			if(!message)
				return TRUE
			SSfacility_pa.broadcast_pa_message(message, H, get_zone_name(selected_zone_tag), selected_zone_tag)
			. = TRUE
		if("emergency")
			SSfacility_pa.broadcast_emergency(params["type"], H)
			. = TRUE
	return TRUE


/obj/item/stock_parts/computer/storage/hard_drive/containment_control
	name = "containment control hard drive"
	desc = "A hardened drive preloaded with Foundation containment-management software: Containment Upgrades and Containment Protocols."
	icon_state = "hdd_super"
	max_capacity = 512
	origin_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)

/obj/item/stock_parts/computer/storage/hard_drive/containment_control/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/containment_upgrades(src))
	store_file(new/datum/computer_file/program/containment_protocols(src))

/obj/item/stock_parts/computer/storage/hard_drive/facility_operations
	name = "facility operations hard drive"
	desc = "A drive preloaded with Foundation facility-operations software: Facility Lockdown, HCZ Gas Control, Facility PA, and HVAC Control."
	icon_state = "hdd_super"
	max_capacity = 512
	origin_tech = list(TECH_DATA = 3, TECH_ENGINEERING = 3)

/obj/item/stock_parts/computer/storage/hard_drive/facility_operations/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/facility_lockdown(src))
	store_file(new/datum/computer_file/program/hcz_gas(src))
	store_file(new/datum/computer_file/program/facility_pa(src))
	store_file(new/datum/computer_file/program/hvac_control(src))

/obj/item/stock_parts/computer/storage/hard_drive/biomedical_containment
	name = "biomedical containment hard drive"
	desc = "A drive preloaded with Foundation biomedical software: Medical Triage, Quarantine Control and Pathogen Research."
	icon_state = "hdd_advanced"
	max_capacity = 256
	origin_tech = list(TECH_DATA = 3, TECH_BIO = 3)

/obj/item/stock_parts/computer/storage/hard_drive/biomedical_containment/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/scp_triage(src))
	store_file(new/datum/computer_file/program/quarantine_control(src))
	store_file(new/datum/computer_file/program/pathogen_research(src))

/obj/item/stock_parts/computer/storage/hard_drive/anomaly_research
	name = "anomaly research hard drive"
	desc = "A drive preloaded with Foundation anomaly-research software: Telescience, Signal Interception, and SCP Observation."
	icon_state = "hdd_super"
	max_capacity = 512
	origin_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)

/obj/item/stock_parts/computer/storage/hard_drive/anomaly_research/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/telescience(src))
	store_file(new/datum/computer_file/program/signal_interception(src))
	store_file(new/datum/computer_file/program/scp_observation(src))

/obj/item/stock_parts/computer/storage/hard_drive/logistics_network
	name = "logistics network hard drive"
	desc = "A drive preloaded with Foundation logistics software: Supply Contracts and the Trading Post board."
	icon_state = "hdd_advanced"
	max_capacity = 256
	origin_tech = list(TECH_DATA = 3, TECH_ENGINEERING = 2)

/obj/item/stock_parts/computer/storage/hard_drive/logistics_network/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/supply_contracts(src))
	store_file(new/datum/computer_file/program/trading_post(src))


/datum/disease/advance/bsl4
	name = "BSL-4 Contagion"
	desc = "A biohazardous, highly transmissible anomalous pathogen."
	form = "Advance Disease"
	agent = "anomalous pathogens"
	max_stages = 5
	infectivity = 85
	mutable = FALSE
	pathogen_class = PATHOGEN_ANOMALOUS

/datum/disease/advance/bsl4/New()
	name = "BSL-4 Contagion"
	symptoms += new /datum/symptom/fever
	symptoms += new /datum/symptom/cough
	symptoms += new /datum/symptom/hemorrhage
	symptoms += new /datum/symptom/flesh_eating
	symptoms += new /datum/symptom/vomit
	..()
	SetSpread(DISEASE_SPREAD_AIRBORNE)
	severity = DISEASE_SEVERITY_BIOHAZARD
	max_stages = 5

/datum/contagion_tracker
	var/list/quarantine_zones = list()

var/global/datum/contagion_tracker/contagion_tracker = new

/datum/contagion_tracker/proc/declare_quarantine(area/target_area, reason)
	if(!target_area)
		return
	for(var/list/zone in quarantine_zones)
		if(zone["area"] == target_area)
			return
	quarantine_zones += list(list(
		"area" = target_area,
		"reason" = reason,
		"declared_time" = world.time
	))
	priority_announcement.Announce("QUARANTINE DECLARED: [target_area.name] has been placed under quarantine. Reason: [reason]. All personnel must evacuate immediately.", "QUARANTINE")

/datum/contagion_tracker/proc/lift_quarantine(area/target_area)
	if(!target_area)
		return
	for(var/i = length(quarantine_zones); i >= 1; i--)
		var/list/zone = quarantine_zones[i]
		if(zone["area"] == target_area)
			quarantine_zones.Cut(i, i + 1)
			priority_announcement.Announce("QUARANTINE LIFTED: [target_area.name] is no longer under quarantine.", "QUARANTINE LIFTED")
			return

/datum/contagion_tracker/proc/is_quarantined(area/target_area)
	for(var/list/zone in quarantine_zones)
		if(zone["area"] == target_area)
			return TRUE
	return FALSE

/datum/contagion_tracker/proc/get_contagion_report()
	var/list/report = list()
	var/list/contagions = list()
	var/count = 0
	for(var/datum/disease/advance/bsl4/D in SSdisease.active_diseases)
		if(QDELETED(D))
			continue
		count++
		var/mob/carrier = D.affected_mob
		contagions += list(list(
			"carrier_name" = carrier ? carrier.name : "Unknown",
			"carrier_ckey" = carrier ? carrier.ckey : null,
			"stage" = D.stage,
			"max_stages" = D.max_stages,
			"spread" = D.spread_text,
		))
	report["total_active"] = count
	report["quarantine_zones"] = length(quarantine_zones)
	report["contagions"] = contagions
	return report

/proc/scp_has_bsl4(mob/living/carbon/H)
	if(!iscarbon(H))
		return null
	for(var/datum/disease/D in H.diseases)
		if(istype(D, /datum/disease/advance/bsl4))
			return D
	return null

/obj/item/scp_medical_scanner
	name = "SCP medical scanner"
	desc = "An advanced scanner capable of detecting anomalous diseases, pestilence, and contagion risk."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL

/obj/item/scp_medical_scanner/attack_self(mob/user)
	if(ishuman(user))
		show_extended_readout(user, user)

/obj/item/scp_medical_scanner/attack(mob/living/M, mob/living/user)
	if(ishuman(M))
		show_extended_readout(M, user)

/obj/item/scp_medical_scanner/proc/show_extended_readout(mob/living/carbon/human/H, mob/user)
	if(!istype(H))
		return
	var/list/readout = list()
	readout += SPAN_NOTICE("<b>SCP Medical Scanner Report - [H.name]</b>")
	readout += SPAN_NOTICE("Health: [round(H.health / H.maxHealth * 100)]%")
	var/datum/disease/D = scp_has_bsl4(H)
	if(D)
		readout += SPAN_DANGER("BSL-4 CONTAGION: [D.name] - Stage [D.stage]/[D.max_stages] ([D.spread_text])")
	else
		readout += SPAN_NOTICE("BSL-4 Contagion: Not detected.")
	var/quarantine_status = "CLEAR"
	if(contagion_tracker && contagion_tracker.is_quarantined(get_area(H)))
		quarantine_status = "QUARANTINED"
	readout += SPAN_NOTICE("Area Quarantine Status: [quarantine_status]")
	for(var/line in readout)
		to_chat(user, line)

/obj/item/biohazard_scanner
	name = "biohazard scanner"
	desc = "A handheld scanner for detecting BSL-4 level contagions in personnel."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL
	var/last_scan = 0
	var/scan_cooldown = 50

/obj/item/biohazard_scanner/attack(mob/living/target, mob/living/user)
	if(!ishuman(target))
		return
	if(world.time < last_scan + scan_cooldown)
		to_chat(user, SPAN_WARNING("Scanner is recharging."))
		return
	last_scan = world.time
	var/mob/living/carbon/human/H = target
	var/datum/disease/D = scp_has_bsl4(H)
	if(D)
		to_chat(user, SPAN_WARNING("BSL-4 CONTAGION DETECTED: [D.name] - Stage [D.stage]/[D.max_stages] - [D.spread_text]"))
		playsound(src, 'sounds/machines/twobeep.ogg', 50, TRUE)
	else
		to_chat(user, SPAN_NOTICE("No BSL-4 contagions detected in [H.name]."))
		playsound(src, 'sounds/machines/ping.ogg', 50, TRUE)

/proc/scp_bsl4_masked(mob/living/L)
	if(!iscarbon(L))
		return FALSE
	var/mob/living/carbon/C = L
	return istype(C.wear_mask, /obj/item/clothing/mask/gas)

/obj/item/biohazard_sample
	name = "biohazard sample"
	desc = "A sealed container holding a BSL-4 pathogen sample. Handle with extreme caution."
	w_class = ITEM_SIZE_TINY
	var/contagion_name = "Unknown Pathogen"
	var/virulence = 5

/obj/item/biohazard_sample/attack_self(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(scp_bsl4_masked(H))
		to_chat(H, SPAN_NOTICE("Your mask protects you from the sample exposure."))
		return
	to_chat(H, SPAN_WARNING("The sample container cracks open! Pathogen exposure!"))
	var/datum/disease/advance/bsl4/D = new /datum/disease/advance/bsl4()
	D.name = contagion_name
	D.max_stages = virulence
	H.ForceContractDisease(D)
	qdel(src)

/obj/machinery/decon_shower
	name = "Decontamination Shower"
	desc = "An emergency decontamination shower. Activates automatically when a BSL-4 contagion is detected."
	density = FALSE
	anchored = TRUE
	var/active = FALSE
	var/decon_strength = 2
	var/cooldown = 0
	var/cooldown_time = 30 SECONDS
	var/detection_range = 2

/obj/machinery/decon_shower/Initialize()
	. = ..()
	START_PROCESSING(SSprocessing, src)

/obj/machinery/decon_shower/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/machinery/decon_shower/Process()
	if(active || world.time < cooldown)
		return
	for(var/mob/living/carbon/human/H in range(detection_range, src))
		if(H.stat == DEAD)
			continue
		var/datum/disease/D = scp_has_bsl4(H)
		if(D && D.stage >= 3)
			activate_decon()
			break

/obj/machinery/decon_shower/proc/activate_decon()
	if(active)
		return
	active = TRUE
	cooldown = world.time + cooldown_time
	visible_message(SPAN_WARNING("[src] activates! Decontamination in progress!"))
	for(var/mob/living/carbon/human/H in range(detection_range, src))
		var/datum/disease/D = scp_has_bsl4(H)
		if(D && D.decontamination_resistance() < 100 && prob(decon_strength * 20))
			D.Cure()
			to_chat(H, SPAN_NOTICE("The decontamination shower purges the contagion from your system!"))
		apply_damage_type(H, 1, DAMAGE_ABSTRACT_TOXIC)
		H.bodytemperature = max(0, H.bodytemperature - 15)
	for(var/turf/T in range(detection_range, src))
		clear_pathogen_contamination(T)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/decon_shower, deactivate_decon)), 50, TIMER_UNIQUE | TIMER_OVERRIDE)

/obj/machinery/decon_shower/proc/deactivate_decon()
	active = FALSE

/obj/machinery/decon_shower/attack_hand(mob/user)
	. = ..()
	if(active)
		to_chat(user, SPAN_WARNING("[src] is already active!"))
		return
	if(world.time < cooldown)
		to_chat(user, SPAN_WARNING("[src] is recharging."))
		return
	activate_decon()

/obj/machinery/autoclave
	name = "Autoclave Sterilizer"
	desc = "A high-pressure steam sterilizer. Insert contaminated items for decontamination."
	density = TRUE
	anchored = TRUE
	var/processing = FALSE
	var/process_time = 200
	var/list/stored_items = list()

/obj/machinery/autoclave/attackby(obj/item/I, mob/user)
	if(processing)
		to_chat(user, SPAN_WARNING("[src] is currently processing."))
		return
	I.forceMove(src)
	stored_items += I
	to_chat(user, SPAN_NOTICE("You insert [I] into [src]."))

/obj/machinery/autoclave/attack_hand(mob/user)
	. = ..()
	if(processing)
		to_chat(user, SPAN_WARNING("[src] is currently processing. Wait for it to finish."))
		return
	if(!length(stored_items))
		to_chat(user, SPAN_NOTICE("[src] is empty."))
		return
	processing = TRUE
	visible_message(SPAN_NOTICE("[src] begins sterilization cycle."))
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/autoclave, finish_sterilization)), process_time, TIMER_UNIQUE | TIMER_OVERRIDE)

/obj/machinery/autoclave/proc/finish_sterilization()
	processing = FALSE
	for(var/obj/item/I in stored_items)
		I.forceMove(get_turf(src))
	stored_items.Cut()
	visible_message(SPAN_NOTICE("[src] finishes sterilization. Items are decontaminated."))


/datum/computer_file/program/quarantine_control
	filename = "quarantine_control"
	filedesc = "Quarantine Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "List active infections from the disease subsystem, administer cures, and declare or lift area quarantines."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_MEDICAL
	tgui_id = "QuarantineControl"

/datum/computer_file/program/quarantine_control/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/infections = list()
	for(var/datum/disease/D in SSdisease.active_diseases)
		if(QDELETED(D))
			continue
		var/mob/carrier = D.affected_mob
		infections += list(list(
			"ref" = "\ref[D]",
			"name" = carrier ? carrier.name : "Unknown",
			"ckey" = carrier ? carrier.ckey : null,
			"pathogen_class" = D.pathogen_class,
			"phase" = D.get_phase_name(),
			"stage" = D.stage,
			"max_stages" = D.max_stages,
		))
	data["infections"] = infections
	data["total"] = length(infections)
	var/list/zones = list()
	if(contagion_tracker)
		for(var/list/zone in contagion_tracker.quarantine_zones)
			var/area/A = zone["area"]
			zones += list(list("name" = A ? A.name : "Unknown Area", "reason" = zone["reason"]))
	data["quarantine_zones"] = zones
	var/area/my_area
	if(ishuman(user))
		my_area = get_area(user)
	data["here_name"] = my_area ? my_area.name : "Unknown"
	data["here_quarantined"] = (my_area && contagion_tracker) ? contagion_tracker.is_quarantined(my_area) : FALSE
	return data

/datum/computer_file/program/quarantine_control/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_MEDICAL in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Medical access."))
		return TRUE
	if(!contagion_tracker)
		return TRUE
	switch(action)
		if("cure")
			var/datum/disease/D = locate(params["ref"])
			if(istype(D) && D.affected_mob)
				D.Cure()
				. = TRUE
		if("declare")
			var/area/A = get_area(H)
			if(A)
				contagion_tracker.declare_quarantine(A, "Medical quarantine")
				. = TRUE
		if("lift")
			var/area/A = get_area(H)
			if(A)
				contagion_tracker.lift_quarantine(A)
				. = TRUE
		if("purge_all")
			for(var/datum/disease/D in SSdisease.active_diseases)
				if(!QDELETED(D) && D.affected_mob)
					D.Cure()
			. = TRUE
	return TRUE


/datum/computer_file/program/pathogen_research
	filename = "pathogen_research"
	filedesc = "Pathogen Research"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Analyze active infections from the disease subsystem and publish the identified therapy to the facility."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_MEDICAL
	tgui_id = "PathogenResearch"

/datum/computer_file/program/pathogen_research/proc/cure_names(datum/disease/D)
	var/list/names = list()
	for(var/ctype in D.cures)
		var/datum/reagent/R = new ctype()
		names += R.name
		qdel(R)
	return names

/datum/computer_file/program/pathogen_research/proc/therapy_names(datum/disease/D)
	var/list/names = cure_names(D)
	if(!length(names))
		names = list(D.get_treatment_text())
	return names

/datum/computer_file/program/pathogen_research/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/diseases = list()
	for(var/datum/disease/D in SSdisease.active_diseases)
		if(QDELETED(D))
			continue
		var/mob/carrier = D.affected_mob
		diseases += list(list(
			"ref" = "\ref[D]",
			"name" = D.name,
			"pathogen_class" = D.pathogen_class,
			"phase" = D.get_phase_name(),
			"stage" = D.stage,
			"max_stages" = D.max_stages,
			"carrier" = carrier ? carrier.name : "Unknown",
			"cures" = therapy_names(D),
		))
	data["diseases"] = diseases
	data["total"] = length(diseases)
	return data

/datum/computer_file/program/pathogen_research/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_MEDICAL in id_card.access) || (ACCESS_SCIENCE_LVL1 in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Medical or Science access."))
		return TRUE
	switch(action)
		if("publish")
			var/datum/disease/D = locate(params["ref"])
			if(!istype(D) || QDELETED(D))
				return TRUE
			var/list/names = therapy_names(D)
			if(!length(names))
				to_chat(H, SPAN_WARNING("No therapy identified for this pathogen."))
				return TRUE
			var/cure_text = jointext(names, ", ")
			priority_announcement.Announce("PATHOGEN RESEARCH: [D.name] ([D.pathogen_class]) identified. Recommended therapy: [cure_text]. Medical personnel synthesize and administer immediately.", "PATHOGEN RESEARCH")
			log_game("[key_name(H)] published the therapy for [D.name]: [cure_text].")
			. = TRUE
	return TRUE
