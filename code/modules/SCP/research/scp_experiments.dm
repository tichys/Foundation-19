GLOBAL_LIST_INIT(scp_experiment_typepaths, list(
	/datum/scp_experiment/baseline_observation,
	/datum/scp_experiment/field_interaction,
	/datum/scp_experiment/instrumented_assay,
	/datum/scp_experiment/controlled_exposure,
	/datum/scp_experiment/stress_assay,
	/datum/scp_experiment/cross_anomaly_test,
	/datum/scp_experiment/hypothesis_trial,
	/datum/scp_experiment/scp173_blink_audit,
	/datum/scp_experiment/scp682_regeneration,
	/datum/scp_experiment/scp939_vocal_analysis,
	/datum/scp_experiment/scp049_cure_analysis,
	/datum/scp_experiment/scp096_facial_audit,
	/datum/scp_experiment/scp106_corrosion_trial,
	/datum/scp_experiment/scp966_sleep_study,
	/datum/scp_experiment/scp999_tactile_study,
	/datum/scp_experiment/scp3199_reproductive,
	/datum/scp_experiment/scp247_affection_threshold,
	/datum/scp_experiment/scp1507_flock_dynamics,
	/datum/scp_experiment/scp082_isolation_trial,
	/datum/scp_experiment/scp079_subsystem_interrogation,
	/datum/scp_experiment/containment_audit,
	/datum/scp_experiment/scp457_combustion_assay,
	/datum/scp_experiment/scp1048_assembly_study,
	/datum/scp_experiment/scp610_infection_assay,
	/datum/scp_experiment/scp343_compliance_interview,
	/datum/scp_experiment/scp2427_starvation_study,
	/datum/scp_experiment/advanced_field_study,
	/datum/scp_experiment/comprehensive_review,
	/datum/scp_experiment/scp017_shadow_observation,
	/datum/scp_experiment/scp035_influence_trial,
	/datum/scp_experiment/scp078_compulsion_mapping,
	/datum/scp_experiment/scp080_shadow_assay,
	/datum/scp_experiment/scp105_photo_study,
	/datum/scp_experiment/scp131_escort_study,
	/datum/scp_experiment/scp1499_dimension_journal,
	/datum/scp_experiment/scp1981_broadcast_analysis,
	/datum/scp_experiment/scp527_observation,
	/datum/scp_experiment/scp513_auditory_study,
	/datum/scp_experiment/scp895_viewer_trial,
	/datum/scp_experiment/scp294_dispense_audit,
	/datum/scp_experiment/scp087_descent_telemetry,
	/datum/scp_experiment/scp008_pestilence_assay,
	/datum/scp_experiment/scp013_blue_lady_trial,
	/datum/scp_experiment/scp073_identity_interview,
	/datum/scp_experiment/scp076_sarcophagus_scan,
	/datum/scp_experiment/scp1128_water_probe,
	/datum/scp_experiment/scp1471_manifestation_log,
	/datum/scp_experiment/scp178_perception_trial,
	/datum/scp_experiment/scp2020_phase_survey,
	/datum/scp_experiment/scp2343_benevolence_study,
	/datum/scp_experiment/scp2398_kinetic_assay,
	/datum/scp_experiment/scp263_broadcast_analysis,
	/datum/scp_experiment/scp280_dark_mass_tracking,
	/datum/scp_experiment/scp347_stealth_calibration,
	/datum/scp_experiment/scp399_atomic_assay,
	/datum/scp_experiment/scp408_swarm_observation,
	/datum/scp_experiment/scp420j_psychoactive_study,
	/datum/scp_experiment/scp458_pizza_analysis,
	/datum/scp_experiment/scp500_panacea_assay,
	/datum/scp_experiment/scp5000_harness_test,
	/datum/scp_experiment/scp529_feline_observation,
	/datum/scp_experiment/scp714_ring_trial,
	/datum/scp_experiment/scp914_calibration,
	/datum/scp_experiment/scp912_armor_interview,
))

GLOBAL_LIST_EMPTY(scp_experiment_registry)

/proc/ensure_scp_experiments()
	if(length(GLOB.scp_experiment_registry))
		return
	for(var/experiment_type in GLOB.scp_experiment_typepaths)
		var/datum/scp_experiment/experiment = new experiment_type
		GLOB.scp_experiment_registry[experiment.id] = experiment

/proc/scp_experiment_get(experiment_id)
	ensure_scp_experiments()
	return GLOB.scp_experiment_registry[experiment_id]

/proc/scp_experiments_for(designation)
	ensure_scp_experiments()
	var/list/out = list()
	for(var/experiment_id in GLOB.scp_experiment_registry)
		var/datum/scp_experiment/experiment = GLOB.scp_experiment_registry[experiment_id]
		if(!experiment.designation || experiment.designation == designation)
			out += experiment
	return out

/proc/scp_researcher_has_tool(mob/living/carbon/human/user, tool_type)
	if(!ishuman(user) || !ispath(tool_type))
		return FALSE
	return istype(user.get_active_hand(), tool_type) || istype(user.get_inactive_hand(), tool_type)

/proc/scp_second_scp_in_range(designation, range_val = 8)
	if(!GLOB.scp_research_tracker)
		return FALSE
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(designation)
	var/atom/first = research && research.parent ? research.parent.parent : null
	if(!first)
		return FALSE
	for(var/atom/A in GLOB.SCP_list)
		if(!A || QDELETED(A) || A == first)
			continue
		if(!A.SCP || !A.SCP.designation || A.SCP.designation == designation)
			continue
		if(isliving(A))
			var/mob/living/L = A
			if(L.stat == DEAD)
				continue
		if(A.z == first.z && get_dist(A, first) <= range_val)
			return TRUE
	return FALSE

/datum/scp_experiment
	var/id = "experiment"
	var/name = "Experiment"
	var/description = ""
	var/designation = null
	var/required_tier = SCP_RESEARCH_NONE
	var/subject_required = FALSE
	var/requires_tool = null
	var/second_scp_required = FALSE
	var/second_scp_range = 8
	var/test_category = null
	var/risk = "low"
	var/points = 25
	var/duration = 60 SECONDS
	var/cooldown = 5 MINUTES
	var/insight_trigger = null
	var/interaction_bonus = 0
	var/steps = 3
	var/list/step_names = list("Setup", "Procedure", "Analysis")

/datum/scp_experiment/proc/equipment_label()
	if(requires_tool == /obj/item/device/scp_anomaly_scanner)
		return "an anomalous object scanner"
	if(requires_tool == /obj/item/device/scp_containment_meter)
		return "a containment meter"
	return "specialized equipment"

/datum/scp_experiment/proc/get_test_category()
	if(test_category)
		return test_category
	switch(id)
		if("baseline_observation")
			return "observation"
		if("field_interaction")
			return "interaction"
		if("instrumented_assay")
			return "passive"
		if("controlled_exposure", "stress_assay")
			return "dclass"
		if("cross_anomaly_test")
			return "crosstest"
	if(subject_required)
		return "dclass"
	return "passive"

/datum/scp_experiment/proc/get_dynamic_reason(mob/user, designation)
	if(requires_tool && !scp_researcher_has_tool(user, requires_tool))
		return "[equipment_label()] is no longer held"
	if(second_scp_required && !scp_second_scp_in_range(designation, second_scp_range))
		return "the second anomaly is no longer nearby"
	return null

/datum/scp_experiment/proc/get_reasons(datum/scp_research/research, designation, mob/user)
	var/list/reasons = list()
	if(!research)
		reasons += "No research record for this anomaly."
		return reasons
	if(research.research_level < required_tier)
		reasons += "Requires [SCP_RESEARCH_TIER_NAME(required_tier)] research tier."
	if(SSscp_experiments)
		if(SSscp_experiments.is_running(designation, id))
			reasons += "Already running."
		else if(SSscp_experiments.is_running_for_designation(designation))
			reasons += "Another procedure is already running on this anomaly."
		else if(SSscp_experiments.on_cooldown(designation, id))
			reasons += "On cooldown ([SSscp_experiments.cooldown_left(designation, id)]s)."
		if(SSscp_experiments.is_running_for_researcher(user))
			reasons += "You are already conducting another procedure."
	if(subject_required)
		var/datum/dclass_request/request = get_open_dclass_request(designation)
		if(!request || request.status != DCLASS_REQUEST_ARRIVED)
			reasons += "Requires an arrived Class-D subject."
	if(requires_tool && !scp_researcher_has_tool(user, requires_tool))
		reasons += "Requires [equipment_label()] in hand."
	if(second_scp_required && !scp_second_scp_in_range(designation, second_scp_range))
		reasons += "Requires another anomaly within [second_scp_range] tiles."
	return reasons

/datum/scp_experiment/baseline_observation
	id = "baseline_observation"
	name = "Baseline Observation"
	description = "Document the anomaly's inert state and confirm current containment assumptions."
	required_tier = SCP_RESEARCH_NONE
	risk = "low"
	points = 35
	duration = 40 SECONDS
	cooldown = 2 MINUTES

/datum/scp_experiment/field_interaction
	id = "field_interaction"
	name = "Direct Interaction Trial"
	description = "Interact with the anomaly directly under monitoring and document its reactions."
	required_tier = SCP_RESEARCH_NONE
	risk = "medium"
	points = 45
	duration = 60 SECONDS
	cooldown = 3 MINUTES

/datum/scp_experiment/instrumented_assay
	id = "instrumented_assay"
	name = "Instrumented Assay"
	description = "Deploy an anomalous object scanner and record quantitative readings over a sustained interval."
	required_tier = SCP_RESEARCH_PRELIMINARY
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "low"
	points = 50
	duration = 75 SECONDS
	cooldown = 4 MINUTES

/datum/scp_experiment/controlled_exposure
	id = "controlled_exposure"
	name = "Controlled Class-D Exposure"
	description = "Expose a Class-D subject to the anomaly under observation and log the response."
	required_tier = SCP_RESEARCH_PRELIMINARY
	subject_required = TRUE
	risk = "medium"
	points = 70
	duration = 90 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/stress_assay
	id = "stress_assay"
	name = "Extreme Stress Assay"
	description = "Push the anomaly far past its safe tolerances with a Class-D subject and an anomalous object scanner. High yield, poor safety record."
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "extreme"
	points = 110
	duration = 120 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/hypothesis_trial
	id = "hypothesis_trial"
	name = "Cross-Anomaly Hypothesis Trial"
	description = "Test a focused hypothesis about how two nearby anomalies interact, greatly improving the chance of documenting a hidden interaction."
	required_tier = SCP_RESEARCH_BASIC
	second_scp_required = TRUE
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "medium"
	points = 75
	duration = 90 SECONDS
	cooldown = 5 MINUTES
	interaction_bonus = 25
	step_names = list("Hypothesis", "Paired Trial", "Analysis")

/datum/scp_experiment/containment_audit
	id = "containment_audit"
	name = "Containment Stress Audit"
	description = "Carry a containment meter through the chamber and map integrity stress points."
	required_tier = SCP_RESEARCH_PRELIMINARY
	requires_tool = /obj/item/device/scp_containment_meter
	risk = "low"
	points = 40
	duration = 60 SECONDS
	cooldown = 3 MINUTES

/datum/scp_experiment/cross_anomaly_test
	id = "cross_anomaly_test"
	name = "Cross-Anomaly Trial"
	description = "Expose this anomaly to a second anomaly under controlled conditions and record the interaction. Requires an anomalous object scanner and another anomaly within 8 tiles."
	required_tier = SCP_RESEARCH_BASIC
	second_scp_required = TRUE
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 95
	duration = 120 SECONDS
	cooldown = 6 MINUTES

SUBSYSTEM_DEF(scp_experiments)
	name = "SCP Experiments"
	wait = 3 SECONDS
	runlevels = RUNLEVELS_DEFAULT
	var/list/runs = list()
	var/list/cooldowns = list()

/datum/controller/subsystem/scp_experiments/Initialize()
	ensure_scp_experiments()
	. = ..()

/datum/controller/subsystem/scp_experiments/fire()
	for(var/datum/scp_experiment_run/run in runs.Copy())
		run.tick()

/datum/controller/subsystem/scp_experiments/proc/key_for(designation, experiment_id)
	return "[designation]:[experiment_id]"

/datum/controller/subsystem/scp_experiments/proc/is_running(designation, experiment_id)
	for(var/datum/scp_experiment_run/run in runs)
		if(run.designation == designation && run.definition && run.definition.id == experiment_id)
			return TRUE
	return FALSE

/datum/controller/subsystem/scp_experiments/proc/is_running_for_designation(designation)
	for(var/datum/scp_experiment_run/run in runs)
		if(run.designation == designation)
			return TRUE
	return FALSE

/datum/controller/subsystem/scp_experiments/proc/is_running_for_researcher(mob/user)
	if(!user)
		return FALSE
	for(var/datum/scp_experiment_run/run in runs)
		if(run.researcher == user)
			return TRUE
	return FALSE

/datum/controller/subsystem/scp_experiments/proc/on_cooldown(designation, experiment_id)
	var/ready_at = cooldowns[key_for(designation, experiment_id)]
	return ready_at && world.time < ready_at

/datum/controller/subsystem/scp_experiments/proc/cooldown_left(designation, experiment_id)
	var/ready_at = cooldowns[key_for(designation, experiment_id)]
	return ready_at ? max(0, round((ready_at - world.time) / 10)) : 0

/datum/scp_experiment_run
	var/datum/scp_experiment/definition
	var/datum/scp_research/research
	var/designation
	var/mob/living/carbon/human/researcher
	var/datum/dclass_request/subject
	var/list/assistants = list()
	var/started_at
	var/end_at
	var/current_step = 1
	var/status = "running"

/datum/scp_experiment_run/proc/progress()
	if(end_at <= started_at)
		return 100
	return clamp(round((world.time - started_at) / (end_at - started_at) * 100), 0, 100)

/datum/scp_experiment_run/proc/tick()
	if(status != "running")
		return
	if(!definition || !research)
		abort("research record lost")
		return
	if(!researcher || QDELETED(researcher) || researcher.stat == DEAD)
		abort("researcher unavailable")
		return
	if(!scp_experiment_location_ok(researcher, designation))
		abort("researcher left the anomaly")
		return
	var/dynamic_reason = definition.get_dynamic_reason(researcher, designation)
	if(dynamic_reason)
		abort(dynamic_reason)
		return
	if(subject && (QDELETED(subject) || subject.status != DCLASS_REQUEST_ARRIVED))
		abort("Class-D subject unavailable")
		return
	var/new_step = clamp(round(progress() / 100 * definition.steps) + 1, 1, definition.steps)
	if(new_step > current_step)
		current_step = new_step
		var/step_name = (current_step <= length(definition.step_names)) ? definition.step_names[current_step] : "Analysis"
		to_chat(researcher, SPAN_NOTICE("Experiment stage [current_step]/[definition.steps]: [step_name]."))
	if(world.time >= end_at)
		complete()

/datum/scp_experiment_run/proc/complete()
	if(status != "running")
		return
	status = "complete"
	SSscp_experiments.runs -= src
	SSscp_experiments.cooldowns[SSscp_experiments.key_for(designation, definition.id)] = world.time + definition.cooldown
	if(!research)
		return
	var/progression_mult = SSresearcher_progression ? SSresearcher_progression.get_test_multiplier(researcher?.ckey, definition.get_test_category()) : 1
	var/awarded = round(definition.points * progression_mult)
	var/mishap = FALSE
	var/outcome_note = ""
	if(GLOB.scp_research_director)
		var/safety_before = GLOB.scp_research_director.safety_rating
		if(prob(scp_experiment_mishap_chance(definition, safety_before)))
			mishap = TRUE
			awarded = round(awarded * 0.75)
			var/atom/scp_atom = research.parent ? research.parent.parent : null
			if(scp_research_adjust_containment_stress(scp_atom, 10))
				outcome_note = " Complication: containment stress spiked and data yield fell 25%."
				GLOB.scp_research_director.add_research_log("SAFETY", "Procedure '[definition.name]' on SCP-[designation] suffered a containment complication under low safety conditions.")
		else if(safety_before >= 75 && (definition.risk == "low" || definition.risk == "medium"))
			awarded = round(awarded * 1.1)
			outcome_note = " Clean run: +10% yield under high safety standards."
	var/xp_gain = 0
	if(SSresearcher_progression)
		xp_gain = SSresearcher_progression.register_test(researcher, designation, "experiment", awarded)
	var/pool_gain = research.add_research_points(awarded, "experiment_[definition.id]", researcher)
	if(GLOB.scp_research_tracker)
		GLOB.scp_research_tracker.log_test(research.parent, researcher, "experiment", "[definition.name] completed: +[awarded] points (+[pool_gain] site pool, +[xp_gain] XP).")
	if(GLOB.scp_research_director)
		if(definition.insight_trigger)
			GLOB.scp_research_director.observe_event(definition.insight_trigger, designation, researcher)
		if(!mishap)
			if(definition.risk == "extreme")
				GLOB.scp_research_director.on_extreme_test(designation)
			else if(definition.risk == "high")
				GLOB.scp_research_director.record_safety_violation("safety_standard")
			else if(definition.risk == "medium")
				GLOB.scp_research_director.restore_safety(1, researcher)
			else
				GLOB.scp_research_director.restore_safety(2, researcher)
		GLOB.scp_research_director.add_research_log("EXPERIMENT", "[key_name(researcher)] completed '[definition.name]' on SCP-[designation] (+[awarded] pts).[outcome_note]")
	scp_research_grant_codex(designation, researcher, research)
	if(definition.second_scp_required && SSscp_cross_interactions && SSscp_cross_interactions.setup_complete && researcher)
		SSscp_cross_interactions.try_discover_interaction(designation, researcher.ckey, definition.interaction_bonus)
	if(subject && !QDELETED(subject))
		subject.complete(researcher)
	if(length(assistants) && SSresearcher_progression)
		var/assist_xp = (definition.risk == "high" || definition.risk == "extreme") ? 20 : 15
		for(var/assistant_ckey in assistants)
			if(!assistant_ckey || assistant_ckey == researcher?.ckey)
				continue
			var/datum/researcher_profile/assistant_profile = SSresearcher_progression.get_profile(assistant_ckey)
			if(assistant_profile)
				SSresearcher_progression.award_xp(assistant_profile, assist_xp, "experiment_assist:[definition.id]")
			for(var/client/C in GLOB.clients)
				if(C?.mob?.ckey == assistant_ckey)
					to_chat(C, SPAN_NOTICE("<b>Research Assistance:</b> You assisted '[definition.name]' on SCP-[designation] (+[assist_xp] XP)."))
					break
	if(researcher && !QDELETED(researcher))
		to_chat(researcher, SPAN_NOTICE("Experiment '[definition.name]' complete: SCP-[designation] +[awarded] | Site pool +[pool_gain] | XP +[xp_gain].[outcome_note]"))

/datum/scp_experiment_run/proc/abort(reason)
	if(status != "running")
		return
	status = "aborted"
	SSscp_experiments.runs -= src
	if(researcher && !QDELETED(researcher))
		to_chat(researcher, SPAN_WARNING("Experiment aborted: [reason]."))

/proc/scp_experiment_assistants(mob/researcher, designation)
	var/list/assistants = list()
	if(!researcher || !istype(researcher, /mob/living/carbon/human))
		return assistants
	for(var/mob/living/carbon/human/H in GLOB.human_mob_list)
		if(H == researcher || H.stat == DEAD || !H.ckey)
			continue
		if(H.z != researcher.z || get_dist(H, researcher) > 4)
			continue
		var/datum/job/job = null
		if(H.mind && H.mind.assigned_job)
			job = H.mind.assigned_job
		else if(H.job)
			job = SSjobs.get_by_title(H.job)
		if(job && !(job.department_flag & SCI))
			continue
		assistants += H.ckey
	if(assistants.len > 2)
		assistants.Cut(3)
	return assistants

/proc/scp_experiment_mishap_chance(datum/scp_experiment/definition, safety_rating)
	if(!definition)
		return 0
	var/base = 0
	switch(definition.risk)
		if("high")
			base = 25
		if("extreme")
			base = 40
		else
			return 0
	if(safety_rating >= 75)
		return 0
	if(safety_rating >= 50)
		return round(base * 0.35, 1)
	return round(base * (0.5 + (50 - safety_rating) / 50 * 0.5), 1)

/proc/scp_research_adjust_containment_stress(atom/scp_atom, amount)
	if(!scp_atom || !amount || !ismob(scp_atom))
		return FALSE
	var/mob/living/M = scp_atom
	if(M.scp_containment_system && M.scp_containment_system.stress)
		M.scp_containment_system.stress.adjust_stress(amount)
		return TRUE
	if(istype(M, /mob/living/scp))
		var/mob/living/scp/S = M
		if(S.stress_tracker)
			S.stress_tracker.adjust_stress(amount)
			return TRUE
	return FALSE

/proc/scp_experiment_location_ok(mob/tester, designation)
	if(!tester || !GLOB.scp_research_tracker)
		return FALSE
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(designation)
	return scp_test_range_ok(tester, research?.parent?.parent)

/proc/start_scp_experiment(experiment_id, mob/user, designation)
	if(!experiment_id || !user || !designation)
		return FALSE
	var/datum/scp_experiment/experiment = scp_experiment_get(experiment_id)
	if(!experiment)
		to_chat(user, SPAN_WARNING("Unknown experiment."))
		return FALSE
	if(experiment.designation && experiment.designation != designation)
		return FALSE
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null
	var/list/reasons = experiment.get_reasons(research, designation, user)
	if(length(reasons))
		to_chat(user, SPAN_WARNING("Cannot start [experiment.name]: [reasons[1]]"))
		return FALSE
	if(!scp_experiment_location_ok(user, designation))
		to_chat(user, SPAN_WARNING("You must be with the anomaly to conduct this experiment."))
		return FALSE
	var/datum/dclass_request/subject = experiment.subject_required ? get_open_dclass_request(designation) : null
	var/datum/scp_experiment_run/run = new
	run.definition = experiment
	run.research = research
	run.designation = designation
	run.researcher = user
	run.subject = subject
	run.started_at = world.time
	run.assistants = scp_experiment_assistants(user, designation)
	var/actual_duration = experiment.duration
	if(SSresearcher_progression)
		actual_duration = round(actual_duration * SSresearcher_progression.get_procedure_duration_mult(user.ckey))
	if(length(run.assistants))
		actual_duration = max(30 SECONDS, round(actual_duration * (1 - 0.15 * length(run.assistants))))
	run.end_at = world.time + actual_duration
	run.current_step = 1
	SSscp_experiments.runs += run
	to_chat(user, SPAN_NOTICE("You begin '[experiment.name]' on SCP-[designation]. Estimated [round(actual_duration / 10)]s.[length(run.assistants) ? " Assisted by [length(run.assistants)] colleague(s)." : ""]"))
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_research_log("EXPERIMENT", "[key_name(user)] began '[experiment.name]' on SCP-[designation].")
	return TRUE

/proc/abort_scp_experiment(designation, mob/user, force = FALSE)
	for(var/datum/scp_experiment_run/run in SSscp_experiments.runs.Copy())
		if(run.designation != designation)
			continue
		if(user && !force && run.researcher != user)
			continue
		run.abort("cancelled by operator")
		return TRUE
	return FALSE

/proc/scp_experiment_active_data(designation = null)
	ensure_scp_experiments()
	var/list/active = list()
	if(!SSscp_experiments)
		return active
	for(var/datum/scp_experiment_run/run in SSscp_experiments.runs)
		if(designation && run.designation != designation)
			continue
		active += list(list(
			"id" = run.definition ? run.definition.id : "unknown",
			"name" = run.definition ? run.definition.name : "Unknown",
			"designation" = run.designation,
			"progress" = run.progress(),
			"step" = run.current_step,
			"steps" = run.definition ? run.definition.steps : 1,
			"researcher" = run.researcher ? run.researcher.real_name : "Unknown",
		))
	return active

/proc/scp_experiment_data(mob/user, designation)
	ensure_scp_experiments()
	var/list/experiments = list()
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null
	for(var/datum/scp_experiment/experiment in scp_experiments_for(designation))
		var/list/reasons = experiment.get_reasons(research, designation, user)
		var/subject_ready = !experiment.subject_required
		if(experiment.subject_required)
			var/datum/dclass_request/subject_request = get_open_dclass_request(designation)
			subject_ready = !!(subject_request && subject_request.status == DCLASS_REQUEST_ARRIVED)
		experiments += list(list(
			"id" = experiment.id,
			"name" = experiment.name,
			"description" = experiment.description,
			"risk" = experiment.risk,
			"points" = experiment.points,
			"duration" = round(experiment.duration / 10),
			"required_tier" = SCP_RESEARCH_TIER_NAME(experiment.required_tier),
			"subject_required" = experiment.subject_required,
			"subject_ready" = subject_ready,
			"requires_scanner" = (experiment.requires_tool == /obj/item/device/scp_anomaly_scanner),
			"scanner_ready" = !!(!experiment.requires_tool || scp_researcher_has_tool(user, experiment.requires_tool)),
			"requires_second_scp" = experiment.second_scp_required,
			"second_scp_ready" = !!(!experiment.second_scp_required || scp_second_scp_in_range(designation, experiment.second_scp_range)),
			"can_start" = !length(reasons),
			"reasons" = reasons,
		))
	var/list/active = list()
	for(var/list/run_data in scp_experiment_active_data(designation))
		var/list/entry = run_data.Copy()
		entry -= "designation"
		active += list(entry)
	return list("experiments" = experiments, "active" = active)

/datum/scp_experiment/scp173_blink_audit
	id = "scp173_blink_audit"
	name = "Blink-Budget Audit"
	description = "Quantify the statue's movement budget with a controlled blink-decoy protocol."
	designation = "173"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "high"
	points = 60
	duration = 90 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp682_regeneration
	id = "scp682_regeneration"
	name = "Regenerative Limit Assay"
	description = "Apply graded trauma and chart the reptile's adaptive regeneration curve."
	designation = "682"
	required_tier = SCP_RESEARCH_BASIC
	risk = "high"
	points = 90
	duration = 150 SECONDS
	cooldown = 8 MINUTES
	step_names = list("Baseline", "Provocation", "Recovery")

/datum/scp_experiment/scp939_vocal_analysis
	id = "scp939_vocal_analysis"
	name = "Vocal Mimicry Analysis"
	description = "Record and decode the pack's learned vocalizations into a usable signature library."
	designation = "939"
	required_tier = SCP_RESEARCH_BASIC
	risk = "medium"
	points = 70
	duration = 120 SECONDS
	cooldown = 7 MINUTES
	insight_trigger = "n939_vocal_cords"

/datum/scp_experiment/scp049_cure_analysis
	id = "scp049_cure_analysis"
	name = "Cure Protocol Analysis"
	description = "Observe a full 'cure' procedure on a Class-D subject and isolate the transformation vector."
	designation = "049"
	required_tier = SCP_RESEARCH_ADVANCED
	subject_required = TRUE
	risk = "extreme"
	points = 110
	duration = 150 SECONDS
	cooldown = 10 MINUTES
	insight_trigger = "resurrection_pathology"
	step_names = list("Preparation", "Cure Trial", "Autopsy")

/datum/scp_experiment/scp096_facial_audit
	id = "scp096_facial_audit"
	name = "Facial Recognition Audit"
	description = "Expose a Class-D observer to a documented likeness and record the agitation response."
	designation = "096"
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	risk = "high"
	points = 85
	duration = 120 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp106_corrosion_trial
	id = "scp106_corrosion_trial"
	name = "Corrosion Resistance Trial"
	description = "Expose graded material samples to the old man's corrosion and log breakdown rates."
	designation = "106"
	required_tier = SCP_RESEARCH_ADVANCED
	risk = "extreme"
	points = 100
	duration = 150 SECONDS
	cooldown = 10 MINUTES

/datum/scp_experiment/scp966_sleep_study
	id = "scp966_sleep_study"
	name = "Sleep Deprivation Study"
	description = "Chart fatigue progression in the predator's vicinity under instrumented monitoring."
	designation = "966"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 55
	duration = 120 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp999_tactile_study
	id = "scp999_tactile_study"
	name = "Tactile Comfort Study"
	description = "Establish a positive-interaction baseline with the goo. Low yield, excellent staff morale."
	designation = "999"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 40
	duration = 75 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp3199_reproductive
	id = "scp3199_reproductive"
	name = "Reproductive Cycle Study"
	description = "Document egg-laying intervals and hatchling viability under monitored containment."
	designation = "3199"
	required_tier = SCP_RESEARCH_BASIC
	risk = "high"
	points = 75
	duration = 150 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp247_affection_threshold
	id = "scp247_affection_threshold"
	name = "Affection Threshold Study"
	description = "Observe how long SCP-247 tolerates affection from a Class-D subject before it strikes."
	designation = "247"
	required_tier = SCP_RESEARCH_PRELIMINARY
	subject_required = TRUE
	risk = "high"
	points = 70
	duration = 100 SECONDS
	cooldown = 6 MINUTES
	step_names = list("Introduce Subject", "Affection Window", "Withdrawal")

/datum/scp_experiment/scp1507_flock_dynamics
	id = "scp1507_flock_dynamics"
	name = "Flock Dynamics Survey"
	description = "Chart the flock's territorial responses, silent coordination and handler attachment."
	designation = "1507"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 50
	duration = 90 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp082_isolation_trial
	id = "scp082_isolation_trial"
	name = "Isolation Hunger Trial"
	description = "Isolate SCP-082 with a Class-D subject and document the onset of its hunger response."
	designation = "082"
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	risk = "extreme"
	points = 95
	duration = 140 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp079_subsystem_interrogation
	id = "scp079_subsystem_interrogation"
	name = "Subsystem Interrogation"
	description = "Query SCP-079 through a hardened terminal and log its responses to subsystem access prompts."
	designation = "079"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 60
	duration = 110 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp457_combustion_assay
	id = "scp457_combustion_assay"
	name = "Combustion Profile Assay"
	description = "Measure SCP-457's heat output and fuel-selection behavior under controlled observation."
	designation = "457"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "high"
	points = 75
	duration = 120 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp1048_assembly_study
	id = "scp1048_assembly_study"
	name = "Replica Assembly Study"
	description = "Monitor SCP-1048's construction behavior and document its replica-making process."
	designation = "1048"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 65
	duration = 100 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp610_infection_assay
	id = "scp610_infection_assay"
	name = "Infection Vector Assay"
	description = "Study SCP-610's flesh-conversion progression under strict isolation and record infection vectors."
	designation = "610"
	required_tier = SCP_RESEARCH_BASIC
	risk = "high"
	points = 90
	duration = 140 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp343_compliance_interview
	id = "scp343_compliance_interview"
	name = "Reality Compliance Interview"
	description = "Conduct a structured interview with SCP-343 and document its claimed capabilities."
	designation = "343"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 90 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp2427_starvation_study
	id = "scp2427_starvation_study"
	name = "Starvation Response Study"
	description = "Document SCP-2427-3's aggression curve under controlled fasting with a Class-D subject."
	designation = "2427-3"
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	risk = "high"
	points = 85
	duration = 130 SECONDS
	cooldown = 7 MINUTES

// ---------------- Tier capstone procedures ----------------

/datum/scp_experiment/advanced_field_study
	id = "advanced_field_study"
	name = "Advanced Field Study"
	description = "A sustained, instrumented study combining remote sensing and close observation to extract deep data."
	required_tier = SCP_RESEARCH_EXPERT
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "medium"
	points = 140
	duration = 180 SECONDS
	cooldown = 10 MINUTES
	step_names = list("Instrument Setup", "Long Observation", "Synthesis")

/datum/scp_experiment/comprehensive_review
	id = "comprehensive_review"
	name = "Comprehensive Review"
	description = "A full-cycle review of the anomaly's documented behavior, containment tolerances and cross-test record."
	required_tier = SCP_RESEARCH_FULL
	requires_tool = /obj/item/device/scp_containment_meter
	risk = "low"
	points = 180
	duration = 210 SECONDS
	cooldown = 12 MINUTES
	step_names = list("Records Audit", "Containment Check", "Final Report")

// ---------------- Additional anomaly-specific procedures ----------------

/datum/scp_experiment/scp017_shadow_observation
	id = "scp017_shadow_observation"
	name = "Photo-Negative Observation"
	description = "Document SCP-017's light-sensitive manifestation and map its attenuation thresholds."
	designation = "017"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp035_influence_trial
	id = "scp035_influence_trial"
	name = "Influence Resistance Trial"
	description = "Measure SCP-035's coercive influence under controlled exposure and shielding conditions."
	designation = "035"
	required_tier = SCP_RESEARCH_BASIC
	risk = "high"
	points = 85
	duration = 110 SECONDS
	cooldown = 7 MINUTES

/datum/scp_experiment/scp078_compulsion_mapping
	id = "scp078_compulsion_mapping"
	name = "Compulsion Mapping"
	description = "Track the range and intensity of SCP-078's anomalous compulsion effect."
	designation = "078"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 60
	duration = 80 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp080_shadow_assay
	id = "scp080_shadow_assay"
	name = "Shadow-Light Assay"
	description = "Characterize SCP-080's relationship with light levels and its movement patterns in darkness."
	designation = "080"
	required_tier = SCP_RESEARCH_PRELIMINARY
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 65
	duration = 90 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp105_photo_study
	id = "scp105_photo_study"
	name = "Photographic Anomaly Study"
	description = "Compare SCP-105's photographic records against site camera telemetry."
	designation = "105"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp131_escort_study
	id = "scp131_escort_study"
	name = "Escort Behavior Study"
	description = "Chart SCP-131's protective escort movements and reaction to staff presence."
	designation = "131"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 50
	duration = 60 SECONDS
	cooldown = 4 MINUTES

/datum/scp_experiment/scp1499_dimension_journal
	id = "scp1499_dimension_journal"
	name = "Dimensional Exposure Journal"
	description = "Equip a subject with recording gear to document SCP-1499's alternate environment."
	designation = "1499"
	required_tier = SCP_RESEARCH_BASIC
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 80
	duration = 110 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp1981_broadcast_analysis
	id = "scp1981_broadcast_analysis"
	name = "Broadcast Analysis"
	description = "Capture and analyze SCP-1981's narrative anomalies and their effect on viewers."
	designation = "1981"
	required_tier = SCP_RESEARCH_BASIC
	risk = "medium"
	points = 80
	duration = 100 SECONDS
	cooldown = 7 MINUTES

/datum/scp_experiment/scp527_observation
	id = "scp527_observation"
	name = "Canine Anomaly Observation"
	description = "Document SCP-527's behavior, mimicry and environmental reactions."
	designation = "527"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp513_auditory_study
	id = "scp513_auditory_study"
	name = "Auditory Vector Study"
	description = "Isolate SCP-513's acoustic vector and measure the onset of its memetic effects."
	designation = "513"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 65
	duration = 85 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp895_viewer_trial
	id = "scp895_viewer_trial"
	name = "Viewer Response Trial"
	description = "Observe SCP-895's cognitohazardous broadcast effect on a shielded subject."
	designation = "895"
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	risk = "high"
	points = 90
	duration = 120 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp294_dispense_audit
	id = "scp294_dispense_audit"
	name = "Dispense Log Audit"
	description = "Review SCP-294's dispense catalogue and test anomalous beverage synthesis."
	designation = "294"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 65 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp087_descent_telemetry
	id = "scp087_descent_telemetry"
	name = "Descent Telemetry"
	description = "Record SCP-087's stairwell geometry and entity noise signatures during instrumented probing."
	designation = "087"
	required_tier = SCP_RESEARCH_BASIC
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 95
	duration = 140 SECONDS
	cooldown = 9 MINUTES
	step_names = list("Rig Telemetry", "Descent Probe", "Recover Logs")

// ---------------- Signature procedures batch 2 ----------------

/datum/scp_experiment/scp008_pestilence_assay
	id = "scp008_pestilence_assay"
	name = "Pestilence Vector Assay"
	description = "Study SCP-008's infection vector and progression under controlled containment conditions."
	designation = "008"
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 85
	duration = 110 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp013_blue_lady_trial
	id = "scp013_blue_lady_trial"
	name = "Blue Lady Exposure Trial"
	description = "Document SCP-013's hallucinatory effects and the persistence of the Blue Lady vision."
	designation = "013"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 60
	duration = 80 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp073_identity_interview
	id = "scp073_identity_interview"
	name = "Cybernetic Identity Interview"
	description = "Interview SCP-073 to catalogue its knowledge and the scope of its harmful aura."
	designation = "073"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp076_sarcophagus_scan
	id = "scp076_sarcophagus_scan"
	name = "Sarcophagus Resonance Scan"
	description = "Instrumentally scan SCP-076's sealed sarcophagus to track its awakening cycle."
	designation = "076"
	required_tier = SCP_RESEARCH_BASIC
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 95
	duration = 130 SECONDS
	cooldown = 9 MINUTES

/datum/scp_experiment/scp1128_water_probe
	id = "scp1128_water_probe"
	name = "Water-Borne Manifestation Probe"
	description = "Monitor SCP-1128's activity through contained water samples and acoustic sensors."
	designation = "1128"
	required_tier = SCP_RESEARCH_PRELIMINARY
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 75
	duration = 100 SECONDS
	cooldown = 7 MINUTES

/datum/scp_experiment/scp1471_manifestation_log
	id = "scp1471_manifestation_log"
	name = "Application Manifestation Log"
	description = "Track SCP-1471's manifestation frequency and psychological effect on a monitored device."
	designation = "1471"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp178_perception_trial
	id = "scp178_perception_trial"
	name = "Entity Perception Trial"
	description = "Document the entities perceived through SCP-178 and their interactions with observers."
	designation = "178"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 60
	duration = 80 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp2020_phase_survey
	id = "scp2020_phase_survey"
	name = "Spatial Phase Survey"
	description = "Measure SCP-2020's phasing effects and resulting spatial distortions."
	designation = "2020"
	required_tier = SCP_RESEARCH_BASIC
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "medium"
	points = 75
	duration = 100 SECONDS
	cooldown = 7 MINUTES

/datum/scp_experiment/scp2343_benevolence_study
	id = "scp2343_benevolence_study"
	name = "Benevolence Effect Study"
	description = "Record SCP-2343's calming influence on nearby anomalies and personnel."
	designation = "2343"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 50
	duration = 65 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp2398_kinetic_assay
	id = "scp2398_kinetic_assay"
	name = "Kinetic Impact Assay"
	description = "Measure the anomalous force imparted by SCP-2398 against test targets."
	designation = "2398"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "medium"
	points = 60
	duration = 75 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp263_broadcast_analysis
	id = "scp263_broadcast_analysis"
	name = "Quiz Broadcast Analysis"
	description = "Analyze SCP-263's broadcast patterns and contestant response data."
	designation = "263"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 65 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp280_dark_mass_tracking
	id = "scp280_dark_mass_tracking"
	name = "Dark Mass Tracking"
	description = "Track SCP-280's movement patterns through lit and shadowed containment sectors."
	designation = "280"
	required_tier = SCP_RESEARCH_BASIC
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 80
	duration = 110 SECONDS
	cooldown = 8 MINUTES

/datum/scp_experiment/scp347_stealth_calibration
	id = "scp347_stealth_calibration"
	name = "Invisibility Detection Calibration"
	description = "Calibrate sensor arrays against SCP-347's invisibility and measure detection thresholds."
	designation = "347"
	required_tier = SCP_RESEARCH_PRELIMINARY
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "medium"
	points = 60
	duration = 80 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp399_atomic_assay
	id = "scp399_atomic_assay"
	name = "Atomic Manipulation Assay"
	description = "Study SCP-399's atomic manipulation limits under strictly controlled trials."
	designation = "399"
	required_tier = SCP_RESEARCH_ADVANCED
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "high"
	points = 105
	duration = 150 SECONDS
	cooldown = 10 MINUTES

/datum/scp_experiment/scp408_swarm_observation
	id = "scp408_swarm_observation"
	name = "Swarm Behavior Observation"
	description = "Observe SCP-408's swarm dynamics and the way it obscures nearby objects."
	designation = "408"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp420j_psychoactive_study
	id = "scp420j_psychoactive_study"
	name = "Psychoactive Profile Study"
	description = "Document the psychoactive and perceptual effects of controlled SCP-420-J exposure."
	designation = "420-J"
	required_tier = SCP_RESEARCH_PRELIMINARY
	subject_required = TRUE
	risk = "low"
	points = 50
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp458_pizza_analysis
	id = "scp458_pizza_analysis"
	name = "Infinite Pizza Analysis"
	description = "Analyze the composition and anomalous persistence of SCP-458's generated food."
	designation = "458"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 45
	duration = 60 SECONDS
	cooldown = 4 MINUTES

/datum/scp_experiment/scp500_panacea_assay
	id = "scp500_panacea_assay"
	name = "Panacea Composition Assay"
	description = "Non-destructively scan an SCP-500 pill to map its broad-spectrum curative properties."
	designation = "500"
	required_tier = SCP_RESEARCH_ADVANCED
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "low"
	points = 100
	duration = 160 SECONDS
	cooldown = 10 MINUTES

/datum/scp_experiment/scp5000_harness_test
	id = "scp5000_harness_test"
	name = "Exclusion Harness Field Test"
	description = "Evaluate SCP-5000's anomalous exclusion field using containment-monitor telemetry."
	designation = "5000"
	required_tier = SCP_RESEARCH_ADVANCED
	requires_tool = /obj/item/device/scp_containment_meter
	risk = "medium"
	points = 120
	duration = 170 SECONDS
	cooldown = 10 MINUTES

/datum/scp_experiment/scp529_feline_observation
	id = "scp529_feline_observation"
	name = "Feline Anomaly Observation"
	description = "Observe SCP-529's behavior and document its anomalous anatomy and movement."
	designation = "529"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 45
	duration = 60 SECONDS
	cooldown = 4 MINUTES

/datum/scp_experiment/scp714_ring_trial
	id = "scp714_ring_trial"
	name = "Resistive Ring Trial"
	description = "Measure SCP-714's resistance to anomalous influence and document side effects."
	designation = "714"
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 55
	duration = 70 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/scp914_calibration
	id = "scp914_calibration"
	name = "Refinement Settings Calibration"
	description = "Calibrate SCP-914's clockwork settings and document refinement consistency."
	designation = "914"
	required_tier = SCP_RESEARCH_PRELIMINARY
	requires_tool = /obj/item/device/scp_anomaly_scanner
	risk = "low"
	points = 55
	duration = 80 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/scp912_armor_interview
	id = "scp912_armor_interview"
	name = "Sentient Armor Interview"
	description = "Interview SCP-912 to document its sentient law-enforcement behavior and duties."
	designation = "912"
	required_tier = SCP_RESEARCH_BASIC
	risk = "low"
	points = 65
	duration = 80 SECONDS
	cooldown = 6 MINUTES
