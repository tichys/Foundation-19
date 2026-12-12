
#define EYESTAB_BLEEDING_THRESHOLD 10

/datum/element/eyestab
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/damage = 7

/datum/element/eyestab/Attach(datum/target, damage)
	. = ..()
	if(!isitem(target))
		return ELEMENT_INCOMPATIBLE
	if(!isnull(damage))
		src.damage = damage
	RegisterSignal(target, COMSIG_ITEM_HIT_MOB, PROC_REF(on_item_hit))

/datum/element/eyestab/Detach(datum/source)
	UnregisterSignal(source, COMSIG_ITEM_HIT_MOB)
	return ..()

/datum/element/eyestab/proc/on_item_hit(obj/item/source, mob/living/target, mob/living/user, hit_zone)
	SIGNAL_HANDLER
	if(!ishuman(target))
		return
	if(hit_zone != BP_HEAD && hit_zone != BP_EYES)
		return
	if(!source.sharp)
		return
	if(user.a_intent != I_HURT)
		return

	var/mob/living/carbon/human/H = target
	var/obj/item/organ/internal/eyes/eyes = H.internal_organs_by_name[BP_EYES]
	if(!eyes)
		return

	var/obj/item/organ/external/head/head_organ = H.get_organ(BP_HEAD)
	if(!head_organ)
		return

	var/damage_actual = min(eyes.damage + damage, 30)
	user.visible_message(SPAN_DANGER("[user] stabs \the [source] into [H]'s eyes!"))
	INVOKE_ASYNC(src, PROC_REF(apply_eyestab_damage), H, head_organ, eyes, damage, damage_actual)

/datum/element/eyestab/proc/apply_eyestab_damage(mob/living/carbon/human/H, obj/item/organ/external/head/head_organ, obj/item/organ/internal/eyes/eyes, damage, damage_actual)
	eyes.take_internal_damage(damage, TRUE)

	if(damage_actual >= EYESTAB_BLEEDING_THRESHOLD)
		head_organ.status |= ORGAN_BLEEDING
		head_organ.take_external_damage(damage * 0.5, 0, (DAM_SHARP|DAM_EDGE))

	H.custom_pain("Something stabs you in the eye!", 30)

	if(prob(25))
		H.set_eye_blur_if_lower(rand(3, 5) SECONDS)
