/datum/asset/simple/tgui
	keep_local_name = TRUE
	assets = list(
		"tgui.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

// Cache-busted names: BYOND clients can serve stale rsc entries when the
// filename is unchanged. Bump the number when a bundle change doesn't seem
// to reach clients.
/datum/asset/simple/tgui_v2
	keep_local_name = TRUE
	assets = list(
		"tgui2.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui2.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)


/datum/asset/simple/tgui_v19
	keep_local_name = TRUE
	assets = list(
		"tgui19.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui19.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_v20
	keep_local_name = TRUE
	assets = list(
		"tgui20.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui20.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_v21
	keep_local_name = TRUE
	assets = list(
		"tgui21.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui21.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_v22
	keep_local_name = TRUE
	assets = list(
		"tgui22.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui22.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_v23
	keep_local_name = TRUE
	assets = list(
		"tgui23.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui23.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_v24
	keep_local_name = TRUE
	assets = list(
		"tgui24.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui24.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_v25
	keep_local_name = TRUE
	assets = list(
		"tgui25.bundle.js" = file("tgui/public/tgui.bundle.js"),
		"tgui25.bundle.css" = file("tgui/public/tgui.bundle.css"),
		"tgui.acs.css" = file("html/acs.css"),
	)

/datum/asset/simple/tgui_panel
	// Content-hashed filenames (asset.<hash>.js/css) so a rebuilt panel
	// bundle is never masked by a stale BYOND client cache. This has no
	// version number to bump and busts automatically when the file changes.
	assets = list(
		"tgui-panel.bundle.js" = file("tgui/public/tgui-panel.bundle.js"),
		"tgui-panel.bundle.css" = file("tgui/public/tgui-panel.bundle.css"),
	)
