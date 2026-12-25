/obj/item/device/scp_scranton_anchor
	name = "scranton reality anchor"
	desc = "A portable reality-stabilization unit. When deployed in a containment zone it reinforces local reality, adding containment integrity."
	icon = 'icons/obj/machines/scp_containment_meter.dmi'
	icon_state = "meter"
	item_state = "scp_meter"
	w_class = ITEM_SIZE_NORMAL
	slot_flags = SLOT_BELT
	var/deployed = FALSE
	var/integrity_bonus = 10

GLOBAL_LIST_EMPTY(scp_scranton_anchors)

/obj/item/device/scp_scranton_anchor/Initialize()
	. = ..()
	GLOB.scp_scranton_anchors |= src

/obj/item/device/scp_scranton_anchor/Destroy()
	GLOB.scp_scranton_anchors -= src
	return ..()

/obj/item/device/scp_scranton_anchor/afterattack(atom/target, mob/user, proximity)
	if(deployed || !proximity)
		return ..()
	if(!isturf(target))
		to_chat(user, SPAN_WARNING("\The [src] must be deployed on a floor."))
		return TRUE
	var/turf/T = target
	forceMove(T)
	anchored = TRUE
	deployed = TRUE
	user.visible_message(SPAN_NOTICE("[user] deploys \the [src]."))
	to_chat(user, SPAN_NOTICE("\The [src] hums to life, stabilizing local reality."))
	playsound(T, 'sounds/machines/ping.ogg', 40, TRUE)
	return TRUE

/obj/item/device/scp_scranton_anchor/attack_self(mob/user)
	if(!deployed)
		return ..()
	deployed = FALSE
	anchored = FALSE
	user.visible_message(SPAN_NOTICE("[user] folds up \the [src]."))
	return TRUE

/obj/item/device/scp_scranton_anchor/pickup(mob/user)
	if(deployed)
		deployed = FALSE
		anchored = FALSE
	return ..()

/proc/area_has_active_scranton_anchor(area/A)
	if(!A)
		return FALSE
	for(var/obj/item/device/scp_scranton_anchor/AN in GLOB.scp_scranton_anchors)
		if(AN && !QDELETED(AN) && AN.deployed && get_area(AN) == A)
			return TRUE
	return FALSE
