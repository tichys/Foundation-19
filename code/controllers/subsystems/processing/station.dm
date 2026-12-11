PROCESSING_SUBSYSTEM_DEF(station)
	name = "Station"
	init_order = SS_INIT_STATION
	flags = SS_BACKGROUND
	runlevels = RUNLEVEL_GAME
	wait = 5 SECONDS

	///A list of currently active station traits
	var/list/station_traits = list()
	///Assoc list of trait type || assoc list of traits with weighted value. Used for picking traits from a specific category.
	var/list/selectable_traits_by_types = alist(STATION_TRAIT_POSITIVE = list(), STATION_TRAIT_NEUTRAL = list(), STATION_TRAIT_NEGATIVE = list())

/datum/controller/subsystem/processing/station/Initialize()

	// We don't need station traits if doing unit tests.
	#ifndef UNIT_TEST
	SetupTraits()
	#endif

	return ..()

///Rolls for the amount of traits and adds them to the traits list
/datum/controller/subsystem/processing/station/proc/SetupTraits()
	station_traits = list() // In case of re-rolls to avoid 999 traits
	for(var/i in subtypesof(/datum/station_trait))
		var/datum/station_trait/trait_typepath = i
		selectable_traits_by_types[initial(trait_typepath.trait_type)][trait_typepath] = initial(trait_typepath.weight)

	var/positive_trait_count = pick(14;0, 5;1, 1;2)
	var/neutral_trait_count = pick(12;0, 6;1, 2;2)
	var/negative_trait_count = pick(14;0, 5;1, 1;2)

	pick_traits(STATION_TRAIT_POSITIVE, positive_trait_count)
	pick_traits(STATION_TRAIT_NEUTRAL, neutral_trait_count)
	pick_traits(STATION_TRAIT_NEGATIVE, negative_trait_count)

	// Announce the round's reportable traits once the round actually starts.
	if(SSticker)
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(announce_traits_report)))

///Print the "centcom report" lines for traits that opted into show_in_report.
/datum/controller/subsystem/processing/station/proc/announce_traits_report()
	var/list/lines = list()
	for(var/datum/station_trait/T in station_traits)
		if(!T.show_in_report)
			continue
		lines += T.get_report()
	if(!length(lines))
		return
	to_world("<br><span class='notice'><b>Station Report</b></span>")
	for(var/line in lines)
		to_world(SPAN_NOTICE(line))
	to_world("<br>")

///Picks traits of a specific category (e.g. bad or good) and a specified amount, then initializes them and adds them to the list of traits.
/datum/controller/subsystem/processing/station/proc/pick_traits(trait_type, amount)
	if(!amount)
		return
	for(var/iterator in 1 to amount)
		var/datum/station_trait/picked_trait = pickweight(selectable_traits_by_types[trait_type]) //Rolls from the table for the specific trait type
		if(!picked_trait) // Empty!
			break
		selectable_traits_by_types[trait_type] -= picked_trait // No duplicates
		picked_trait = new picked_trait()
		station_traits += picked_trait
		if(!picked_trait.blacklist)
			continue
		for(var/i in picked_trait.blacklist)
			var/datum/station_trait/trait_to_remove = i
			selectable_traits_by_types[initial(trait_to_remove.trait_type)] -= trait_to_remove
