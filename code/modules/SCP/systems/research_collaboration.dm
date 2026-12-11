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

/datum/controller/subsystem/research_collaboration/fire(resumed = 0)
	if(!GLOB.scp_research_director)
		return
	var/list/zones = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.client)
			continue
		if(!is_researcher(H))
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
		var/bonus = (length(people) - 1) * 2
		var/credited = GLOB.scp_research_director.award_pool_points(bonus, "collaboration:[zone]")
		for(var/mob/living/carbon/human/H in people)
			to_chat(H, SPAN_NOTICE("Collaboration bonus! [length(people)] researchers in [zone]. Site research +[credited]."))
