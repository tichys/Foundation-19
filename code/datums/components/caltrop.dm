/datum/component/caltrop
	var/min_damage
	var/max_damage
	var/probability
	var/flags
	var/soundfile

	var/static/list/crossed_connections = list(
		COMSIG_ENTERED = PROC_REF(on_entered),
	)

/datum/component/caltrop/Initialize(min_damage = 0, max_damage = 0, probability = 100, flags = NONE, soundfile = null)
	. = ..()
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	src.min_damage = min_damage
	src.max_damage = max(min_damage, max_damage)
	src.probability = probability
	src.flags = flags
	src.soundfile = soundfile

	if(ismovable(parent))
		AddElement(/datum/element/connect_loc, parent, crossed_connections)
	else
		RegisterSignal(get_turf(parent), COMSIG_ENTERED, PROC_REF(on_entered))

#define CALTROP_IGNORE_WALKERS (1<<0)
#define CALTROP_NOCRAWL (1<<1)
#define CALTROP_BYPASS_SHOES (1<<2)
#define CALTROP_NOSTUN (1<<3)
#define CALTROP_SILENT (1<<4)

/datum/component/caltrop/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(arrived == parent)
		return

	if(!prob(probability))
		return

	if(!ishuman(arrived))
		return

	var/mob/living/carbon/human/H = arrived

	if(flags & CALTROP_IGNORE_WALKERS && H.move_intent == /decl/move_intent/walk && H.lying)
		return

	if(H.buckled)
		return

	if(H.lying && (flags & CALTROP_NOCRAWL))
		return

	var/picked_def_zone = pick(BP_L_FOOT, BP_R_FOOT)
	var/obj/item/organ/external/O = H.get_organ(picked_def_zone)
	if(!istype(O))
		return

	if(BP_IS_ROBOTIC(O))
		return

	if(!(flags & CALTROP_BYPASS_SHOES))
		if(H.shoes)
			return

	var/damage = rand(min_damage, max_damage)

	if(!(flags & CALTROP_SILENT))
		H.visible_message(SPAN_DANGER("<b>[H]</b> steps on [parent]."), SPAN_DANGER("You step on [parent]!"))

	if(soundfile)
		playsound(H, soundfile, 15, TRUE, -3)

	INVOKE_ASYNC(src, PROC_REF(apply_caltrop_damage), H, O, damage, picked_def_zone)

/datum/component/caltrop/proc/apply_caltrop_damage(mob/living/carbon/human/H, obj/item/organ/external/O, damage, picked_def_zone)
	H.apply_damage(damage, BRUTE, picked_def_zone)
	O.add_pain(damage)
	if(!(flags & CALTROP_NOSTUN))
		H.Stun(3)

#undef CALTROP_IGNORE_WALKERS
#undef CALTROP_NOCRAWL
#undef CALTROP_BYPASS_SHOES
#undef CALTROP_NOSTUN
#undef CALTROP_SILENT
