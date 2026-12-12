GLOBAL_LIST_INIT(scp_experiment_typepaths, list(
	/datum/scp_experiment/baseline_observation,
	/datum/scp_experiment/instrumented_assay,
	/datum/scp_experiment/controlled_exposure,
	/datum/scp_experiment/stress_assay,
	/datum/scp_experiment/scp173_blink_audit,
	/datum/scp_experiment/scp682_regeneration,
	/datum/scp_experiment/scp939_vocal_analysis,
	/datum/scp_experiment/scp049_cure_analysis,
	/datum/scp_experiment/scp096_facial_audit,
	/datum/scp_experiment/scp106_corrosion_trial,
	/datum/scp_experiment/scp966_sleep_study,
	/datum/scp_experiment/scp999_tactile_study,
	/datum/scp_experiment/scp3199_reproductive,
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

/datum/scp_experiment
	var/id = "experiment"
	var/name = "Experiment"
	var/description = ""
	var/designation = null
	var/required_tier = SCP_RESEARCH_NONE
	var/subject_required = FALSE
	var/risk = "low"
	var/points = 25
	var/duration = 60 SECONDS
	var/cooldown = 5 MINUTES
	var/insight_trigger = null
	var/steps = 3
	var/list/step_names = list("Setup", "Procedure", "Analysis")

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
		else if(SSscp_experiments.on_cooldown(designation, id))
			reasons += "On cooldown ([SSscp_experiments.cooldown_left(designation, id)]s)."
	if(subject_required)
		var/datum/dclass_request/request = get_open_dclass_request(designation)
		if(!request || request.status != DCLASS_REQUEST_ARRIVED)
			reasons += "Requires an arrived Class-D subject."
	return reasons

/datum/scp_experiment/baseline_observation
	id = "baseline_observation"
	name = "Baseline Observation"
	description = "Document the anomaly's inert state and confirm current containment assumptions."
	required_tier = SCP_RESEARCH_NONE
	risk = "low"
	points = 25
	duration = 45 SECONDS
	cooldown = 4 MINUTES

/datum/scp_experiment/instrumented_assay
	id = "instrumented_assay"
	name = "Instrumented Assay"
	description = "Deploy sensors and record quantitative readings over a sustained interval."
	required_tier = SCP_RESEARCH_PRELIMINARY
	risk = "low"
	points = 40
	duration = 75 SECONDS
	cooldown = 5 MINUTES

/datum/scp_experiment/controlled_exposure
	id = "controlled_exposure"
	name = "Controlled Class-D Exposure"
	description = "Expose a Class-D subject to the anomaly under observation and log the response."
	required_tier = SCP_RESEARCH_PRELIMINARY
	subject_required = TRUE
	risk = "medium"
	points = 60
	duration = 90 SECONDS
	cooldown = 6 MINUTES

/datum/scp_experiment/stress_assay
	id = "stress_assay"
	name = "Extreme Stress Assay"
	description = "Push the anomaly far past its safe tolerances with a Class-D subject. High yield, poor safety record."
	required_tier = SCP_RESEARCH_BASIC
	subject_required = TRUE
	risk = "extreme"
	points = 100
	duration = 120 SECONDS
	cooldown = 10 MINUTES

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
	var/awarded = definition.points
	research.add_research_points(awarded, "experiment_[definition.id]")
	if(GLOB.scp_research_tracker)
		GLOB.scp_research_tracker.log_test(research.parent, researcher, "experiment", "[definition.name] completed: +[awarded] points.")
	if(GLOB.scp_research_director)
		if(definition.insight_trigger)
			GLOB.scp_research_director.observe_event(definition.insight_trigger, designation, researcher)
		if(definition.risk == "extreme")
			GLOB.scp_research_director.on_extreme_test(designation)
		else if(definition.risk == "high")
			GLOB.scp_research_director.record_safety_violation("safety_standard")
		GLOB.scp_research_director.add_research_log("EXPERIMENT", "[key_name(researcher)] completed '[definition.name]' on SCP-[designation] (+[awarded] pts).")
	codex_on_test(designation, researcher, CODEX_DETAILED)
	if(subject && !QDELETED(subject))
		subject.complete(researcher)
	if(researcher && !QDELETED(researcher))
		to_chat(researcher, SPAN_NOTICE("Experiment '[definition.name]' complete. +[awarded] research points."))

/datum/scp_experiment_run/proc/abort(reason)
	if(status != "running")
		return
	status = "aborted"
	SSscp_experiments.runs -= src
	if(researcher && !QDELETED(researcher))
		to_chat(researcher, SPAN_WARNING("Experiment aborted: [reason]."))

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
	run.end_at = world.time + experiment.duration
	run.current_step = 1
	SSscp_experiments.runs += run
	to_chat(user, SPAN_NOTICE("You begin '[experiment.name]' on SCP-[designation]. Estimated [round(experiment.duration / 10)]s."))
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_research_log("EXPERIMENT", "[key_name(user)] began '[experiment.name]' on SCP-[designation].")
	return TRUE

/proc/abort_scp_experiment(designation, mob/user)
	for(var/datum/scp_experiment_run/run in SSscp_experiments.runs.Copy())
		if(run.designation != designation)
			continue
		if(user && run.researcher != user)
			continue
		run.abort("cancelled by operator")
		return TRUE
	return FALSE

/proc/scp_experiment_data(mob/user, designation)
	ensure_scp_experiments()
	var/list/experiments = list()
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null
	for(var/datum/scp_experiment/experiment in scp_experiments_for(designation))
		var/list/reasons = experiment.get_reasons(research, designation, user)
		experiments += list(list(
			"id" = experiment.id,
			"name" = experiment.name,
			"description" = experiment.description,
			"risk" = experiment.risk,
			"points" = experiment.points,
			"duration" = round(experiment.duration / 10),
			"required_tier" = SCP_RESEARCH_TIER_NAME(experiment.required_tier),
			"subject_required" = experiment.subject_required,
			"can_start" = !length(reasons),
			"reasons" = reasons,
		))
	var/list/active = list()
	if(SSscp_experiments)
		for(var/datum/scp_experiment_run/run in SSscp_experiments.runs)
			if(run.designation != designation)
				continue
			active += list(list(
				"id" = run.definition ? run.definition.id : "unknown",
				"name" = run.definition ? run.definition.name : "Unknown",
				"progress" = run.progress(),
				"step" = run.current_step,
				"steps" = run.definition ? run.definition.steps : 1,
				"researcher" = run.researcher ? run.researcher.real_name : "Unknown",
			))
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
