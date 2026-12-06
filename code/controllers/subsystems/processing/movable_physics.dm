/// Fast ticking subsystem that moves movables by changing their pixel_x/y/z, used for ejected casings
PROCESSING_SUBSYSTEM_DEF(movablephysics)
	name = "Movable Physics"
	priority = SS_PRIORITY_PHYSICS
	flags = SS_KEEP_TIMING|SS_NO_INIT
	wait = 0.5
