SUBSYSTEM_DEF(scp_observation)
	name = "SCP Observation"
	wait = 20 SECONDS

	var/list/active_observations = list()
	var/list/observation_log = list()
	var/total_observations = 0
	var/list/discovery_log = list()

/datum/controller/subsystem/scp_observation/proc/find_mob(ckey)
	if(!ckey)
		return null
	for(var/client/C in GLOB.clients)
		if(C.ckey == ckey)
			return C.mob
	return null

/proc/find_scp_mob_by_designation(designation)
	if(!designation)
		return null
	for(var/atom/A in GLOB.SCP_list)
		if(!A.SCP || A.SCP.designation != designation)
			continue
		if(istype(A, /mob/living))
			return A
	return null

/datum/controller/subsystem/scp_observation/proc/begin_observation(mob/living/carbon/human/researcher, scp_id)
	if(!ishuman(researcher) || !scp_id)
		return FALSE
	for(var/obs_id in active_observations)
		var/list/obs = active_observations[obs_id]
		if(obs["completed"])
			continue
		if(obs["researcher_ckey"] == researcher.ckey)
			to_chat(researcher, SPAN_WARNING("You are already conducting an observation. Finish it before starting another."))
			return FALSE
		if(obs["scp_id"] == scp_id)
			to_chat(researcher, SPAN_WARNING("SCP-[scp_id] is already under active observation."))
			return FALSE
	var/obs_id = "obs_[world.time]_[researcher.ckey]"
	active_observations[obs_id] = list(
		"obs_id" = obs_id,
		"researcher" = researcher.real_name,
		"researcher_ckey" = researcher.ckey,
		"scp_id" = scp_id,
		"start_time" = world.time,
		"duration" = 0,
		"max_duration" = 120 SECONDS,
		"discovery_chance" = 10,
		"completed" = FALSE,
	)
	total_observations++
	to_chat(researcher, SPAN_NOTICE("Observation of SCP-[scp_id] initiated. Maintain proximity for research data."))
	log_observation(obs_id, "started", scp_id, researcher.real_name)
	return obs_id

/datum/controller/subsystem/scp_observation/fire(resumed = 0)
	var/list/obs_ids = active_observations.Copy()
	for(var/obs_id in obs_ids)
		var/list/obs = active_observations[obs_id]
		if(!obs || obs["completed"])
			active_observations -= obs_id
			continue
		process_observation(obs_id, obs)
		if(active_observations[obs_id] && active_observations[obs_id]["completed"])
			active_observations -= obs_id

/datum/controller/subsystem/scp_observation/proc/process_observation(obs_id, list/obs)
	obs["duration"] += wait
	if(obs["duration"] >= obs["max_duration"])
		complete_observation(obs_id)
		return
	var/mob/living/carbon/human/H = find_mob(obs["researcher_ckey"])
	if(!H || H.stat == DEAD)
		obs["completed"] = TRUE
		log_observation(obs_id, "interrupted_player_lost", obs["scp_id"], obs["researcher"])
		return
	var/scp_id = obs["scp_id"]
	var/mob/living/S = find_scp_mob_by_designation(scp_id)
	if(!S || get_dist(H, S) > 7)
		obs["completed"] = TRUE
		to_chat(H, SPAN_WARNING("Observation of SCP-[scp_id] interrupted - target out of range."))
		log_observation(obs_id, "interrupted_range", scp_id, obs["researcher"])
		return
	if(prob(obs["discovery_chance"]) && SSscp_personality)
		SSscp_personality.scan_for_trait(H, scp_id)
		discovery_log += list(list(
			"scp_id" = scp_id,
			"discoverer" = H.real_name,
			"time" = time2text(world.time, "hh:mm:ss"),
		))
		if(length(discovery_log) > 100)
			discovery_log.Cut(1, 25)

/datum/controller/subsystem/scp_observation/proc/complete_observation(obs_id)
	var/list/obs = active_observations[obs_id]
	obs["completed"] = TRUE
	var/mob/living/carbon/human/H = find_mob(obs["researcher_ckey"])
	var/scp_id = obs["scp_id"]
	var/duration_seconds = round(obs["duration"] / 10)
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(scp_id) : null
	var/progression_mult = SSresearcher_progression ? SSresearcher_progression.get_test_multiplier(H?.ckey, "observation") : 1
	var/points = round(30 * progression_mult)
	var/pool_gain = 0
	var/xp_gain = 0
	if(research)
		pool_gain = research.add_research_points(points, "observation_program", H)
	if(SSresearcher_progression)
		xp_gain = SSresearcher_progression.register_test(H, scp_id, "observation", points)
	if(H)
		scp_research_grant_codex(scp_id, H, research)
		if(research && GLOB.scp_research_tracker)
			GLOB.scp_research_tracker.log_test(research.parent, H, "observation", "Observation program completed: +[points] points (+[pool_gain] site pool, +[xp_gain] XP).")
		if(GLOB.scp_research_director)
			GLOB.scp_research_director.restore_safety(1)
		to_chat(H, SPAN_NOTICE("Observation of SCP-[scp_id] complete ([duration_seconds]s): SCP points +[points] | Site pool +[pool_gain] | XP +[xp_gain]."))
	log_observation(obs_id, "completed", scp_id, obs["researcher"])
	active_observations -= obs_id

/datum/controller/subsystem/scp_observation/proc/log_observation(obs_id, event, scp_id, researcher)
	observation_log += list(list(
		"obs_id" = obs_id,
		"event" = event,
		"scp_id" = scp_id,
		"researcher" = researcher,
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	if(length(observation_log) > 200)
		observation_log.Cut(1, 50)

/datum/computer_file/program/scp_observation
	filename = "scp_observation"
	filedesc = "SCP Observation"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Initiate structured observation protocols to gradually identify an SCP's behavioural traits."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_SCIENCE_LVL1
	tgui_id = "ScpObservation"

/datum/computer_file/program/scp_observation/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/observing = list()
	for(var/obs_id in SSscp_observation.active_observations)
		var/list/obs = SSscp_observation.active_observations[obs_id]
		if(obs["completed"])
			continue
		observing[obs["scp_id"]] = TRUE
	var/list/scps = list()
	for(var/atom/A in GLOB.SCP_list)
		if(!A.SCP || !A.SCP.designation)
			continue
		scps += list(list("scp_id" = A.SCP.designation, "observed" = observing[A.SCP.designation] ? TRUE : FALSE))
	data["scps"] = scps
	var/list/active = list()
	for(var/obs_id in SSscp_observation.active_observations)
		var/list/obs = SSscp_observation.active_observations[obs_id]
		if(obs["completed"])
			continue
		active += list(list(
			"obs_id" = obs_id,
			"researcher" = obs["researcher"],
			"scp_id" = obs["scp_id"],
			"duration" = round(obs["duration"] / 10),
			"max_duration" = round(obs["max_duration"] / 10),
		))
	data["active_observations"] = active
	data["total_observations"] = SSscp_observation.total_observations
	return data

/datum/computer_file/program/scp_observation/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SCIENCE_LVL1 in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Science access."))
		return TRUE
	if(action == "begin")
		SSscp_observation.begin_observation(H, params["scp_id"])
		. = TRUE
	return TRUE
