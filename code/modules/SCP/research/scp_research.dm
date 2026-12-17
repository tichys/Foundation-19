GLOBAL_DATUM_INIT(scp_research_tracker, /datum/scp_research_tracker, new)

/datum/scp_research_tracker
	var/list/research_datums = list()
	var/list/breach_log = list()
	var/list/test_log = list()
	var/total_breaches_this_round = 0

/datum/scp_research_tracker/proc/get_research(designation)
	return research_datums["[designation]"]

/datum/scp_research_tracker/proc/register_scp(datum/scp/scp_datum)
	if(!scp_datum || !scp_datum.designation)
		return
	var/key = "[scp_datum.designation]"
	if(research_datums[key])
		return
	var/datum/scp_research/research = new(scp_datum)
	research_datums[key] = research
	return research

/datum/scp_research_tracker/proc/log_breach(datum/scp/scp_datum, area/breached_from)
	if(!scp_datum)
		return
	total_breaches_this_round++
	breach_log += list(list(
		"designation" = scp_datum.designation,
		"name" = scp_datum.name,
		"classification" = scp_datum.classification,
		"time" = station_time_timestamp(),
		"world_time" = world.time,
		"area" = breached_from ? breached_from.name : "Unknown"
	))

/datum/scp_research_tracker/proc/log_test(datum/scp/scp_datum, mob/tester, test_type, result_summary)
	if(!scp_datum)
		return
	test_log += list(list(
		"designation" = scp_datum.designation,
		"name" = scp_datum.name,
		"tester" = tester ? tester.name : "Unknown",
		"test_type" = test_type,
		"result" = result_summary,
		"time" = station_time_timestamp(),
		"world_time" = world.time
	))

/datum/scp_research_tracker/proc/get_all_scp_data()
	var/list/data = list()
	for(var/key in research_datums)
		var/datum/scp_research/research = research_datums[key]
		if(!research)
			continue
		data += list(research.get_data())
	return data

/datum/scp_research_tracker/proc/get_active_breaches()
	var/list/breaches = list()
	for(var/key in research_datums)
		var/datum/scp_research/research = research_datums[key]
		if(!research)
			continue
		if(research.containment_status == SCP_BREACHED)
			breaches += list(research.get_data())
	return breaches

/datum/scp_research
	var/datum/scp/parent
	var/designation
	var/research_level = SCP_RESEARCH_NONE
	var/research_points = 0
	var/containment_status = SCP_UNKNOWN
	var/times_breached = 0
	var/last_breach_time = 0
	var/last_test_time = 0
	var/test_cooldown = 2 MINUTES
	var/containment_rating = SCP_RATING_A
	var/list/containment_history = list()
	var/list/discovered_interactions = list()
	var/last_contained_time = 0
	var/total_time_breached = 0
	var/breach_start_time = 0
	/// Set after the first breach->recontain cycle pays out, so repeated
	/// recontainments of the same SCP award no further research points.
	var/breach_resolution_awarded = FALSE
	/// Per-ckey D-Class test count this round - feeds the dclass_empathy insight.
	var/static/list/dclass_tests_this_round = list()

/datum/scp_research/New(datum/scp/scp_datum)
	if(!scp_datum)
		return
	parent = scp_datum
	designation = scp_datum.designation
	containment_status = SCP_UNKNOWN

/datum/scp_research/Destroy()
	var/datum/scp_research_tracker/tracker = GLOB.scp_research_tracker
	if(tracker && tracker.research_datums["[designation]"] == src)
		tracker.research_datums -= "[designation]"
	parent = null
	return ..()

/datum/scp_research/proc/add_research_points(amount, source)
	if(research_level >= SCP_RESEARCH_FULL)
		return
	research_points += amount
	check_tier_upgrade()
	// Site research overhaul: all point earnings also feed the site pool
	// and any active research projects targeting this SCP.
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.on_points_earned(src, amount, source)
		// Research web: insight triggers keyed on point sources.
		switch(source)
			if("scanner_observation")
				scanner_observation_count++
				if(scanner_observation_count >= 15)
					GLOB.scp_research_director.observe_event("anomaly_residual_charge", designation, null)
			if("cross_interaction_discovery")
				GLOB.scp_research_director.observe_event("cross_anomaly_discovery", designation, null)

/datum/scp_research
	var/scanner_observation_count = 0

/datum/scp_research/proc/check_tier_upgrade()
	var/next_tier = research_level + 1
	if(next_tier > SCP_RESEARCH_FULL)
		return
	var/threshold = SCP_RESEARCH_THRESHOLDS[next_tier]
	if(research_points >= threshold)
		research_level = next_tier
		SEND_SIGNAL(parent, COMSIG_SCP_RESEARCH_UPDATE, src)
		if(parent && parent.parent)
			log_and_message_staff("SCP-[designation] research has advanced to [SCP_RESEARCH_TIER_NAME(research_level)] tier!")
			for(var/mob/living/carbon/human/H in GLOB.human_mob_list)
				var/datum/job/job = SSjobs.get_by_title(H.job)
				if(job && (job.department_flag & SCI))
					to_chat(H, SPAN_NOTICE("<b>Research Alert:</b> SCP-[designation] research has advanced to [SCP_RESEARCH_TIER_NAME(research_level)] tier."))

/datum/scp_research/proc/can_test()
	return world.time >= (last_test_time + test_cooldown)

/proc/scp_test_range_ok(mob/tester, atom/scp_atom)
	if(!tester || !scp_atom || QDELETED(scp_atom))
		return FALSE
	if(!istype(tester) || tester.stat == DEAD)
		return FALSE
	var/turf/turf_user = get_turf(tester)
	var/turf/turf_scp = get_turf(scp_atom)
	if(!turf_user || !turf_scp || turf_user.z != turf_scp.z)
		return FALSE
	if(get_area(turf_user) == get_area(turf_scp))
		return TRUE
	if(get_dist(turf_user, turf_scp) <= 15)
		return TRUE
	if(get_dist(turf_user, turf_scp) <= 20 && (turf_scp in view(20, tester)))
		return TRUE
	return FALSE

/datum/scp_research/proc/perform_test(mob/tester, test_type, risk_level)
	if(!can_test())
		return FALSE
	var/atom/scp_atom = parent?.parent
	if(!scp_atom || QDELETED(scp_atom))
		return FALSE
	if(!scp_test_range_ok(tester, scp_atom))
		to_chat(tester, SPAN_WARNING("You must be at SCP-[designation]'s containment chamber to conduct a test."))
		return FALSE
	if(SSethics && SSethics.manager && (risk_level == "high" || risk_level == "extreme") && !SSethics.manager.can_research_non_safe(tester.ckey))
		to_chat(tester, SPAN_WARNING("Your ethics clearance is too low to authorize [risk_level]-risk testing."))
		return FALSE
	// D-class tests consume a request whose subject has actually arrived.
	if(test_type == "dclass")
		var/datum/dclass_request/request = null
		for(var/datum/dclass_request/R in GLOB.dclass_requests)
			if(R.scp_designation == designation && R.status == DCLASS_REQUEST_ARRIVED)
				request = R
				break
		if(!request)
			to_chat(tester, SPAN_WARNING("No Class-D subject is present in the chamber. File a request and wait for security to escort one before running a D-Class test."))
			return FALSE
		request.complete(tester)
		if(QDELETED(tester) || tester.stat == DEAD)
			return FALSE
	last_test_time = world.time
	var/point_multiplier = 1
	switch(test_type)
		if("observation")
			point_multiplier = 0.5
		if("passive")
			point_multiplier = 1
		if("interaction")
			point_multiplier = 2
		if("dclass")
			point_multiplier = 3
		if("crosstest")
			point_multiplier = 4
	switch(risk_level)
		if("low")
			point_multiplier *= 1
		if("medium")
			point_multiplier *= 1.5
		if("high")
			point_multiplier *= 2
		if("extreme")
			point_multiplier *= 3
	var/progression_mult = SSresearcher_progression ? SSresearcher_progression.get_test_multiplier(tester?.ckey, test_type) : 1
	var/points = round(25 * point_multiplier * progression_mult)
	if(SSresearcher_progression)
		SSresearcher_progression.register_test(tester, designation, test_type, points)
	if(SSethics && SSethics.manager)
		var/datum/ethics_manager/ethics = SSethics.manager
		var/project_name = "SCP-[designation] [test_type] test ([risk_level] risk)"
		if(risk_level == "extreme" || risk_level == "high" || test_type == "crosstest")
			var/violation = (risk_level == "extreme") ? "major" : "moderate"
			var/penalty = (risk_level == "extreme") ? 20 : 10
			ethics.record_unethical_research(tester, project_name, violation, penalty)
			if(SSfacility_morale)
				SSfacility_morale.add_morale_modifier("unethical_test_[world.time]", -3, "all", 4 MINUTES, 0)
			if(SSdepartment_reputation)
				SSdepartment_reputation.adjust_reputation("Science", -2, "unethical_test")
		else
			ethics.record_ethical_research(tester, project_name, 3)
			if(SSfacility_morale)
				SSfacility_morale.add_morale_modifier("ethical_test_[world.time]", 1, "all", 2 MINUTES, 0)
			if(SSdepartment_reputation)
				SSdepartment_reputation.adjust_reputation("Science", 1, "ethical_test")
	add_research_points(points, "test_[test_type]")
	var/area/test_area = get_area(scp_atom)
	var/test_area_name = test_area ? test_area.name : "Unknown"
	GLOB.scp_research_tracker.log_test(parent, tester, test_type, "+[points] points ([risk_level] risk) in [test_area_name]")
	// Codex: tests advance personal knowledge to detailed.
	codex_on_test(designation, tester, CODEX_DETAILED)
	// Research web: insight triggers fired by test activities.
	if(GLOB.scp_research_director)
		if(risk_level == "extreme")
			GLOB.scp_research_director.observe_event("extreme_stress", designation, tester)
		if(test_type == "dclass")
			dclass_tests_this_round[tester.ckey] = (dclass_tests_this_round[tester.ckey] || 0) + 1
			if(dclass_tests_this_round[tester.ckey] >= 5)
				GLOB.scp_research_director.observe_event("dclass_empathy", designation, tester)
	// Cross-SCP interactions: testing an SCP may discover a hidden pairing.
	if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete && tester)
		SSscp_cross_interactions.try_discover_interaction(designation, tester.ckey)
	// Safety: extreme-risk tests damage the site safety rating.
	if(risk_level == "extreme" && GLOB.scp_research_director)
		GLOB.scp_research_director.on_extreme_test(designation)
	return points

/datum/scp_research/proc/set_containment_status(new_status)
	var/old_status = containment_status
	if(old_status == new_status)
		return
	if(new_status == SCP_BREACHED && parent && parent.classification == SCP_SAFE)
		return
	var/quiet_subject = parent && !parent.is_alertable_containment()
	containment_status = new_status
	containment_history += list(list(
		"status" = new_status,
		"time" = station_time_timestamp(),
		"world_time" = world.time
	))
	if(quiet_subject)
		return
	if(new_status == SCP_BREACHED)
		times_breached++
		last_breach_time = world.time
		breach_start_time = world.time
		var/area/A = parent ? get_area(parent.parent) : null
		GLOB.scp_research_tracker.log_breach(parent, A)
		SEND_SIGNAL(parent, COMSIG_CONTAINMENT_BREACH, src, parent)
		// The hook expects the SCP ATOM (it reads atom.SCP for the
		// classification); parent is the /datum/scp -- pass parent.parent.
		hook_scp_breach(designation, parent?.parent)
		update_containment_rating()
	else if(new_status == SCP_CONTAINED && old_status == SCP_BREACHED)
		last_contained_time = world.time
		if(breach_start_time)
			total_time_breached += (world.time - breach_start_time)
			breach_start_time = 0
		if(!breach_resolution_awarded)
			breach_resolution_awarded = TRUE
			add_research_points(50, "breach_resolution")
		// Research web: swift recontainment is an insight trigger.
		if(GLOB.scp_research_director && (world.time - last_breach_time) < 5 MINUTES)
			GLOB.scp_research_director.observe_event("breach_psychology", designation, null)
		SEND_SIGNAL(parent, COMSIG_CONTAINMENT_RECONTAINED, src, parent)
		hook_scp_recontained(designation, parent)
		update_containment_rating()

/datum/scp_research/proc/update_containment_rating()
	if(times_breached == 0)
		containment_rating = SCP_RATING_A
		return
	var/avg_response_time = total_time_breached / max(times_breached, 1)
	switch(times_breached)
		if(1)
			if(avg_response_time < 5 MINUTES)
				containment_rating = SCP_RATING_B
			else
				containment_rating = SCP_RATING_C
		if(2)
			if(avg_response_time < 5 MINUTES)
				containment_rating = SCP_RATING_C
			else
				containment_rating = SCP_RATING_D
		if(3 to 5)
			containment_rating = SCP_RATING_D
		else
			containment_rating = SCP_RATING_F

/datum/scp_research/proc/get_data()
	return list(
		"designation" = designation,
		"name" = parent ? parent.name : "Unknown",
		"classification" = parent ? parent.classification : "Unknown",
		"research_level" = research_level,
		"research_points" = research_points,
		"next_threshold" = (research_level < SCP_RESEARCH_FULL) ? SCP_RESEARCH_THRESHOLDS[research_level + 1] : 0,
		"containment_status" = containment_status,
		"times_breached" = times_breached,
		"containment_rating" = containment_rating,
		"can_test" = can_test(),
		"test_cooldown_remaining" = max(0, (last_test_time + test_cooldown) - world.time)
	)

/datum/scp_research/proc/get_tier_name()
	return SCP_RESEARCH_TIER_NAME(research_level)
