/datum/station_trait/slow_shuttle
	name = "Supply Route Delays"
	trait_type = STATION_TRAIT_NEGATIVE
	weight = 2
	show_in_report = TRUE
	report_message = "A Foundation supply convoy has been delayed in transit; deliveries will take longer this shift."
	blacklist = list(/datum/station_trait/quick_shuttle)
	can_revert = TRUE

/datum/station_trait/slow_shuttle/on_round_start()
	SSsupply.movetime = 1500

/datum/station_trait/slow_shuttle/revert()
	SSsupply.movetime = 1200 // Default supply shuttle travel time.

/datum/station_trait/disabled_lighting
	name = "Electrical Grid Instability"
	trait_type = STATION_TRAIT_NEGATIVE
	weight = 3
	show_in_report = TRUE
	report_message = "A recent power surge has left several light fixtures in need of replacement."

/datum/station_trait/disabled_lighting/on_round_start()
	for(var/obj/machinery/power/apc/C in SSmachines.machinery)
		if(!C.is_critical && (C.z in GLOB.using_map.station_levels))
			C.overload_lighting(10) // Every tenth light
