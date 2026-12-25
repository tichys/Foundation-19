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
		new /datum/station_goal/cross_anomaly_archive,
		new /datum/station_goal/research_tech_initiative,
		new /datum/station_goal/project_delivery,
		new /datum/station_goal/insight_discovery,
		new /datum/station_goal/countermeasure_program,
		new /datum/station_goal/containment_verification,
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
	goi_notify("station_goal_completed", list("id" = id, "name" = name))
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

/datum/station_goal/cross_anomaly_archive
	id = "cross_anomaly_archive"
	name = "Cross-Anomaly Archive"
	description = "Document hidden relationships between anomalies by discovering several cross-anomaly interactions."
	department = "Science"
	target = 5
	reward_text = "The cross-anomaly archive is complete; interaction data is now available to all research staff."

/datum/station_goal/cross_anomaly_archive/get_progress_hint()
	return "Discover [target] cross-anomaly interactions this shift."

/datum/station_goal/cross_anomaly_archive/poll(datum/controller/subsystem/station_goals/SS)
	if(!SSscp_cross_interactions || !SSscp_cross_interactions.setup_complete)
		return
	var/discovered = 0
	for(var/interaction_id in SSscp_cross_interactions.interactions)
		var/datum/cross_scp_interaction/I = SSscp_cross_interactions.interactions[interaction_id]
		if(I && I.discovered)
			discovered++
	set_progress(SS, discovered)

/datum/station_goal/cross_anomaly_archive/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Science", 15, "station_goal_[id]")

/datum/station_goal/research_tech_initiative
	id = "research_tech_initiative"
	name = "Applied Research Initiative"
	description = "Expand the site's technology web by unlocking new research nodes this shift."
	department = "Science"
	target = 3
	reward_text = "The applied research initiative is complete; the site's research capability has expanded."
	var/starting_unlocked = 0

/datum/station_goal/research_tech_initiative/get_progress_hint()
	return "Unlock [target] new Research Web nodes this shift."

/datum/station_goal/research_tech_initiative/on_start(datum/controller/subsystem/station_goals/SS)
	if(GLOB.scp_research_director && GLOB.scp_research_director.tech_tree)
		starting_unlocked = length(GLOB.scp_research_director.tech_tree.unlocked_nodes)

/datum/station_goal/research_tech_initiative/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_director || !GLOB.scp_research_director.tech_tree)
		return
	var/delta = length(GLOB.scp_research_director.tech_tree.unlocked_nodes) - starting_unlocked
	set_progress(SS, max(0, delta))

/datum/station_goal/research_tech_initiative/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Science", 15, "station_goal_[id]")

/datum/station_goal/project_delivery
	id = "project_delivery"
	name = "Research Project Delivery"
	description = "Complete several authorized site research projects this shift."
	department = "Science"
	target = 2
	reward_text = "Research project delivery targets met; the science division's output is recognized."

/datum/station_goal/project_delivery/get_progress_hint()
	return "Complete [target] research projects this shift."

/datum/station_goal/project_delivery/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_director)
		return
	var/completed = 0
	for(var/datum/scp_research_project/project in GLOB.scp_research_director.projects)
		if(project && project.status == "completed")
			completed++
	set_progress(SS, completed)

/datum/station_goal/project_delivery/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Science", 15, "station_goal_[id]")

/datum/station_goal/insight_discovery
	id = "insight_discovery"
	name = "Insight Discovery Initiative"
	description = "Expand understanding of anomalous phenomena by unlocking new insight nodes in the Research Web."
	department = "Science"
	target = 2
	reward_text = "The insight discovery initiative is complete; anomalous phenomena are better understood."
	var/starting_insights = 0

/datum/station_goal/insight_discovery/get_progress_hint()
	return "Unlock [target] new insight nodes in the Research Web this shift."

/datum/station_goal/insight_discovery/on_start(datum/controller/subsystem/station_goals/SS)
	starting_insights = 0
	if(GLOB.scp_research_director && GLOB.scp_research_director.tech_tree)
		for(var/node_id in GLOB.scp_research_director.tech_tree.unlocked_nodes)
			var/datum/scp_tech_node/node = GLOB.scp_research_director.tech_tree.unlocked_nodes[node_id]
			if(node && node.node_type == TECH_TYPE_INSIGHT)
				starting_insights++

/datum/station_goal/insight_discovery/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_director || !GLOB.scp_research_director.tech_tree)
		return
	var/current = 0
	for(var/node_id in GLOB.scp_research_director.tech_tree.unlocked_nodes)
		var/datum/scp_tech_node/node = GLOB.scp_research_director.tech_tree.unlocked_nodes[node_id]
		if(node && node.node_type == TECH_TYPE_INSIGHT)
			current++
	set_progress(SS, max(0, current - starting_insights))

/datum/station_goal/insight_discovery/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Science", 15, "station_goal_[id]")

/datum/station_goal/countermeasure_program
	id = "countermeasure_program"
	name = "Countermeasure Program"
	description = "Fabricate countermeasure equipment from the research console to field-test containment hardware."
	department = "Science"
	target = 2
	reward_text = "The countermeasure program is complete; containment hardware is ready for field use."

/datum/station_goal/countermeasure_program/get_progress_hint()
	return "Fabricate [target] countermeasure item(s) this shift."

/datum/station_goal/countermeasure_program/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_director)
		return
	set_progress(SS, GLOB.scp_research_director.countermeasures_fabricated)

/datum/station_goal/countermeasure_program/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Science", 15, "station_goal_[id]")

/datum/station_goal/containment_verification
	id = "containment_verification"
	name = "Containment Verification Sweep"
	description = "Run containment verification scans across anomaly containment zones to validate site integrity."
	department = "Science"
	target = 3
	reward_text = "The containment verification sweep is complete; zone integrity is confirmed."

/datum/station_goal/containment_verification/get_progress_hint()
	return "Run [target] containment verification scan(s) this shift."

/datum/station_goal/containment_verification/poll(datum/controller/subsystem/station_goals/SS)
	if(!GLOB.scp_research_director)
		return
	set_progress(SS, GLOB.scp_research_director.verification_scans)

/datum/station_goal/containment_verification/on_complete(datum/controller/subsystem/station_goals/SS)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("station_goal_[id]", 8, "all", 10 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Science", 15, "station_goal_[id]")
