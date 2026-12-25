SUBSYSTEM_DEF(research_collaboration)
	name = "Research Collaboration"
	wait = 60 SECONDS

	var/list/zone_last_bonus = list()
	var/zone_bonus_cooldown = 5 MINUTES
	var/min_researchers = 2

/datum/controller/subsystem/research_collaboration/proc/is_researcher(mob/living/carbon/human/H)
	if(!H || !H.mind)
		return FALSE
	var/datum/job/J = H.mind.assigned_job
	if(!J && H.mind.assigned_role)
		J = SSjobs.get_by_title(H.mind.assigned_role)
	if(!J)
		return FALSE
	if(J.department_flag & SEC)
		return FALSE
	return (J.department_flag & SCI)

/datum/controller/subsystem/research_collaboration/proc/is_actively_working(mob/living/carbon/human/H)
	if(!H?.ckey)
		return FALSE
	if(SSscp_experiments)
		for(var/datum/scp_experiment_run/run in SSscp_experiments.runs)
			if(run.researcher == H)
				return TRUE
	if(SSscp_observation)
		for(var/obs_id in SSscp_observation.active_observations)
			var/list/obs = SSscp_observation.active_observations[obs_id]
			if(obs && !obs["completed"] && obs["researcher_ckey"] == H.ckey)
				return TRUE
	return FALSE

/datum/controller/subsystem/research_collaboration/fire(resumed = 0)
	if(!GLOB.scp_research_director)
		return
	var/list/zones = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.client)
			continue
		if(!is_researcher(H))
			continue
		if(!is_actively_working(H))
			continue
		var/zone = scp_zone_of(get_area(H))
		if(!zone)
			continue
		if(!zones[zone])
			zones[zone] = list()
		zones[zone] += H
	for(var/zone in zones)
		var/list/people = zones[zone]
		if(length(people) < min_researchers)
			continue
		if(world.time < (zone_last_bonus[zone] || 0) + zone_bonus_cooldown)
			continue
		zone_last_bonus[zone] = world.time
		var/bonus = (length(people) - 1) * 10
		var/credited = GLOB.scp_research_director.award_pool_points(bonus, "fieldwork:[zone]")
		var/xp_gain = 10 * length(people)
		for(var/mob/living/carbon/human/H in people)
			if(SSresearcher_progression)
				var/datum/researcher_profile/profile = SSresearcher_progression.get_profile(H.ckey)
				if(profile)
					SSresearcher_progression.award_xp(profile, xp_gain, "fieldwork_collab:[zone]")
			to_chat(H, SPAN_NOTICE("Field collaboration bonus! [length(people)] researchers actively working in [zone]. Site research +[credited], +[xp_gain] XP."))
