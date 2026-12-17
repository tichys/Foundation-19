GLOBAL_LIST_EMPTY(health_scanners)

/obj/machinery/health_scanner
	name = "health scanner"
	desc = "An in-floor health scanner that sends its data to connected status screens."
	icon = 'icons/obj/health_scanner.dmi'
	icon_state = "health_active"
	anchored = TRUE
	density = FALSE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = TRUE

	var/id = "1"
	var/partner_range = 3
	var/find_in_range = TRUE

/obj/machinery/health_scanner/Initialize()
	. = ..()
	GLOB.health_scanners += src
	addtimer(CALLBACK(src, PROC_REF(find_partners), find_in_range), 0.5 SECONDS)

/obj/machinery/health_scanner/Destroy()
	GLOB.health_scanners -= src
	. = ..()

/obj/machinery/health_scanner/proc/find_partners(in_range)
	return

/obj/machinery/health_scanner/proc/reset_partners()
	return

/obj/machinery/health_scanner/proc/set_id(new_id)
	id = new_id
	reset_partners()
	find_partners(find_in_range)

/obj/machinery/health_scanner/attackby(obj/item/W, mob/user)
	if(isMultitool(W))
		var/new_id = tgui_input_text(user, "Please enter new ID", name, id, 32)
		if(isnull(new_id) || new_id == id || !user.Adjacent(src))
			return TRUE
		set_id(new_id)
		to_chat(user, SPAN_NOTICE("You change \the [src]'s ID to \"[id]\"."))
		return TRUE
	return ..()

/obj/machinery/health_scanner/wall
	name = "health status screen"
	desc = "A screen that shows health information received from connected floor scanners."
	icon = 'icons/obj/stationobjs.dmi'
	icon_state = "telescreen"
	var/list/partners = list()
	var/examine_range = 1
	var/crit_alert_active = FALSE

/obj/machinery/health_scanner/wall/reset_partners()
	partners.Cut()

/obj/machinery/health_scanner/wall/find_partners(in_range)
	if(in_range)
		for(var/obj/machinery/health_scanner/floor/F in orange(partner_range, src))
			add_partner(F)
	else
		for(var/obj/machinery/health_scanner/floor/F in GLOB.health_scanners)
			if(F.id == id)
				add_partner(F)

/obj/machinery/health_scanner/wall/proc/add_partner(obj/machinery/health_scanner/floor/F)
	partners |= F

/obj/machinery/health_scanner/wall/on_update_icon()
	icon_state = crit_alert_active ? "telescreenb" : "telescreen"

/obj/machinery/health_scanner/wall/proc/notify_crit(mob/living/carbon/human/H, area/location)
	crit_alert_active = TRUE
	update_icon()
	visible_message(SPAN_DANGER("\The [src] flashes a critical alert for [H] in [location ? location.name : "an unknown location"]!"))
	addtimer(CALLBACK(src, PROC_REF(clear_crit_alert)), 10 SECONDS)

/obj/machinery/health_scanner/wall/proc/clear_crit_alert()
	crit_alert_active = FALSE
	update_icon()

/obj/machinery/health_scanner/wall/proc/get_status_text()
	for(var/obj/machinery/health_scanner/floor/F in partners)
		if(QDELETED(F))
			partners -= F
	if(!length(partners))
		return SPAN_DANGER("ERROR: NO CONNECTED SCANNERS")
	var/data = null
	for(var/obj/machinery/health_scanner/floor/F in partners)
		data += F.scan(ignore_cooldown = TRUE)
	if(data)
		return "[SPAN_NOTICE("It says:")]<br>[data]"
	return SPAN_DANGER("ERROR: NO SUBJECT(S) DETECTED")

/obj/machinery/health_scanner/wall/examine(mob/user, distance)
	. = ..()
	if(distance > examine_range && !issilicon(user))
		. += SPAN_NOTICE("It's too far away to see what it says.")
		return
	. += get_status_text()

/obj/machinery/health_scanner/wall/interface_interact(mob/user)
	to_chat(user, get_status_text())
	return TRUE

/obj/machinery/health_scanner/floor
	var/time_between_scans = 3 SECONDS
	var/last_scan_time = 0
	var/list/partners = list()

/obj/machinery/health_scanner/floor/reset_partners()
	for(var/obj/machinery/health_scanner/wall/W in partners)
		if(!QDELETED(W))
			W.partners -= src
	partners.Cut()

/obj/machinery/health_scanner/floor/find_partners(in_range)
	if(in_range)
		for(var/obj/machinery/health_scanner/wall/W in orange(partner_range, src))
			add_partner(W)
	else
		for(var/obj/machinery/health_scanner/wall/W in GLOB.health_scanners)
			if(W.id == id)
				add_partner(W)

/obj/machinery/health_scanner/floor/proc/add_partner(obj/machinery/health_scanner/wall/W)
	partners |= W
	W.add_partner(src)

/obj/machinery/health_scanner/floor/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("Its ID is set to \"[id]\" and it is connected to [length(partners)] status screen(s).")

/obj/machinery/health_scanner/floor/Crossed(atom/movable/AM)
	..()
	if(ishuman(AM))
		var/mob/living/carbon/human/H = AM
		var/report = scan(alert = TRUE)
		if(report)
			to_chat(H, report)

/obj/machinery/health_scanner/floor/proc/scan(alert = FALSE, ignore_cooldown = FALSE)
	if(!ignore_cooldown && world.time < last_scan_time + time_between_scans)
		return SPAN_DANGER("ERROR: SCANNER ON COOLDOWN")
	if(!ignore_cooldown)
		last_scan_time = world.time
	var/data = null
	var/turf/T = get_turf(src)
	if(!T)
		return data
	for(var/mob/living/carbon/human/H in T)
		data += medical_scan_results(H, FALSE, SKILL_MAX)
		if(alert && H.in_critical_condition())
			crit_alert(H)
	playsound(src, 'sounds/effects/fastbeep.ogg', 30)
	return data

/obj/machinery/health_scanner/floor/proc/crit_alert(mob/living/carbon/human/H)
	var/area/location = get_area(src)
	for(var/obj/machinery/health_scanner/wall/W in partners)
		if(!QDELETED(W))
			W.notify_crit(H, location)
