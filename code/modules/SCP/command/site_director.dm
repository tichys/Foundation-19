/datum/computer_file/program/site_director
	filename = "site_director"
	filedesc = "Site Director"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "star"
	extended_desc = "Site Director oversight: facility status, O5 emergency authority, and directives."
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = FALSE
	required_access = ACCESS_ADMIN_LVL5
	tgui_id = "SiteDirector"

/datum/computer_file/program/site_director/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/mob/living/carbon/human/H = user
	data["is_command"] = (H && GLOB.o5_council) ? GLOB.o5_council.is_o5(H) : FALSE
	data["lockdown_state"] = SSfacility_lockdown ? SSfacility_lockdown.lockdown_state : "none"
	data["lockdown_reason"] = SSfacility_lockdown ? SSfacility_lockdown.lockdown_reason : ""
	var/datum/scp_research_director/D = GLOB.scp_research_director
	if(D)
		data["research_pool"] = D.site_research_points
		data["research_earned"] = D.total_points_earned
		data["safety_rating"] = D.safety_rating
		data["tech_nodes"] = D.tech_tree ? length(D.tech_tree.unlocked_nodes) : 0
	else
		data["research_pool"] = 0
		data["research_earned"] = 0
		data["safety_rating"] = 100
		data["tech_nodes"] = 0
	data["integrity"] = SScontainment_integrity ? round(SScontainment_integrity.overall_integrity) : 100
	data["active_breaches"] = SSintensity_director ? SSintensity_director.get_active_breach_count() : 0
	var/tracked = 0
	var/contained = 0
	if(GLOB.scp_research_tracker)
		for(var/key in GLOB.scp_research_tracker.research_datums)
			var/datum/scp_research/entry = GLOB.scp_research_tracker.research_datums[key]
			if(!entry)
				continue
			tracked++
			if(entry.containment_status == SCP_CONTAINED)
				contained++
	data["tracked"] = tracked
	data["contained"] = contained
	data["morale"] = SSfacility_morale ? round(SSfacility_morale.global_morale) : 0
	data["morale_label"] = SSfacility_morale ? SSfacility_morale.get_morale_label() : "Unknown"
	data["intensity_tier"] = SSintensity_director ? SSintensity_director.intensity_tier : 0
	data["intensity_score"] = SSintensity_director ? SSintensity_director.intensity_score : 0
	var/list/rep = list()
	if(SSdepartment_reputation)
		for(var/dep in SSdepartment_reputation.department_reputation)
			rep += list(list("name" = dep, "label" = SSdepartment_reputation.get_reputation_label(SSdepartment_reputation.department_reputation[dep])))
	data["reputation"] = rep
	var/list/gois = list()
	if(GLOB.goi_manager)
		for(var/group in GLOB.goi_manager.relations)
			gois += list(list("name" = group, "relation" = GLOB.goi_manager.get_relation(group), "hostile" = GLOB.goi_manager.is_hostile(group)))
	data["gois"] = gois
	data["objective"] = SSstation_goals ? SSstation_goals.get_ui_data() : null
	return data

/datum/computer_file/program/site_director/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/living/carbon/human/H = ui?.user || usr
	if(!ishuman(H) || !GLOB.o5_council || !GLOB.o5_council.is_o5(H))
		to_chat(H, SPAN_WARNING("You lack O5 command authority."))
		return TRUE
	switch(action)
		if("announce")
			var/message = tgui_input_text(H, "Message to broadcast site-wide:", "O5 Announcement", "", 500)
			if(message)
				GLOB.o5_council.emergency_announcement(H, message)
			return TRUE
		if("lockdown")
			var/reason = tgui_input_text(H, "Reason for lockdown:", "O5 Lockdown", "Site command directive.", 120)
			if(reason)
				GLOB.o5_council.authorize_lockdown(H, reason)
			return TRUE
		if("lift_lockdown")
			GLOB.o5_council.lift_lockdown(H)
			return TRUE
		if("redeploy")
			GLOB.o5_council.emergency_redeployment(H)
			return TRUE
		if("print_report")
			print_status_report(H)
			return TRUE
	return FALSE

/datum/computer_file/program/site_director/proc/print_status_report(mob/user)
	if(!computer)
		return
	var/obj/item/paper/report = new(get_turf(computer))
	var/list/lines = list()
	lines += "<center><b>SITE DIRECTOR STATUS REPORT</b></center><hr>"
	lines += "Containment integrity: [SScontainment_integrity ? round(SScontainment_integrity.overall_integrity) : 100]%"
	lines += "Active breaches: [SSintensity_director ? SSintensity_director.get_active_breach_count() : 0]"
	lines += "Site research pool: [GLOB.scp_research_director ? GLOB.scp_research_director.site_research_points : 0]"
	lines += "Safety rating: [GLOB.scp_research_director ? GLOB.scp_research_director.safety_rating : 100]%"
	lines += "Facility morale: [SSfacility_morale ? SSfacility_morale.get_morale_label() : "Unknown"]"
	lines += "Intensity: tier [SSintensity_director ? SSintensity_director.intensity_tier : 0] ([SSintensity_director ? SSintensity_director.intensity_score : 0])"
	lines += "Lockdown: [SSfacility_lockdown ? SSfacility_lockdown.lockdown_state : "none"]"
	report.info = jointext(lines, "<br>")
	report.update_icon()
	to_chat(user, SPAN_NOTICE("Status report printed."))

/datum/computer_file/program/scp_camera_monitor
	filename = "scp_camera"
	filedesc = "O5 Camera Monitor"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "video"
	extended_desc = "O5-authorized monitoring of SCP containment cameras."
	size = 2
	requires_ntnet = FALSE
	available_on_ntnet = FALSE
	required_access = ACCESS_ADMIN_LVL5
	tgui_id = "SCPCameraProgram"

/datum/computer_file/program/scp_camera_monitor/run_program(mob/living/user)
	if(!istype(computer?.hard_drive, /obj/item/stock_parts/computer/storage/hard_drive/o5))
		to_chat(user, SPAN_WARNING("O5 authorization error: this program only runs from an O5 hard drive."))
		return
	return ..()

/datum/computer_file/program/scp_camera_monitor/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/cameras = list()
	if(SSmachines)
		for(var/obj/machinery/camera/C in SSmachines.machinery)
			if(QDELETED(C) || (C.stat & NOPOWER))
				continue
			var/area/cam_area = get_area(C)
			if(!scp_zone_of(cam_area))
				continue
			cameras += list(list("name" = C.c_tag || "Unknown", "area" = cam_area ? cam_area.name : "Unknown", "ref" = "\ref[C]"))
	data["cameras"] = cameras
	data["camera_count"] = length(cameras)
	return data

/datum/computer_file/program/scp_camera_monitor/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "view_camera")
		var/obj/machinery/camera/C = locate(params["ref"])
		var/mob/living/carbon/human/H = ui?.user
		if(istype(C) && ishuman(H) && H.client && !(C.stat & NOPOWER))
			H.client.eye = C
			H.client.perspective = EYE_PERSPECTIVE
			addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/computer_file/program/scp_camera_monitor, reset_view), H), 10 SECONDS)
		return TRUE
	return FALSE

/datum/computer_file/program/scp_camera_monitor/proc/reset_view(mob/living/carbon/human/H)
	if(istype(H) && H.client)
		H.client.eye = H
		H.client.perspective = MOB_PERSPECTIVE

/obj/item/stock_parts/computer/storage/hard_drive/o5
	name = "O5 hard drive"
	desc = "A sealed hard drive bearing the O5 seal. It carries command-only software."
	origin_tech = list(TECH_DATA = 5, TECH_ENGINEERING = 5)
	max_capacity = 256
	power_usage = 50
	icon_state = "hdd_advanced"
	hardware_size = 2

/obj/item/stock_parts/computer/storage/hard_drive/o5/install_default_programs()
	..()
	store_file(new /datum/computer_file/program/scp_camera_monitor(src))
	store_file(new /datum/computer_file/program/site_director(src))
