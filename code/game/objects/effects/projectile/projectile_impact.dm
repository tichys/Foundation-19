/obj/effect/projectile/impact
	name = "beam impact"
	icon = 'icons/effects/projectiles/impact.dmi'

/obj/effect/projectile/impact/laser
	name = "laser impact"
	icon_state = "impact_laser"
	light_color = "#fa8282"

/obj/effect/projectile/impact/laser/blue
	name = "laser impact"
	icon_state = "impact_blue"
	light_color = "#6496fa"

/obj/effect/projectile/impact/disabler
	name = "disabler impact"
	icon_state = "impact_omni"
	light_color = "#7de1e1"

/obj/effect/projectile/impact/xray
	name = "xray impact"
	icon_state = "impact_xray"
	light_color = "#64c864"

/obj/effect/projectile/impact/pulse
	name = "pulse impact"
	icon_state = "impact_u_laser"
	light_color = "#6496fa"

/obj/effect/projectile/impact/plasma_cutter
	name = "plasma impact"
	icon_state = "impact_plasmacutter"
	light_color = "#7de1e1"

/obj/effect/projectile/impact/stun
	name = "stun impact"
	icon_state = "impact_stun"
	light_color = "#e1e17d"

/obj/effect/projectile/impact/heavy_laser
	name = "heavy laser impact"
	icon_state = "impact_beam_heavy"
	light_color = "#fa8282"

/obj/effect/projectile/impact/cult
	name = "arcane blast"
	icon_state = "impact_cult"
	light_color = "#b43cb8"
	appearance_flags = NO_CLIENT_COLOR

/obj/effect/projectile/impact/cult/heavy
	icon_state = "impact_hcult"

/obj/effect/projectile/impact/solar
	name = "solar eruption"
	icon_state = "impact_solar"
	light_color = "#faa019"

/obj/effect/projectile/impact/eyelaser
	icon_state = "impact_eye"
	light_color = "#fa8282"

/obj/effect/projectile/impact/emitter
	icon_state = "impact_emitter"
	light_color = "#64c864"

/obj/effect/projectile/impact/particle
	icon_state = "impact_particle"
	light_color = "#b43cb8"

/obj/effect/projectile/impact/darkmatter
	icon_state = "impact_darkmatter"
	light_color = "#b43cb8"

/obj/effect/projectile/impact/darkmattertaser
	icon_state = "impact_darkt"
	light_color = "#b43cb8"

/obj/effect/projectile/impact/incen
	icon_state = "impact_incen"
	light_color = "#fa8282"

/obj/effect/projectile/impact/pd
	icon_state = "impact_pd"
	light_color = "#e1e17d"

/obj/effect/projectile/impact/variable
	icon_state = "impact_laser_white"
	overlay_state = "_overlay"
	light_color = "#ffffff"

/obj/effect/projectile/impact/variable_heavy
	icon_state = "impact_laser_heavy_white"
	overlay_state = "_overlay"
	light_color = "#ffffff"

/// Flash where a bullet strikes a wall, a window or a machine. Impact sprite from IS12-Warfare.
/obj/effect/temp_visual/bullet_impact
	name = "impact"
	icon = 'icons/effects/bullet_impacts.dmi'
	icon_state = "impact_bullet"
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	duration = 5

/obj/effect/temp_visual/bullet_impact/Initialize(mapload, impact_x = 0, impact_y = 0)
	pixel_x = impact_x
	pixel_y = impact_y
	. = ..(mapload)

/// Dents, bullet holes and laser scorches on a wall (see /obj/item/projectile/proc/leave_mark). Cleared when the wall goes.
/obj/effect/overlay/bmark
	name = "bullet mark"
	desc = "Somebody's been shooting."
	icon = 'icons/effects/effects.dmi'
	icon_state = "dent"
	anchored = TRUE
	simulated = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_WINDOW_LAYER
