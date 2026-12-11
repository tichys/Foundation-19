
/datum/element/contextual_screentip_bare_hands
	element_flags = ELEMENT_BESPOKE | ELEMENT_DETACH
	id_arg_index = 2

	/// Text shown for LMB with an empty hand.
	var/lmb_text
	/// Text shown for RMB with an empty hand.
	var/rmb_text
	/// LMB text while on harm intent (defaults to lmb_text).
	var/lmb_text_combat_mode
	/// RMB text while on harm intent (defaults to rmb_text).
	var/rmb_text_combat_mode

// Use named parameters: AddElement(/datum/element/contextual_screentip_bare_hands, lmb_text = "Do the thing")
/datum/element/contextual_screentip_bare_hands/Attach(datum/target, lmb_text, rmb_text, lmb_text_combat_mode, rmb_text_combat_mode)
	. = ..()
	if(!isatom(target))
		return ELEMENT_INCOMPATIBLE

	src.lmb_text = lmb_text
	src.rmb_text = rmb_text
	src.lmb_text_combat_mode = lmb_text_combat_mode || lmb_text
	src.rmb_text_combat_mode = rmb_text_combat_mode || rmb_text

	var/atom/atom_target = target
	atom_target.atom_flags |= ATOM_FLAG_HAS_CONTEXTUAL_SCREENTIPS
	RegisterSignal(atom_target, COMSIG_ATOM_REQUESTING_CONTEXT_FROM_ITEM, PROC_REF(on_requesting_context_from_item))

/datum/element/contextual_screentip_bare_hands/Detach(datum/source, ...)
	UnregisterSignal(source, COMSIG_ATOM_REQUESTING_CONTEXT_FROM_ITEM)
	// Leave ATOM_FLAG_HAS_CONTEXTUAL_SCREENTIPS set: other elements may still
	// rely on it, and a stray flag is only a small perf cost, not a bug.
	return ..()

/datum/element/contextual_screentip_bare_hands/proc/on_requesting_context_from_item(datum/source, list/context, obj/item/held_item, mob/user)
	SIGNAL_HANDLER

	if(!isliving(user) || !isnull(held_item))
		return 0

	var/mob/living/living_user = user
	var/in_combat = (living_user.a_intent == I_HURT)

	if(!isnull(lmb_text))
		context[SCREENTIP_CONTEXT_LMB] = in_combat ? lmb_text_combat_mode : lmb_text

	if(!isnull(rmb_text))
		context[SCREENTIP_CONTEXT_RMB] = in_combat ? rmb_text_combat_mode : rmb_text

	return CONTEXTUAL_SCREENTIP_SET
