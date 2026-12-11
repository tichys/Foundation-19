/datum/computer_file/program/directives
	filename = "directives"
	filedesc = "Facility Directives"
	extended_desc = "Displays this shift's command directive and its objectives."
	size = 4
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "clipboard"
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	nanomodule_path = /datum/nano_module/program/directives

/datum/nano_module/program/directives
	name = "Facility Directives"

/datum/nano_module/program/directives/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Directives", name)
		ui.open()

/datum/nano_module/program/directives/tgui_data(mob/user)
	var/list/data = host.initial_data()
	var/datum/directive/D = SSdirectives.current
	if(D)
		data["name"] = D.name
		data["description"] = D.description
		data["objectives"] = D.objectives
	return data
