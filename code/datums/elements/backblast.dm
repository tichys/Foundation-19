/datum/element/backblast
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/plumes
	var/angle_spread
	var/range

/datum/element/backblast/Attach(datum/target, plumes = 4, angle_spread = 48, range = 6)
	. = ..()
	if(!isgun(target) || plumes < 1 || angle_spread < 1 || range < 1)
		return ELEMENT_INCOMPATIBLE

	src.plumes = plumes
	src.angle_spread = angle_spread
	src.range = range
	RegisterSignal(target, COMSIG_GUN_FIRED, PROC_REF(gun_fired))

/datum/element/backblast/Detach(datum/source)
	if(source)
		UnregisterSignal(source, COMSIG_GUN_FIRED)
	return ..()

/datum/element/backblast/proc/gun_fired(mob/living/user, atom/target)
	SIGNAL_HANDLER

	if(!istype(user) || HAS_TRAIT(user, TRAIT_PACIFISM))
		return

	var/backwards_angle = Get_Angle(target, user)
	var/starting_angle = backwards_angle - (angle_spread * 0.5)
	var/iter_offset = angle_spread / plumes

	var/turf/user_turf = get_turf(user)
	for(var/i in 1 to plumes)
		var/this_angle = starting_angle + ((i - 1) * iter_offset)
		var/turf/target_turf = locate(user_turf.x + round(cos(this_angle) * range), user_turf.y + round(sin(this_angle) * range), user_turf.z)
		INVOKE_ASYNC(src, PROC_REF(plume), target_turf, user)

/datum/element/backblast/proc/plume(turf/T, mob/living/user)
	if(!T)
		return
	var/obj/hotspot/HS = locate(/obj/hotspot) in T
	if(!HS)
		new /obj/hotspot(T)
	T.hotspot_expose(700, 5)

	for(var/mob/living/victim in T)
		if(victim == user)
			continue
		victim.apply_damage(10, BURN, BP_GROIN)
		victim.visible_message(SPAN_DANGER("[victim] is caught in the backblast!"), SPAN_USERDANGER("You are caught in the backblast!"))
