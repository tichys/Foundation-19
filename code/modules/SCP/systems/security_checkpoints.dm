/proc/scp_collect_contraband(atom/movable/A, list/out)
	for(var/atom/movable/thing in A.contents)
		if(thing.has_contraband() && !istype(thing, /obj/item/storage))
			out += thing
		scp_collect_contraband(thing, out)

/obj/machinery/scp_checkpoint_scanner
	name = "SCP Checkpoint Scanner"
	desc = "A security scanner that detects contraband, unauthorized items, and anomalous objects at zone transitions."
	density = FALSE
	anchored = TRUE

	var/list/contraband_detected = list()
	var/scan_cooldown = 0
	var/scan_cooldown_time = 5 SECONDS
	var/alert_security = TRUE
	var/last_alert_time = 0
	var/alert_cooldown = 30 SECONDS

/obj/machinery/scp_checkpoint_scanner/Crossed(atom/movable/AM)
	. = ..()
	if(ishuman(AM))
		on_crossed(AM)

/obj/machinery/scp_checkpoint_scanner/proc/on_crossed(atom/movable/AM)
	if(world.time < scan_cooldown)
		return
	var/mob/living/carbon/human/H = AM
	scan_cooldown = world.time + scan_cooldown_time
	scan_person(H)

/obj/machinery/scp_checkpoint_scanner/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SECURITY in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Security access to operate checkpoint scanner."))
		return
	if(length(contraband_detected))
		to_chat(H, SPAN_NOTICE("=== Recent Contraband Detections ==="))
		for(var/list/detection in contraband_detected)
			var/det_name = detection["name"]
			var/det_item = detection["item"]
			var/det_time = detection["time"]
			var/det_clock = time2text(det_time, "hh:mm:ss")
			to_chat(H, SPAN_WARNING("[det_name] - [det_item] at [det_clock]"))
	else
		to_chat(H, SPAN_NOTICE("No recent contraband detections."))

/obj/machinery/scp_checkpoint_scanner/proc/scan_person(mob/living/carbon/human/H)
	if(!H || H.stat == DEAD || !H.has_contraband())
		return
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(id_card && (ACCESS_SECURITY in id_card.access))
		return
	var/list/found = list()
	scp_collect_contraband(H, found)
	if(!length(found))
		return
	var/list/names = list()
	for(var/atom/movable/thing in found)
		names += thing.name
	var/found_text = jointext(names, ", ")
	contraband_detected += list(list(
		"name" = H.name,
		"item" = found_text,
		"time" = world.time,
	))
	if(length(contraband_detected) > 20)
		contraband_detected.Cut(1, 2)
	visible_message(SPAN_WARNING("[src] flashes red as it detects contraband on [H]!"))
	to_chat(H, SPAN_DANGER("The checkpoint scanner has detected unauthorized items on your person!"))
	if(alert_security && world.time > last_alert_time + alert_cooldown)
		last_alert_time = world.time
		var/area/A = get_area(src)
		var/contraband_location = A ? A.name : "unknown location"
		for(var/mob/living/carbon/human/sec in GLOB.player_list)
			if(QDELETED(sec) || sec.stat == DEAD || !sec.client)
				continue
			var/obj/item/card/id/sec_id = sec.GetIdCard()
			if(sec_id && (ACCESS_SECURITY in sec_id.access))
				to_chat(sec, SPAN_DANGER("CHECKPOINT ALERT: Contraband detected on [H.name] at [contraband_location]. Items: [found_text]"))

/obj/machinery/scp_checkpoint_gate
	name = "Checkpoint Security Gate"
	desc = "A reinforced gate that controls access between facility zones. Operated by security personnel."
	density = TRUE
	anchored = TRUE
	var/gate_open = FALSE
	var/gate_locked = FALSE
	var/auto_close_time = 15 SECONDS

/obj/machinery/scp_checkpoint_gate/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SECURITY in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Security access to operate the checkpoint gate."))
		return
	if(gate_locked)
		to_chat(H, SPAN_WARNING("Gate is locked during lockdown."))
		return
	toggle_gate(H)

/obj/machinery/scp_checkpoint_gate/proc/toggle_gate(mob/user)
	gate_open = !gate_open
	if(gate_open)
		density = FALSE
		visible_message(SPAN_NOTICE("[src] opens."))
		addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/scp_checkpoint_gate, auto_close)), auto_close_time, TIMER_UNIQUE | TIMER_OVERRIDE)
	else
		density = TRUE
		visible_message(SPAN_NOTICE("[src] closes."))

/obj/machinery/scp_checkpoint_gate/proc/auto_close()
	if(gate_open)
		gate_open = FALSE
		density = TRUE

/obj/machinery/scp_checkpoint_gate/proc/lock_gate()
	gate_locked = TRUE
	if(gate_open)
		gate_open = FALSE
		density = TRUE

/obj/machinery/scp_checkpoint_gate/proc/unlock_gate()
	gate_locked = FALSE

/obj/machinery/scp_search_terminal
	name = "Checkpoint Search Program"
	desc = "A program for initiating formal search procedures on personnel passing through checkpoints."
	density = TRUE
	anchored = TRUE

	var/search_in_progress = FALSE
	var/mob/living/carbon/human/search_target
	var/search_progress = 0
	var/mob/searcher

/obj/machinery/scp_search_terminal/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SECURITY in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Security access to perform searches."))
		return
	if(search_in_progress)
		to_chat(H, SPAN_NOTICE("Search in progress: [search_progress]% complete."))
		return
	var/list/nearby_targets = list()
	for(var/mob/living/carbon/human/target in view(2, H))
		if(target != H && target.stat != DEAD)
			nearby_targets += target
	if(!length(nearby_targets))
		to_chat(H, SPAN_WARNING("No one nearby to search."))
		return
	var/mob/living/carbon/human/target = input(H, "Select person to search:", "Search Procedure") as null|anything in nearby_targets
	if(!target)
		return
	initiate_search(H, target)

/obj/machinery/scp_search_terminal/proc/initiate_search(mob/user, mob/living/carbon/human/target)
	search_in_progress = TRUE
	search_target = target
	search_progress = 0
	searcher = user
	to_chat(user, SPAN_NOTICE("You begin searching [target]..."))
	to_chat(target, SPAN_WARNING("[user] is performing a search on you. Stand still."))
	tick_search()

/obj/machinery/scp_search_terminal/proc/tick_search()
	if(!search_target || !searcher || QDELETED(search_target) || QDELETED(searcher))
		search_in_progress = FALSE
		return
	if(get_dist(searcher, search_target) > 2)
		to_chat(searcher, SPAN_WARNING("Search target moved out of range."))
		search_in_progress = FALSE
		return
	search_progress += 10
	if(search_progress >= 100)
		complete_search(searcher, search_target)
		return
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/scp_search_terminal, tick_search)), 5)

/obj/machinery/scp_search_terminal/proc/complete_search(mob/searcher, mob/living/carbon/human/target)
	search_in_progress = FALSE
	src.searcher = null
	var/list/contraband_found = list()
	scp_collect_contraband(target, contraband_found)
	to_chat(searcher, SPAN_NOTICE("=== Search Results: [target.name] ==="))
	if(length(contraband_found))
		to_chat(searcher, SPAN_DANGER("CONTRABAND FOUND:"))
		for(var/atom/movable/thing in contraband_found)
			to_chat(searcher, SPAN_DANGER("- [thing.name] ([thing.type])"))
			thing.forceMove(get_turf(target))
	else
		to_chat(searcher, SPAN_NOTICE("No contraband detected. Subject is clear."))
	to_chat(target, SPAN_NOTICE("Search complete. [length(contraband_found) ? "Contraband has been confiscated." : "You have been cleared."]"))
