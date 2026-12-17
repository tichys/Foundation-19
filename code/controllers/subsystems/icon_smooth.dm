SUBSYSTEM_DEF(icon_smooth)
	name = "Icon Smoothing"
	init_order = SS_INIT_OVERLAY
	flags = SS_TICKER
	wait = 1
	priority = SS_PRIORITY_ICON_UPDATE

	var/list/smooth_queue = list()

/datum/controller/subsystem/icon_smooth/Initialize()
	var/list/queue = smooth_queue
	smooth_queue = list()
	for(var/i = length(queue) to 1 step -1)
		var/atom/A = queue[i]
		if(QDELETED(A) || !(A.smoothing_flags & SMOOTH_QUEUED))
			continue
		A.smooth_icon()
		CHECK_TICK
	return ..()

/datum/controller/subsystem/icon_smooth/fire()
	if(Master.map_loading)
		return
	var/list/cached = smooth_queue
	while(length(cached))
		var/atom/A = cached[cached.len]
		cached.len--
		if(QDELETED(A) || !(A.smoothing_flags & SMOOTH_QUEUED))
			continue
		A.smooth_icon()
		if(MC_TICK_CHECK)
			return
	suspend()

/datum/controller/subsystem/icon_smooth/StartLoadingMap()
	suspend()

/datum/controller/subsystem/icon_smooth/StopLoadingMap()
	if(length(smooth_queue))
		wake()

/datum/controller/subsystem/icon_smooth/proc/add_to_queue(atom/thing)
	if(thing.smoothing_flags & SMOOTH_QUEUED)
		return
	thing.smoothing_flags |= SMOOTH_QUEUED
	smooth_queue += thing
	if(initialized && !Master.map_loading)
		wake()
