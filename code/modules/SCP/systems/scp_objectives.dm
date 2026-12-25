// SCP possession objectives for playable SCPs.

GLOBAL_LIST_EMPTY(scp_objective_by_scp)

/datum/scp_objective
	var/id = "objective"
	var/name = "SCP Objective"
	var/description = "Remain uncontained for 60 seconds."
	var/datum/scp/scp
	var/progress = 0
	var/target = 60
	var/completed = FALSE

/datum/scp_objective/New(datum/scp/new_scp)
	scp = new_scp

/datum/scp_objective/Destroy()
	if(scp)
		GLOB.scp_objective_by_scp.Remove("[REF(scp)]")
	scp = null
	return ..()

/datum/scp_objective/proc/process_tick(seconds = 10)
	if(completed || !scp || QDELETED(scp.parent))
		return
	if(progress_tick())
		progress += seconds
		if(progress >= target)
			complete()

/datum/scp_objective/proc/progress_tick()
	return FALSE

/datum/scp_objective/proc/complete()
	if(completed)
		return
	completed = TRUE
	var/atom/A = scp?.parent
	if(ismob(A))
		to_chat(A, SPAN_NOTICE("<b>SCP Objective Complete:</b> [name] - [description]"))
	if(scp?.designation)
		scp_award_research(scp.designation, 25, "objective")
	if(A && scp?.designation)
		hook_scp_interaction(A, scp.designation, "objective_complete")

/datum/scp_objective/breach
	id = "breach"
	name = "Breach Containment"
	description = "Breach containment and remain uncontained for 90 seconds."
	target = 90

/datum/scp_objective/breach/New(datum/scp/new_scp)
	..()
	if(!new_scp)
		return
	switch(new_scp.classification)
		if(SCP_SAFE)
			target = 60
			description = "Leave containment and remain uncontained for 60 seconds."
		if(SCP_EUCLID)
			target = 90
			description = "Breach containment and remain uncontained for 90 seconds."
		if(SCP_KETER)
			target = 120
			description = "Breach containment and remain uncontained for 120 seconds."

/datum/scp_objective/breach/progress_tick()
	if(!scp || !scp.research)
		return FALSE
	return scp.research.containment_status == SCP_BREACHED

/proc/scp_get_objective(datum/scp/S)
	if(!S)
		return null
	return GLOB.scp_objective_by_scp["[REF(S)]"]

/proc/assign_scp_objective(atom/A)
	if(!A || !A.SCP)
		return null
	var/objective_key = "[REF(A.SCP)]"
	var/datum/scp_objective/existing = GLOB.scp_objective_by_scp[objective_key]
	if(existing && !QDELETED(existing))
		return existing
	var/datum/scp_objective/O = new /datum/scp_objective/breach(A.SCP)
	GLOB.scp_objective_by_scp[objective_key] = O
	if(SSscp_objectives)
		SSscp_objectives.active_objectives += O
	if(ismob(A))
		to_chat(A, SPAN_NOTICE("<b>SCP Objective:</b> [O.name] - [O.description] (Use the SCP Objective verb to review.)"))
	return O

/mob/proc/scp_objective_status()
	set name = "SCP Objective"
	set category = "SCP"
	set desc = "Review your current SCP objective."
	if(!SCP)
		return
	var/datum/scp_objective/O = scp_get_objective(SCP)
	if(!O)
		to_chat(src, SPAN_NOTICE("You have no assigned SCP objective."))
		return
	var/progress_text = "[min(O.progress, O.target)]/[O.target]s"
	to_chat(src, SPAN_NOTICE("<b>SCP Objective:</b> [O.name] - [O.description] Progress: [progress_text][O.completed ? " (Complete)" : ""]"))

SUBSYSTEM_DEF(scp_objectives)
	name = "SCP Objectives"
	wait = 10 SECONDS
	var/list/datum/scp_objective/active_objectives = list()

/datum/controller/subsystem/scp_objectives/fire()
	for(var/datum/scp_objective/O in active_objectives.Copy())
		if(QDELETED(O) || QDELETED(O.scp) || QDELETED(O.scp.parent))
			active_objectives.Remove(O)
			continue
		O.process_tick(10)
		if(O.completed)
			active_objectives.Remove(O)
