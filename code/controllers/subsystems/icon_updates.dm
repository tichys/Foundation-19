SUBSYSTEM_DEF(icon_update)
	name = "Icon Updates"
	wait = 1	// ticks
	// SS_TICKER also keeps this firing in the lobby. Without it you need RUNLEVEL_LOBBY, or qdeleted atoms sit in queue_refs until roundstart~
	flags = SS_TICKER
	priority = SS_PRIORITY_ICON_UPDATE
	init_order = SS_INIT_ICON_UPDATE

	/// atoms waiting for update_icon(), oldest first; each one keeps icon_update_queued set until fire() takes it
	var/list/queue_refs = list()

/datum/controller/subsystem/icon_update/stat_entry(msg)
	.=..("[msg] QU:[length(queue_refs)]")

/datum/controller/subsystem/icon_update/Initialize()
	fire(FALSE, TRUE)
	..()

/datum/controller/subsystem/icon_update/Recover()
	// SSicon_update is still the old instance here, NEW_SS_GLOBAL swaps it after this returns.
	// take its list itself and not a copy; the static count in fire() indexes into it~
	if(istype(SSicon_update.queue_refs))
		queue_refs = SSicon_update.queue_refs

/datum/controller/subsystem/icon_update/fire(resumed = FALSE, no_mc_tick = FALSE)
	var/list/cached_refs = queue_refs
	if(!length(cached_refs))
		suspend()
		return

	// static on purpose: if a runtime ends this proc early, the next fire carries on from here instead of redoing the queue
	var/static/count = 1
	while(count <= length(cached_refs))
		if(Master.map_loading) // a map is half loaded; StopLoadingMap() wakes us when it's done~
			break
		var/atom/A = cached_refs[count++]
		// deleted while it waited. the flag stays set so it can't be queued again
		if(QDELETED(A))
			continue
		A.icon_update_queued = FALSE
		A.update_icon()
		if(no_mc_tick)
			CHECK_TICK
		else if(MC_TICK_CHECK)
			break
	cached_refs.Cut(1, count)
	count = 1

/datum/controller/subsystem/icon_update/StartLoadingMap()
	suspend()

/datum/controller/subsystem/icon_update/StopLoadingMap()
	wake()

/// TRUE while this atom sits in SSicon_update.queue_refs; stops it being queued twice
/atom/var/icon_update_queued = FALSE

/atom/proc/queue_icon_update()
	if(icon_update_queued)
		return
	icon_update_queued = TRUE
	SSicon_update.queue_refs[++SSicon_update.queue_refs.len] = src
	// mid map load the subsystem stays asleep, StopLoadingMap() does the waking~
	if(!Master.map_loading)
		SSicon_update.wake()
