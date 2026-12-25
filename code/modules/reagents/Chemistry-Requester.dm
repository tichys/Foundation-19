GLOBAL_LIST_EMPTY(chem_requests)
GLOBAL_VAR_INIT(chem_request_serial, 0)

/datum/chem_request
	var/id = 0
	var/reagent_name = ""
	var/volume = 0
	var/note = ""
	var/requester = "Unknown"
	var/requester_area = null
	var/created_at = 0
	var/status = "pending"
	var/handled_by = null
	var/handled_at = 0

/datum/chem_request/New(reagent_name, volume, note, mob/requester)
	..()
	GLOB.chem_request_serial++
	id = GLOB.chem_request_serial
	src.reagent_name = reagent_name
	src.volume = volume
	src.note = note
	src.requester = requester ? key_name(requester) : "Unknown"
	var/area/A = requester ? get_area(requester) : null
	src.requester_area = A ? A.name : "Unknown"
	created_at = world.time

/obj/machinery/chem_requester
	name = "chemistry request terminal"
	desc = "A terminal for submitting reagent requests to the chemistry lab and tracking their fulfillment."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "dispenser"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 50
	interact_offline = TRUE

/obj/machinery/chem_requester/interface_interact(mob/user)
	open_request_menu(user)
	return TRUE

/obj/machinery/chem_requester/proc/open_request_menu(mob/user)
	var/list/pending = list()
	for(var/datum/chem_request/R in GLOB.chem_requests)
		if(R.status == "pending")
			pending += R
	var/list/options = list("Submit request")
	if(length(pending))
		options += "Review pending requests ([length(pending)])"
	var/choice = tgui_input_list(user, "Chemistry requests", name, options)
	if(!choice)
		return
	if(choice == "Submit request")
		submit_request(user)
	else
		review_requests(user, pending)

/obj/machinery/chem_requester/proc/submit_request(mob/user)
	var/reagent_name = tgui_input_text(user, "Reagent name:", name, null, 100)
	if(isnull(reagent_name))
		return
	reagent_name = trim(reagent_name)
	if(!length(reagent_name))
		to_chat(user, SPAN_WARNING("You must enter a reagent name."))
		return
	var/volume = tgui_input_number(user, "Requested volume in units:", name, 30, 1000, 1)
	if(!isnum(volume) || volume <= 0)
		return
	var/note = tgui_input_text(user, "Additional notes (optional):", name, null, 200)
	if(isnull(note))
		return
	var/datum/chem_request/R = new(reagent_name, volume, note, user)
	GLOB.chem_requests += R
	playsound(src, 'sounds/machines/button4.ogg', 30, 0)
	visible_message(SPAN_NOTICE("\The [src] chimes as a new request is submitted."))
	to_chat(user, SPAN_NOTICE("You submit chemistry request #[R.id]: [R.volume]u [R.reagent_name]."))
	log_game("[key_name(user)] submitted chemistry request #[R.id]: [R.volume]u [R.reagent_name]")

/obj/machinery/chem_requester/proc/review_requests(mob/user, list/pending)
	if(!length(pending))
		to_chat(user, SPAN_NOTICE("There are no pending chemistry requests."))
		return
	var/list/choices = list()
	for(var/datum/chem_request/R in pending)
		choices["#[R.id] [R.volume]u [R.reagent_name] - [R.requester]"] = R
	var/choice = tgui_input_list(user, "Pending chemistry requests:", name, choices)
	if(!choice)
		return
	var/datum/chem_request/R = choices[choice]
	if(!R || R.status != "pending")
		return
	var/description = "#[R.id] [R.volume]u [R.reagent_name]\nRequested by: [R.requester] ([R.requester_area])\nNote: [R.note ? R.note : "none"]"
	var/action = tgui_input_list(user, description, name, list("Mark fulfilled", "Cancel request", "Back"))
	if(action == "Mark fulfilled")
		R.status = "fulfilled"
		R.handled_by = key_name(user)
		R.handled_at = world.time
		goi_notify("chem_request_fulfilled", list("user" = user))
		playsound(src, 'sounds/machines/button4.ogg', 30, 0)
		to_chat(user, SPAN_NOTICE("Request #[R.id] marked as fulfilled."))
		log_game("[key_name(user)] fulfilled chemistry request #[R.id]: [R.volume]u [R.reagent_name]")
	else if(action == "Cancel request")
		R.status = "cancelled"
		R.handled_by = key_name(user)
		R.handled_at = world.time
		to_chat(user, SPAN_NOTICE("Request #[R.id] cancelled."))
		log_game("[key_name(user)] cancelled chemistry request #[R.id]: [R.volume]u [R.reagent_name]")
