

/datum/computer_file/program/research_laboratory
	filename = "research_lab"
	filedesc = "Research Laboratory"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "flask"
	extended_desc = "Foundation site research management: technology tree, research projects, teams and safety protocols."
	size = 8
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	required_access = ACCESS_SCIENCE_LVL2
	tgui_id = "ResearchLab"
	var/selected_scp = null

/datum/computer_file/program/research_laboratory/tgui_data(mob/user)
	var/list/data = get_header_data()
	data["selected_scp"] = selected_scp
	data["user_ckey"] = user?.ckey
	data["scp_list"] = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_all_scp_data() : list()
	var/list/director_data = list()
	if(GLOB.scp_research_director)
		var/datum/scp_research_director/D = GLOB.scp_research_director
		director_data["pool"] = D.site_research_points
		director_data["total_earned"] = D.total_points_earned
		director_data["safety_rating"] = D.safety_rating
		director_data["research_multiplier"] = round((D.tech_tree.get_research_multiplier() - 1) * 100)
		director_data["sanity_resist"] = round(D.tech_tree.get_sanity_resist() * 100)
		director_data["containment_floor"] = D.tech_tree.get_containment_floor()
		// Research web: computed per-node states + layout coordinates, same
		// shape the console sends. Old flat tier data replaced wholesale.
		var/list/web_nodes = D.tech_tree.get_all_nodes_data()
		var/list/web_computed = list()
		for(var/list/node_data in web_nodes)
			var/list/entry = node_data.Copy()
			if(!entry["unlocked"])
				var/datum/scp_tech_node/node = D.tech_tree.get_node(entry["id"])
				if(node.node_type == TECH_TYPE_INSIGHT && !node.insight_discovered)
					entry["state"] = "hidden_insight"
				else
					var/unlockable = node.is_unlockable(D.tech_tree, D.site_research_points, null)
					entry["state"] = unlockable ? "available" : "blocked"
					if(!unlockable)
						var/list/missing = node.get_missing_prerequisites(D.tech_tree)
						var/list/missing_names = list()
						for(var/list/m in missing)
							missing_names += m["name"]
						entry["missing_prereqs"] = missing_names
						if(node.research_cost > D.site_research_points)
							entry["points_shortfall"] = node.research_cost - D.site_research_points
						if(node.cm_scp_designation)
							var/datum/scp_research/cm_research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(node.cm_scp_designation) : null
							if(!cm_research || cm_research.research_level < node.cm_tier)
								entry["cm_block"] = list("scp" = node.cm_scp_designation, "tier" = node.cm_tier, "current" = cm_research ? cm_research.research_level : 0)
			web_computed += list(entry)
		director_data["tech_nodes"] = web_computed
		director_data["projects"] = D.get_projects_data()
		director_data["teams"] = D.get_teams_data()
		director_data["research_log"] = D.research_log
		director_data["achievements"] = D.achievements
		var/list/catalog = list()
		for(var/typepath in D.tech_tree.get_catalog_items())
			catalog += list(list("type" = "[typepath]", "name" = D.tech_tree.get_catalog_items()[typepath]))
		director_data["catalog"] = catalog
	data["director"] = director_data
	// Cross-SCP interaction registry.
	var/list/interaction_list = list()
	var/discovered_count = 0
	if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
		for(var/interaction_id in SSscp_cross_interactions.interactions)
			var/datum/cross_scp_interaction/I = SSscp_cross_interactions.interactions[interaction_id]
			if(I.discovered)
				discovered_count++
			interaction_list += list(list(
				"id" = I.interaction_id,
				"name" = I.name,
				"description" = I.discovered ? I.description : "",
				"scp1" = I.scp_id_1,
				"scp2" = I.scp_id_2,
				"tier" = I.tier,
				"discovered" = I.discovered,
				"discovered_by" = I.discovered_by,
				"trigger_count" = I.trigger_count,
				"req1" = I.research_required_scp1,
				"req2" = I.research_required_scp2,
			))
	data["interactions"] = interaction_list
	data["discovered_count"] = discovered_count
	data["total_count"] = interaction_list.len
	if(SSresearcher_progression && user?.ckey)
		data["progression"] = SSresearcher_progression.get_ui_data(user.ckey)
	if(selected_scp)
		var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(selected_scp)
		if(research)
			data["scp_detail"] = research.get_data()
			data["can_test"] = research.can_test()
			data["test_cooldown_remaining"] = research.can_test() ? 0 : round((research.last_test_time + research.test_cooldown - world.time) / 10, 1)
			var/datum/dclass_request/open_request = get_open_dclass_request(selected_scp)
			if(open_request)
				data["open_request"] = open_request.get_data()
				data["dclass_arrived"] = (open_request.status == DCLASS_REQUEST_ARRIVED)
	return data

/datum/computer_file/program/research_laboratory/tgui_act(act, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	// The third tgui_act arg is the UI datum, not the mob -- pull the real
	// user from ui.user (or usr as fallback).
	var/mob/user = ui?.user || usr
	// Program access: level 3 science required for management actions.
	var/can_manage = program_has_access(user, 0, ACCESS_SCIENCE_LVL3)
	switch(act)
		if("PRG_select_scp")
			selected_scp = params["designation"]
			return TRUE
		if("PRG_log_test")
			if(!selected_scp)
				return TRUE
			if(!program_has_access(user, 1, ACCESS_SCIENCE_LVL3))
				to_chat(user, SPAN_WARNING("Access denied. Level 3 science clearance required to authorize tests."))
				return TRUE
			var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(selected_scp)
			if(!research || !research.can_test())
				return TRUE
			var/test_type = params["test_type"] || "observation"
			var/risk = params["risk"] || "low"
			if(risk == "extreme" || test_type == "crosstest")
				var/confirm = alert(user, "This test carries extreme risk. Are you sure?", "Confirm Extreme Test", "Yes", "No")
				if(confirm != "Yes")
					return TRUE
			var/points = research.perform_test(user, test_type, risk)
			if(points)
				to_chat(user, SPAN_NOTICE("Test authorized and logged. +[points] research points."))
				if(test_type == "dclass")
					var/datum/dclass_request/R = get_open_dclass_request(selected_scp)
					if(R)
						R.complete(user)
			return TRUE
		if("PRG_request_dclass")
			if(!selected_scp)
				return TRUE
			if(!program_has_access(user, 1, ACCESS_SCIENCE_LVL3))
				to_chat(user, SPAN_WARNING("Access denied. Level 3 science clearance required to request test subjects."))
				return TRUE
			var/datum/scp_research/research = GLOB.scp_research_tracker.get_research(selected_scp)
			if(!research)
				return TRUE
			if(get_open_dclass_request(selected_scp))
				to_chat(user, SPAN_WARNING("There is already an open D-Class request for SCP-[selected_scp]."))
				return TRUE
			var/atom/scp_atom = research.parent?.parent
			if(!scp_atom)
				return TRUE
			if(research.containment_status == SCP_BREACHED)
				to_chat(user, SPAN_WARNING("SCP-[selected_scp] is breached. Requesting test subjects during a breach is prohibited."))
				return TRUE
			var/risk = params["risk"] || "high"
			new /datum/dclass_request(selected_scp, research, user, "dclass", risk)
			to_chat(user, SPAN_NOTICE("D-Class request filed for SCP-[selected_scp]. Security has been notified."))
			return TRUE
		if("PRG_cancel_dclass")
			if(!selected_scp)
				return TRUE
			if(!can_manage)
				to_chat(user, SPAN_WARNING("Access denied. Level 3 science clearance required."))
				return TRUE
			var/datum/dclass_request/R = get_open_dclass_request(selected_scp)
			if(!R)
				return TRUE
			R.cancel(user)
			return TRUE
		if("PRG_unlock_node")
			if(!can_manage)
				to_chat(user, SPAN_WARNING("Access denied. Level 3 science clearance required."))
				return TRUE
			GLOB.scp_research_director.try_unlock_node(params["node_id"], user)
			return TRUE
		if("PRG_create_project")
			// Any researcher may file a project; approval remains a
			// Level 3/management action.
			var/title = tgui_input_text(user, "Project title:", "New Research Project", "SCP Study", MAX_NAME_LEN)
			if(!title)
				return TRUE
			var/required = input(user, "Required research points (50-1000):", "New Research Project", 200) as null|num
			if(isnull(required))
				return TRUE
			required = clamp(round(required), 50, 1000)
			var/list/targets = list()
			if(selected_scp)
				targets += selected_scp
			var/desc = tgui_input_text(user, "Description (optional):", "New Research Project", "", 200)
			var/datum/scp_research_project/project = GLOB.scp_research_director.create_project(title, desc || "", targets, required, user)
			if(project)
				GLOB.scp_research_director.join_project(project, user)
				to_chat(user, SPAN_NOTICE("Research project '[title]' filed for approval. You are recorded as a contributor."))
			return TRUE
		if("PRG_join_project")
			var/wanted = text2num(params["project_id"])
			for(var/datum/scp_research_project/project in GLOB.scp_research_director.projects)
				if(project.id == wanted)
					if(GLOB.scp_research_director.join_project(project, user))
						to_chat(user, SPAN_NOTICE("You joined project '[project.title]'."))
					else
						to_chat(user, SPAN_WARNING("You are already on that project, or it is closed."))
					return TRUE
			return TRUE
		if("PRG_leave_project")
			var/wanted = text2num(params["project_id"])
			for(var/datum/scp_research_project/project in GLOB.scp_research_director.projects)
				if(project.id == wanted)
					if(GLOB.scp_research_director.leave_project(project, user))
						to_chat(user, SPAN_NOTICE("You left project '[project.title]'."))
					return TRUE
			return TRUE
		if("PRG_approve_project")
			if(!can_manage)
				return TRUE
			var/wanted = text2num(params["project_id"])
			for(var/datum/scp_research_project/project in GLOB.scp_research_director.projects)
				if(project.id == wanted)
					GLOB.scp_research_director.approve_project(project, user)
					return TRUE
			return TRUE
		if("PRG_revoke_project")
			if(!can_manage)
				return TRUE
			var/wanted = text2num(params["project_id"])
			for(var/datum/scp_research_project/project in GLOB.scp_research_director.projects)
				if(project.id == wanted)
					GLOB.scp_research_director.revoke_project(project, user)
					return TRUE
			return TRUE
		if("PRG_create_team")
			if(!can_manage)
				return TRUE
			var/datum/scp_research_team/team = GLOB.scp_research_director.create_team(null, user)
			if(team)
				to_chat(user, SPAN_NOTICE("Formed [team.name] with you as leader."))
			return TRUE
		if("PRG_request_join")
			var/team_id = params["team_id"]
			for(var/datum/scp_research_team/team in GLOB.scp_research_director.teams)
				if(team.id == team_id)
					GLOB.scp_research_director.request_team_join(team, user)
					return TRUE
			return TRUE
		if("PRG_approve_join")
			var/team_id = params["team_id"]
			var/ckey_name = params["ckey"]
			for(var/datum/scp_research_team/team in GLOB.scp_research_director.teams)
				if(team.id == team_id)
					GLOB.scp_research_director.approve_join(team, ckey_name, user)
					return TRUE
			return TRUE
		if("PRG_deny_join")
			var/team_id = params["team_id"]
			var/ckey_name = params["ckey"]
			for(var/datum/scp_research_team/team in GLOB.scp_research_director.teams)
				if(team.id == team_id)
					GLOB.scp_research_director.deny_join(team, ckey_name)
					return TRUE
			return TRUE
		if("PRG_invite_member")
			var/team_id = params["team_id"]
			for(var/datum/scp_research_team/team in GLOB.scp_research_director.teams)
				if(team.id != team_id)
					continue
				if(!GLOB.scp_research_director.can_manage_team(team, user))
					to_chat(user, SPAN_WARNING("Only the team leader can invite members."))
					return TRUE
				var/invited = tgui_input_text(user, "Ckey to invite to [team.name]:", "Invite Member")
				if(!invited)
					return TRUE
				if(GLOB.scp_research_director.invite_member(team, invited, user))
					to_chat(user, SPAN_NOTICE("[invited] added to [team.name]."))
				else
					to_chat(user, SPAN_WARNING("Could not add [invited] - already a member or invalid ckey."))
				return TRUE
			return TRUE
		if("PRG_kick_member")
			var/team_id = params["team_id"]
			var/kick_ckey = params["ckey"]
			for(var/datum/scp_research_team/team in GLOB.scp_research_director.teams)
				if(team.id != team_id)
					continue
				if(!GLOB.scp_research_director.can_manage_team(team, user))
					to_chat(user, SPAN_WARNING("Only the team leader can remove members."))
					return TRUE
				if(GLOB.scp_research_director.kick_member(team, kick_ckey, user))
					to_chat(user, SPAN_NOTICE("[kick_ckey] removed from [team.name]."))
				else
					to_chat(user, SPAN_WARNING("Could not remove [kick_ckey]."))
				return TRUE
			return TRUE
		if("PRG_fabricate_catalog")
			if(!can_manage)
				return TRUE
			var/type_path = text2path(params["type"])
			if(!type_path)
				return TRUE
			var/catalog_items = GLOB.scp_research_director.tech_tree.get_catalog_items()
			if(!(type_path in catalog_items))
				to_chat(user, SPAN_WARNING("That item is not unlocked in the research catalog."))
				return TRUE
			new type_path(get_turf(computer))
			to_chat(user, SPAN_NOTICE("[catalog_items[type_path]] printed from the computer."))
			log_game("[key_name(user)] fabricated [catalog_items[type_path]] (research catalog).")
			return TRUE
		if("PRG_clear_selection")
			selected_scp = null
			return TRUE
		if("PRG_select_specialization")
			if(!SSresearcher_progression || !user?.ckey)
				return TRUE
			var/spec_id = params["specialization"]
			if(!spec_id)
				return TRUE
			if(SSresearcher_progression.set_specialization(user.ckey, spec_id))
				var/datum/researcher_specialization/spec = SSresearcher_progression.get_specialization(spec_id)
				to_chat(user, SPAN_NOTICE("You adopted the specialization: [spec.name]."))
			else
				to_chat(user, SPAN_WARNING("That specialization is unavailable."))
			return TRUE
	return FALSE
