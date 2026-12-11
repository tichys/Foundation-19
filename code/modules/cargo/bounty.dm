// Export bounties: the station is asked to deliver a quantity of a resource
// to the cargo shuttle. Progress is credited when the shuttle is sold
// (see SSsupply.sell), and completion awards supply points.
// Adapted in concept from Aurora.3's cargo bounties, simplified for our
// supply subsystem.

/// Pool of possible bounty templates rolled each round.
/proc/get_bounty_templates()
	return list(
		list("name" = "Structural Steel",   "type" = /obj/item/stack/material/steel,    "amount" = 20, "reward" = 10, "desc" = "Deliver 20 sheets of steel to the export shuttle."),
		list("name" = "Borosilicate Glass", "type" = /obj/item/stack/material/glass,    "amount" = 20, "reward" = 10, "desc" = "Deliver 20 sheets of glass to the export shuttle."),
		list("name" = "Polymer Sheeting",   "type" = /obj/item/stack/material/plastic,  "amount" = 15, "reward" = 8,  "desc" = "Deliver 15 sheets of plastic to the export shuttle."),
		list("name" = "Timber Supplies",    "type" = /obj/item/stack/material/wood,     "amount" = 20, "reward" = 8,  "desc" = "Deliver 20 planks of wood to the export shuttle."),
		list("name" = "Plasteel Plating",   "type" = /obj/item/stack/material/plasteel, "amount" = 10, "reward" = 14, "desc" = "Deliver 10 sheets of plasteel to the export shuttle."),
		list("name" = "Uranium Ore Refined", "type" = /obj/item/stack/material/uranium, "amount" = 8,  "reward" = 18, "desc" = "Deliver 8 sheets of uranium to the export shuttle."),
		list("name" = "Gold Bullion",       "type" = /obj/item/stack/material/gold,     "amount" = 8,  "reward" = 20, "desc" = "Deliver 8 bars of gold to the export shuttle."),
		list("name" = "Silver Bullion",     "type" = /obj/item/stack/material/silver,   "amount" = 8,  "reward" = 16, "desc" = "Deliver 8 bars of silver to the export shuttle."),
		list("name" = "Synthetic Diamonds", "type" = /obj/item/stack/material/diamond,  "amount" = 5,  "reward" = 24, "desc" = "Deliver 5 diamonds to the export shuttle."),
		list("name" = "Phoron Crystals",    "type" = /obj/item/stack/material/phoron,   "amount" = 10, "reward" = 22, "desc" = "Deliver 10 sheets of phoron to the export shuttle."),
	)

/datum/bounty
	var/name = "export bounty"
	var/description = ""
	/// Item type that satisfies this bounty.
	var/required_type
	/// How many units must be delivered.
	var/required_amount = 1
	/// Units delivered so far.
	var/progress = 0
	/// Supply points awarded on completion.
	var/reward = 10
	var/completed = FALSE

/datum/bounty/proc/contribute(atom/A)
	if(completed || !required_type)
		return
	if(!istype(A, required_type))
		return
	var/added = 1
	if(istype(A, /obj/item/stack))
		var/obj/item/stack/S = A
		added = S.get_amount()
	progress = min(required_amount, progress + added)
	if(progress >= required_amount)
		complete()

/datum/bounty/proc/complete()
	if(completed)
		return
	completed = TRUE
	SSsupply.add_points_from_source(reward, "bounty")
	SSsupply.active_bounties -= src

/datum/controller/subsystem/supply/proc/generate_bounties()
	active_bounties = list()
	var/list/templates = get_bounty_templates()
	for(var/i in 1 to 4)
		if(!length(templates))
			break
		var/list/template = pick(templates)
		templates -= template
		var/datum/bounty/B = new()
		B.name = template["name"]
		B.description = template["desc"]
		B.required_type = template["type"]
		B.required_amount = template["amount"]
		B.reward = template["reward"]
		active_bounties += B

/datum/controller/subsystem/supply/proc/check_bounties(atom/A)
	// Copy the list: contribute() -> complete() removes from active_bounties.
	for(var/datum/bounty/B in active_bounties.Copy())
		B.contribute(A)
