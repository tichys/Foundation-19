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
