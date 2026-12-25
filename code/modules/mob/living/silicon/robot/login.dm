/mob/living/silicon/robot/Login()
	..()
	regenerate_icons()
	update_hud()

	show_laws(0)

	var/skip_icon_choice = FALSE
	if(shell && !module && client)
		pick_module()
		if(module)
			skip_icon_choice = TRUE

	// Forces synths to select an icon relevant to their module
	if(!icon_selected && !skip_icon_choice)
		choose_icon()

	if(hands)
		hands.icon_state = istype(module) ? lowertext(module.display_name) : "nomod"