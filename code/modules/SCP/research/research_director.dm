// Site research director -- the hub of the SCP research overhaul.
// Owns the site tech tree + research point pool, research projects,
// research teams, safety protocols, and cross-round persistence.
// All SCP research point earnings flow into the pool (mirrored from
// /datum/scp_research.add_research_points), funding tech tree unlocks.

#define PROJECT_PROPOSED  "proposed"
#define PROJECT_ACTIVE    "active"
#define PROJECT_COMPLETED "completed"
#define PROJECT_REVOKED   "revoked"

GLOBAL_DATUM_INIT(scp_research_director, /datum/scp_research_director, new)

/datum/scp_research_director
	var/datum/scp_tech_tree/tech_tree
	var/site_research_points = 0
	var/total_points_earned = 0
	var/research_boost_multiplier = 1
	var/list/datum/scp_research_project/projects = list()
	var/list/datum/scp_research_team/teams = list()
	var/list/safety_protocols = list()
	var/list/achievements = list()
	var/list/research_log = list()

	// Safety model: extreme tests + revoked projects hurt; rating scales point gains.
	var/safety_rating = 100
	var/safety_violations = 0

	var/next_team_id = 1
	var/next_project_id = 1
	var/last_save = 0

/datum/scp_research_director/New()
	tech_tree = new
	tech_tree.initialize()
	initialize_safety_protocols()

/hook/startup/proc/loadScpResearchPersistence()
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.load_persistent_data()
	return 1

// ---------------------------------------------------------------------------
// Point economy
// ---------------------------------------------------------------------------

// Called from /datum/scp_research/add_research_points -- every point earned on
// any SCP also feeds the site pool and any active project targeting that SCP.
/datum/scp_research_director/proc/on_points_earned(datum/scp_research/research, amount, source)
	if(!research || amount <= 0)
		return
	total_points_earned += amount
	// Safety rating scales the site pool gains.
	var/rating_mult = 1
	if(safety_rating < 25)
		rating_mult = 0.5
	else if(safety_rating < 50)
		rating_mult = 0.75
	var/morale_mult = SSfacility_morale ? SSfacility_morale.get_research_mult_gentle() : 1
	var/credited = round(amount * tech_tree.get_research_multiplier() * rating_mult * morale_mult * research_boost_multiplier, 1)
	site_research_points += credited
	// Credit projects targeting this SCP.
	for(var/datum/scp_research_project/project in projects)
		if(project.status != PROJECT_ACTIVE)
			continue
		if(project.scp_targets.len && !(research.designation in project.scp_targets))
			continue
		project.contributed_points += credited
		project.contribution_log += list(list("source" = source, "amount" = credited, "time" = station_time_timestamp()))
		if(project.contributed_points >= project.required_points)
			complete_project(project)
	add_research_log("POINTS", "SCP-[research.designation] gained [amount] points from [source] (site pool +[credited]).")

/datum/scp_research_director/proc/award_pool_points(amount, source)
	if(amount <= 0)
		return 0
	total_points_earned += amount
	var/rating_mult = 1
	if(safety_rating < 25)
		rating_mult = 0.5
	else if(safety_rating < 50)
		rating_mult = 0.75
	var/morale_mult = SSfacility_morale ? SSfacility_morale.get_research_mult_gentle() : 1
	var/tech_mult = tech_tree ? tech_tree.get_research_multiplier() : 1
	var/credited = round(amount * tech_mult * rating_mult * morale_mult * research_boost_multiplier, 1)
	site_research_points += credited
	add_research_log("COLLABORATION", "Site pool +[credited] from [source].")
	return credited

/datum/scp_research_director/proc/get_pool()
	return site_research_points

/datum/scp_research_director/proc/spend_points(amount)
	if(site_research_points < amount)
		return FALSE
	site_research_points -= amount
	return TRUE

// ---------------------------------------------------------------------------
// Tech tree actions
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/try_unlock_node(node_id, mob/user)
	var/datum/scp_tech_node/node = tech_tree.get_node(node_id)
	if(!node)
		return FALSE
	if(node.unlocked)
		return FALSE
	// Insight gate: discovery trigger must have fired.
	if(node.node_type == TECH_TYPE_INSIGHT && !node.insight_discovered)
		to_chat(user, SPAN_WARNING("This node requires a discovery. [node.insight_hint || "Investigate anomalous phenomena first."]" ))
		return FALSE
	// Countermeasure gate: the linked SCP must reach the required tier.
	if(node.node_type == TECH_TYPE_COUNTERMEASURE && node.cm_scp_designation)
		var/datum/scp_research/cm_research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(node.cm_scp_designation) : null
		if(!cm_research || cm_research.research_level < node.cm_tier)
			to_chat(user, SPAN_WARNING("Requires SCP-[node.cm_scp_designation] research to reach Tier [node.cm_tier] (currently [cm_research ? cm_research.research_level : 0])."))
			return FALSE
	if(!tech_tree.can_unlock(node_id, site_research_points))
		if(node && !node.unlocked)
			var/list/missing = node.get_missing_prerequisites(tech_tree)
			for(var/list/entry in missing)
				to_chat(user, SPAN_WARNING("Prerequisite missing: [entry["name"]]."))
			if(!length(missing) && site_research_points < node.research_cost)
				to_chat(user, SPAN_WARNING("Not enough site research points ([site_research_points]/[node.research_cost])."))
		return FALSE
	if(!spend_points(node.research_cost))
		return FALSE
	tech_tree.unlock_node(node_id, user ? user.ckey : "system")
	log_and_message_staff("RESEARCH: [key_name(user)] unlocked tech node [node.name] ([node.research_cost] pts).")
	add_research_log("TECH", "[node.name] unlocked by [user ? key_name(user) : "system"].")
	apply_node_bonuses(node)
	achievements += list(list("type" = "tech_unlock", "name" = node.name, "by" = user ? user.ckey : "system", "time" = station_time_timestamp()))
	save_persistent_data()
	return TRUE

/datum/scp_research_director/proc/apply_node_bonuses(datum/scp_tech_node/node)
	if(node.bonus_research_multiplier)
		add_research_log("BONUS", "Site research multiplier now [round((tech_tree.get_research_multiplier() - 1) * 100)]%.")
	if(node.bonus_sanity_resist)
		add_research_log("BONUS", "Site SCP-exposure sanity resistance now [round(tech_tree.get_sanity_resist() * 100)]%.")
	if(node.bonus_containment_floor)
		add_research_log("BONUS", "Containment zone integrity floor now [tech_tree.get_containment_floor()]%.")

// ---------------------------------------------------------------------------
// Research projects
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/create_project(title, description, list/scp_targets, required_points, mob/proposer)
	if(!title || !required_points)
		return null
	var/datum/scp_research_project/project = new
	project.id = next_project_id++
	project.title = title
	project.description = description
	project.scp_targets = scp_targets ? scp_targets.Copy() : list()
	project.required_points = required_points
	project.proposed_by = proposer ? strip_html_properly(key_name(proposer)) : "system"
	project.status = PROJECT_PROPOSED
	projects += project
	add_research_log("PROJECT", "New project proposed: '[title]' by [project.proposed_by].")
	return project

/datum/scp_research_director/proc/approve_project(datum/scp_research_project/project, mob/approver)
	if(!project || project.status != PROJECT_PROPOSED)
		return FALSE
	project.status = PROJECT_ACTIVE
	project.approved_by = approver ? strip_html_properly(key_name(approver)) : "system"
	project.approval_time = world.time
	add_research_log("PROJECT", "Project '[project.title]' approved by [project.approved_by].")
	return TRUE

/datum/scp_research_director/proc/revoke_project(datum/scp_research_project/project, mob/revoker)
	if(!project || (project.status != PROJECT_ACTIVE && project.status != PROJECT_PROPOSED))
		return FALSE
	project.status = PROJECT_REVOKED
	add_research_log("PROJECT", "Project '[project.title]' revoked by [revoker ? key_name(revoker) : "system"].")
	record_safety_violation("revoked_project")
	return TRUE

/datum/scp_research_director/proc/complete_project(datum/scp_research_project/project)
	project.status = PROJECT_COMPLETED
	project.completion_time = world.time
	// Completing a project pays out a breakthrough bonus to the site pool.
	var/bonus = round(project.required_points * 0.25)
	site_research_points += bonus
	total_points_earned += bonus
	achievements += list(list("type" = "project_complete", "name" = project.title, "by" = project.team_id ? "[project.team_id]" : "site staff", "time" = station_time_timestamp()))
	add_research_log("PROJECT", "Project '[project.title]' COMPLETED. Breakthrough bonus +[bonus] site points.")
	log_and_message_staff("RESEARCH: Project '[project.title]' completed. Breakthrough bonus +[bonus] points.")

// ---------------------------------------------------------------------------
// Research teams
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/create_team(team_name, mob/leader)
	var/datum/scp_research_team/team = new
	team.id = "RT-[next_team_id++]"
	team.name = team_name || "Research Team [team.id]"
	team.leader_ckey = leader ? leader.ckey : null
	if(leader)
		team.members += leader.ckey
	teams += team
	add_research_log("TEAM", "Team '[team.name]' formed by [leader ? key_name(leader) : "system"].")
	return team

/datum/scp_research_director/proc/request_team_join(datum/scp_research_team/team, mob/requester)
	if(!team || !requester)
		return FALSE
	if(requester.ckey in team.members)
		return FALSE
	if(!(requester.ckey in team.join_requests))
		team.join_requests += requester.ckey
		add_research_log("TEAM", "[key_name(requester)] requested to join [team.name].")
	return TRUE

/datum/scp_research_director/proc/approve_join(datum/scp_research_team/team, ckey, mob/approver)
	if(!team || !(ckey in team.join_requests))
		return FALSE
	if(team.leader_ckey && approver && approver.ckey != team.leader_ckey && !check_rights(R_ADMIN, 0, approver))
		to_chat(approver, SPAN_WARNING("Only the team leader can approve join requests."))
		return FALSE
	team.join_requests -= ckey
	team.members += ckey
	add_research_log("TEAM", "[ckey] joined [team.name].")
	return TRUE

/datum/scp_research_director/proc/deny_join(datum/scp_research_team/team, ckey)
	if(!team || !(ckey in team.join_requests))
		return FALSE
	team.join_requests -= ckey
	return TRUE

/datum/scp_research_director/proc/remove_member(datum/scp_research_team/team, ckey)
	if(!team || !(ckey in team.members))
		return FALSE
	team.members -= ckey
	if(team.leader_ckey == ckey)
		team.leader_ckey = team.members.len ? team.members[1] : null
	return TRUE

/// Leader (or admin) directly invites a player by ckey - bypasses the
/// join-request flow. Added members are notified.
/datum/scp_research_director/proc/invite_member(datum/scp_research_team/team, invited_ckey, mob/inviter)
	if(!team || !invited_ckey)
		return FALSE
	invited_ckey = ckey(invited_ckey)
	if(!invited_ckey)
		return FALSE
	if(invited_ckey in team.members)
		return FALSE
	team.members += invited_ckey
	add_research_log("TEAM", "[invited_ckey] added to [team.name] by [inviter ? key_name(inviter) : "system"].")
	// Notify the invitee if connected.
	var/client/C = GLOB.ckey_directory[invited_ckey]
	if(C && C.mob)
		to_chat(C.mob, SPAN_NOTICE("<b>You have been added to research team [team.name].</b>"))
	return TRUE

/// Leader (or admin) kicks a member. Kicked player is notified; the leader
/// slot reassigns if the leader themselves was removed via this path.
/datum/scp_research_director/proc/kick_member(datum/scp_research_team/team, kick_ckey, mob/kicker)
	if(!team || !kick_ckey)
		return FALSE
	kick_ckey = ckey(kick_ckey)
	if(!(kick_ckey in team.members))
		return FALSE
	if(kick_ckey == team.leader_ckey && kicker && kicker.ckey == kick_ckey)
		return FALSE // leaders can't kick themselves into leaderlessness; use a different member path
	team.members -= kick_ckey
	if(team.leader_ckey == kick_ckey)
		team.leader_ckey = team.members.len ? team.members[1] : null
	add_research_log("TEAM", "[kick_ckey] removed from [team.name] by [kicker ? key_name(kicker) : "system"].")
	var/client/C = GLOB.ckey_directory[kick_ckey]
	if(C && C.mob)
		to_chat(C.mob, SPAN_WARNING("You have been removed from research team [team.name]."))
	return TRUE

/// Permission check: team leader or a site manager may manage membership.
/datum/scp_research_director/proc/can_manage_team(datum/scp_research_team/team, mob/user)
	if(!team || !user?.ckey)
		return FALSE
	if(user.ckey == team.leader_ckey)
		return TRUE
	return check_rights(R_ADMIN, FALSE, user.client)

// ---------------------------------------------------------------------------
// Safety protocols
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/initialize_safety_protocols()
	safety_protocols = list(
		list("id" = "safety_standard", "name" = "Standard Decontamination", "violations" = 0),
		list("id" = "safety_supervision", "name" = "Test Supervision Requirement", "violations" = 0),
		list("id" = "safety_breach", "name" = "Breach Response Compliance", "violations" = 0),
	)

/datum/scp_research_director/proc/record_safety_violation(protocol_id)
	safety_violations++
	for(var/protocol in safety_protocols)
		if(protocol["id"] == protocol_id)
			protocol["violations"]++
			break
	update_safety_rating()
	add_research_log("SAFETY", "Safety violation recorded ([protocol_id]). Rating now [safety_rating].")

/datum/scp_research_director/proc/update_safety_rating()
	safety_rating = max(0, 100 - safety_violations * 5)

// Extreme-risk tests require sign-off and damage the safety rating.
/datum/scp_research_director/proc/on_extreme_test(designation)
	record_safety_violation("safety_supervision")
	add_research_log("SAFETY", "Extreme-risk test authorized on SCP-[designation].")
	observe_event("extreme_stress", designation, null)

// ---------------------------------------------------------------------------
// Insight discovery - the research web's discovery layer. Any gameplay
// system reports a trigger id; the first firing unlocks the insight node
// for purchase (persisted forever, never decays).
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/observe_event(trigger_id, scp_designation, mob/discoverer)
	if(!trigger_id || !tech_tree.has_insight_discovery(trigger_id))
		// Only the first discovery matters, but still mark it if new.
		var/newly = tech_tree.mark_insight_discovered(trigger_id, discoverer ? discoverer.ckey : null)
		if(newly)
			var/datum/scp_tech_node/node = tech_tree.get_node(tech_tree.insight_trigger_to_node(trigger_id))
			if(node)
				add_research_log("INSIGHT", "Discovery: '[node.name]' is now available for research.[discoverer ? " Credited to [key_name(discoverer)]." : ""]")
				log_game("SCP Research Web: insight '[trigger_id]' discovered by [discoverer ? key_name(discoverer) : "unknown"].")
				// Researchers hear about the discovery - it changes what's purchasable.
				for(var/mob/living/carbon/human/H in GLOB.human_mob_list)
					if(H.stat == DEAD)
						continue
					var/datum/job/job = SSjobs.get_by_title(H.job)
					if(job && (job.department_flag & SCI))
						to_chat(H, SPAN_NOTICE("<b>Research Discovery:</b> New phenomenon documented by [discoverer ? discoverer.real_name : "field personnel"] - '[node.name]' is now available in the research web."))
			return TRUE
	return FALSE

/// Called from round-end teardown when an SCP is left unrecontained.
/// Keter breaches degrade one random capability node in the SCP's category.
/datum/scp_research_director/proc/on_round_end_breach(designation)
	var/datum/scp_tech_node/victim = tech_tree.apply_round_decay(designation)
	if(victim)
		add_research_log("DECAY", "Site instability degraded research node '[victim.name]' - it must be re-purchased (half cost).")
		log_game("SCP Research Web: node '[victim.name]' decayed due to unrecontained Keter breach.")
		for(var/mob/living/carbon/human/H in GLOB.human_mob_list)
			if(H.stat == DEAD)
				continue
			var/datum/job/job = SSjobs.get_by_title(H.job)
			if(job && (job.department_flag & SCI))
				to_chat(H, SPAN_WARNING("<b>Research Setback:</b> Site instability has invalidated '[victim.name]' - it must be re-researched."))

// ---------------------------------------------------------------------------
// Logging & data for UIs
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/add_research_log(tag, text)
	text = strip_html_properly(text)
	research_log += list(list("tag" = tag, "text" = text, "time" = station_time_timestamp()))
	if(research_log.len > 200)
		research_log.Cut(1, 2)

/datum/scp_research_director/proc/get_projects_data()
	var/list/out = list()
	for(var/datum/scp_research_project/project in projects)
		out += list(project.get_data())
	return out

// Project membership: any researcher can join/leave an active or
// proposed project. Contributors are credited in the project record so
// teams get visibility of who worked on what.
/datum/scp_research_director/proc/join_project(datum/scp_research_project/project, mob/user)
	if(!project || !user?.ckey)
		return FALSE
	if(project.status != PROJECT_PROPOSED && project.status != PROJECT_ACTIVE)
		return FALSE
	if(user.ckey in project.contributors)
		return FALSE
	project.contributors += user.ckey
	add_research_log("PROJECT", "[key_name(user)] joined project '[project.title]' ([length(project.contributors)] contributor(s)).")
	return TRUE

/datum/scp_research_director/proc/leave_project(datum/scp_research_project/project, mob/user)
	if(!project || !user?.ckey)
		return FALSE
	if(!(user.ckey in project.contributors))
		return FALSE
	project.contributors -= user.ckey
	add_research_log("PROJECT", "[key_name(user)] left project '[project.title]'.")
	return TRUE

/datum/scp_research_director/proc/get_teams_data()
	var/list/out = list()
	for(var/datum/scp_research_team/team in teams)
		out += list(team.get_data())
	return out

// ---------------------------------------------------------------------------
// Persistence -- native DM file I/O (dodges the rustg file_write issue).
// Persists: tech tree unlocks, site pool, total earned, safety stats.
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/save_persistent_data()
	if(SSdbcore.Connect() && save_persistent_data_sql())
		return
	save_persistent_data_json()
	last_save = world.time

/datum/scp_research_director/proc/save_persistent_data_sql()
	var/datum/db_query/Q = SSdbcore.NewQuery("INSERT INTO erro_scp_research (id, site_research_points, total_points_earned, safety_violations, achievements_total, tech_tree) VALUES (1, :srp, :tpe, :sv, :at, :tt) ON DUPLICATE KEY UPDATE site_research_points=VALUES(site_research_points), total_points_earned=VALUES(total_points_earned), safety_violations=VALUES(safety_violations), achievements_total=VALUES(achievements_total), tech_tree=VALUES(tech_tree)", list(
		"srp" = site_research_points,
		"tpe" = total_points_earned,
		"sv" = safety_violations,
		"at" = achievements.len,
		"tt" = json_encode(tech_tree.serialize())
	))
	var/ok = Q.Execute()
	qdel(Q)
	return ok

/datum/scp_research_director/proc/save_persistent_data_json()
	var/list/data = list(
		"site_research_points" = site_research_points,
		"total_points_earned" = total_points_earned,
		"safety_violations" = safety_violations,
		"tech_tree" = tech_tree.serialize(),
		"achievements_total" = achievements.len,
	)
	var/f = file("data/scp_research_director.json")
	fdel(f)
	f << json_encode(data)

/datum/scp_research_director/proc/load_persistent_data()
	if(SSdbcore.Connect() && load_persistent_data_sql())
		return
	load_persistent_data_json()

/datum/scp_research_director/proc/load_persistent_data_sql()
	var/datum/db_query/Q = SSdbcore.NewQuery("SELECT site_research_points, total_points_earned, safety_violations, achievements_total, tech_tree FROM erro_scp_research WHERE id = 1")
	if(!Q.Execute())
		qdel(Q)
		return FALSE
	if(Q.NextRow())
		site_research_points = text2num(Q.item[1]) || 0
		total_points_earned = text2num(Q.item[2]) || 0
		safety_violations = text2num(Q.item[3]) || 0
		var/list/tt = Q.item[5] ? json_decode(Q.item[5]) : null
		if(islist(tt))
			tech_tree.deserialize(tt)
		update_safety_rating()
		qdel(Q)
		log_game("SCP Research Director: loaded [tech_tree.unlocked_nodes.len] unlocked tech nodes, [site_research_points] site points (SQL).")
		return TRUE
	qdel(Q)
	return FALSE

/datum/scp_research_director/proc/load_persistent_data_json()
	if(!fexists("data/scp_research_director.json"))
		return
	var/raw = file2text("data/scp_research_director.json")
	if(!raw)
		return
	var/idx = findlasttext(raw, "{\"site_research_points\"")
	if(idx)
		raw = copytext(raw, idx)
	var/list/data
	try
		data = json_decode(raw)
	catch
		data = null
	if(islist(data))
		site_research_points = data["site_research_points"] || 0
		total_points_earned = data["total_points_earned"] || 0
		safety_violations = data["safety_violations"] || 0
		tech_tree.deserialize(data["tech_tree"])
		update_safety_rating()
		save_persistent_data()
		log_game("SCP Research Director: loaded [tech_tree.unlocked_nodes.len] unlocked tech nodes, [site_research_points] site points (JSON).")

// ---------------------------------------------------------------------------
// Project datum
// ---------------------------------------------------------------------------


/datum/scp_research_project
	var/id
	var/title
	var/description
	var/list/scp_targets = list()   // designations, empty = any SCP
	var/required_points = 200
	var/contributed_points = 0
	var/status = PROJECT_PROPOSED
	var/proposed_by
	var/approved_by
	var/approval_time
	var/completion_time
	var/team_id
	var/list/contributors = list()  // ckeys of researchers who joined
	var/list/contribution_log = list()

/datum/scp_research_project/proc/get_data()
	var/list/contributor_names = list()
	for(var/ckey in contributors)
		contributor_names += resolve_ckey_to_character(ckey)
	return list(
		"id" = id,
		"title" = title,
		"description" = description,
		"scp_targets" = scp_targets,
		"required_points" = required_points,
		"contributed_points" = contributed_points,
		"status" = status,
		"proposed_by" = proposed_by,
		"approved_by" = approved_by,
		"team_id" = team_id,
		"contributors" = contributor_names,
		"contributors_raw" = contributors,
	)


// ---------------------------------------------------------------------------
// Team datum
// ---------------------------------------------------------------------------

/datum/scp_research_team
	var/id
	var/name
	var/list/members = list()      // ckeys
	var/leader_ckey
	var/list/join_requests = list() // ckeys

/datum/scp_research_team/proc/get_data()
	// Display: character names where the player is in the round, ckeys for
	// offline/disconnected players (e.g. "Jason Ryder" instead of jasonryder).
	var/list/member_names = list()
	for(var/ckey in members)
		member_names += resolve_ckey_to_character(ckey)
	var/list/requester_names = list()
	for(var/ckey in join_requests)
		requester_names += resolve_ckey_to_character(ckey)
	return list(
		"id" = id,
		"name" = name,
		"members" = member_names,
		"members_raw" = members,
		"leader" = leader_ckey ? resolve_ckey_to_character(leader_ckey) : null,
		"leader_ckey" = leader_ckey,
		"join_requests" = requester_names,
		"join_requests_raw" = join_requests,
	)

// Resolves a ckey to a character name if that player is connected, else to
// the ckey itself.
/proc/resolve_ckey_to_character(the_ckey)
	var/client/C = GLOB.ckey_directory[the_ckey]
	if(C && C.mob && C.mob.real_name)
		return C.mob.real_name
	return the_ckey
