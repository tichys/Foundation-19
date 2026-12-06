#define SCREENTIP_LAYER 9999

/atom/movable/screen/screentip
	icon = null
	icon_state = null
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	screen_loc = "TOP,LEFT"
	maptext_height = 480
	maptext_width = 480
	maptext = ""
	layer = SCREENTIP_LAYER

/datum/hud
	var/screentips_enabled = SCREENTIP_PREFERENCE_ENABLED
	var/screentip_color = "#ffffff"
	var/atom/movable/screen/screentip/screentip_text = null
