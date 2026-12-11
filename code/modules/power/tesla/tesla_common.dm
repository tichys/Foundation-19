/obj
	var/being_shocked = FALSE

/obj/proc/tesla_act(power, melt = FALSE)
	if(melt)
		visible_message(SPAN_DANGER("\The [src] melts down into a heap of slag!"))
		qdel(src)
		return
	being_shocked = TRUE
	addtimer(CALLBACK(src, PROC_REF(reset_shocked)), 10)

/obj/proc/reset_shocked()
	being_shocked = FALSE

// Arcs power from source to nearby atoms, shocking the living and feeding coils.
/proc/tesla_zap(atom/source, zap_range = 5, power, mini = FALSE)
	if(!source || power <= 0)
		return
	var/turf/source_turf = get_turf(source)
	if(!source_turf)
		return
	var/list/targets = list()
	for(var/atom/A in range(zap_range, source_turf))
		if(A == source)
			continue
		if(istype(A, /obj/effect) || istype(A, /obj/machinery/power/tesla_ball))
			continue
		targets += A
	if(!length(targets))
		return
	var/zaps = mini ? 1 : clamp(round(power / 200000), 1, 6)
	for(var/i in 1 to zaps)
		if(!length(targets))
			break
		var/atom/target = pick_n_take(targets)
		if(!target || QDELETED(target))
			continue
		if(isliving(target))
			var/mob/living/L = target
			if(L.stat != DEAD)
				L.electrocute_act(clamp(power / 50000, 5, 90), source)
		else if(istype(target, /obj))
			var/obj/O = target
			O.tesla_act(power)
