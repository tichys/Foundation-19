/obj/machinery/telepad
	name = "telescience telepad"
	desc = "A calibration pad used to teleport objects to remote coordinates."
	density = FALSE
	anchored = TRUE
	var/cooldown = 0
	var/cooldown_time = 10 SECONDS

/datum/computer_file/program/telescience
	filename = "telescience"
	filedesc = "Telescience Control"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Calibrate a nearby telescience telepad and send everything on it to entered coordinates."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_SCIENCE_LVL1
	tgui_id = "Telescience"

	var/dest_x = 0
	var/dest_y = 0
	var/dest_z = 1
	var/has_dest = FALSE

/datum/computer_file/program/telescience/proc/find_pad(mob/user)
	var/obj/machinery/telepad/best
	var/best_dist = 5
	for(var/obj/machinery/telepad/P in SSmachines.machinery)
		if(QDELETED(P))
			continue
		var/d = get_dist(P, user)
		if(d < best_dist)
			best_dist = d
			best = P
	return best

/datum/computer_file/program/telescience/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/obj/machinery/telepad/pad = ishuman(user) ? find_pad(user) : null
	data["has_pad"] = !!pad
	data["pad_ready"] = pad ? (world.time >= pad.cooldown) : FALSE
	data["has_dest"] = has_dest
	data["destination"] = has_dest ? "[dest_x], [dest_y], [dest_z]" : "Unset"
	return data

/datum/computer_file/program/telescience/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SCIENCE_LVL1 in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Science access."))
		return TRUE
	switch(action)
		if("set_destination")
			var/new_x = input(H, "X coordinate:", "Telescience", dest_x || H.x) as num|null
			if(isnull(new_x))
				return TRUE
			var/new_y = input(H, "Y coordinate:", "Telescience", dest_y || H.y) as num|null
			if(isnull(new_y))
				return TRUE
			var/new_z = input(H, "Z level:", "Telescience", dest_z) as num|null
			if(isnull(new_z))
				return TRUE
			dest_x = new_x
			dest_y = new_y
			dest_z = new_z
			has_dest = TRUE
			to_chat(H, SPAN_NOTICE("Telescience destination set to [dest_x], [dest_y], [dest_z]."))
			. = TRUE
		if("teleport")
			if(!has_dest)
				to_chat(H, SPAN_WARNING("Set a destination first."))
				return TRUE
			var/turf/dest = locate(dest_x, dest_y, dest_z)
			if(!istype(dest))
				to_chat(H, SPAN_WARNING("Invalid destination coordinates."))
				return TRUE
			var/obj/machinery/telepad/pad = find_pad(H)
			if(!pad)
				to_chat(H, SPAN_WARNING("No telescience telepad within range."))
				return TRUE
			if(world.time < pad.cooldown)
				to_chat(H, SPAN_WARNING("The telepad is still recharging."))
				return TRUE
			pad.cooldown = world.time + pad.cooldown_time
			var/count = 0
			for(var/atom/movable/A in range(1, pad))
				if(A == pad)
					continue
				if(do_teleport(A, dest))
					count++
			to_chat(H, SPAN_NOTICE("Telescience shift complete - [count] object(s) sent to [dest_x], [dest_y], [dest_z]."))
			. = TRUE
	return TRUE
