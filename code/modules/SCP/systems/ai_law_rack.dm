// Clean-room physical AI law rack for Foundation-19.

/obj/machinery/lawrack
	name = "AI law rack"
	desc = "A physical rack of law circuits that feeds laws to linked synthetic intelligences."
	icon = 'icons/obj/computer.dmi'
	icon_state = "aiupload"
	anchored = TRUE
	density = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 100
	req_access = list(ACCESS_ROBOTICS)
	var/mob/living/silicon/ai/linked_ai
	var/datum/ai_laws/laws
	var/const/MAX_CIRCUITS = 9
	var/list/obj/item/aiModule/law_circuits = list()
	var/list/welded = list()
	var/list/screwed = list()
	var/list/glitched_laws = list()

/obj/machinery/lawrack/Initialize()
	. = ..()
	law_circuits.len = MAX_CIRCUITS
	laws = new /datum/ai_laws
	laws.name = "Law Rack Laws"

/obj/machinery/lawrack/Destroy()
	for(var/obj/item/aiModule/M in law_circuits)
		if(M && !QDELETED(M))
			M.forceMove(get_turf(src))
	law_circuits.Cut()
	welded.Cut()
	screwed.Cut()
	linked_ai = null
	laws = null
	return ..()

/obj/machinery/lawrack/proc/get_installed_modules()
	var/list/modules = list()
	for(var/slot in 1 to MAX_CIRCUITS)
		var/obj/item/aiModule/M = law_circuits[slot]
		if(M && !QDELETED(M))
			modules += M
	return modules

/obj/machinery/lawrack/proc/find_linked_ai()
	if(linked_ai && !QDELETED(linked_ai))
		return linked_ai
	for(var/mob/living/silicon/ai/A in GLOB.silicon_mob_list)
		if(!QDELETED(A) && A.stat != DEAD)
			linked_ai = A
			break
	return linked_ai

/obj/machinery/lawrack/proc/link_ai(mob/living/silicon/ai/A)
	if(!istype(A))
		return FALSE
	linked_ai = A
	UpdateLaws(usr)
	return TRUE

/obj/machinery/lawrack/proc/SetLaw(obj/item/aiModule/module, slot = 1, screwed_in = FALSE, welded_in = FALSE)
	if(!istype(module) || !slot || slot < 1 || slot > MAX_CIRCUITS)
		return FALSE
	if(law_circuits[slot] && !QDELETED(law_circuits[slot]))
		var/obj/item/aiModule/old_module = law_circuits[slot]
		old_module.forceMove(get_turf(src))
	law_circuits[slot] = module
	module.forceMove(src)
	if(welded_in)
		welded |= slot
	else
		welded -= slot
	if(screwed_in)
		screwed |= slot
	else
		screwed -= slot
	UpdateLaws()
	return TRUE

/obj/machinery/lawrack/proc/DeleteLaw(slot = 1)
	if(slot < 1 || slot > MAX_CIRCUITS)
		return FALSE
	if((slot in welded) || (slot in screwed))
		return FALSE
	var/obj/item/aiModule/M = law_circuits[slot]
	if(M && !QDELETED(M))
		M.forceMove(get_turf(src))
	law_circuits[slot] = null
	welded -= slot
	screwed -= slot
	UpdateLaws()
	return TRUE

/obj/machinery/lawrack/proc/DeleteAllLaws()
	for(var/slot in 1 to MAX_CIRCUITS)
		if(!(slot in welded) && !(slot in screwed))
			var/obj/item/aiModule/M = law_circuits[slot]
			if(M && !QDELETED(M))
				M.forceMove(get_turf(src))
			law_circuits[slot] = null
	welded.Cut()
	screwed.Cut()
	UpdateLaws()
	return TRUE

/obj/machinery/lawrack/proc/set_secure(slot, welded_in = null, screwed_in = null)
	if(slot < 1 || slot > MAX_CIRCUITS)
		return FALSE
	if(!isnull(welded_in))
		if(welded_in)
			welded |= slot
		else
			welded -= slot
	if(!isnull(screwed_in))
		if(screwed_in)
			screwed |= slot
		else
			screwed -= slot
	return TRUE

/obj/machinery/lawrack/proc/cause_law_glitch(law_text, law_number = 1, replace = FALSE)
	if(!law_text || !law_number)
		return FALSE
	glitched_laws += list("[law_number]" = list("text" = law_text, "replace" = !!replace))
	return TRUE

/obj/machinery/lawrack/proc/UpdateLaws(mob/user = null)
	var/datum/ai_laws/new_laws = new /datum/ai_laws
	new_laws.name = "Law Rack Laws"
	for(var/obj/item/aiModule/M in get_installed_modules())
		if(M.laws)
			for(var/datum/ai_law/L in M.laws.inherent_laws)
				if(L)
					new_laws.add_inherent_law(L.law)
			for(var/datum/ai_law/L in M.laws.supplied_laws)
				if(L)
					new_laws.add_supplied_law(L.index, L.law)
			for(var/datum/ai_law/L in M.laws.ion_laws)
				if(L)
					new_laws.add_ion_law(L.law)
			if(M.laws.zeroth_law)
				new_laws.set_zeroth_law(M.laws.zeroth_law.law, M.laws.zeroth_law_borg ? M.laws.zeroth_law_borg.law : null)
	for(var/law_key in glitched_laws)
		var/list/glitch = glitched_laws[law_key]
		if(!islist(glitch) || !glitch["text"])
			continue
		var/law_number = text2num("[law_key]")
		if(!law_number)
			continue
		var/law_text = glitch["text"]
		if(glitch["replace"] && law_number <= length(new_laws.inherent_laws))
			new_laws.inherent_laws[law_number].law = law_text
		else
			new_laws.add_inherent_law(law_text)
	new_laws.sort_laws()
	laws = new_laws
	var/mob/living/silicon/ai/A = find_linked_ai()
	if(A)
		A.laws = new_laws
		A.laws_sanity_check()
		A.show_laws()
		for(var/mob/living/silicon/robot/R in A.connected_robots)
			if(R.lawupdate)
				R.laws = new_laws
				R.lawsync()
				R.show_laws()
		for(var/obj/item/aiModule/M in get_installed_modules())
			if(!M.laws)
				M.addAdditionalLaws(A, user)
	log_and_message_staff("Law rack law update: [length(new_laws.inherent_laws)] inherent, [length(new_laws.supplied_laws)] supplied, [length(new_laws.ion_laws)] ion laws.")
	return TRUE

/obj/machinery/lawrack/proc/get_law_lines()
	if(!laws)
		return list()
	var/list/lines = list()
	for(var/datum/ai_law/L in laws.laws_to_state())
		lines += "[L.get_index()]. [L.law]"
	return lines

/obj/machinery/lawrack/proc/show_laws(mob/user = usr)
	var/list/lines = get_law_lines()
	to_chat(user, SPAN_BOLD("Law rack circuits:"))
	if(!length(lines))
		to_chat(user, SPAN_NOTICE("No laws installed."))
		return
	for(var/line in lines)
		to_chat(user, line)

/obj/machinery/lawrack/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/aiModule))
		if(!allowed(user))
			to_chat(user, SPAN_WARNING("Access denied."))
			return TRUE
		for(var/slot in 1 to MAX_CIRCUITS)
			if(!law_circuits[slot] || QDELETED(law_circuits[slot]))
				if(SetLaw(I, slot))
					to_chat(user, SPAN_NOTICE("You insert [I.name] into law slot [slot]."))
				return TRUE
		to_chat(user, SPAN_WARNING("All law slots are occupied."))
		return TRUE
	return ..()

/obj/machinery/lawrack/attack_hand(mob/user)
	show_laws(user)
	return TRUE

/obj/machinery/lawrack/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Law slots occupied: [length(get_installed_modules())]/[MAX_CIRCUITS]."))
