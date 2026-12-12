PROCESSING_SUBSYSTEM_DEF(quirks)
	name = "Quirks"
	init_order = SS_INIT_CHAR_SETUP
	flags = SS_BACKGROUND
	runlevels = RUNLEVELS_DEFAULT
	wait = 1 SECONDS

	var/list/quirks = list()
	var/list/sorted_quirks

	var/list/quirk_blacklist = list()
	var/list/quirk_exclusivity_groups = list(
		list(/datum/quirk/sturdy, /datum/quirk/frail),
		list(/datum/quirk/sturdy, /datum/quirk/fragile_bones),
		list(/datum/quirk/sturdy, /datum/quirk/glass_jaw),
		list(/datum/quirk/sturdy, /datum/quirk/anemic),
		list(/datum/quirk/iron_will, /datum/quirk/faint_of_heart),
		list(/datum/quirk/desensitized, /datum/quirk/insane),
		list(/datum/quirk/desensitized, /datum/quirk/faint_of_heart),
		list(/datum/quirk/desensitized, /datum/quirk/phobic),
		list(/datum/quirk/cleansing, /datum/quirk/sickly),
		list(/datum/quirk/prodigy, /datum/quirk/slow_learner),
		list(/datum/quirk/skilled_hands, /datum/quirk/all_thumbs),
		list(/datum/quirk/pacifist, /datum/quirk/iron_fist),
		list(/datum/quirk/deafness, /datum/quirk/tinnitus),
	)

/datum/controller/subsystem/processing/quirks/Initialize(timeofday)
	get_quirks()
	return ..()

/datum/controller/subsystem/processing/quirks/proc/get_quirks()
	RETURN_TYPE(/list)
	if(!quirks.len)
		SetupQuirks()
	return quirks

/datum/controller/subsystem/processing/quirks/proc/SetupQuirks()
	for(var/datum/quirk/quirk_type as anything in subtypesof(/datum/quirk))
		if(quirk_type.abstract_type == quirk_type)
			continue
		quirks[initial(quirk_type.name)] = quirk_type

	sortTim(quirks, GLOBAL_PROC_REF(cmp_text_asc))

	sorted_quirks = sort_list(quirks, GLOBAL_PROC_REF(cmp_quirk_asc))

/datum/controller/subsystem/processing/quirks/proc/AssignQuirks(mob/living/user, client/applied_client)
	if(!applied_client?.prefs)
		return
	var/list/client_quirks = applied_client.prefs.quirks
	for(var/quirk_name in client_quirks)
		var/datum/quirk/Q = quirks[quirk_name]
		if(Q)
			user.add_quirk(Q, applied_client)
		else
			crash_with("Invalid quirk \"[quirk_name]\" in client [applied_client.ckey] preferences")

/datum/controller/subsystem/processing/quirks/proc/quirks_incompatible(datum/quirk/first, datum/quirk/second)
	if(!first || !second)
		return FALSE
	if((second.type in first.incompatible_quirks) || (first.type in second.incompatible_quirks))
		return TRUE
	for(var/list/group in quirk_exclusivity_groups)
		if((first.type in group) && (second.type in group))
			return TRUE
	return FALSE

/datum/controller/subsystem/processing/quirks/proc/filter_invalid_quirks(list/quirks)
	var/list/new_quirks = list()
	var/list/all_quirks = get_quirks()

	for(var/quirk_name in quirks)
		var/datum/quirk/quirk = all_quirks[quirk_name]
		if(isnull(quirk))
			continue

		var/blacklisted = FALSE
		for(var/list/blacklist as anything in quirk_blacklist)
			if(!(quirk in blacklist))
				continue
			for(var/other_quirk in blacklist)
				if(other_quirk in new_quirks)
					blacklisted = TRUE
					break
			if(blacklisted)
				break

		if(blacklisted)
			continue

		new_quirks += quirk_name

	var/list/final_quirks = list()
	for(var/quirk_name in new_quirks)
		var/datum/quirk/quirk = all_quirks[quirk_name]
		if(isnull(quirk))
			continue
		var/conflict = FALSE
		for(var/other_name in final_quirks)
			var/datum/quirk/other = all_quirks[other_name]
			if(isnull(other))
				continue
			if(quirks_incompatible(quirk, other))
				conflict = TRUE
				break
		if(!conflict)
			final_quirks += quirk_name
	return final_quirks

/datum/controller/subsystem/processing/quirks/proc/quirk_type_points(datum/quirk/quirk_type)
	var/qp = quirk_type.quirk_points
	if(!isnull(qp))
		return qp
	switch(quirk_type.quirk_genre)
		if(QUIRK_GENRE_BOON)
			return -QUIRK_DEFAULT_POINTS
		if(QUIRK_GENRE_BANE)
			return QUIRK_DEFAULT_POINTS
	return 0

/datum/controller/subsystem/processing/quirks/proc/get_point_totals(list/selected)
	var/spent = 0
	var/granted = 0
	for(var/qname in selected)
		var/quirk_type = quirks[qname]
		if(!quirk_type)
			continue
		var/pts = quirk_type_points(quirk_type)
		if(pts < 0)
			spent += -pts
		else
			granted += pts
	return list(
		"spent" = spent,
		"granted" = granted,
		"available" = granted + QUIRK_POINT_BUDGET,
		"remaining" = granted + QUIRK_POINT_BUDGET - spent,
	)