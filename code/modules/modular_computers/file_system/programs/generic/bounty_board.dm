/datum/computer_file/program/bounty_board
	filename = "bountyboard"
	filedesc = "Cargo Bounty Board"
	extended_desc = "Lists the current export bounties offered to the facility and tracks their progress."
	size = 6
	program_icon_state = "supply"
	program_key_state = "rd_key"
	program_menu_icon = "clipboard"
	requires_ntnet = TRUE
	available_on_ntnet = TRUE
	nanomodule_path = /datum/nano_module/program/bounty_board

/datum/nano_module/program/bounty_board
	name = "Cargo Bounty Board"

/datum/nano_module/program/bounty_board/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "BountyBoard", name)
		ui.open()

/datum/nano_module/program/bounty_board/tgui_data(mob/user)
	var/list/data = host.initial_data()
	data["points"] = SSsupply.points
	var/list/bounties = list()
	for(var/datum/bounty/B in SSsupply.active_bounties)
		bounties += list(list(
			"name" = B.name,
			"description" = B.description,
			"progress" = B.progress,
			"required" = B.required_amount,
			"reward" = B.reward,
		))
	data["bounties"] = bounties
	return data
