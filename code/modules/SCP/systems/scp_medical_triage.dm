#define TRIAGE_AWAITING 0
#define TRIAGE_TRIAGED 1
#define TRIAGE_TREATING 2
#define TRIAGE_COMPLETE 3
#define TRIAGE_QUARANTINED 4

#define TRIAGE_PRIORITY_UNASSIGNED 0
#define TRIAGE_PRIORITY_LOW 1
#define TRIAGE_PRIORITY_MEDIUM 2
#define TRIAGE_PRIORITY_HIGH 3
#define TRIAGE_PRIORITY_CRITICAL 4
#define TRIAGE_PRIORITY_IMMEDIATE 5

#define PSYCH_EVAL_PENDING 0
#define PSYCH_EVAL_IN_PROGRESS 1
#define PSYCH_EVAL_COMPLETE 2

#define EXPOSURE_NONE 0
#define EXPOSURE_LOW 1
#define EXPOSURE_MODERATE 2
#define EXPOSURE_SEVERE 3
#define EXPOSURE_CRITICAL 4

/proc/scp_triage_has_access(mob/user)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card)
		return FALSE
	for(var/access in list(ACCESS_MEDICAL, ACCESS_MEDICAL_LVL1, ACCESS_MEDICAL_LVL2, ACCESS_MEDICAL_LVL3, ACCESS_MEDICAL_LVL4, ACCESS_MEDICAL_LVL5, ACCESS_MEDICAL_EQUIP, ACCESS_CMO))
		if(access in id_card.access)
			return TRUE
	return FALSE

/proc/scp_triage_priority_name(priority)
	switch(priority)
		if(TRIAGE_PRIORITY_IMMEDIATE)
			return "Immediate"
		if(TRIAGE_PRIORITY_CRITICAL)
			return "Critical"
		if(TRIAGE_PRIORITY_HIGH)
			return "High"
		if(TRIAGE_PRIORITY_MEDIUM)
			return "Medium"
		if(TRIAGE_PRIORITY_LOW)
			return "Low"
	return "Unassigned"

/proc/scp_triage_status_name(status)
	switch(status)
		if(TRIAGE_AWAITING)
			return "Awaiting Triage"
		if(TRIAGE_TRIAGED)
			return "Triaged"
		if(TRIAGE_TREATING)
			return "Treating"
		if(TRIAGE_COMPLETE)
			return "Complete"
		if(TRIAGE_QUARANTINED)
			return "Quarantined"
	return "Unknown"

/proc/scp_triage_find_case(list/cases, patient_id)
	for(var/list/P in cases)
		if(P["patient_id"] == patient_id)
			return P
	return null

/proc/scp_triage_remove_case(list/cases, patient_id)
	for(var/i = 1 to length(cases))
		var/list/P = cases[i]
		if(P["patient_id"] == patient_id)
			cases.Cut(i, i + 1)
			return P
	return null

/proc/scp_triage_case_patient(list/P)
	var/weakref/W = P["patient_ref"]
	if(!W)
		return null
	var/atom/A = W.resolve()
	if(!istype(A, /mob/living/carbon/human))
		return null
	return A

/proc/scp_triage_zone_id(area/A)
	switch(scp_zone_of(A))
		if(SCP_ZONE_LCZ)
			return VENT_ZONE_LCZ
		if(SCP_ZONE_HCZ)
			return VENT_ZONE_HCZ
		if(SCP_ZONE_EZ)
			return VENT_ZONE_EZ
		if(SCP_ZONE_DCLASS)
			return VENT_ZONE_DCLASS
	return 0

SUBSYSTEM_DEF(scp_triage)
	name = "SCP Medical Triage"
	wait = 15 SECONDS

	var/list/triage_queue = list()
	var/list/active_cases = list()
	var/list/quarantine_list = list()
	var/list/treatment_log = list()
	var/list/doctor_stats = list()
	var/list/evaluations = list()
	var/list/exposure_records = list()
	var/list/auto_report_cooldowns = list()

	var/next_case_id = 1
	var/next_eval_id = 1
	var/next_exposure_id = 1

	var/total_patients_reported = 0
	var/total_patients_triaged = 0
	var/total_patients_treated = 0
	var/total_decontaminations = 0
	var/total_quarantines = 0
	var/total_research_contributions = 0
	var/avg_triage_time = 0

	var/pending_evals = 0
	var/completed_evals = 0
	var/amnestics_recommended = 0
	var/counseling_sessions = 0

/datum/controller/subsystem/scp_triage/proc/reset_round_state()
	triage_queue = list()
	active_cases = list()
	quarantine_list = list()
	treatment_log = list()
	doctor_stats = list()
	evaluations = list()
	exposure_records = list()
	auto_report_cooldowns = list()
	next_case_id = 1
	next_eval_id = 1
	next_exposure_id = 1
	total_patients_reported = 0
	total_patients_triaged = 0
	total_patients_treated = 0
	total_decontaminations = 0
	total_quarantines = 0
	total_research_contributions = 0
	avg_triage_time = 0
	pending_evals = 0
	completed_evals = 0
	amnestics_recommended = 0
	counseling_sessions = 0

/datum/controller/subsystem/scp_triage/fire()
	auto_detect_patients()

/datum/controller/subsystem/scp_triage/proc/get_open_case_for_patient(mob/living/carbon/human/patient)
	if(!patient)
		return null
	for(var/list/P in triage_queue)
		if(scp_triage_case_patient(P) == patient)
			return P
	for(var/list/P in active_cases)
		if(scp_triage_case_patient(P) == patient)
			return P
	for(var/list/P in quarantine_list)
		if(scp_triage_case_patient(P) == patient)
			return P
	return null

/datum/controller/subsystem/scp_triage/proc/report_patient(mob/living/carbon/human/patient, condition = "physical_trauma", severity = 3, source = "Unknown", mob/reporter = null)
	if(!ishuman(patient) || patient.stat == DEAD)
		return null
	var/list/existing = get_open_case_for_patient(patient)
	if(existing)
		return existing["patient_id"]
	condition = sanitize(condition || "physical_trauma")
	severity = Clamp(severity, 1, 5)
	source = sanitize(source || "Unknown")
	var/patient_id = "TRIAGE-[next_case_id++]"
	var/area/A = get_area(patient)
	var/list/P = list(
		"patient_id" = patient_id,
		"patient_name" = patient.real_name || patient.name || "Unknown",
		"patient_job" = patient.mind?.assigned_role || patient.job || "Unknown",
		"patient_ref" = weakref(patient),
		"condition" = condition,
		"severity" = severity,
		"source" = source,
		"reporter" = reporter ? (reporter.real_name || reporter.name) : "Unknown",
		"reporter_ckey" = reporter ? reporter.ckey : null,
		"area" = A ? A.name : "Unknown",
		"priority" = TRIAGE_PRIORITY_UNASSIGNED,
		"diagnosed" = FALSE,
		"diagnosis" = "",
		"treatment_type" = "",
		"assigned_doctor" = "",
		"assigned_doctor_ckey" = null,
		"time_reported" = world.time,
		"time_triaged" = 0,
		"time_treated" = 0,
		"status" = TRIAGE_AWAITING,
	)
	triage_queue += list(P)
	total_patients_reported++
	if(A && (condition == "contamination" || condition == "biohazard"))
		var/zone_id = scp_triage_zone_id(A)
		if(zone_id > 0 && SSzone_ventilation)
			SSzone_ventilation.report_contamination(zone_id, severity * 5, source)
	if(severity >= TRIAGE_PRIORITY_IMMEDIATE && SSfoundation_events)
		SSfoundation_events.announce("Medical emergency: [condition] reported for [P["patient_name"]] in [P["area"]].", "MEDICAL DIVISION")
	return patient_id

/datum/controller/subsystem/scp_triage/proc/triage_patient(patient_id, priority = TRIAGE_PRIORITY_UNASSIGNED, mob/living/carbon/human/doctor = null)
	var/list/P = scp_triage_find_case(triage_queue, patient_id)
	if(!P)
		return FALSE
	if(priority <= TRIAGE_PRIORITY_UNASSIGNED)
		priority = Clamp(P["severity"], TRIAGE_PRIORITY_LOW, TRIAGE_PRIORITY_IMMEDIATE)
	priority = Clamp(priority, TRIAGE_PRIORITY_LOW, TRIAGE_PRIORITY_IMMEDIATE)
	P["priority"] = priority
	P["status"] = TRIAGE_TRIAGED
	P["assigned_doctor"] = doctor ? (doctor.real_name || doctor.name) : "Unassigned"
	P["assigned_doctor_ckey"] = doctor ? doctor.ckey : null
	P["time_triaged"] = world.time
	var/triage_time = max(0, round((world.time - P["time_reported"]) / 10, 1))
	avg_triage_time = avg_triage_time > 0 ? round((avg_triage_time + triage_time) / 2, 1) : triage_time
	total_patients_triaged++
	scp_triage_remove_case(triage_queue, patient_id)
	active_cases += list(P)
	if(doctor)
		update_doctor_stats(doctor.ckey, "triaged")
		to_chat(doctor, SPAN_NOTICE("<b>TRIAGE:</b> [P["patient_name"]] assigned [scp_triage_priority_name(priority)] priority. Condition: [P["condition"]]. Source: [P["source"]]."))
	return TRUE

/datum/controller/subsystem/scp_triage/proc/diagnose_patient(patient_id, diagnosis, treatment_type = "standard", mob/living/carbon/human/doctor = null)
	var/list/P = scp_triage_find_case(active_cases, patient_id)
	if(!P)
		return FALSE
	P["diagnosed"] = TRUE
	P["diagnosis"] = sanitize(diagnosis || "Unspecified")
	P["treatment_type"] = sanitize(treatment_type || "standard")
	P["status"] = TRIAGE_TREATING
	if(doctor && !P["assigned_doctor_ckey"])
		P["assigned_doctor"] = doctor.real_name || doctor.name
		P["assigned_doctor_ckey"] = doctor.ckey
	if(doctor)
		to_chat(doctor, SPAN_NOTICE("<b>DIAGNOSIS:</b> [P["patient_name"]] - [P["diagnosis"]]. Treatment: [P["treatment_type"]]."))
	return TRUE

/datum/controller/subsystem/scp_triage/proc/treat_patient(patient_id, mob/living/carbon/human/doctor = null)
	var/list/P = scp_triage_find_case(active_cases, patient_id)
	if(!P)
		return FALSE
	var/mob/living/carbon/human/patient = scp_triage_case_patient(P)
	if(patient && patient.stat != DEAD)
		switch(P["treatment_type"])
			if("standard")
				patient.adjustBruteLoss(-20)
				patient.adjustFireLoss(-15)
				patient.adjustToxLoss(-10)
			if("surgery")
				patient.adjustBruteLoss(-30)
				patient.adjustFireLoss(-20)
			if("decontamination")
				apply_decontamination_effects(P, patient, doctor)
			if("psychological", "counseling")
				if(patient.sanity)
					patient.sanity.adjust_sanity(15, "counseling")
	P["status"] = TRIAGE_COMPLETE
	P["time_treated"] = world.time
	if(doctor && !P["assigned_doctor_ckey"])
		P["assigned_doctor"] = doctor.real_name || doctor.name
		P["assigned_doctor_ckey"] = doctor.ckey
	var/doctor_ckey = doctor ? doctor.ckey : P["assigned_doctor_ckey"]
	var/research_points = generate_medical_research(P)
	grant_medical_research(research_points, doctor_ckey, P["patient_id"])
	scp_triage_remove_case(active_cases, patient_id)
	treatment_log += list(P)
	total_patients_treated++
	if(doctor)
		update_doctor_stats(doctor.ckey, "treated", research_points)
		to_chat(doctor, SPAN_NOTICE("<b>TREATMENT COMPLETE:</b> [P["patient_name"]] - [P["diagnosis"] || P["condition"]]. Research contribution: +[research_points]."))
	return TRUE

/datum/controller/subsystem/scp_triage/proc/perform_decontamination(patient_id, mob/living/carbon/human/doctor = null)
	var/list/P = scp_triage_find_case(active_cases, patient_id)
	if(!P)
		return FALSE
	var/mob/living/carbon/human/patient = scp_triage_case_patient(P)
	apply_decontamination_effects(P, patient, doctor)
	total_decontaminations++
	var/doctor_ckey = doctor ? doctor.ckey : P["assigned_doctor_ckey"]
	grant_medical_research(8, doctor_ckey, "[patient_id]:decon")
	if(doctor)
		update_doctor_stats(doctor.ckey, "decon")
		to_chat(doctor, SPAN_NOTICE("<b>DECONTAMINATION:</b> [P["patient_name"]] decontamination procedure complete."))
	return TRUE

/datum/controller/subsystem/scp_triage/proc/apply_decontamination_effects(list/P, mob/living/carbon/human/patient, mob/living/carbon/human/doctor = null)
	if(patient && patient.stat != DEAD)
		patient.adjustToxLoss(-20)
		if(patient.sanity)
			patient.sanity.adjust_sanity(5, "decontamination")
	var/area/A = patient ? get_area(patient) : null
	var/zone_id = A ? scp_triage_zone_id(A) : 0
	if(zone_id > 0 && SSzone_ventilation)
		SSzone_ventilation.replace_filter(zone_id, 5)

/datum/controller/subsystem/scp_triage/proc/quarantine_patient(patient_id, duration = 120, mob/living/carbon/human/doctor = null)
	var/list/P = scp_triage_find_case(active_cases, patient_id)
	if(!P)
		return FALSE
	P["status"] = TRIAGE_QUARANTINED
	P["time_treated"] = world.time
	scp_triage_remove_case(active_cases, patient_id)
	quarantine_list += list(P)
	total_quarantines++
	if(P["condition"] == "biohazard" || P["condition"] == "contamination")
		priority_announcement.Announce("Quarantine activated for [P["patient_name"]] in [P["area"]]. Medical staff maintain quarantine protocols.", "QUARANTINE ALERT")
	if(doctor)
		update_doctor_stats(doctor.ckey, "quarantine")
	duration = max(1, duration)
	addtimer(CALLBACK(src, PROC_REF(release_from_quarantine), patient_id), duration SECONDS, TIMER_STOPPABLE)
	return TRUE

/datum/controller/subsystem/scp_triage/proc/release_from_quarantine(patient_id, mob/living/carbon/human/doctor = null)
	var/list/P = scp_triage_find_case(quarantine_list, patient_id)
	if(!P)
		return FALSE
	P["status"] = TRIAGE_COMPLETE
	P["time_treated"] = world.time
	scp_triage_remove_case(quarantine_list, patient_id)
	treatment_log += list(P)
	var/mob/living/carbon/human/patient = scp_triage_case_patient(P)
	if(patient)
		to_chat(patient, SPAN_NOTICE("You have been released from quarantine."))
	if(doctor)
		update_doctor_stats(doctor.ckey, "released")
		to_chat(doctor, SPAN_NOTICE("<b>QUARANTINE RELEASE:</b> [P["patient_name"]] has been released from quarantine."))
	return TRUE

/datum/controller/subsystem/scp_triage/proc/get_doctor_stats(ckey)
	if(!ckey)
		return null
	if(!doctor_stats[ckey])
		doctor_stats[ckey] = list(
			"total_triaged" = 0,
			"total_treated" = 0,
			"total_decontaminations" = 0,
			"total_quarantines" = 0,
			"total_counseling" = 0,
			"total_research" = 0,
			"last_active" = world.time,
		)
	return doctor_stats[ckey]

/datum/controller/subsystem/scp_triage/proc/update_doctor_stats(ckey, action, amount = 0)
	if(!ckey)
		return
	var/list/S = get_doctor_stats(ckey)
	S["last_active"] = world.time
	switch(action)
		if("triaged")
			S["total_triaged"]++
		if("treated")
			S["total_treated"]++
			S["total_research"] += amount
		if("decon")
			S["total_decontaminations"]++
		if("quarantine")
			S["total_quarantines"]++
		if("counseling")
			S["total_counseling"]++

/datum/controller/subsystem/scp_triage/proc/generate_medical_research(list/P)
	var/points = P["severity"] * 3
	if(P["diagnosed"])
		points += 5
	if(P["condition"] == "scp_exposure" || P["condition"] == "anomalous_injury")
		points += 10
	if(P["priority"] >= TRIAGE_PRIORITY_CRITICAL)
		points += 5
	return points

/datum/controller/subsystem/scp_triage/proc/grant_medical_research(amount, ckey, source_ref)
	if(amount <= 0)
		return 0
	var/source = "medical_triage:[ckey || "system"]:[source_ref || "case"]"
	var/credited = 0
	if(GLOB.scp_research_director)
		credited = GLOB.scp_research_director.award_pool_points(amount, source, "MEDICAL")
	else
		credited = amount
	total_research_contributions += amount
	return credited

/datum/controller/subsystem/scp_triage/proc/auto_detect_patients()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.ckey)
			continue
		if(get_open_case_for_patient(H))
			continue
		if(auto_report_cooldowns[H.ckey] && world.time < auto_report_cooldowns[H.ckey])
			continue
		if(H.getBruteLoss() > 50 || H.getFireLoss() > 50)
			report_patient(H, "physical_trauma", 3, "Automated medical scan")
			auto_report_cooldowns[H.ckey] = world.time + 2 MINUTES
		else if(H.getToxLoss() > 30)
			report_patient(H, "biohazard", 2, "Automated toxicology scan")
			auto_report_cooldowns[H.ckey] = world.time + 2 MINUTES
		else if(H.sanity && H.sanity.sanity_level < 25)
			report_patient(H, "psychological", 2, "Automated psychological screening")
			auto_report_cooldowns[H.ckey] = world.time + 2 MINUTES

/datum/controller/subsystem/scp_triage/proc/start_evaluation(mob/living/carbon/human/patient, mob/living/carbon/human/evaluator, eval_type = "Routine")
	if(!ishuman(patient))
		return null
	var/eval_id = "PSY-[next_eval_id++]"
	evaluations += list(list(
		"eval_id" = eval_id,
		"patient_name" = patient.real_name || patient.name || "Unknown",
		"patient_job" = patient.mind?.assigned_role || patient.job || "Unknown",
		"patient_ref" = weakref(patient),
		"evaluator_name" = evaluator ? (evaluator.real_name || evaluator.name) : "Unknown",
		"evaluator_ckey" = evaluator ? evaluator.ckey : null,
		"eval_type" = sanitize(eval_type || "Routine"),
		"findings" = "",
		"recommendations" = "",
		"amnestic_recommended" = "None",
		"status" = PSYCH_EVAL_PENDING,
		"time_started" = world.time,
		"time_completed" = 0,
		"sanity_score" = 100,
		"exposure_level" = EXPOSURE_NONE,
		"trauma_flags" = "",
	))
	pending_evals++
	return eval_id

/datum/controller/subsystem/scp_triage/proc/find_evaluation(eval_id)
	for(var/list/E in evaluations)
		if(E["eval_id"] == eval_id)
			return E
	return null

/datum/controller/subsystem/scp_triage/proc/complete_evaluation(eval_id, findings, recommendations, amnestic = "None", mob/living/carbon/human/evaluator = null)
	var/list/E = find_evaluation(eval_id)
	if(!E || E["status"] == PSYCH_EVAL_COMPLETE)
		return FALSE
	var/weakref/W = E["patient_ref"]
	var/mob/living/carbon/human/patient = W ? W.resolve() : null
	if(ishuman(patient))
		var/list/assessment = assess_sanity(patient)
		E["sanity_score"] = assessment["score"]
		E["exposure_level"] = assessment["exposure"]
		if(patient.sanity && islist(patient.sanity.traumas) && length(patient.sanity.traumas))
			var/list/trauma_names = list()
			for(var/trauma_key in patient.sanity.traumas)
				trauma_names += "[trauma_key]"
			E["trauma_flags"] = jointext(trauma_names, ", ")
	E["findings"] = sanitize(findings || "")
	E["recommendations"] = sanitize(recommendations || "")
	E["amnestic_recommended"] = sanitize(amnestic || "None")
	E["status"] = PSYCH_EVAL_COMPLETE
	E["time_completed"] = world.time
	if(evaluator)
		E["evaluator_name"] = evaluator.real_name || evaluator.name
		E["evaluator_ckey"] = evaluator.ckey
	pending_evals = max(0, pending_evals - 1)
	completed_evals++
	if(E["amnestic_recommended"] && E["amnestic_recommended"] != "None")
		amnestics_recommended++
	var/eval_ckey = evaluator ? evaluator.ckey : E["evaluator_ckey"]
	if(eval_ckey)
		grant_medical_research(5, eval_ckey, eval_id)
	return TRUE

/datum/controller/subsystem/scp_triage/proc/record_exposure(mob/living/carbon/human/M, scp_name, exposure_type, symptoms)
	if(!ishuman(M))
		return null
	var/record_id = "EXP-[next_exposure_id++]"
	exposure_records += list(list(
		"record_id" = record_id,
		"person_name" = M.real_name || M.name || "Unknown",
		"person_ckey" = M.ckey,
		"person_job" = M.mind?.assigned_role || M.job || "Unknown",
		"scp_encountered" = sanitize(scp_name || "Unknown"),
		"exposure_type" = sanitize(exposure_type || "unknown"),
		"exposure_time" = world.time,
		"symptoms" = sanitize(symptoms || ""),
		"treated" = FALSE,
		"treatment" = "",
		"treatment_time" = 0,
	))
	return record_id

/datum/controller/subsystem/scp_triage/proc/find_exposure_record(record_id)
	for(var/list/R in exposure_records)
		if(R["record_id"] == record_id)
			return R
	return null

/datum/controller/subsystem/scp_triage/proc/treat_exposure(record_id, treatment = "Medical treatment")
	var/list/R = find_exposure_record(record_id)
	if(!R || R["treated"])
		return FALSE
	R["treated"] = TRUE
	R["treatment"] = sanitize(treatment || "Medical treatment")
	R["treatment_time"] = world.time
	return TRUE

/datum/controller/subsystem/scp_triage/proc/conduct_counseling(mob/living/carbon/human/patient, mob/living/carbon/human/doctor = null)
	if(!ishuman(patient) || patient.stat == DEAD)
		return FALSE
	counseling_sessions++
	if(patient.sanity)
		patient.sanity.adjust_sanity(15, "counseling")
	var/doctor_name = doctor ? (doctor.real_name || doctor.name) : "the Foundation"
	to_chat(patient, SPAN_NOTICE("You feel slightly better after your counseling session with [doctor_name]."))
	if(doctor)
		update_doctor_stats(doctor.ckey, "counseling")
		to_chat(doctor, SPAN_NOTICE("Counseling session with [patient.real_name || patient.name] completed. +15 sanity restoration."))
	return TRUE

/datum/controller/subsystem/scp_triage/proc/assess_sanity(mob/living/carbon/human/H)
	if(!ishuman(H))
		return list("score" = 100, "status" = "Unknown", "exposure" = EXPOSURE_NONE)
	var/score = 100
	var/exposure = EXPOSURE_NONE
	if(H.sanity)
		score = H.sanity.sanity_level
	for(var/list/R in exposure_records)
		if(R["treated"])
			continue
		if(R["person_ckey"] != H.ckey && R["person_name"] != (H.real_name || H.name))
			continue
		var/etype = lowertext(R["exposure_type"])
		if(etype == "critical" || etype == "severe")
			exposure = max(exposure, EXPOSURE_SEVERE)
		else if(etype == "reality" || etype == "dimensional" || etype == "anomalous")
			exposure = max(exposure, EXPOSURE_SEVERE)
		else if(etype == "cognitive" || etype == "memetic" || etype == "cognitohazard")
			exposure = max(exposure, EXPOSURE_MODERATE)
		else
			exposure = max(exposure, EXPOSURE_LOW)
	var/status = "Stable"
	if(score < 75)
		status = "Mild Distress"
	if(score < 50)
		status = "Moderate Distress"
	if(score < 25)
		status = "Severe Distress"
	if(score < 10)
		status = "Critical"
	return list("score" = score, "status" = status, "exposure" = exposure)

/datum/controller/subsystem/scp_triage/proc/get_exposure_text(level)
	switch(level)
		if(EXPOSURE_LOW)
			return "Low"
		if(EXPOSURE_MODERATE)
			return "Moderate"
		if(EXPOSURE_SEVERE)
			return "Severe"
		if(EXPOSURE_CRITICAL)
			return "Critical"
	return "None"

/datum/computer_file/program/scp_triage
	filename = "scp_triage"
	filedesc = "SCP Medical Triage"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Report and triage patients, diagnose and treat SCP-related conditions, manage quarantine and psychological evaluations."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 1
	available_on_syndinet = 0
	required_access = ACCESS_MEDICAL_LVL1
	tgui_id = "ScpTriage"

/datum/computer_file/program/scp_triage/proc/case_ui_data(list/P)
	return list(
		"patient_id" = P["patient_id"],
		"patient_name" = P["patient_name"],
		"patient_job" = P["patient_job"],
		"condition" = P["condition"],
		"condition_label" = replacetext(P["condition"], "_", " "),
		"severity" = P["severity"],
		"source" = P["source"],
		"reporter" = P["reporter"],
		"area" = P["area"],
		"priority" = P["priority"],
		"priority_name" = scp_triage_priority_name(P["priority"]),
		"diagnosed" = P["diagnosed"],
		"diagnosis" = P["diagnosis"],
		"treatment_type" = P["treatment_type"],
		"assigned_doctor" = P["assigned_doctor"],
		"status" = P["status"],
		"status_name" = scp_triage_status_name(P["status"]),
		"time_reported" = P["time_reported"],
		"time_triaged" = P["time_triaged"],
		"time_treated" = P["time_treated"],
	)

/datum/computer_file/program/scp_triage/proc/patient_ui_data(mob/living/carbon/human/H)
	return list(
		"ref" = "\ref[H]",
		"name" = H.real_name || H.name || "Unknown",
		"job" = H.mind?.assigned_role || H.job || "Unknown",
		"brute" = round(H.getBruteLoss()),
		"fire" = round(H.getFireLoss()),
		"tox" = round(H.getToxLoss()),
		"sanity" = H.sanity ? round(H.sanity.sanity_level) : 100,
	)

/datum/computer_file/program/scp_triage/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["has_access"] = scp_triage_has_access(user)
	var/list/queue = list()
	var/list/active = list()
	var/list/quarantined = list()
	var/list/log = list()
	var/list/evals = list()
	var/list/exposures = list()
	var/list/nearby = list()
	var/list/my_stats = null
	if(SSscp_triage)
		for(var/list/P in SSscp_triage.triage_queue)
			queue += list(case_ui_data(P))
		for(var/list/P in SSscp_triage.active_cases)
			active += list(case_ui_data(P))
		for(var/list/P in SSscp_triage.quarantine_list)
			quarantined += list(case_ui_data(P))
		var/start = max(1, length(SSscp_triage.treatment_log) - 20)
		for(var/i = start to length(SSscp_triage.treatment_log))
			var/list/P = SSscp_triage.treatment_log[i]
			if(P)
				log += list(case_ui_data(P))
		for(var/list/E in SSscp_triage.evaluations)
			evals += list(list(
				"eval_id" = E["eval_id"],
				"patient_name" = E["patient_name"],
				"patient_job" = E["patient_job"],
				"evaluator_name" = E["evaluator_name"],
				"eval_type" = E["eval_type"],
				"status" = E["status"],
				"findings" = E["findings"],
				"recommendations" = E["recommendations"],
				"amnestic_recommended" = E["amnestic_recommended"],
				"sanity_score" = E["sanity_score"],
				"exposure_level" = E["exposure_level"],
				"exposure_text" = SSscp_triage.get_exposure_text(E["exposure_level"]),
				"trauma_flags" = E["trauma_flags"],
				"time_started" = E["time_started"],
				"time_completed" = E["time_completed"],
			))
		for(var/list/R in SSscp_triage.exposure_records)
			exposures += list(list(
				"record_id" = R["record_id"],
				"person_name" = R["person_name"],
				"person_job" = R["person_job"],
				"scp_encountered" = R["scp_encountered"],
				"exposure_type" = R["exposure_type"],
				"symptoms" = R["symptoms"],
				"treated" = R["treated"],
				"treatment" = R["treatment"],
			))
		data["pending_count"] = length(SSscp_triage.triage_queue)
		data["active_count"] = length(SSscp_triage.active_cases)
		data["quarantine_count"] = length(SSscp_triage.quarantine_list)
		data["total_patients_reported"] = SSscp_triage.total_patients_reported
		data["total_patients_triaged"] = SSscp_triage.total_patients_triaged
		data["total_patients_treated"] = SSscp_triage.total_patients_treated
		data["total_decontaminations"] = SSscp_triage.total_decontaminations
		data["total_quarantines"] = SSscp_triage.total_quarantines
		data["total_research_contributions"] = SSscp_triage.total_research_contributions
		data["pending_evals"] = SSscp_triage.pending_evals
		data["completed_evals"] = SSscp_triage.completed_evals
		data["amnestics_recommended"] = SSscp_triage.amnestics_recommended
		data["counseling_sessions"] = SSscp_triage.counseling_sessions
		if(ishuman(user) && user.ckey)
			my_stats = SSscp_triage.get_doctor_stats(user.ckey)
		if(ishuman(user))
			for(var/mob/living/carbon/human/H in range(7, user))
				if(H == user || H.stat == DEAD)
					continue
				nearby += list(patient_ui_data(H))
	data["queue"] = queue
	data["active_cases"] = active
	data["quarantine_list"] = quarantined
	data["treatment_log"] = log
	data["evaluations"] = evals
	data["exposure_records"] = exposures
	data["nearby_patients"] = nearby
	data["doctor_stats"] = my_stats
	return data

/datum/computer_file/program/scp_triage/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	if(!scp_triage_has_access(H))
		to_chat(H, SPAN_WARNING("Requires Medical access."))
		return TRUE
	if(!SSscp_triage)
		return TRUE
	var/mob/living/carbon/human/target = H
	if(params["target_ref"])
		var/mob/living/carbon/human/T = locate(params["target_ref"])
		if(istype(T))
			target = T
	switch(action)
		if("report_patient")
			var/condition = params["condition"] || "physical_trauma"
			var/severity = text2num(params["severity"]) || 3
			var/source = params["source"] || "Self-reported"
			SSscp_triage.report_patient(target, condition, severity, source, H)
			. = TRUE
		if("triage_patient")
			var/priority = text2num(params["priority"]) || TRIAGE_PRIORITY_UNASSIGNED
			SSscp_triage.triage_patient(params["patient_id"], priority, H)
			. = TRUE
		if("diagnose_patient")
			SSscp_triage.diagnose_patient(params["patient_id"], params["diagnosis"] || "Unspecified", params["treatment_type"] || "standard", H)
			. = TRUE
		if("treat_patient")
			SSscp_triage.treat_patient(params["patient_id"], H)
			. = TRUE
		if("perform_decontamination")
			SSscp_triage.perform_decontamination(params["patient_id"], H)
			. = TRUE
		if("quarantine_patient")
			var/duration = text2num(params["duration"]) || 120
			SSscp_triage.quarantine_patient(params["patient_id"], duration, H)
			. = TRUE
		if("release_from_quarantine")
			SSscp_triage.release_from_quarantine(params["patient_id"], H)
			. = TRUE
		if("start_evaluation")
			SSscp_triage.start_evaluation(target, H, params["eval_type"] || "Routine")
			. = TRUE
		if("complete_evaluation")
			SSscp_triage.complete_evaluation(params["eval_id"], params["findings"] || "No acute findings.", params["recommendations"] || "No action required.", params["amnestic"] || "None", H)
			. = TRUE
		if("record_exposure")
			SSscp_triage.record_exposure(target, params["scp_name"] || "Unknown", params["exposure_type"] || "unknown", params["symptoms"] || "")
			. = TRUE
		if("treat_exposure")
			SSscp_triage.treat_exposure(params["record_id"], params["treatment"] || "Medical treatment")
			. = TRUE
		if("conduct_counseling")
			SSscp_triage.conduct_counseling(target, H)
			. = TRUE
	return TRUE

#undef TRIAGE_AWAITING
#undef TRIAGE_TRIAGED
#undef TRIAGE_TREATING
#undef TRIAGE_COMPLETE
#undef TRIAGE_QUARANTINED
#undef TRIAGE_PRIORITY_UNASSIGNED
#undef TRIAGE_PRIORITY_LOW
#undef TRIAGE_PRIORITY_MEDIUM
#undef TRIAGE_PRIORITY_HIGH
#undef TRIAGE_PRIORITY_CRITICAL
#undef TRIAGE_PRIORITY_IMMEDIATE
#undef PSYCH_EVAL_PENDING
#undef PSYCH_EVAL_IN_PROGRESS
#undef PSYCH_EVAL_COMPLETE
#undef EXPOSURE_NONE
#undef EXPOSURE_LOW
#undef EXPOSURE_MODERATE
#undef EXPOSURE_SEVERE
#undef EXPOSURE_CRITICAL
