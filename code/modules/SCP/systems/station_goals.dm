SUBSYSTEM_DEF(station_goals)
	name = "Site Objectives"
	wait = 30 SECONDS
	flags = SS_BACKGROUND
	var/datum/station_goal/goal
	var/list/datum/station_goal/goal_pool = list()
	var/goal_selected = FALSE

/datum/controller/subsystem/station_goals/Initialize()
	register_goal_types()
	return ..()

/datum/controller/subsystem/station_goals/proc/register_goal_types()
	goal_pool = list(
		new /datum/station_goal/orbital_uplink,
		new /datum/station_goal/genome_archive,
		new /datum/station_goal/kinetic_barrier,
	)

/datum/controller/subsystem/station_goals/proc/ensure_goal()
	if(goal_selected)
		return goal
	if(!length(goal_pool))
		register_goal_types()
	select_goal()
	return goal

/datum/controller/subsystem/station_goals/proc/select_goal(forced_id)
	if(forced_id)
		for(var/datum/station_goal/candidate in goal_pool)
			if(candidate.id == forced_id)
				goal = candidate
				break
	if(!goal)
		goal = pick(goal_pool)
	if(!goal)
		return
	goal_selected = TRUE
	goal.on_start(src)
	add_research_log_line("OBJECTIVE", "Site objective assigned: [goal.name].")
	log_game("Station Goals: assigned '[goal.name]' ([goal.id]).")

/datum/controller/subsystem/station_goals/proc/get_objective_line()
	if(!goal)
		return null
	return "[goal.name]: [goal.get_progress_hint()]"

/datum/controller/subsystem/station_goals/proc/announce(title, message)
	priority_announcement.Announce(message, title)

/datum/controller/subsystem/station_goals/proc/add_research_log_line(tag, text)
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.add_research_log(tag, text)

/datum/controller/subsystem/station_goals/fire()
	if(!SSticker || !SSticker.HasRoundStarted())
		return
	ensure_goal()
	if(!goal || goal.completed)
		return
	goal.poll(src)

/datum/controller/subsystem/station_goals/proc/get_ui_data()
	ensure_goal()
	if(!goal)
		return null
	return list(
		"id" = goal.id,
		"name" = goal.name,
		"description" = goal.description,
		"department" = goal.department,
		"progress" = goal.progress,
		"target" = goal.target,
		"percent" = goal.get_percent(),
		"completed" = goal.completed,
		"hint" = goal.get_progress_hint(),
	)

/datum/station_goal
	var/id
	var/name = "Site Objective"
	var/description = ""
	var/department = "Science"
	var/target = 100
	var/progress = 0
	var/completed = FALSE
	var/half_announced = FALSE
	var/reward_text = ""

/datum/station_goal/proc/on_start(datum/controller/subsystem/station_goals/SS)
	return

/datum/station_goal/proc/poll(datum/controller/subsystem/station_goals/SS)
	return

/datum/station_goal/proc/get_progress_hint()
	return "Target: [target]."

/datum/station_goal/proc/get_percent()
	return clamp(round(progress / max(target, 1) * 100), 0, 100)

/datum/station_goal/proc/set_progress(datum/controller/subsystem/station_goals/SS, value)
	if(completed)
		return
	progress = clamp(value, 0, target)
	if(!half_announced && progress >= target * 0.5)
		half_announced = TRUE
		SS.announce("SITE OBJECTIVE PROGRESS", "[name] is [get_percent()]% complete. [get_progress_hint()]")
	if(progress >= target)
		complete(SS)

/datum/station_goal/proc/add_progress(datum/controller/subsystem/station_goals/SS, amount)
	if(amount <= 0)
		return
	set_progress(SS, progress + amount)

/datum/station_goal/proc/complete(datum/controller/subsystem/station_goals/SS)
	if(completed)
		return
	completed = TRUE
	progress = target
	SS.announce("SITE OBJECTIVE COMPLETE", "[name] has been achieved by the crew. [reward_text]")
	SS.add_research_log_line("OBJECTIVE", "Site objective complete: [name].")
	log_game("Station Goals: '[name]' ([id]) completed.")
	on_complete(SS)

/datum/station_goal/proc/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation(department, 15, "station_goal_[id]")

/datum/station_goal/orbital_uplink
	id = "orbital_uplink"
	name = "Orbital Containment Uplink"
	description = "Calibrate the site's orbital containment uplink by amassing a substantial body of research data, mirroring the charge grid of a bluespace artillery piece."
	department = "Science"
	target = 1000
	reward_text = "Orbital containment strike authority is now online."
	var/last_point_total = 0

/datum/station_goal/orbital_uplink/get_progress_hint()
	return "Accumulate [target] research points at the site pool this shift."

/datum/station_goal/orbital_uplink/on_start(datum/controller/subsystem/station_goals/SS)
	if(GLOB.scp_research_director)
		last_point_total = GLOB.scp_research_director.total_points_earned

/datum/station_goal/orbital_uplink/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_director)
		return
	var/current = GLOB.scp_research_director.total_points_earned
	var/delta = current - last_point_total
	if(delta <= 0)
		return
	last_point_total = current
	add_progress(SS, delta)

/datum/station_goal/genome_archive
	id = "genome_archive"
	name = "Genome Archive"
	description = "Complete the site's anomalous genome archive by bringing several contained anomalies to Advanced research understanding, preserving a genetic record against future catastrophe."
	department = "Science"
	target = 4
	reward_text = "The genome archive is sealed; the site's legacy is preserved."

/datum/station_goal/genome_archive/get_progress_hint()
	return "Bring [target] anomalies to Advanced research tier or higher."

/datum/station_goal/genome_archive/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_tracker)
		return
	var/count = 0
	for(var/key in GLOB.scp_research_tracker.research_datums)
		var/datum/scp_research/research = GLOB.scp_research_tracker.research_datums[key]
		if(research && research.research_level >= SCP_RESEARCH_ADVANCED)
			count++
	set_progress(SS, count)

/datum/station_goal/genome_archive/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation(department, 15, "station_goal_[id]")
		SSdepartment_reputation.adjust_reputation("Medical", 10, "station_goal_[id]")

/datum/station_goal/kinetic_barrier
	id = "kinetic_barrier"
	name = "Kinetic Barrier Array"
	description = "Bring the site's kinetic barrier array online by maintaining containment integrity above 80 percent with no active breaches for a sustained period."
	department = "Engineering"
	target = 480
	reward_text = "The kinetic barrier array is online; the site is shielded from impact events."

/datum/station_goal/kinetic_barrier/get_progress_hint()
	return "Hold containment integrity above 80 percent with no active breaches for [target / 60] cumulative minutes."

/datum/station_goal/kinetic_barrier/poll(datum/controller/subsystem/station_goals/SS)
	if(!SScontainment_integrity)
		return
	if(SSintensity_director && SSintensity_director.get_active_breach_count() > 0)
		return
	if(SScontainment_integrity.overall_integrity < 80)
		return
	add_progress(SS, SS.wait / (1 SECONDS))
