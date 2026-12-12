GLOBAL_DATUM_INIT(goi_manager, /datum/goi_manager, new)

/datum/goi_manager
	var/relations = list(
		FACTION_GOC = -50,
		FACTION_CHAOS_INSURGENCY = -60,
		FACTION_SERPENT_HAND = -50,
		FACTION_UIU = -45,
	)

/datum/goi_manager/proc/get_relation(group)
	return relations[group] || 0

/datum/goi_manager/proc/adjust_relation(group, amount)
	if(!group || !amount)
		return get_relation(group)
	relations[group] = clamp(get_relation(group) + amount, -100, 100)
	log_game("GOI relations: [group] now [relations[group]].")
	return relations[group]

/datum/goi_manager/proc/is_hostile(group)
	return get_relation(group) <= -40

/datum/goi_manager/proc/get_hostile_groups()
	var/list/out = list()
	for(var/group in relations)
		if(is_hostile(group))
			out += group
	return out

/datum/goi_manager/proc/pick_hostile_group()
	var/list/hostile = get_hostile_groups()
	return length(hostile) ? pick(hostile) : null

/client/verb/goi_adjust_relations()
	set name = "GOI: Adjust Relations"
	set category = "Admin"
	set desc = "Adjust Foundation relations with a Group of Interest."

	if(!check_rights(R_ADMIN))
		return
	var/list/options = list()
	for(var/group in GLOB.goi_manager.relations)
		options["[group] (current [GLOB.goi_manager.get_relation(group)])"] = group
	var/choice = input(usr, "Group of Interest:", "GOI Relations") as null|anything in options
	if(!choice)
		return
	var/group = options[choice]
	var/amount = input(usr, "Change by (negative = more hostile):", "GOI Relations", 0) as null|num
	if(isnull(amount))
		return
	var/new_value = GLOB.goi_manager.adjust_relation(group, round(amount))
	to_chat(usr, SPAN_NOTICE("[group] relations are now [new_value]."))

/client/verb/goi_force_interference()
	set name = "GOI: Force Interference"
	set category = "Admin"
	set desc = "Trigger a GOI sabotage event against site containment."

	if(!check_rights(R_ADMIN))
		return
	var/datum/foundation_event/goi_sabotage/event = null
	for(var/datum/foundation_event/candidate in SSfoundation_events.available_events)
		if(istype(candidate, /datum/foundation_event/goi_sabotage))
			event = candidate
			break
	if(!event)
		to_chat(usr, SPAN_WARNING("GOI interference event unavailable."))
		return
	SSfoundation_events.start_event(event)
	to_chat(usr, SPAN_NOTICE("Triggered GOI interference event."))
