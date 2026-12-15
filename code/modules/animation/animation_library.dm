#define COLOR_MATRIX_IDENTITY list(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1, 0,0,0,0)

/proc/animate_stop(atom/A)
	animate(A)

/proc/animate_reset(atom/A)
	A.color = COLOR_MATRIX_IDENTITY
	A.transform = null
	A.filters = null
	A.alpha = 255
	A.pixel_x = 0
	A.pixel_y = 0
	A.pixel_z = 0
	animate(A)

/proc/animate_buff_in(atom/A)
	var/matrix/M = matrix(A.transform)
	A.transform = A.transform.Scale(0.001)
	A.alpha = 0
	animate(A, alpha = 255, transform = M, time = 10, easing = ELASTIC_EASING, flags = ANIMATION_PARALLEL)

/proc/animate_buff_out(atom/A)
	var/matrix/M = matrix(A.transform)
	A.alpha = 255
	animate(A, alpha = 0, transform = A.transform.Scale(2, 2), time = 10, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = M)

/proc/animate_buff_out_time(atom/A, time = 10)
	var/matrix/M1 = matrix()
	var/matrix/M2 = matrix()
	M2.Scale(1.3, 1.3)
	A.transform = M1
	A.alpha = 255
	animate(A, alpha = 0, transform = M2, time = time, easing = CUBIC_EASING | EASE_IN)

/proc/animate_angry_wibble(atom/A)
	var/matrix/M = matrix(A.transform)
	animate(A, transform = A.transform.Scale(0.8), time = 1, easing = ELASTIC_EASING, loop = -1)
	animate(transform = M, time = 3, easing = ELASTIC_EASING, loop = -1)

/proc/animate_melt_pixel(atom/A)
	if(!istype(A))
		return
	animate(A, pixel_y = 0, time = 50 - A.pixel_y, alpha = 175, easing = BOUNCE_EASING, flags = ANIMATION_PARALLEL)
	animate(alpha = 0, easing = LINEAR_EASING)

/proc/animate_explode_pixel(atom/A)
	if(!istype(A))
		return
	var/floatdegrees = rand(5, 20)
	var/side = pick(-1, 1)
	animate(A, pixel_x = A.pixel_x + rand(-1, 1), pixel_y = A.pixel_y + rand(-1, 1), time = 5, alpha = 255, flags = ANIMATION_PARALLEL)
	for(var/i in 1 to 9)
		animate(pixel_x = A.pixel_x + rand(-1, 1), pixel_y = A.pixel_y + rand(-1, 1), time = 5, alpha = 255)
	animate(pixel_x = A.pixel_x + rand(-32, 32), pixel_y = A.pixel_y + rand(-32, 32), transform = matrix(floatdegrees * side, MATRIX_ROTATE), time = 7 + rand(-1, 4), alpha = 0, easing = SINE_EASING)

/proc/animate_weird(atom/A)
	if(!istype(A))
		return
	animate(A, pixel_x = 20 * sin(A.pixel_x), time = 30 + 20 * sin(A.pixel_x), alpha = 175, easing = ELASTIC_EASING, flags = ANIMATION_PARALLEL)
	animate(pixel_x = A.pixel_x, time = 30 + 20 * sin(A.pixel_x), alpha = 175, easing = ELASTIC_EASING)

/proc/animate_door_squeeze(atom/A)
	if(!istype(A))
		return
	var/matrix/M = matrix(A.transform)
	animate(A, transform = A.transform.Scale(0.6, 1), time = 3, easing = BOUNCE_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = M, time = 3, easing = BOUNCE_EASING)

/proc/animate_smush(atom/A, y_scale = 0.9)
	if(!istype(A))
		return
	var/matrix/M = matrix(A.transform)
	animate(A, transform = A.transform.Scale(1, y_scale), time = 2, easing = BOUNCE_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = M, time = 2, easing = BOUNCE_EASING)

/proc/animate_portal_appear(atom/A)
	var/matrix/M = matrix(A.transform)
	A.transform = A.transform.Scale(0.6, 0.05)
	animate(A, transform = M, time = 30, easing = ELASTIC_EASING, flags = ANIMATION_PARALLEL)

/proc/animate_portal_tele(atom/A)
	var/matrix/M = matrix(A.transform)
	animate(A, transform = A.transform.Scale(0.95, 0.7), time = 1, easing = EASE_OUT, flags = ANIMATION_PARALLEL)
	animate(transform = M, time = 10, easing = ELASTIC_EASING)

/proc/animate_teleport(atom/A)
	if(!istype(A))
		return
	var/matrix/original = matrix(A.transform)
	var/matrix/M = A.transform.Scale(1, 3)
	animate(A, transform = M, pixel_y = 32, time = 10, alpha = 50, easing = CIRCULAR_EASING, flags = ANIMATION_PARALLEL)
	M.Scale(0, 4)
	animate(transform = M, time = 5, color = "#1111ff", alpha = 0, easing = CIRCULAR_EASING)
	animate(transform = original, time = 5, color = "#ffffff", alpha = 255, pixel_y = 0, easing = ELASTIC_EASING)

/proc/animate_teleport_wiz(atom/A)
	if(!istype(A))
		return
	var/matrix/original = matrix(A.transform)
	var/matrix/M = A.transform.Scale(0, 4)
	animate(A, color = "#ddddff", time = 20, alpha = 70, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = M, pixel_y = 32, time = 20, color = "#2222ff", alpha = 0, easing = CIRCULAR_EASING)
	animate(time = 8, transform = M, alpha = 5)
	animate(transform = original, time = 5, color = "#ffffff", alpha = 255, pixel_y = 0, easing = ELASTIC_EASING)

/proc/animate_fade_to_color_fill(atom/A, the_color, time)
	if(!istype(A) || !the_color || !time)
		return
	animate(A, color = the_color, time = time, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)

/proc/animate_flash_color_fill(atom/A, the_color, loops, time)
	if(!istype(A) || !the_color || !time || !loops)
		return
	animate(A, color = the_color, time = time, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(color = "#FFFFFF", time = 5, loop = loops, easing = LINEAR_EASING)

/proc/animate_flash_color_fill_inherit(atom/A, the_color, loops, time)
	if(!istype(A) || !the_color || !time || !loops)
		return
	var/color_old = A.color
	animate(A, color = the_color, time = time, loop = loops, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(color = color_old, time = time, loop = loops, easing = LINEAR_EASING)

/proc/animate_fade_grayscale(atom/A, time = 5)
	var/list/start = COLOR_MATRIX_IDENTITY
	var/list/end = list(0.33,0.33,0.33,0, 0.33,0.33,0.33,0, 0.33,0.33,0.33,0, 0,0,0,1, 0,0,0,0)
	A.color = start
	animate(A, color = end, time = time, easing = SINE_EASING, flags = ANIMATION_PARALLEL)

/proc/animate_fade_from_grayscale(atom/A, time = 5)
	var/list/start = list(0.33,0.33,0.33,0, 0.33,0.33,0.33,0, 0.33,0.33,0.33,0, 0,0,0,1, 0,0,0,0)
	var/list/end = COLOR_MATRIX_IDENTITY
	A.color = start
	animate(A, color = end, time = time, easing = SINE_EASING, flags = ANIMATION_PARALLEL)

/proc/animate_clownspell(atom/A)
	if(!istype(A))
		return
	var/matrix/M = matrix(A.transform)
	animate(A, transform = A.transform.Scale(1.3, 1.3), time = 5, color = "#00ff00", easing = BACK_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = M, time = 5, color = "#ffffff", easing = ELASTIC_EASING)

/proc/animate_wiggle_then_reset(atom/A, loops = 5, speed = 5, x_var = 3, y_var = 3)
	if(!istype(A) || !loops || !speed)
		return
	animate(A, pixel_x = rand(-x_var, x_var), pixel_y = rand(-y_var, y_var), time = speed * 2, loop = loops, easing = rand(2, 7), flags = ANIMATION_PARALLEL)
	animate(pixel_x = 0, pixel_y = 0, time = speed, easing = rand(2, 7))

/proc/animate_bullspellground(atom/A, spell_color = "#cccccc")
	if(!istype(A))
		return
	animate(A, time = 5, color = spell_color)
	animate(time = 5, color = "#ffffff")

/proc/animate_spin(atom/A, dir = "L", T = 1, looping = -1, parallel = TRUE)
	if(!istype(A))
		return
	var/matrix/M = A.transform
	var/turn = -90
	if(dir == "R")
		turn = 90
	var/flag = parallel ? ANIMATION_PARALLEL : null
	animate(A, transform = matrix(M, turn, MATRIX_ROTATE | MATRIX_MODIFY), time = T, loop = looping, flags = flag)
	for(var/i in 1 to 3)
		animate(transform = matrix(M, turn, MATRIX_ROTATE | MATRIX_MODIFY), time = T, loop = looping)

/proc/animate_bumble(atom/A, loopnum = -1, floatspeed = 10, Y1 = 3, Y2 = -3, slightly_random = 1)
	if(!istype(A))
		return
	if(slightly_random)
		floatspeed = floatspeed * (rand(10, 14) / 10)
	animate(A, pixel_y = Y1, time = floatspeed, loop = loopnum, easing = LINEAR_EASING)
	animate(pixel_y = Y2, time = floatspeed, loop = loopnum, easing = LINEAR_EASING)

/proc/animate_beespin(atom/A, dir = 90, T = 1.5, loops = 1)
	if(!istype(A))
		return
	var/turndir
	var/matrix/turned
	if(isnum(dir) && dir > 0)
		A.dir = WEST
		turndir = 90
		turned = matrix(A.transform, 90, MATRIX_ROTATE)
	else
		A.dir = EAST
		turndir = -90
		turned = matrix(A.transform, -90, MATRIX_ROTATE)
	animate(A, pixel_y = (A.pixel_y + 4), pixel_x = (A.pixel_x + 4), transform = turned, time = T, loop = loops, dir = EAST, flags = ANIMATION_PARALLEL)
	animate(pixel_y = (A.pixel_y + 6), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)
	animate(pixel_y = (A.pixel_y - 4), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)
	animate(pixel_y = (A.pixel_y - 6), pixel_x = (A.pixel_x - 4), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)
	animate(pixel_y = (A.pixel_y - 4), pixel_x = (A.pixel_x + 4), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)
	animate(pixel_y = (A.pixel_y - 4), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)
	animate(pixel_y = (A.pixel_y + 4), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)
	animate(pixel_y = (A.pixel_y + 4), pixel_x = (A.pixel_x - 4), transform = turned.Turn(turndir), time = T, loop = loops, dir = EAST)

/proc/animate_flip(atom/A, T)
	animate(A, transform = matrix(A.transform, 90, MATRIX_ROTATE), time = T, flags = ANIMATION_PARALLEL)
	animate(transform = matrix(A.transform, 180, MATRIX_ROTATE), time = T)

/proc/animate_shockwave(atom/A)
	if(!istype(A))
		return
	var/punchstr = rand(10, 20)
	var/original_y = A.pixel_y
	var/matrix/M = A.transform
	animate(A, transform = A.transform.Multiply(matrix(punchstr, MATRIX_ROTATE)), pixel_y = 16, time = 2, color = "#eeeeee", easing = BOUNCE_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = A.transform.Multiply(matrix(-punchstr, MATRIX_ROTATE)), pixel_y = original_y, time = 2, color = "#ffffff", easing = BOUNCE_EASING)
	animate(transform = M, time = 3, easing = BOUNCE_EASING)

/proc/animate_glitchy_fuckup1(atom/A)
	if(!istype(A))
		return
	animate(A, pixel_z = A.pixel_z - 128, time = 3, loop = -1, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(pixel_z = A.pixel_z + 128, time = 0, loop = -1, easing = LINEAR_EASING)

/proc/animate_glitchy_fuckup2(atom/A)
	if(!istype(A))
		return
	animate(A, pixel_x = A.pixel_x + rand(-128, 128), pixel_z = A.pixel_z + rand(-128, 128), time = 2, loop = -1, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(pixel_x = 0, pixel_z = 0, time = 0, loop = -1, easing = LINEAR_EASING)

/proc/animate_glitchy_fuckup3(atom/A)
	if(!istype(A))
		return
	var/matrix/M = matrix()
	var/matrix/MD = matrix()
	var/list/scaley_numbers = list(0.25, 0.5, 1, 1.5, 2)
	M.Scale(pick(scaley_numbers), pick(scaley_numbers))
	animate(A, transform = M, time = 1, loop = -1, easing = LINEAR_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = MD, time = 1, loop = -1, easing = LINEAR_EASING)

/proc/animate_offset_spin(atom/A, radius, laps, lap_start_t, lap_end_t)
	if(!laps || !radius || lap_start_t < 1 || lap_end_t < 1)
		return
	animate(A, transform = null, time = 1)
	var/time_diff = (lap_end_t - lap_start_t)
	var/T = lap_start_t
	var/res = 8
	var/deg = 360 / res
	for(var/J = 0 to res * laps)
		animate(transform = matrix(A.transform, (J != 0) * deg, MATRIX_ROTATE), pixel_x = (radius * sin(deg * J)), pixel_y = (radius * cos(deg * J)), time = (T + (time_diff * J / (laps * res))) / res, flags = ANIMATION_PARALLEL)
	animate(pixel_x = 0, pixel_y = 0, time = 2)

#undef COLOR_MATRIX_IDENTITY
