// Unbreakable: the parent human refuses to stay down — one heal surge per
// minute when they would lie unconscious. Ported from daedalusdock, using
// our ephedrine/epinephrine equivalents.
/datum/component/unbreakable
	var/next_surge = 0

/datum/component/unbreakable/Initialize()
	if(!ishuman(parent))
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

	var/mob/living/carbon/human/H = parent
	to_chat(H, SPAN_NOTICE("You refuse to give up!"))
	H.heal_overall_damage(15, 15)
	H.adjustHalLoss(-30)
	if(H.reagents)
		if(H.reagents.get_reagent_amount(/datum/reagent/medicine/stimulant/hyperzine) < 15)
			H.reagents.add_reagent(/datum/reagent/medicine/stimulant/hyperzine, 10)
