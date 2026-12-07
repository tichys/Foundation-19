
/datum/component/dejavu
	var/rewind_message = "You remember a time not so long ago..."
	var/no_rewinds_message = "But the memory falls out of your reach."

	var/turf/starting_turf
	var/rewinds_remaining
	var/rewind_interval

	var/oxy_loss = 0
	var/tox_loss = 0
	var/clone_loss = 0
	var/brain_loss = 0
	var/hal_loss = 0

/datum/component/dejavu/Initialize(rewinds = 1, interval = 10 SECONDS)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

	var/mob/living/L = parent
	starting_turf = get_turf(parent)
	rewinds_remaining = rewinds
	rewind_interval = interval

	oxy_loss = L.getOxyLoss()
	tox_loss = L.getToxLoss()
	clone_loss = L.getCloneLoss()
	brain_loss = L.getBrainLoss()
	hal_loss = L.getHalLoss()

	addtimer(CALLBACK(src, PROC_REF(rewind)), rewind_interval)

/datum/component/dejavu/Destroy()
	starting_turf = null
	return ..()

/datum/component/dejavu/proc/rewind()
	if(QDELETED(parent) || !isliving(parent))
		qdel(src)
		return

	to_chat(parent, SPAN_NOTICE(rewind_message))

	var/mob/living/L = parent
	L.adjustOxyLoss(oxy_loss - L.getOxyLoss())
	L.adjustToxLoss(tox_loss - L.getToxLoss())
	L.adjustCloneLoss(clone_loss - L.getCloneLoss())
	L.adjustBrainLoss(brain_loss - L.getBrainLoss())
	L.adjustHalLoss(hal_loss - L.getHalLoss())

	if(starting_turf && !QDELETED(starting_turf))
		L.forceMove(starting_turf)

	rewinds_remaining--
	if(rewinds_remaining > 0)
		addtimer(CALLBACK(src, PROC_REF(rewind)), rewind_interval)
	else
		to_chat(parent, SPAN_NOTICE(no_rewinds_message))
		qdel(src)
