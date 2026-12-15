/datum/computer_file/program/pathogen_research
	filename = "pathogen_research"
	filedesc = "Pathogen Research"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Analyze active infections from the disease subsystem and publish the identified therapy to the facility."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_MEDICAL
	tgui_id = "PathogenResearch"

/datum/computer_file/program/pathogen_research/proc/cure_names(datum/disease/D)
	var/list/names = list()
	for(var/ctype in D.cures)
		var/datum/reagent/R = new ctype()
		names += R.name
		qdel(R)
	return names

/datum/computer_file/program/pathogen_research/proc/therapy_names(datum/disease/D)
	var/list/names = cure_names(D)
	if(!length(names))
		names = list(D.get_treatment_text())
	return names

/datum/computer_file/program/pathogen_research/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/diseases = list()
	for(var/datum/disease/D in SSdisease.active_diseases)
		if(QDELETED(D))
			continue
		var/mob/carrier = D.affected_mob
		diseases += list(list(
			"ref" = "\ref[D]",
			"name" = D.name,
			"pathogen_class" = D.pathogen_class,
			"phase" = D.get_phase_name(),
			"stage" = D.stage,
			"max_stages" = D.max_stages,
			"carrier" = carrier ? carrier.name : "Unknown",
			"cures" = therapy_names(D),
		))
	data["diseases"] = diseases
	data["total"] = length(diseases)
	return data

/datum/computer_file/program/pathogen_research/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !((ACCESS_MEDICAL in id_card.access) || (ACCESS_SCIENCE_LVL1 in id_card.access)))
		to_chat(H, SPAN_WARNING("Requires Medical or Science access."))
		return TRUE
	switch(action)
		if("publish")
			var/datum/disease/D = locate(params["ref"])
			if(!istype(D) || QDELETED(D))
				return TRUE
			var/list/names = therapy_names(D)
			if(!length(names))
				to_chat(H, SPAN_WARNING("No therapy identified for this pathogen."))
				return TRUE
			var/cure_text = jointext(names, ", ")
			priority_announcement.Announce("PATHOGEN RESEARCH: [D.name] ([D.pathogen_class]) identified. Recommended therapy: [cure_text]. Medical personnel synthesize and administer immediately.", "PATHOGEN RESEARCH")
			log_game("[key_name(H)] published the therapy for [D.name]: [cure_text].")
			. = TRUE
	return TRUE
