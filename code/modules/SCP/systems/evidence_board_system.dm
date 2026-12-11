

SUBSYSTEM_DEF(evidence_board)
	name = "Evidence Board"
	wait = 30 SECONDS
	init_order = SS_INIT_MISC_LATE
	flags = SS_NO_FIRE

	var/list/evidence_entries = list()
	var/list/investigations = list()
	var/total_evidence = 0
	var/list/filed_signatures = list()

/datum/controller/subsystem/evidence_board/Shutdown()
	filed_signatures.Cut()
	return ..()

/datum/controller/subsystem/evidence_board/proc/submit_evidence(mob/living/carbon/human/submitter, evidence_type, description, zone)
	if(!istype(submitter) || !description)
		return FALSE
	var/evidence_id = "evi_[world.time]_[submitter.ckey]"
	evidence_entries += list(list(
		"evidence_id" = evidence_id,
		"submitter" = submitter.real_name,
		"submitter_ckey" = submitter.ckey,
		"type" = evidence_type || "observation",
		"description" = description,
		"zone" = zone || get_area_name(submitter),
		"time" = time2text(world.time, "hh:mm:ss"),
		"timestamp" = world.time,
		"linked_investigation" = null,
		"verified" = FALSE,
		"source" = "manual",
	))
	total_evidence++
	if(scp_systems_award_research(8, "evidence_submitted:[evidence_type]", null))
		to_chat(submitter, SPAN_NOTICE("Evidence submitted: [description]."))
	return evidence_id

/datum/controller/subsystem/evidence_board/proc/file_scan_evidence(mob/living/carbon/human/collector, atom/target, datum/forensic_scan_result/result, obj/item/scp_scanner/tool)
	if(!istype(collector) || !collector.ckey || !target || !result)
		return FALSE
	var/anomaly_count = LAZYLEN(result.anomalies_found)
	var/fp_count = LAZYLEN(result.fingerprints_found)
	var/dna_count = LAZYLEN(result.dna_found)
	var/trace_count = LAZYLEN(result.traces_found)
	if(!anomaly_count && !fp_count && !dna_count && !trace_count)
		return FALSE
	var/scp_designation = null
	var/hazard = FALSE
	if(target.SCP)
		scp_designation = target.SCP.designation
		if(target.SCP.metaFlags & SCP_MEMETIC)
			hazard = TRUE
	var/dedupe_key = "\ref[target]|scan|[result.scan_tier]"
	if(filed_signatures[dedupe_key])
		return FALSE
	filed_signatures[dedupe_key] = TRUE
	var/list/parts = list()
	if(anomaly_count)
		parts += "anomalous residue x[anomaly_count]"
	if(fp_count)
		parts += "fingerprints x[fp_count]"
	if(dna_count)
		parts += "DNA x[dna_count]"
	if(trace_count)
		parts += "trace x[trace_count]"
	var/description = "Forensic scan of [target.name]: [jointext(parts, ", ")]."
	var/zone = get_area_name(target) || get_area_name(collector)
	var/evidence_id = "evi_[world.time]_[collector.ckey]"
	var/linked = null
	if(scp_designation)
		for(var/inv_id in investigations)
			var/list/inv = investigations[inv_id]
			if(inv["status"] == "active" && inv["scp_id"] == scp_designation)
				linked = inv_id
				inv["evidence_count"]++
				break
	evidence_entries += list(list(
		"evidence_id" = evidence_id,
		"submitter" = collector.real_name,
		"submitter_ckey" = collector.ckey,
		"type" = anomaly_count ? "anomaly" : "trace",
		"description" = description,
		"zone" = zone,
		"time" = time2text(world.time, "hh:mm:ss"),
		"timestamp" = world.time,
		"linked_investigation" = linked,
		"verified" = FALSE,
		"source" = "scanner",
		"target_name" = target.name,
		"scp_id" = scp_designation,
		"scan_tier" = result.scan_tier,
		"hazard" = hazard,
		"custody" = list("collected_by" = collector.real_name, "ckey" = collector.ckey, "zone" = zone, "tool" = tool ? tool.name : "unknown"),
		"dedupe_key" = dedupe_key,
	))
	total_evidence++
	log_game("Evidence Board: scan filed by [collector.ckey] on [target.name] (SCP-[scp_designation || "?"])")
	return evidence_id

/datum/controller/subsystem/evidence_board/proc/verify_evidence(evidence_id, mob/living/carbon/human/verifier)
	if(!evidence_id)
		return FALSE
	for(var/list/ev in evidence_entries)
		if(ev["evidence_id"] == evidence_id && !ev["verified"])
			ev["verified"] = TRUE
			if(scp_systems_award_research(12, "evidence_verified", null))
				to_chat(verifier, SPAN_NOTICE("Evidence verified."))
			if(SSfacility_morale)
				SSfacility_morale.add_morale_modifier("evidence_verified_[evidence_id]", 2, "all", 2 MINUTES, 0)
			if(SSdepartment_reputation)
				SSdepartment_reputation.adjust_reputation("Science", 1, "evidence_verified")
			return TRUE
	return FALSE

/datum/controller/subsystem/evidence_board/proc/create_investigation(mob/living/carbon/human/investigator, title, scp_id)
	if(!istype(investigator) || !title)
		return FALSE
	var/investigation_id = "inv_[world.time]_[investigator.ckey]"
	investigations[investigation_id] = list(
		"id" = investigation_id,
		"title" = title,
		"scp_id" = scp_id || "Unknown",
		"investigator" = investigator.real_name,
		"investigator_ckey" = investigator.ckey,
		"start_time" = world.time,
		"evidence_count" = 0,
		"status" = "active",
		"conclusion" = null,
	)
	to_chat(investigator, SPAN_NOTICE("Investigation created: [title]. ID: [investigation_id]"))
	return investigation_id

/datum/controller/subsystem/evidence_board/proc/link_evidence(investigation_id, evidence_id)
	if(!investigations[investigation_id] || !evidence_id)
		return FALSE
	for(var/list/ev in evidence_entries)
		if(ev["evidence_id"] == evidence_id)
			ev["linked_investigation"] = investigation_id
			var/list/inv = investigations[investigation_id]
			inv["evidence_count"]++
			return TRUE
	return FALSE

/datum/controller/subsystem/evidence_board/proc/close_investigation(investigation_id, conclusion, mob/living/carbon/human/closer)
	if(!investigations[investigation_id] || !conclusion)
		return FALSE
	var/list/inv = investigations[investigation_id]
	inv["status"] = "closed"
	inv["conclusion"] = conclusion
	var/evidence_count = inv["evidence_count"]
	var/coop = SSdepartment_reputation ? SSdepartment_reputation.get_cooperation_mult("Security", "Science") : 1
	var/reward = round((20 + (evidence_count * 5)) * coop)
	if(scp_systems_award_research(reward, "investigation_closed:[inv["scp_id"]]", inv["scp_id"]))
		to_chat(closer, SPAN_NOTICE("Investigation closed. [evidence_count] evidence linked."))
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("investigation_closed_[investigation_id]", 5, "all", 3 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Security", 2, "investigation_closed")
		SSdepartment_reputation.adjust_reputation("Science", 3, "investigation_closed")
		SSdepartment_reputation.record_interaction("Security", "Science", "investigation_closed", TRUE)
	return TRUE

/obj/machinery/evidence_board_console
	name = "Evidence board console"
	desc = "A console for submitting, reviewing, and managing forensic evidence and investigations."
	icon = 'icons/obj/computer.dmi'
	icon_state = "security"
	anchored = TRUE
	density = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 300
	active_power_usage = 500
	var/required_access = ACCESS_SECURITY_LVL2

/obj/machinery/evidence_board_console/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/evidence_board_console/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpEvidenceBoardProgram", "Evidence Board")
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/machinery/evidence_board_console/tgui_state(mob/user)
	return GLOB.physical_tgui_state

/obj/machinery/evidence_board_console/tgui_data(mob/user)
	var/list/data = list()
	var/list/evidence = SSevidence_board.evidence_entries
	data["evidence"] = evidence.Copy(max(1, length(evidence) - 29), 0)
	data["investigations"] = list()
	for(var/inv_id in SSevidence_board.investigations)
		var/list/inv = SSevidence_board.investigations[inv_id]
		data["investigations"] += list(list(
			"id" = inv_id,
			"title" = inv["title"],
			"scp_id" = inv["scp_id"],
			"investigator" = inv["investigator"],
			"evidence_count" = inv["evidence_count"],
			"status" = inv["status"],
			"conclusion" = inv["conclusion"],
		))
	data["total_evidence"] = SSevidence_board.total_evidence
	return data

/obj/machinery/evidence_board_console/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/living/carbon/human/H = scp_systems_check_access(ui?.user || usr, required_access)
	if(!H)
		return
	switch(action)
		if("submit_evidence")
			SSevidence_board.submit_evidence(H, params["evidence_type"] || "observation", params["description"] || "No description", params["zone"])
			return TRUE
		if("verify_evidence")
			SSevidence_board.verify_evidence(params["evidence_id"], H)
			return TRUE
		if("create_investigation")
			SSevidence_board.create_investigation(H, params["title"] || "Investigation", params["scp_id"])
			return TRUE
		if("link_evidence")
			SSevidence_board.link_evidence(params["investigation_id"], params["evidence_id"])
			return TRUE
		if("close_investigation")
			SSevidence_board.close_investigation(params["investigation_id"], params["conclusion"] || "Resolved", H)
			return TRUE
	return FALSE
