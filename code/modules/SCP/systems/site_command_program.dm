/datum/computer_file/program/site_command
	filename = "site_cmd"
	filedesc = "Site Command Dashboard"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "A consolidated command dashboard showing site-wide containment, morale, research, and post-breach status."
	size = 6
	requires_ntnet = 0
	available_on_ntnet = 1
	available_on_syndinet = 0
	required_access = ACCESS_SECURITY_LVL2
	tgui_id = "SiteCommand"

/datum/computer_file/program/site_command/tgui_data(mob/user)
	var/list/data = get_header_data()

	var/tier_name = "CALM"
	if(SSintensity_director)
		data["intensity_score"] = SSintensity_director.intensity_score
		data["intensity_tier"] = SSintensity_director.intensity_tier
		data["breaches"] = SSintensity_director.get_active_breach_count()
		switch(SSintensity_director.intensity_tier)
			if(2)
				tier_name = "TENSION"
			if(3)
				tier_name = "ESCALATION"
			if(4)
				tier_name = "CRISIS"
			if(5)
				tier_name = "CATASTROPHE"
	data["tier_name"] = tier_name
	data["anomalies"] = GLOB.active_anomalies ? length(GLOB.active_anomalies) : 0

	if(SSfacility_morale)
		data["morale"] = SSfacility_morale.global_morale
		data["morale_label"] = SSfacility_morale.get_morale_label()
		var/list/zones = list()
		for(var/z in SSfacility_morale.zone_morale)
			zones += list(list("zone" = z, "value" = SSfacility_morale.zone_morale[z]))
		data["zones"] = zones

	if(SSdepartment_reputation)
		var/list/rep = list()
		for(var/d in SSdepartment_reputation.department_reputation)
			var/value = SSdepartment_reputation.department_reputation[d]
			rep += list(list("name" = d, "value" = value, "label" = SSdepartment_reputation.get_reputation_label(value)))
		data["reputation"] = rep

	if(GLOB.scp_research_director)
		data["research_pool"] = GLOB.scp_research_director.get_pool()
		data["research_projects"] = length(GLOB.scp_research_director.projects)
	else
		data["research_pool"] = 0
		data["research_projects"] = 0

	if(SSbreach_aftermath)
		var/list/aft = list()
		for(var/id in SSbreach_aftermath.active_aftermaths)
			var/list/a = SSbreach_aftermath.active_aftermaths[id]
			aft += list(list(
				"scp_id" = a["scp_id"],
				"zone" = a["zone"],
				"structural" = a["structural_damage"],
				"contamination" = a["contamination_level"],
				"casualties" = a["personnel_casualties"],
			))
		data["aftermaths"] = aft

	data["station_goal"] = SSstation_goals ? SSstation_goals.get_ui_data() : null

	return data

/datum/computer_file/program/site_command/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	return FALSE
