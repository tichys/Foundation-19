#define SPAWN(X) spawn(X)

GLOBAL_LIST_EMPTY(simple_cooldowns)

/proc/on_cooldown_simple(atom/target, key, cooldown)
	if(!target)
		return FALSE
	var/k = "[REF(target)]_[key]"
	var/until = GLOB.simple_cooldowns[k]
	if(until && world.time < until)
		return TRUE
	GLOB.simple_cooldowns[k] = world.time + cooldown
	return FALSE

#define ON_COOLDOWN(TARGET, KEY, TIME) on_cooldown_simple(TARGET, KEY, TIME)

/proc/islivingobject(atom/A)
	return istype(A, /mob/living)

/proc/randfloat(lower, upper)
	return lower + rand() * (upper - lower)

/proc/gauss_blur_filter(size = 1)
	return list(type = "blur", size = size)

/proc/drop_shadow_filter(x = 0, y = -2, size = 4, color = "#000000AA")
	return list(type = "drop_shadow", x = x, y = y, size = size, color = color)

/client/proc/set_color(color)
	src.color = color
	return TRUE

/client/proc/animate_color(color, time = 5, easing = LINEAR_EASING)
	animate(src, color = color, time = time, easing = easing)
	return TRUE

/mob/var/obj/particle/attack/attack_particle
/mob/var/obj/particle/attack/sprint/sprint_particle
/mob/var/last_interact_particle = 0
/mob/var/combat_click_delay = 0

/mob/proc/get_hand_pixel_x()
	return 0

/mob/proc/get_hand_pixel_y()
	return 0

/atom/movable
	var/rest_mult = 0

/obj/particle
	name = ""
	icon = null
	icon_state = null
	anchored = TRUE
	density = FALSE
	mouse_opacity = 0
	simulated = FALSE
	var/tmp/flags_particle = 0

/obj/particle/attack
/obj/particle/attack/sprint
	icon = 'icons/effects/overlays/simplelight.dmi'
	icon_state = "3x3"
	alpha = 120
	blend_mode = BLEND_ADD
/obj/particle/attack/muzzleflash
	alpha = 255
	icon = 'icons/effects/overlays/simplelight.dmi'
	icon_state = "3x3"
	blend_mode = BLEND_ADD
/obj/particle/attack/bot_hit

/obj/particle/chemical_reaction
/obj/particle/chemical_shine
/obj/particle/cryo_sparkle
/obj/particle/fire_puff
/obj/particle/heat_swirl

/mob/proc/get_attack_particle()
	if(!src.attack_particle)
		src.attack_particle = new /obj/particle/attack
		src.attack_particle.appearance_flags = TILE_BOUND | PIXEL_SCALE
		src.attack_particle.add_filter("attack blur", 1, gauss_blur_filter(0.2))
		src.attack_particle.add_filter("attack drop shadow", 2, drop_shadow_filter(x = 1, y = -1, size = 0.7))
	return src.attack_particle

/mob/proc/get_sprint_particle()
	if(!src.sprint_particle)
		src.sprint_particle = new /obj/particle/attack/sprint
		src.sprint_particle.appearance_flags = TILE_BOUND | PIXEL_SCALE
	return src.sprint_particle

/proc/attack_twitch(atom/A, move_multiplier = 1, angle_multiplier = 1)
	if(!istype(A) || islivingobject(A))
		return
	if(ON_COOLDOWN(A, "attack_twitch", 1))
		return
	var/which = A.dir
	var/ipx = A.pixel_x
	var/ipy = A.pixel_y
	var/movepx = 0
	var/movepy = 0
	switch(which)
		if(NORTH) movepy = 3
		if(WEST) movepx = -3
		if(SOUTH) movepy = -3
		if(EAST) movepx = 3
		if(NORTHEAST) movepx = 3
		if(NORTHWEST) movepy = 3
		if(SOUTHEAST) movepy = -3
		if(SOUTHWEST) movepx = -3
		else return
	movepx *= move_multiplier
	movepy *= move_multiplier
	animate(A, pixel_x = movepx + ipx, pixel_y = movepy + ipy, time = 0.6, easing = EASE_OUT, flags = ANIMATION_PARALLEL)
	var/matrix/M = matrix(A.transform)
	animate(transform = turn(A.transform, (movepx - movepy) / move_multiplier * angle_multiplier * 4), time = 0.6, easing = EASE_OUT)
	animate(pixel_x = ipx, pixel_y = ipy, time = 0.6, easing = EASE_IN)
	animate(transform = M, time = 0.6, easing = EASE_IN)

/proc/hit_twitch(atom/A)
	if(!A || islivingobject(A) || ON_COOLDOWN(A, "hit_twitch", 1))
		return
	var/which = usr ? get_dir(usr, A) : pick(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST)
	if(!which)
		which = pick(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST)
	var/ipx = A.pixel_x
	var/ipy = A.pixel_y
	var/movepx = 0
	var/movepy = 0
	switch(which)
		if(NORTH) movepy = 3
		if(WEST) movepx = -3
		if(SOUTH) movepy = -3
		if(EAST) movepx = 3
		if(NORTHEAST)
			movepx = 2
			movepy = 2
		if(NORTHWEST)
			movepx = -2
			movepy = 2
		if(SOUTHEAST)
			movepx = 2
			movepy = -2
		if(SOUTHWEST)
			movepx = -2
			movepy = -2
		else return
	animate(A, pixel_x = movepx + ipx, pixel_y = movepy + ipy, time = 2, easing = EASE_IN, flags = ANIMATION_PARALLEL)
	animate(pixel_x = ipx, pixel_y = ipy, time = 2, easing = EASE_IN)

/proc/violent_twitch(atom/A)
	spawn(0)
		var/matrix/target = matrix(A.transform)
		var/deg = rand(-45, 45)
		target.Turn(deg)
		A.transform = target
		var/old_x = A.pixel_x
		var/old_y = A.pixel_y
		A.pixel_x += rand(-3, 3)
		A.pixel_y += rand(-1, 1)
		sleep(2)
		A.transform = A.transform.Turn(-deg)
		A.pixel_x = old_x
		A.pixel_y = old_y

/proc/violent_standup_twitch(atom/A)
	spawn(-1)
		var/offx
		var/offy
		var/angle
		for(var/i = 0; (i < 7 && A); i++)
			offx = rand(-3, 3)
			offy = rand(-2, 2)
			angle = rand(-45, 45)
			animate(A, time = 0.5, transform = matrix().Turn(angle), easing = JUMP_EASING, pixel_x = offx, pixel_y = offy, flags = ANIMATION_PARALLEL | ANIMATION_RELATIVE)
			animate(time = 0.5, transform = matrix().Turn(-angle), easing = JUMP_EASING, pixel_x = -offx, pixel_y = -offy, flags = ANIMATION_RELATIVE)
			sleep(1)

/proc/violent_standup_twitch_parametrized(atom/A, off_x = 3, off_y = 2, input_angle = 45, iterations = 7, sleep_length = 1, effect_scale = 1)
	spawn(-1)
		var/offx
		var/offy
		var/angle = input_angle
		for(var/i = 0; (i < iterations && A); i++)
			offx = rand(-off_x, off_x) * effect_scale
			offy = rand(-off_y, off_y) * effect_scale
			angle = rand(-input_angle, input_angle) * effect_scale
			animate(A, time = 0.5, transform = matrix().Turn(angle), easing = JUMP_EASING, pixel_x = offx, pixel_y = offy, flags = ANIMATION_PARALLEL | ANIMATION_RELATIVE)
			animate(time = 0.5, transform = matrix().Turn(-angle), easing = JUMP_EASING, pixel_x = -offx, pixel_y = -offy, flags = ANIMATION_RELATIVE)
			sleep(sleep_length)

/proc/eat_twitch(atom/A)
	var/matrix/squish_matrix = matrix(A.transform)
	squish_matrix.Scale(1, 0.92)
	var/matrix/M = matrix(A.transform)
	var/ipy = A.pixel_y
	animate(A, transform = squish_matrix, time = 1, easing = EASE_OUT, flags = ANIMATION_PARALLEL)
	animate(pixel_y = -1, time = 1, easing = EASE_OUT)
	animate(transform = M, time = 1, easing = EASE_IN)
	animate(pixel_y = ipy, time = 1, easing = EASE_IN)

/proc/animate_rest(atom/movable/A, stand)
	if(!istype(A))
		return
	if(stand)
		animate(A, pixel_x = 0, pixel_y = 0, transform = A.transform.Turn(A.rest_mult * -90), time = 3, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
		A.rest_mult = 0
	else if(!A.rest_mult)
		var/fall_left_or_right = pick(1, -1)
		animate(A, pixel_x = 0, pixel_y = -4, transform = A.transform.Turn(fall_left_or_right * 90), time = 2, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
		A.rest_mult = fall_left_or_right

/proc/animate_180_rest(atom/movable/A, stand, pixel_y_offset = 5)
	if(!istype(A))
		return
	var/rest_mult = stand ? A.rest_mult : pick(1, -1)
	var/matrix/M1 = A.transform.Translate(0, pixel_y_offset).Turn(rest_mult * 90).Translate(0, -pixel_y_offset)
	var/matrix/M2 = A.transform.Translate(0, pixel_y_offset).Turn(rest_mult * 180).Translate(0, -pixel_y_offset)
	if(stand)
		animate(A, transform = M1, time = 1.5, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
		animate(transform = M2, time = 1.5, easing = LINEAR_EASING)
		A.rest_mult = 0
	else if(!A.rest_mult)
		animate(A, transform = M1, time = 1.2, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
		animate(transform = M2, time = 1.2, easing = LINEAR_EASING)
		A.rest_mult = rest_mult

/proc/attack_particle(mob/M, atom/target)
	if(!M || !target)
		return
	if(istype(M, /mob/dead))
		return
	var/obj/particle/attack/P = M.get_attack_particle()
	P.invisibility = M.invisibility
	M.last_interact_particle = world.time
	P.icon = M.icon
	P.icon_state = "[M.a_intent]"
	P.alpha = 180
	P.forceMove(M.loc)
	P.pixel_x = 0
	P.pixel_y = 0
	var/matrix/start = matrix()
	start.Scale(0.3, 0.3)
	start.Turn(rand(-80, 80))
	P.transform = start
	var/matrix/t_size = matrix()
	var/diff_x = target.x - M.x
	var/diff_y = target.y - M.y
	animate(P, transform = t_size, time = 6, easing = BOUNCE_EASING)
	animate(pixel_x = diff_x * 32, pixel_y = diff_y * 32, time = 2, easing = BOUNCE_EASING, flags = ANIMATION_PARALLEL)
	spawn(5)
		if(P)
			P.alpha = 0

/proc/interact_particle(mob/M, atom/target)
	if(istype(M, /mob/dead))
		return
	if(!M || !target)
		return
	if(world.time <= M.last_interact_particle + M.combat_click_delay)
		return
	var/obj/particle/attack/P = M.get_attack_particle()
	P.invisibility = M.invisibility
	M.last_interact_particle = world.time
	P.icon = M.icon
	P.icon_state = "interact"
	P.alpha = 180
	P.forceMove(M.loc)
	P.pixel_x = 0
	P.pixel_y = 0
	var/matrix/start = matrix()
	start.Scale(0.3, 0.3)
	start.Turn(rand(-80, 80))
	P.transform = start
	var/matrix/t_size = matrix()
	var/diff_x = target.x - M.x
	var/diff_y = target.y - M.y
	animate(P, transform = t_size, time = 6, easing = BOUNCE_EASING)
	animate(pixel_x = (diff_x * 32) + target.pixel_x, pixel_y = (diff_y * 32) + target.pixel_y, time = 2, easing = BOUNCE_EASING, flags = ANIMATION_PARALLEL)
	spawn(5)
		if(P)
			P.alpha = 0

/proc/sprint_particle(mob/M, turf/T = null)
	if(!M)
		return
	var/obj/particle/attack/sprint/P = M.get_sprint_particle()
	P.forceMove(T ? T : M.loc)
	P.pixel_x = 0
	P.pixel_y = 0
	P.alpha = 120
	spawn(6)
		if(!P)
			return
		P.alpha = 0
		if(P.loc == (T ? T : M.loc))
			P.loc = null

/proc/sprint_particle_small(mob/M, turf/T = null, direct = null)
	if(!M)
		return
	var/obj/particle/attack/sprint/P = M.get_sprint_particle()
	P.forceMove(T ? T : M.loc)
	P.dir = direct
	P.pixel_x = 0
	P.pixel_y = 0
	P.alpha = 90
	spawn(4)
		if(!P)
			return
		P.alpha = 0
		if(P.loc == (T ? T : M.loc))
			P.loc = null

/proc/sprint_particle_tiny(mob/M, turf/T = null, direct = null)
	if(!M)
		return
	var/obj/particle/attack/sprint/P = M.get_sprint_particle()
	P.forceMove(T ? T : M.loc)
	P.dir = direct
	P.pixel_x = 0
	P.pixel_y = 0
	P.alpha = 60
	spawn(3)
		if(!P)
			return
		P.alpha = 0
		if(P.loc == (T ? T : M.loc))
			P.loc = null

/proc/block_begin(mob/M)
	if(!M)
		return
	var/obj/particle/attack/P = M.get_attack_particle()
	P.invisibility = M.invisibility
	M.last_interact_particle = world.time
	P.icon = M.icon
	P.icon_state = "block"
	P.alpha = 255
	P.forceMove(M.loc)
	P.pixel_x = 0
	P.pixel_y = 0
	var/matrix/start = matrix()
	start.Scale(0.3, 0.3)
	start.Turn(rand(-45, 45))
	P.transform = start
	var/matrix/t_size = matrix()
	animate(P, transform = t_size, time = 2, easing = BOUNCE_EASING)
	spawn(5)
		if(P)
			P.alpha = 0

/proc/block_spark(mob/M, armor = 0)
	if(!M)
		return
	var/state_string = armor ? "block_spark_armor" : "block_spark"
	var/obj/particle/attack/P = M.get_attack_particle()
	P.invisibility = M.invisibility
	M.last_interact_particle = world.time
	P.icon = M.icon
	if(P.icon_state == state_string)
		flick(state_string, P)
	P.icon_state = state_string
	P.alpha = 255
	P.forceMove(M.loc)
	P.pixel_x = 0
	P.pixel_y = 0
	P.transform.Turn(rand(0, 360))
	spawn(10)
		if(P)
			P.alpha = 0

/proc/fuckup_attack_particle(mob/M)
	spawn(1)
		if(!M)
			return
		var/obj/particle/attack/P = M.get_attack_particle()
		if(!P)
			return
		var/r = rand(0, 360)
		var/x = cos(r) * 22
		var/y = sin(r) * 22
		animate(P, pixel_x = P.pixel_x + x, pixel_y = P.pixel_y + y, time = 5, easing = BOUNCE_EASING, flags = ANIMATION_END_NOW)

#undef SPAWN
#undef ON_COOLDOWN

/obj/overlay
	anchored = TRUE
	mouse_opacity = 0
	simulated = FALSE

/obj/overlay/simple_light
	icon = 'icons/effects/overlays/simplelight.dmi'
	icon_state = "3x3"
	blend_mode = BLEND_ADD
	mouse_opacity = 0
	anchored = TRUE
	simulated = FALSE
	pixel_x = -32
	pixel_y = -32
	appearance_flags = RESET_COLOR | RESET_TRANSFORM | RESET_ALPHA | NO_CLIENT_COLOR | KEEP_APART

var/global/list/default_muzzle_flash_colors = list(
	"muzzle_flash" = "#FFEE99",
	"muzzle_flash_laser" = "#FF3333",
	"muzzle_flash_elec" = "#FFC800",
	"muzzle_flash_bluezap" = "#00FFFF",
	"muzzle_flash_plaser" = "#00A9FB",
	"muzzle_flash_phaser" = "#F41C20",
	"muzzle_flash_launch" = "#FFFFFF",
	"muzzle_flash_wavep" = "#B3234E",
	"muzzle_flash_waveg" = "#33CC00",
	"muzzle_flash_waveb" = "#87BBE3"
)

/proc/muzzle_flash_any(atom/movable/A, firing_angle, muzzle_anim, muzzle_light_color = null, offset = 25, horizontal_offset = 0)
	if(!A || firing_angle == null || !muzzle_anim)
		return
	var/obj/particle/attack/muzzleflash/muzzleflash = new /obj/particle/attack/muzzleflash
	if(isnull(muzzle_light_color))
		muzzle_light_color = default_muzzle_flash_colors[muzzle_anim]
	muzzleflash.color = muzzle_light_color || "#FFEE99"
	muzzleflash.appearance_flags = TILE_BOUND | PIXEL_SCALE
	var/matrix/mat = matrix()
	mat.Translate(horizontal_offset, offset)
	mat.Turn(firing_angle)
	muzzleflash.transform = mat
	muzzleflash.layer = A.layer
	A.vis_contents += muzzleflash
	animate(muzzleflash, time = 4)
	animate(alpha = 0, easing = SINE_EASING, time = 2)
	spawn(6)
		if(A)
			A.vis_contents -= muzzleflash
		qdel(muzzleflash)

/proc/muzzle_flash_attack_particle(mob/M, turf/origin, turf/target, muzzle_anim, muzzle_light_color = null, offset = 25)
	if(!M || !origin || !target || !muzzle_anim)
		return
	muzzle_flash_any(M, Get_Angle(origin, target), muzzle_anim, muzzle_light_color, offset)
