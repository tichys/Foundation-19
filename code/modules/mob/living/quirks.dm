/mob/living
	var/list/quirks = list()

/mob/living/proc/add_quirk(datum/quirk/quirktype, client/override_client)
	if(has_quirk(quirktype))
		return FALSE
	var/qname = initial(quirktype.name)
	if(!SSquirks || !SSquirks.quirks[qname])
		return FALSE

	var/datum/quirk/quirk = new quirktype()
	if(quirk.add_to_holder(new_holder = src, client_source = override_client))
		return TRUE
	return FALSE

/mob/living/proc/remove_quirk(quirktype)
	for(var/datum/quirk/quirk in quirks)
		if(quirk.type == quirktype)
			qdel(quirk)
			return TRUE
	return FALSE

/mob/living/proc/has_quirk(quirktype)
	for(var/datum/quirk/quirk in quirks)
		if(quirk.type == quirktype)
			return TRUE
	return FALSE
