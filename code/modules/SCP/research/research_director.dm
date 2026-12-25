// Site research director -- the hub of the SCP research overhaul.
// Owns the site tech tree + research point pool, research projects,
// research teams, safety protocols, and cross-round persistence.
// All SCP research point earnings flow into the pool (mirrored from
// /datum/scp_research.add_research_points), funding tech tree unlocks.

#define PROJECT_PROPOSED  "proposed"
#define PROJECT_ACTIVE    "active"
#define PROJECT_COMPLETED "completed"
#define PROJECT_REVOKED   "revoked"

#define SCP_FABRICATION_CATALOG_COST 20
#define SCP_FABRICATION_CATALOG_COOLDOWN 90 SECONDS
#define SCP_FABRICATION_COUNTERMEASURE_COST 50
#define SCP_FABRICATION_COUNTERMEASURE_COOLDOWN 300 SECONDS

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
	var/list/active_buffs = list()
	var/list/fabrication_cooldowns = list()

	// Safety model: extreme tests + revoked projects hurt; rating scales point gains.
	var/safety_rating = 100
	var/safety_violations = 0

	var/next_team_id = 1
	var/next_project_id = 1
	var/last_project_error = null
	var/verification_scans = 0
	var/countermeasures_fabricated = 0
	var/last_save = 0

/datum/scp_research_director/New()
	tech_tree = new
	tech_tree.initialize()
	initialize_safety_protocols()

/hook/startup/proc/loadScpResearchPersistence()
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.load_persistent_data()
	return 1

/hook/roundstart/proc/resetScpResearchRound()
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.reset_round_state()
	return 1

/datum/scp_research_director/proc/reset_round_state()
	safety_rating = 100
	initialize_safety_protocols()
	projects = list()
	teams = list()
	research_log = list()
	achievements = list()
	active_buffs = list()
	fabrication_cooldowns = list()
	verification_scans = 0
	countermeasures_fabricated = 0
	next_project_id = 1
	next_team_id = 1
	if(GLOB.scp_research_tracker)
		GLOB.scp_research_tracker.reset_round_state()
	if(SSresearcher_progression)
		SSresearcher_progression.reset_round_state()

// ---------------------------------------------------------------------------
// Point economy
// ---------------------------------------------------------------------------

// Called from /datum/scp_research/add_research_points -- every point earned on
// any SCP also feeds the site pool and any active project targeting that SCP.
/datum/scp_research_director/proc/on_points_earned(datum/scp_research/research, amount, source, mob/actor = null)
	if(!research || amount <= 0)
		return 0
	total_points_earned += amount
	// Safety rating scales the site pool gains.
	var/rating_mult = 1
	if(safety_rating < 25)
		rating_mult = 0.5
	else if(safety_rating < 50)
		rating_mult = 0.75
	var/morale_mult = SSfacility_morale ? SSfacility_morale.get_research_mult_gentle() : 1
	var/credited = round(amount * get_research_multiplier_total() * rating_mult * morale_mult * research_boost_multiplier, 1)
	site_research_points += credited
	// Credit at most one active project per point award: targeted projects first, then any-SCP projects.
	var/datum/scp_research_project/credit_project = null
	for(var/datum/scp_research_project/project in projects)
		if(project.status == PROJECT_ACTIVE && length(project.scp_targets) && (research.designation in project.scp_targets))
			credit_project = project
			break
	if(!credit_project)
		for(var/datum/scp_research_project/project in projects)
			if(project.status == PROJECT_ACTIVE && !length(project.scp_targets))
				credit_project = project
				break
	if(credit_project)
		var/project_credit = credited
		var/project_rate = clamp(get_tech_effect("project_rate"), 0, 1)
		if(project_rate > 0)
			project_credit = round(credited * (1 + project_rate), 1)
		if(actor?.ckey && SSresearcher_progression)
			project_credit = round(project_credit * SSresearcher_progression.get_project_credit_mult(actor.ckey), 1)
		credit_project.contributed_points += project_credit
		if(actor?.ckey)
			credit_project.contributor_credit[actor.ckey] = (credit_project.contributor_credit[actor.ckey] || 0) + project_credit
			if(!(actor.ckey in credit_project.contributors))
				credit_project.contributors += actor.ckey
		credit_project.contribution_log += list(list("source" = source, "amount" = credited, "by" = actor ? actor.ckey : null, "time" = station_time_timestamp()))
		check_project_milestones(credit_project)
		if(credit_project.contributed_points >= credit_project.required_points)
			complete_project(credit_project)
	add_research_log("POINTS", "SCP-[research.designation] gained [amount] points from [source] (site pool +[credited]).")
	return credited

/datum/scp_research_director/proc/award_pool_points(amount, source, log_tag = "COLLABORATION")
	if(amount <= 0)
		return 0
	total_points_earned += amount
	var/rating_mult = 1
	if(safety_rating < 25)
		rating_mult = 0.5
	else if(safety_rating < 50)
		rating_mult = 0.75
	var/morale_mult = SSfacility_morale ? SSfacility_morale.get_research_mult_gentle() : 1
	var/tech_mult = get_research_multiplier_total()
	var/credited = round(amount * tech_mult * rating_mult * morale_mult * research_boost_multiplier, 1)
	site_research_points += credited
	add_research_log(log_tag, "Site pool +[credited] from [source].")
	return credited

/datum/scp_research_director/proc/get_pool()
	return site_research_points

/datum/scp_research_director/proc/spend_points(amount)
	if(site_research_points < amount)
		return FALSE
	site_research_points -= amount
	return TRUE

/datum/scp_research_director/proc/get_research_multiplier_total()
	return (tech_tree ? tech_tree.get_research_multiplier() : 1) + get_buff_bonus("research_multiplier")

/datum/scp_research_director/proc/get_sanity_resist_total()
	return (tech_tree ? tech_tree.get_sanity_resist() : 0) + get_buff_bonus("sanity_resist")

/datum/scp_research_director/proc/get_containment_floor_total()
	return (tech_tree ? tech_tree.get_containment_floor() : 0) + get_buff_bonus("containment_floor")

/datum/scp_research_director/proc/get_tech_effect(effect_key)
	if(!effect_key || !tech_tree)
		return 0
	return tech_tree.get_effect_total(effect_key)

/datum/scp_research_director/proc/has_tech_effect(effect_key)
	return get_tech_effect(effect_key) > 0

/datum/scp_research_director/proc/get_verify_cooldown()
	var/speed = clamp(get_tech_effect("verify_speed"), 0, 0.75)
	return 5 MINUTES * (1 - speed)

/datum/scp_research_director/proc/get_fabrication_discount(kind, mob/user = null)
	var/effect_key = kind == "countermeasure" ? "countermeasure_cost" : "fabrication_cost"
	var/discount = get_tech_effect(effect_key) + get_buff_bonus("fabrication_discount") - get_buff_bonus("fabrication_penalty")
	if(user && user.ckey && SSresearcher_progression)
		discount += SSresearcher_progression.get_fabrication_discount_bonus(user.ckey)
	return clamp(discount, 0, 0.75)

/datum/scp_research_director/proc/get_fabrication_cost(kind, mob/user = null)
	var/base_cost = kind == "countermeasure" ? SCP_FABRICATION_COUNTERMEASURE_COST : SCP_FABRICATION_CATALOG_COST
	return max(0, round(base_cost * (1 - get_fabrication_discount(kind, user))))

/datum/scp_research_director/proc/get_fabrication_cooldown(kind)
	var/base_cd = kind == "countermeasure" ? SCP_FABRICATION_COUNTERMEASURE_COOLDOWN : SCP_FABRICATION_CATALOG_COOLDOWN
	return round(base_cd * (1 - get_fabrication_discount(kind)))

/datum/scp_research_director/proc/fabrication_key(kind, item_key)
	if(!kind || !item_key)
		return null
	return "[kind]:[item_key]"

/datum/scp_research_director/proc/get_fabrication_cooldown_left(kind, item_key)
	var/key = fabrication_key(kind, item_key)
	if(!key || !fabrication_cooldowns)
		return 0
	var/ready_at = fabrication_cooldowns[key] || 0
	return ready_at > world.time ? round((ready_at - world.time) / 10) : 0

/datum/scp_research_director/proc/try_pay_fabrication(kind, item_key, mob/user, silent = FALSE)
	var/key = fabrication_key(kind, item_key)
	if(!key)
		return FALSE
	var/cooldown_left = get_fabrication_cooldown_left(kind, item_key)
	if(cooldown_left > 0)
		if(!silent && user)
			to_chat(user, SPAN_WARNING("Fabricator recharging: [cooldown_left]s remaining."))
		return FALSE
	var/cost = get_fabrication_cost(kind, user)
	if(site_research_points < cost)
		if(!silent && user)
			to_chat(user, SPAN_WARNING("Not enough site research points ([site_research_points]/[cost])."))
		return FALSE
	if(cost > 0)
		site_research_points -= cost
	fabrication_cooldowns[key] = world.time + get_fabrication_cooldown(kind)
	return TRUE

/datum/scp_research_director/proc/get_fabrication_data(kind, item_key, mob/user = null)
	return list(
		"cost" = get_fabrication_cost(kind, user),
		"cooldown_left" = get_fabrication_cooldown_left(kind, item_key),
		"pool" = site_research_points,
	)

/datum/scp_research_director/proc/prune_buffs()
	if(!active_buffs)
		active_buffs = list()
	for(var/buff_id in active_buffs.Copy())
		var/list/buff = active_buffs[buff_id]
		if(!buff || world.time >= buff["expires_at"])
			active_buffs.Remove(buff_id)

/datum/scp_research_director/proc/add_site_buff(buff_id, buff_name, stat, amount, duration)
	if(!buff_id || !stat || amount == 0 || duration <= 0)
		return
	prune_buffs()
	var/expires_at = world.time + duration
	var/list/existing = active_buffs[buff_id]
	if(existing)
		existing["amount"] = max(existing["amount"] || 0, amount)
		existing["expires_at"] = max(existing["expires_at"] || 0, expires_at)
		existing["name"] = buff_name
		existing["stat"] = stat
	else
		active_buffs[buff_id] = list("id" = buff_id, "name" = buff_name, "stat" = stat, "amount" = amount, "expires_at" = expires_at)
	add_research_log("BONUS", "Active project buff: [buff_name] ([stat] [amount]) for [round(duration / (1 MINUTES), 1)] minutes.")

/datum/scp_research_director/proc/get_buff_bonus(stat)
	prune_buffs()
	var/total = 0
	for(var/buff_id in active_buffs)
		var/list/buff = active_buffs[buff_id]
		if(buff && buff["stat"] == stat)
			total += buff["amount"] || 0
	return total

/datum/scp_research_director/proc/get_active_buffs_data()
	prune_buffs()
	var/list/out = list()
	for(var/buff_id in active_buffs)
		var/list/buff = active_buffs[buff_id]
		if(!buff)
			continue
		var/amount = buff["amount"]
		var/amount_text = "+[amount]"
		switch(buff["stat"])
			if("research_multiplier")
				amount_text = "+[round(amount * 100)]% research"
			if("sanity_resist")
				amount_text = "+[round(amount * 100)]% sanity resistance"
			if("containment_floor")
				amount_text = "+[amount]% containment floor"
			if("dclass_duration")
				amount_text = "+[round(amount * 100)]% D-Class request window"
			if("fabrication_discount")
				amount_text = "+[round(amount * 100)]% fabrication discount"
			if("insight_progress")
				amount_text = "+[round(amount * 100)]% insight progress"
			if("project_xp")
				amount_text = "+[round(amount * 100)]% project XP"
			if("fabrication_penalty")
				amount_text = "-[round(amount * 100)]% fabrication discount"
		var/seconds_left = max(0, round((buff["expires_at"] - world.time) / 10))
		out += list(list("id" = buff_id, "name" = buff["name"], "stat" = buff["stat"], "amount" = amount, "seconds_left" = seconds_left, "display" = "[buff["name"]]: [amount_text] ([seconds_left]s left)"))
	return out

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
	goi_notify("tech_unlocked", list("node_id" = node_id, "name" = node.name, "user" = user))
	log_and_message_staff("RESEARCH: [key_name(user)] unlocked tech node [node.name] ([node.research_cost] pts).")
	add_research_log("TECH", "[node.name] unlocked by [user ? key_name(user) : "system"].")
	apply_node_bonuses(node)
	achievements += list(list("type" = "tech_unlock", "name" = node.name, "by" = user ? user.ckey : "system", "time" = station_time_timestamp()))
	save_persistent_data()
	return TRUE

/datum/scp_research_director/proc/apply_node_bonuses(datum/scp_tech_node/node)
	if(node.bonus_research_multiplier)
		add_research_log("BONUS", "Site research multiplier now [round((get_research_multiplier_total() - 1) * 100)]%.")
	if(node.bonus_sanity_resist)
		add_research_log("BONUS", "Site SCP-exposure sanity resistance now [round(get_sanity_resist_total() * 100)]%.")
	if(node.bonus_containment_floor)
		add_research_log("BONUS", "Containment zone integrity floor now [get_containment_floor_total()]%.")

// ---------------------------------------------------------------------------
// Research projects
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/get_max_active_projects()
	return 3

/datum/scp_research_director/proc/get_max_open_projects()
	return 6

/datum/scp_research_director/proc/get_active_project_count()
	var/count = 0
	for(var/datum/scp_research_project/project in projects)
		if(project && project.status == PROJECT_ACTIVE)
			count++
	return count

/datum/scp_research_director/proc/get_open_project_count()
	var/count = 0
	for(var/datum/scp_research_project/project in projects)
		if(project && (project.status == PROJECT_PROPOSED || project.status == PROJECT_ACTIVE))
			count++
	return count

/datum/scp_research_director/proc/targets_match(list/a, list/b)
	var/list/aa = a ? a.Copy() : list()
	var/list/bb = b ? b.Copy() : list()
	if(length(aa) != length(bb))
		return FALSE
	aa = sortTim(aa, GLOBAL_PROC_REF(cmp_text_asc))
	bb = sortTim(bb, GLOBAL_PROC_REF(cmp_text_asc))
	for(var/i in 1 to length(aa))
		if("[aa[i]]" != "[bb[i]]")
			return FALSE
	return TRUE

/datum/scp_research_director/proc/validate_new_project(template_id, list/targets, datum/scp_research_project/exclude_project = null)
	last_project_error = null
	var/list/target_list = targets ? targets : list()
	for(var/datum/scp_research_project/existing in projects)
		if(!existing || existing == exclude_project)
			continue
		if(template_id && existing.template_id == template_id && existing.status != PROJECT_REVOKED && targets_match(existing.scp_targets, target_list))
			last_project_error = "An instance of this project template is already [existing.status] for this target."
			return last_project_error
		if(existing.status != PROJECT_PROPOSED && existing.status != PROJECT_ACTIVE)
			continue
		if(!length(target_list) || !length(existing.scp_targets))
			last_project_error = "Another open research project already exists; finish or revoke it before starting a new one."
			return last_project_error
		for(var/desg in target_list)
			if(desg in existing.scp_targets)
				last_project_error = "SCP-[desg] already has an open research project."
				return last_project_error
	if(!exclude_project && get_open_project_count() >= get_max_open_projects())
		last_project_error = "Too many open research projects ([get_open_project_count()]/[get_max_open_projects()])."
		return last_project_error
	return null

/datum/scp_research_director/proc/create_project(title, description, list/scp_targets, required_points, mob/proposer, template_id = null, team_id = null)
	if(!title || !required_points)
		return null
	var/datum/scp_research_project/project = new
	project.id = next_project_id++
	project.title = title
	project.description = description
	project.scp_targets = scp_targets ? scp_targets.Copy() : list()
	if(validate_new_project(template_id, project.scp_targets, null))
		qdel(project)
		return null
	project.required_points = required_points
	project.proposed_by = proposer ? strip_html_properly(key_name(proposer)) : "system"
	project.proposed_by_ckey = proposer ? proposer.ckey : null
	project.status = PROJECT_PROPOSED
	project.template_id = template_id
	if(proposer?.ckey)
		project.contributors += proposer.ckey
	var/datum/scp_research_team/user_team = team_id ? find_team_by_id(team_id) : null
	if(!user_team)
		user_team = get_team_for_user(proposer)
	if(user_team)
		assign_project_team(project, user_team)
	projects += project
	add_research_log("PROJECT", "New project proposed: '[title]' by [project.proposed_by].")
	return project

/datum/scp_research_director/proc/create_project_from_template(template_id, mob/proposer, selected_scp = null, team_id = null)
	var/datum/scp_project_template/template = get_scp_project_template(template_id)
	if(!template)
		return null
	if(template.requires_target && !selected_scp)
		return null
	var/list/targets = list()
	if(selected_scp)
		targets += selected_scp
	var/datum/scp_research_project/project = create_project(template.title, template.description, targets, template.required_points, proposer, template.id, team_id)
	if(!project)
		return null
	project.focus = template.focus
	project.reward_xp = template.reward_xp
	project.reward_buff_id = template.reward_buff_id
	project.reward_buff_name = template.reward_buff_name
	project.reward_buff_stat = template.reward_buff_stat
	project.reward_buff_amount = template.reward_buff_amount
	project.reward_buff_duration = template.reward_buff_duration
	project.reward_unlock_cm_node = template.reward_unlock_cm_node
	project.reward_scp_points = template.reward_scp_points
	project.reward_bonus_points = template.reward_bonus_points
	return project

/datum/scp_research_director/proc/approve_project(datum/scp_research_project/project, mob/approver)
	if(!project || project.status != PROJECT_PROPOSED)
		return FALSE
	last_project_error = validate_new_project(project.template_id, project.scp_targets, project)
	if(last_project_error)
		return FALSE
	if(get_active_project_count() >= get_max_active_projects())
		last_project_error = "Active project limit reached ([get_active_project_count()]/[get_max_active_projects()]). Revoke or complete an active project first."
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

/datum/scp_research_director/proc/check_project_milestones(datum/scp_research_project/project)
	if(!project || project.required_points <= 0)
		return
	var/pct = project.required_points > 0 ? (project.contributed_points * 100) / project.required_points : 0
	for(var/milestone in list(25, 50, 75))
		if(pct < milestone || (milestone in project.milestones_reached))
			continue
		project.milestones_reached += milestone
		add_research_log("PROJECT", "Project '[project.title]' reached [milestone]% completion milestone.")
		if(project.milestone_xp > 0 && SSresearcher_progression)
			for(var/ckey in project.contributors)
				if(!ckey)
					continue
				var/datum/researcher_profile/profile = SSresearcher_progression.get_profile(ckey)
				if(!profile)
					continue
				SSresearcher_progression.award_xp(profile, project.milestone_xp, "project_milestone:[project.id]:[milestone]")
				var/client/C = GLOB.ckey_directory[ckey]
				if(C?.mob)
					to_chat(C.mob, SPAN_NOTICE("<b>Research Project:</b> '[project.title]' reached [milestone]% completion (+[project.milestone_xp] XP)."))

/datum/scp_research_director/proc/complete_project(datum/scp_research_project/project)
	if(!project || project.status != PROJECT_ACTIVE)
		return
	project.status = PROJECT_COMPLETED
	project.completion_time = world.time
	// Completing a project pays out a breakthrough bonus to the site pool.
	var/bonus = round(project.required_points * 0.25) + project.reward_bonus_points
	site_research_points += bonus
	total_points_earned += bonus
	achievements += list(list("type" = "project_complete", "name" = project.title, "by" = project.team_id ? "[project.team_id]" : "site staff", "time" = station_time_timestamp()))
	add_research_log("PROJECT", "Project '[project.title]' COMPLETED. Breakthrough bonus +[bonus] site points.")
	log_and_message_staff("RESEARCH: Project '[project.title]' completed. Breakthrough bonus +[bonus] points.")
	if(project.reward_buff_id && project.reward_buff_stat && project.reward_buff_amount)
		add_site_buff(project.reward_buff_id, project.reward_buff_name, project.reward_buff_stat, project.reward_buff_amount, project.reward_buff_duration)
	if(project.reward_unlock_cm_node && length(project.scp_targets))
		for(var/desg in project.scp_targets)
			var/node_id = scp_countermeasure_node_for_designation(desg)
			var/datum/scp_tech_node/node = node_id && tech_tree ? tech_tree.get_node(node_id) : null
			if(node && !node.unlocked)
				tech_tree.unlock_node(node_id, project.proposed_by_ckey)
				apply_node_bonuses(node)
				add_research_log("PROJECT", "Project '[project.title]' unlocked countermeasure node '[node.name]' for SCP-[desg].")
				save_persistent_data()
	if(project.reward_scp_points > 0 && length(project.scp_targets) && GLOB.scp_research_tracker)
		for(var/desg in project.scp_targets)
			var/datum/scp_research/target_research = GLOB.scp_research_tracker.get_research(desg)
			if(target_research)
				target_research.add_research_points(project.reward_scp_points, "project_completion", null)
				add_research_log("PROJECT", "Project '[project.title]' awarded +[project.reward_scp_points] research points to SCP-[desg].")
	if(project.reward_xp > 0 && SSresearcher_progression)
		var/datum/scp_research_team/project_team = find_team_by_id(project.team_id)
		var/list/paid = list()
		for(var/ckey in project.contributors)
			if(!ckey)
				continue
			var/datum/researcher_profile/profile = SSresearcher_progression.get_profile(ckey)
			if(!profile)
				continue
			var/xp_gain = project.reward_xp
			if(project_team && (ckey in project_team.members))
				xp_gain = round(xp_gain * 1.1)
			var/project_xp_bonus = clamp(get_tech_effect("project_xp") + get_buff_bonus("project_xp"), 0, 1)
			if(project_xp_bonus > 0)
				xp_gain = round(xp_gain * (1 + project_xp_bonus))
			if(SSresearcher_progression)
				xp_gain = round(xp_gain * SSresearcher_progression.get_project_xp_mult(ckey))
			SSresearcher_progression.award_xp(profile, xp_gain, "project:[project.id]")
			paid += list(list("ckey" = ckey, "xp" = xp_gain))
			var/client/C = GLOB.ckey_directory[ckey]
			if(C?.mob)
				to_chat(C.mob, SPAN_NOTICE("<b>Research Project:</b> '[project.title]' completed (+[xp_gain] XP)."))
		if(length(paid))
			add_research_log("PROJECT", "Contributors awarded project XP: [length(paid)] researcher(s).")

// ---------------------------------------------------------------------------
// Research teams
// ---------------------------------------------------------------------------

/datum/scp_research_director/proc/find_team_by_id(team_id)
	for(var/datum/scp_research_team/team in teams)
		if(team.id == team_id)
			return team
	return null

/datum/scp_research_director/proc/get_team_for_user(mob/user)
	if(!user?.ckey)
		return null
	var/datum/scp_research_team/fallback = null
	for(var/datum/scp_research_team/team in teams)
		if(team.leader_ckey == user.ckey)
			return team
		if(user.ckey in team.members)
			fallback = team
	return fallback

/datum/scp_research_director/proc/assign_project_team(datum/scp_research_project/project, datum/scp_research_team/team)
	if(!project || !team)
		return FALSE
	project.team_id = team.id
	for(var/ckey in team.members)
		if(ckey && !(ckey in project.contributors))
			project.contributors += ckey
	return TRUE

/datum/scp_research_director/proc/get_project_templates_data()
	ensure_scp_project_templates()
	var/list/out = list()
	for(var/template_id in GLOB.scp_project_templates)
		var/datum/scp_project_template/template = GLOB.scp_project_templates[template_id]
		out += list(list(
			"id" = template.id,
			"title" = template.title,
			"description" = template.description,
			"focus" = template.focus,
			"required_points" = template.required_points,
			"requires_target" = template.requires_target,
			"target_hint" = template.target_hint,
			"reward_unlock_cm_node" = template.reward_unlock_cm_node,
			"reward_scp_points" = template.reward_scp_points,
			"reward_bonus_points" = template.reward_bonus_points,
			"reward_text" = template.get_reward_text(),
		))
	return out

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
	if(!can_manage_team(team, approver))
		if(approver)
			to_chat(approver, SPAN_WARNING("Only the team leader can approve join requests."))
		return FALSE
	team.join_requests -= ckey
	team.members += ckey
	add_research_log("TEAM", "[ckey] joined [team.name].")
	return TRUE

/datum/scp_research_director/proc/deny_join(datum/scp_research_team/team, ckey, mob/denier)
	if(!team || !(ckey in team.join_requests))
		return FALSE
	if(!can_manage_team(team, denier))
		if(denier)
			to_chat(denier, SPAN_WARNING("Only the team leader can deny join requests."))
		return FALSE
	team.join_requests -= ckey
	add_research_log("TEAM", "[ckey]'s request to join [team.name] was denied.")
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
	safety_rating = max(0, safety_rating - 5)
	for(var/protocol in safety_protocols)
		if(protocol["id"] == protocol_id)
			protocol["violations"]++
			break
	add_research_log("SAFETY", "Safety violation recorded ([protocol_id]). Rating now [safety_rating].")

/datum/scp_research_director/proc/restore_safety(amount, mob/user = null)
	if(amount <= 0 || safety_rating >= 100)
		return
	if(user && user.ckey && SSresearcher_progression)
		amount = round(amount * SSresearcher_progression.get_safety_recovery_mult(user.ckey), 1)
	safety_rating = min(100, safety_rating + amount)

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
			var/xp_awarded = 0
			if(discoverer?.ckey && SSresearcher_progression)
				xp_awarded = SSresearcher_progression.credit_insight_discovery(discoverer.ckey, trigger_id)
			var/pool_gain = award_pool_points(50, "discovery:[trigger_id]", "INSIGHT")
			if(discoverer && xp_awarded)
				to_chat(discoverer, SPAN_NOTICE("Discovery logged: +[xp_awarded] XP | Site pool +[pool_gain]."))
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

/datum/scp_research_director/proc/observe_progress(trigger_id, current, target, scp_designation = null, mob/discoverer = null)
	if(!trigger_id || !tech_tree || !target || target <= 0)
		return FALSE
	var/insight_bonus = clamp(get_tech_effect("insight_progress"), 0, 0.75)
	if(discoverer?.ckey && SSresearcher_progression)
		insight_bonus += SSresearcher_progression.get_insight_progress_bonus(discoverer.ckey)
	insight_bonus += clamp(get_buff_bonus("insight_progress"), 0, 1)
	if(insight_bonus > 0)
		target = max(1, round(target * (1 - clamp(insight_bonus, 0, 0.85))))
	if(tech_tree.record_insight_progress(trigger_id, current, target))
		return observe_event(trigger_id, scp_designation, discoverer)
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
		safety_rating = clamp(safety_rating, 0, 100)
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
		safety_rating = 100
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
	var/template_id
	var/focus = "Research"
	var/proposed_by_ckey
	var/reward_xp = 0
	var/reward_buff_id
	var/reward_buff_name
	var/reward_buff_stat
	var/reward_buff_amount = 0
	var/reward_buff_duration = 0
	var/reward_unlock_cm_node = FALSE
	var/reward_scp_points = 0
	var/reward_bonus_points = 0
	var/milestone_xp = 15
	var/list/milestones_reached = list()
	var/list/contributors = list()  // ckeys of researchers who joined
	var/list/contributor_credit = list() // ckey -> credited site points
	var/list/contribution_log = list()

/datum/scp_research_project/proc/get_reward_text()
	var/list/parts = list()
	if(reward_xp > 0)
		parts += "+[reward_xp] XP to contributors"
	if(reward_buff_name && reward_buff_amount != 0)
		var/amount_text = "+[reward_buff_amount]"
		switch(reward_buff_stat)
			if("research_multiplier")
				amount_text = "+[round(reward_buff_amount * 100)]% research"
			if("sanity_resist")
				amount_text = "+[round(reward_buff_amount * 100)]% sanity resistance"
			if("containment_floor")
				amount_text = "+[reward_buff_amount]% containment floor"
			if("dclass_duration")
				amount_text = "+[round(reward_buff_amount * 100)]% D-Class request window"
		parts += "[reward_buff_name] for [round(reward_buff_duration / (1 MINUTES))] min ([amount_text])"
	if(reward_unlock_cm_node)
		parts += "unlocks the target anomaly's countermeasure node"
	if(reward_scp_points > 0)
		parts += "+[reward_scp_points] SCP points to targeted anomaly"
	if(reward_bonus_points > 0)
		parts += "+[reward_bonus_points] bonus site points"
	parts += "milestone bonuses at 25/50/75%"
	parts += "breakthrough site pool bonus"
	return jointext(parts, "; ")

/datum/scp_research_project/proc/get_data()
	var/list/contributor_names = list()
	for(var/ckey in contributors)
		contributor_names += resolve_ckey_to_character(ckey)
	var/list/credit_rows = list()
	for(var/ckey in contributor_credit)
		credit_rows += list(list("name" = resolve_ckey_to_character(ckey), "points" = round(contributor_credit[ckey], 1)))
	var/datum/scp_research_team/team = GLOB.scp_research_director ? GLOB.scp_research_director.find_team_by_id(team_id) : null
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
		"team_name" = team ? team.name : null,
		"template_id" = template_id,
		"focus" = focus,
		"reward_text" = get_reward_text(),
		"contributors" = contributor_names,
		"contributors_raw" = contributors,
		"contributor_credit" = credit_rows,
		"milestones_reached" = milestones_reached,
		"milestone_xp" = milestone_xp,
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


// ---------------------------------------------------------------------------
// Project templates
// ---------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(scp_project_templates)

/proc/ensure_scp_project_templates()
	if(length(GLOB.scp_project_templates))
		return
	for(var/template_type in subtypesof(/datum/scp_project_template))
		var/datum/scp_project_template/template = new template_type
		if(!template.id)
			continue
		GLOB.scp_project_templates[template.id] = template

/proc/get_scp_project_template(template_id)
	ensure_scp_project_templates()
	return GLOB.scp_project_templates[template_id]

/datum/scp_project_template
	var/id
	var/title
	var/description
	var/focus = "Research"
	var/required_points = 300
	var/requires_target = FALSE
	var/target_hint = "Select an anomaly in the Anomalies tab first."
	var/reward_xp = 100
	var/reward_buff_id
	var/reward_buff_name
	var/reward_buff_stat
	var/reward_buff_amount = 0
	var/reward_buff_duration = 15 MINUTES
	var/reward_unlock_cm_node = FALSE
	var/reward_scp_points = 0
	var/reward_bonus_points = 0

/datum/scp_project_template/proc/get_reward_text()
	var/list/parts = list()
	if(reward_xp > 0)
		parts += "+[reward_xp] XP to contributors"
	if(reward_buff_name && reward_buff_amount != 0)
		var/amount_text = "+[reward_buff_amount]"
		switch(reward_buff_stat)
			if("research_multiplier")
				amount_text = "+[round(reward_buff_amount * 100)]% research"
			if("sanity_resist")
				amount_text = "+[round(reward_buff_amount * 100)]% sanity resistance"
			if("containment_floor")
				amount_text = "+[reward_buff_amount]% containment floor"
			if("dclass_duration")
				amount_text = "+[round(reward_buff_amount * 100)]% D-Class request window"
		parts += "[reward_buff_name] for [round(reward_buff_duration / (1 MINUTES))] min ([amount_text])"
	if(reward_unlock_cm_node)
		parts += "unlocks the target anomaly's countermeasure node"
	if(reward_scp_points > 0)
		parts += "+[reward_scp_points] SCP points to targeted anomaly"
	if(reward_bonus_points > 0)
		parts += "+[reward_bonus_points] bonus site points"
	parts += "milestone bonuses at 25/50/75%"
	parts += "breakthrough site pool bonus"
	return jointext(parts, "; ")

/datum/scp_project_template/containment_reinforcement
	id = "containment_reinforcement"
	title = "Containment Reinforcement Study"
	description = "Survey and stress-test containment barriers, then codify reinforced protocols across the site."
	focus = "Containment"
	required_points = 300
	reward_xp = 120
	reward_buff_id = "project_containment"
	reward_buff_name = "Reinforced Containment Protocols"
	reward_buff_stat = "containment_floor"
	reward_buff_amount = 5
	reward_buff_duration = 15 MINUTES

/datum/scp_project_template/countermeasure_trial
	id = "countermeasure_trial"
	title = "Countermeasure Field Trial"
	description = "Field-test an anti-anomaly countermeasure against a selected anomaly; completion unlocks its countermeasure program."
	focus = "Countermeasure"
	required_points = 400
	requires_target = TRUE
	target_hint = "Select an anomaly with a countermeasure program in the Anomalies tab first."
	reward_xp = 150
	reward_unlock_cm_node = TRUE

/datum/scp_project_template/cross_anomaly_survey
	id = "cross_anomaly_survey"
	title = "Cross-Anomaly Survey"
	description = "Systematically compare interaction logs across anomalies to accelerate discovery work."
	focus = "Analysis"
	required_points = 250
	reward_xp = 100
	reward_buff_id = "project_cross"
	reward_buff_name = "Cross-Anomaly Survey"
	reward_buff_stat = "research_multiplier"
	reward_buff_amount = 0.10
	reward_buff_duration = 15 MINUTES

/datum/scp_project_template/cognitive_resilience
	id = "cognitive_resilience"
	title = "Cognitive Resilience Study"
	description = "Develop and validate new memetic resilience training for site personnel."
	focus = "Cognitive"
	required_points = 350
	reward_xp = 120
	reward_buff_id = "project_cognitive"
	reward_buff_name = "Cognitive Resilience Training"
	reward_buff_stat = "sanity_resist"
	reward_buff_amount = 0.05
	reward_buff_duration = 15 MINUTES

/datum/scp_project_template/anomaly_deep_study
	id = "anomaly_deep_study"
	title = "Anomaly Deep Study"
	description = "Conduct an intensive study of a single selected anomaly and compile the results for its research file."
	focus = "Anomaly Study"
	required_points = 350
	requires_target = TRUE
	target_hint = "Select the anomaly to study in the Anomalies tab first."
	reward_xp = 140
	reward_scp_points = 80

/datum/scp_project_template/field_medicine_trial
	id = "field_medicine_trial"
	title = "Field Medicine Trial"
	description = "Validate new field stabilization and exposure treatments across the site medical bays."
	focus = "Medical"
	required_points = 300
	reward_xp = 120
	reward_buff_id = "project_medicine"
	reward_buff_name = "Field Medicine Protocols"
	reward_buff_stat = "sanity_resist"
	reward_buff_amount = 0.03
	reward_buff_duration = 15 MINUTES

/datum/scp_project_template/rapid_response_exercise
	id = "rapid_response_exercise"
	title = "Rapid Response Exercise"
	description = "Run a full-scale containment drill and harden response procedures across all zones."
	focus = "Containment"
	required_points = 350
	reward_xp = 130
	reward_buff_id = "project_response"
	reward_buff_name = "Rapid Response Readiness"
	reward_buff_stat = "containment_floor"
	reward_buff_amount = 8
	reward_buff_duration = 15 MINUTES

/datum/scp_project_template/archive_digitization
	id = "archive_digitization"
	title = "Archive Digitization"
	description = "Digitize and cross-index legacy Foundation field reports into the site research archive."
	focus = "Archive"
	required_points = 250
	reward_xp = 110
	reward_bonus_points = 150

/datum/scp_project_template/dclass_safety_protocol
	id = "dclass_safety_protocol"
	title = "D-Class Safety Protocol"
	description = "Standardize subject handling and escort windows, keeping D-Class test requests active longer."
	focus = "Safety"
	required_points = 200
	reward_xp = 90
	reward_buff_id = "project_dclass"
	reward_buff_name = "D-Class Safety Protocols"
	reward_buff_stat = "dclass_duration"
	reward_buff_amount = 0.25
	reward_buff_duration = 15 MINUTES

/datum/scp_project_template/cross_division_trial
	id = "cross_division_trial"
	title = "Cross-Division Trial"
	description = "Pair research staff with field divisions for joint testing and broader data collection."
	focus = "Cooperation"
	required_points = 300
	reward_xp = 110
	reward_buff_id = "project_cross_division"
	reward_buff_name = "Cross-Division Exchange"
	reward_buff_stat = "research_multiplier"
	reward_buff_amount = 0.08
	reward_buff_duration = 15 MINUTES
