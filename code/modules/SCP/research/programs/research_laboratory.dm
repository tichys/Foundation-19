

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
	var/list/full = scp_database_full_data(user, selected_scp, "overview")
	for(var/key in full)
		data[key] = full[key]
	if(SSresearcher_progression && user?.ckey)
		data["progression"] = SSresearcher_progression.get_ui_data(user.ckey)
	data["can_manage"] = program_has_access(user, 1, ACCESS_SCIENCE_LVL3)
	data["is_admin"] = check_rights(R_ADMIN, 0, user)
	return data

/datum/computer_file/program/research_laboratory/tgui_act(act, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/user = ui?.user || usr
	switch(act)
		if("PRG_select_scp")
			selected_scp = params["designation"]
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
			var/reason = SSresearcher_progression.can_change_specialization(user.ckey, spec_id)
			if(reason)
				to_chat(user, SPAN_WARNING(reason))
				return TRUE
			if(SSresearcher_progression.set_specialization(user.ckey, spec_id))
				var/datum/researcher_specialization/spec = SSresearcher_progression.get_specialization(spec_id)
				to_chat(user, SPAN_NOTICE("You adopted the specialization: [spec.name]."))
			else
				to_chat(user, SPAN_WARNING("That specialization is unavailable."))
			return TRUE
	return scp_research_handle_action(act, params, user, selected_scp, get_turf(computer), program_has_access(user, 1, ACCESS_SCIENCE_LVL3))
