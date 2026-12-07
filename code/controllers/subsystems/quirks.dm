PROCESSING_SUBSYSTEM_DEF(quirks)
	name = "Quirks"
	init_order = SS_INIT_CHAR_SETUP
	flags = SS_BACKGROUND
	runlevels = RUNLEVELS_DEFAULT
	wait = 1 SECONDS

	var/list/quirks = list()
	var/list/sorted_quirks

	var/list/quirk_blacklist = list()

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

	if(new_quirks.len == quirks.len)
		return quirks

	return new_quirks
