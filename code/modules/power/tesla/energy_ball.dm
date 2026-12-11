/obj/machinery/power/tesla_ball
	name = "energy ball"
	desc = "A crackling orb of raw electrical energy."
	icon = 'icons/obj/tesla_engine/energy_ball.dmi'
	icon_state = "energy_ball"
	density = TRUE
	use_power = POWER_USE_OFF

	var/zap_power = 1738260
	var/zap_range = 10
	var/next_zap = 0

/obj/machinery/power/tesla_ball/Initialize()
	. = ..()
	next_zap = world.time + 2 SECONDS

/obj/machinery/power/tesla_ball/Process()
	if(world.time >= next_zap)
		next_zap = world.time + 2 SECONDS
		tesla_zap(src, zap_range, zap_power)
		playsound(src.loc, 'sounds/magic/lightningbolt.ogg', 100, 1, extrarange = 30)

	var/list/dirs = GLOB.alldirs.Copy()
	var/move_dir = pick(dirs)
	var/turf/T = get_step(src, move_dir)
	if(T && !T.density)
		step(src, move_dir)
