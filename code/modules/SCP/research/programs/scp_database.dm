/datum/computer_file/program/scp_database
	filename = "scp_db"
	filedesc = "SCP Database & Research"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "A comprehensive database and research tracking system for SCP Foundation anomalies."
	size = 8
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_SCIENCE_LVL1
	tgui_id = "SCPDatabase"
	var/selected_scp = null
	var/current_tab = "overview"

/datum/computer_file/program/scp_database/tgui_data(mob/user)
	var/list/data = list()
	try
		data = get_header_data()
		var/list/extra = scp_database_full_data(user, selected_scp, current_tab)
		for(var/key in extra)
			data[key] = extra[key]
		data["can_manage"] = program_has_access(user, 1, ACCESS_SCIENCE_LVL3)
		data["is_admin"] = check_rights(R_ADMIN, 0, user)
	catch(var/exception/e)
		log_world("SCP database tgui_data error: [e]")
		if(!data)
			data = list()
		data["tab"] = current_tab
		data["selected_scp"] = selected_scp
		data["scp_list"] = list()
		data["breach_log"] = list()
		data["test_log"] = list()
		data["active_breaches"] = list()
		data["total_breaches"] = 0
		data["dclass_requests"] = list()
		data["active_experiments_all"] = list()
		data["countermeasure_designations"] = list()
		data["can_manage"] = FALSE
		data["is_admin"] = FALSE
	return data

/datum/computer_file/program/scp_database/tgui_act(act, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/user = ui?.user || usr
	switch(act)
		if("PRG_select_scp")
			selected_scp = params["designation"]
			current_tab = "detail"
			return TRUE
		if("PRG_switch_tab")
			current_tab = params["tab"]
			return TRUE
		if("PRG_clear_selection")
			selected_scp = null
			current_tab = "overview"
			return TRUE
	return scp_research_handle_action(act, params, user, selected_scp, get_turf(computer), program_has_access(user, 1, ACCESS_SCIENCE_LVL3))
