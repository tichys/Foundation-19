/datum/component/igniter
	var/fire_stacks

/datum/component/igniter/Initialize(fire_stacks = 1)
	if(!isitem(parent) && !isgun(parent) && !ishostile(parent) && !ismachinery(parent) && !isstructure(parent))
		return COMPONENT_INCOMPATIBLE

	src.fire_stacks = fire_stacks

/datum/component/igniter/RegisterWithParent()
	if(isitem(parent))
		RegisterSignal(parent, COMSIG_ITEM_AFTERATTACK, PROC_REF(item_afterattack))
	else if(ishostile(parent))
		RegisterSignal(parent, COMSIG_HOSTILE_MELEE_EFFECT, PROC_REF(hostile_melee_effect))

/datum/component/igniter/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_ITEM_AFTERATTACK, COMSIG_HOSTILE_MELEE_EFFECT))

/datum/component/igniter/proc/item_afterattack(obj/item/source, atom/target, mob/user, proximity_flag, click_parameters)
	SIGNAL_HANDLER
	if(!proximity_flag)
		return
	do_igniter(target)

/datum/component/igniter/proc/hostile_melee_effect(atom/target)
	SIGNAL_HANDLER
	do_igniter(target)

/datum/component/igniter/proc/do_igniter(atom/target)
	if(ismob(target))
		var/mob/living/M = target
		if(M.isSynthetic() || istype(M, /mob/living/silicon))
			return
		M.adjust_fire_stacks(fire_stacks)
		M.IgniteMob()
		return

	if(isobj(target) || isturf(target))
		var/turf/T = isturf(target) ? target : get_turf(target)
		if(T)
			var/obj/hotspot/HS = locate(/obj/hotspot) in T
			if(!HS)
				new /obj/hotspot(T)
			T.hotspot_expose(700, 5)
