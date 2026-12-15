/datum/station_trait/exploration_grant
	name = "Special Logistics Grant"
	trait_type = STATION_TRAIT_POSITIVE
	weight = 3
	show_in_report = TRUE
	report_message = "O5 Command has approved a discretionary logistics grant this shift. Additional credits have been routed to the site's requisitions office."

/datum/station_trait/exploration_grant/on_round_start()
	SSsupply.points *= 5 // Normally you have 50.

/datum/station_trait/quick_shuttle
	name = "Priority Supply Route"
	trait_type = STATION_TRAIT_POSITIVE
	weight = 3
	show_in_report = TRUE
	report_message = "The nearest Foundation logistics depot is running ahead of schedule; supply deliveries will arrive faster this shift."
	blacklist = list(/datum/station_trait/slow_shuttle)
	can_revert = TRUE

/datum/station_trait/quick_shuttle/on_round_start()
	SSsupply.movetime = 900

/datum/station_trait/quick_shuttle/revert()
	SSsupply.movetime = 1200 // Default supply shuttle travel time.

/datum/station_trait/premium_crewbox
	name = "Reinforced Emergency Kits"
	trait_type = STATION_TRAIT_POSITIVE
	weight = 3
	show_in_report = TRUE
	report_message = "Personnel emergency survival kits have been stocked with additional equipment this shift."
