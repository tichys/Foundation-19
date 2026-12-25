#define METRIC_DEPT_COMMAND "Command"
#define METRIC_DEPT_SECURITY "Security"
#define METRIC_DEPT_ENGINEERING "Engineering"
#define METRIC_DEPT_MEDICAL "Medical"
#define METRIC_DEPT_SCIENCE "Science"
#define METRIC_DEPT_LOGISTICS "Logistics"
#define METRIC_DEPT_CIVILIAN "Civilian"
#define METRIC_DEPT_CONTAINMENT "Containment"
#define METRIC_DEPT_SYNTHETIC "Synthetic"
#define METRIC_DEPT_UNKNOWN "Unknown"
#define METRIC_DEPT_EVERYONE "Everyone"

#define METRIC_REGION_PLAYER_MAIN_AREA "player_main_area"
#define METRIC_REGION_STATION "station"
#define METRIC_REGION_OFFSTATION "offstation"
#define METRIC_REGION_UNIVERSAL "universal"

GLOBAL_DATUM_INIT(round_metric, /datum/metric, new)

/datum/metric
	var/list/departments = list(
		METRIC_DEPT_COMMAND,
		METRIC_DEPT_SECURITY,
		METRIC_DEPT_ENGINEERING,
		METRIC_DEPT_MEDICAL,
		METRIC_DEPT_SCIENCE,
		METRIC_DEPT_LOGISTICS,
		METRIC_DEPT_CIVILIAN,
		METRIC_DEPT_CONTAINMENT,
		METRIC_DEPT_SYNTHETIC,
	)


/datum/metric/proc/assess_player_activity(mob/M)
	. = 100
	if(!M)
		return 0
	if(!M.client)
		return 0
	var/afk = M.client.is_afk(1 MINUTE)
	if(afk)
		switch(afk)
			if(1 MINUTE to 10 MINUTES)
				. -= round(afk / 200, 1)
			if(10 MINUTES to 30 MINUTES)
				. -= round(afk / 150, 1)
			if(30 MINUTES to INFINITY)
				. -= 100
	. = max(., 0)

/datum/metric/proc/assess_department(department)
	if(!department)
		return 0
	var/departmental_activity = 0
	var/departmental_size = 0
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client)
			continue
		if(!(department in get_mob_departments(M)))
			continue
		departmental_activity += assess_player_activity(M)
		departmental_size++
	if(departmental_size)
		departmental_activity = departmental_activity / departmental_size
	return departmental_activity

/datum/metric/proc/assess_all_departments(cutoff_number = 3, list/department_blacklist = list())
	var/list/activity = list()
	for(var/department in departments)
		activity[department] = assess_department(department)
	var/list/most_active_departments = list()
	var/highest_activity = null
	var/highest_number = 0
	for(var/i = 1, i <= cutoff_number, i++)
		for(var/department in activity)
			if(department in department_blacklist)
				continue
			if(activity[department] > highest_number && activity[department] > 0)
				highest_activity = department
				highest_number = activity[department]
		if(highest_activity)
			most_active_departments.Add(highest_activity)
			activity.Remove(highest_activity)
			highest_activity = null
			highest_number = 0
	return most_active_departments

/datum/metric/proc/assess_all_living_mobs()
	. = 0
	var/num = 0
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || !L.client)
			continue
		. += assess_player_activity(L)
		num++
	if(num)
		. = round(. / num, 0.1)

/datum/metric/proc/assess_all_dead_mobs()
	. = 0
	var/num = 0
	for(var/mob/observer/ghost/G in GLOB.player_list)
		if(QDELETED(G) || !G.client)
			continue
		. += assess_player_activity(G)
		num++
	if(num)
		. = round(. / num, 0.1)

/datum/metric/proc/is_outdoor_turf(turf/T)
	if(!T || isspaceturf(T))
		return FALSE
	if(GLOB.using_map && (T.z in GLOB.using_map.station_levels))
		return FALSE
	return TRUE

/datum/metric/proc/assess_all_outdoor_mobs()
	. = 0
	var/num = 0
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || !L.client)
			continue
		if(!is_outdoor_turf(get_turf(L)))
			continue
		. += assess_player_activity(L)
		num++
	if(num)
		. = round(. / num, 0.1)

/datum/metric/proc/get_mob_regions(mob/M)
	var/list/regions = list(METRIC_REGION_UNIVERSAL)
	var/turf/T = get_turf(M)
	if(!T)
		return regions
	if(GLOB.using_map && (T.z in GLOB.using_map.station_levels))
		regions = list(METRIC_REGION_PLAYER_MAIN_AREA, METRIC_REGION_STATION, METRIC_REGION_UNIVERSAL)
	else if(!isspaceturf(T))
		regions = list(METRIC_REGION_OFFSTATION, METRIC_REGION_UNIVERSAL)
	return regions

/datum/metric/proc/assess_player_regions()
	. = list()
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || !L.client)
			continue
		var/activity = assess_player_activity(L)
		for(var/region in get_mob_regions(L))
			.[region] += activity
	if(.[METRIC_REGION_UNIVERSAL])
		.[METRIC_REGION_UNIVERSAL] = round(.[METRIC_REGION_UNIVERSAL] / 2, 0.1)


/datum/metric/proc/count_all_outdoor_mobs(cutoff = 75)
	var/num = 0
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || !L.client)
			continue
		if(!is_outdoor_turf(get_turf(L)))
			continue
		if(assess_player_activity(L) >= cutoff)
			num++
	return num

/datum/metric/proc/count_all_space_mobs(cutoff = 75, respect_z = TRUE)
	var/num = 0
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || !L.client)
			continue
		var/turf/T = get_turf(L)
		if(!T || !isspaceturf(T))
			continue
		if(respect_z && GLOB.using_map && !(T.z in GLOB.using_map.station_levels))
			continue
		if(assess_player_activity(L) >= cutoff)
			num++
	return num

/datum/metric/proc/count_all_of_specific_species(species_name, ignore_synths = TRUE, cutoff = 75, respect_z = TRUE)
	var/num = 0
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client)
			continue
		if(respect_z && GLOB.using_map && !(H.z in GLOB.using_map.station_levels))
			continue
		if(!H.species || H.species.name != species_name)
			continue
		if(assess_player_activity(H) >= cutoff)
			num++
	return num

/datum/metric/proc/get_all_antags(cutoff = 75)
	. = list()
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || !L.client || !L.mind)
			continue
		if(player_is_antag(L.mind) && assess_player_activity(L) >= cutoff)
			. += L

/datum/metric/proc/count_all_antags(cutoff = 75)
	var/list/antags = get_all_antags(cutoff)
	return antags.len


/datum/metric/proc/guess_job(mob/M)
	if(!M)
		return null
	if(M.mind)
		if(istype(M.mind.assigned_job, /datum/job))
			return M.mind.assigned_job
		if(M.mind.assigned_role)
			var/datum/job/role_job = SSjobs.get_by_title(M.mind.assigned_role)
			if(istype(role_job))
				return role_job
	return null

/datum/metric/proc/get_job_departments(datum/job/J)
	var/list/deps = list()
	if(!istype(J))
		return list(METRIC_DEPT_UNKNOWN)
	var/flag = J.department_flag
	var/dept_string = J.department
	if(dept_string)
		switch(dept_string)
			if("Command")
				deps |= METRIC_DEPT_COMMAND
			if("Engineering")
				deps |= METRIC_DEPT_ENGINEERING
			if("Medical")
				deps |= METRIC_DEPT_MEDICAL
			if("Science")
				deps |= METRIC_DEPT_SCIENCE
			if("Logistics")
				deps |= METRIC_DEPT_LOGISTICS
			if("Civilian")
				deps |= METRIC_DEPT_CIVILIAN
			if("Light Containment Personnel", "Heavy Containment Personnel", "Entrance Personnel")
				if(flag & SEC)
					deps |= METRIC_DEPT_SECURITY
				else
					deps |= METRIC_DEPT_CONTAINMENT
	if(flag & SEC)
		deps |= METRIC_DEPT_SECURITY
	if(flag & ENG)
		deps |= METRIC_DEPT_ENGINEERING
	if(flag & MED)
		deps |= METRIC_DEPT_MEDICAL
	if(flag & SCI)
		deps |= METRIC_DEPT_SCIENCE
	if(flag & COM)
		deps |= METRIC_DEPT_COMMAND
	if(flag & SUP)
		deps |= METRIC_DEPT_LOGISTICS
	if(flag & CIV)
		deps |= METRIC_DEPT_CIVILIAN
	if(flag & (LCZ|ECZ|HCZ))
		deps |= METRIC_DEPT_CONTAINMENT
	if(flag & MSC)
		deps |= METRIC_DEPT_SYNTHETIC
	if(!length(deps))
		deps |= METRIC_DEPT_UNKNOWN
	return deps

/datum/metric/proc/role_name_to_department(role_name)
	var/datum/job/J = SSjobs.get_by_title(role_name)
	if(istype(J))
		return get_job_departments(J)
	return list(METRIC_DEPT_UNKNOWN)

/datum/metric/proc/get_mob_departments(mob/M)
	if(!M)
		return list(METRIC_DEPT_UNKNOWN)
	var/datum/job/J = guess_job(M)
	if(istype(J))
		return get_job_departments(J)
	if(istype(M, /mob/living/silicon))
		return list(METRIC_DEPT_SYNTHETIC)
	return list(METRIC_DEPT_UNKNOWN)

/datum/metric/proc/guess_department(mob/M)
	var/list/deps = get_mob_departments(M)
	if(length(deps))
		return deps[1]
	return METRIC_DEPT_UNKNOWN

/datum/metric/proc/get_people_in_department(department, cutoff = 75)
	. = list()
	if(!department)
		return
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client)
			continue
		if(department != METRIC_DEPT_EVERYONE && !(department in get_mob_departments(M)))
			continue
		if(assess_player_activity(M) < cutoff)
			continue
		. += M

/datum/metric/proc/count_people_in_department(department, cutoff = 75)
	var/list/people = get_people_in_department(department, cutoff)
	return people.len

/datum/metric/proc/get_people_with_job(job_type, cutoff = 75)
	. = list()
	var/datum/job/target_job = SSjobs.get_by_path(job_type)
	if(!istype(target_job))
		return
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client)
			continue
		var/datum/job/their_job = guess_job(M)
		if(!istype(their_job) || their_job.title != target_job.title)
			continue
		if(assess_player_activity(M) < cutoff)
			continue
		. += M

/datum/metric/proc/count_people_with_job(job_type, cutoff = 75)
	var/list/people = get_people_with_job(job_type, cutoff)
	return people.len
