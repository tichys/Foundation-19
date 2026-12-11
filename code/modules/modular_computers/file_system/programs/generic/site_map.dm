// Facility Map: shows the current deck's generated minimap (SSminimap) with
// the user's position. The holomap icon is base64-encoded for tgui.

/// Convert an icon to a base64 PNG string (BYOND stores icons as base64 in savefiles).
/proc/icon2base64(icon/I)
	if(!isicon(I))
		return FALSE
	var/path = "tmp/icon2base64_[rand(1, 999999)].sav"
	var/savefile/dummySave = new(path)
	dummySave["dummy"] << I
	var/iconData = dummySave.ExportText("dummy")
	var/list/partial = splittext(iconData, "{")
	if(!islist(partial) || partial.len < 2)
		dummySave.Unlock()
		dummySave = null
		fdel(path)
		return FALSE
	. = replacetext(copytext_char(partial[2], 3, -5), "\n", "")
	dummySave.Unlock()
	dummySave = null
	fdel(path)

/datum/computer_file/program/site_map
	filename = "sitemap"
	filedesc = "Facility Map"
	extended_desc = "Displays a map of the current deck with your position."
	size = 8
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "map"
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	nanomodule_path = /datum/nano_module/program/site_map

/datum/nano_module/program/site_map
	name = "Facility Map"

/datum/nano_module/program/site_map/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SiteMap", name)
		ui.open()

/datum/nano_module/program/site_map/tgui_static_data(mob/user)
	. = ..()
	var/z = get_z(nano_host())
	if(!z || SSminimap.holomaps.len < z)
		return
	var/datum/holomapdata/D = SSminimap.holomaps[z]
	if(D && D.holomap_combined)
		.["map_image"] = icon2base64(D.holomap_combined)

/datum/nano_module/program/site_map/tgui_data(mob/user)
	var/list/data = host.initial_data()
	var/turf/T = get_turf(nano_host())
	if(T)
		data["x"] = T.x
		data["y"] = T.y
		data["z"] = T.z
	return data
