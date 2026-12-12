
/datum/component/unbreakable
	var/next_surge = 0

/datum/component/unbreakable/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/unbreakable/RegisterWithParent()
	RegisterSignal(parent, COMSIG_SET_STAT, PROC_REF(stat_changed))

/datum/component/unbreakable/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_SET_STAT)

/datum/component/unbreakable/proc/stat_changed(datum/source, new_stat)
	SIGNAL_HANDLER
	if(new_stat != UNCONSCIOUS)
		return
	if(world.time < next_surge)
		return
	next_surge = world.time + 1 MINUTES

	var/mob/living/L = parent
	to_chat(L, SPAN_NOTICE("You refuse to give up!"))
	L.heal_overall_damage(15, 15)
	L.adjustHalLoss(-30)
	if(iscarbon(L))
		var/mob/living/carbon/C = L
		if(C.reagents && C.reagents.get_reagent_amount(/datum/reagent/medicine/stimulant/hyperzine) < 15)
			C.reagents.add_reagent(/datum/reagent/medicine/stimulant/hyperzine, 10)
