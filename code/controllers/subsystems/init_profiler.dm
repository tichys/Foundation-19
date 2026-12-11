#define INIT_PROFILE_NAME "init_profiler.json"

SUBSYSTEM_DEF(init_profiler)
	name = "Init Profiler"
	init_order = SS_INIT_PROFILER_INIT
	flags = SS_NO_FIRE

/datum/controller/subsystem/init_profiler/Initialize()
	if(config.profiler_is_enabled)
		write_init_profile()
	return ..()

/datum/controller/subsystem/init_profiler/proc/write_init_profile()
	if(!GLOB.log_directory)
		return
	var/current_profile_data = world.Profile(PROFILE_REFRESH, format = "json")
	CHECK_TICK
	if(!length(current_profile_data))
		log_world("Init Profiler: no init profile data captured.")
		return
	var/prof_file = file("[GLOB.log_directory]/[INIT_PROFILE_NAME]")
	if(fexists(prof_file))
		fdel(prof_file)
	text2file(current_profile_data, prof_file)
	world.Profile(PROFILE_CLEAR)

#undef INIT_PROFILE_NAME
