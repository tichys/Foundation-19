
/datum/element/contextual_screentip_item_typechecks
	element_flags = ELEMENT_BESPOKE | ELEMENT_DETACH
	id_arg_index = 2

	/// Map of item type path -> context text to show.
	var/list/item_paths_to_contexts

/datum/element/contextual_screentip_item_typechecks/Attach(datum/target, item_paths_to_contexts)
	. = ..()
	if(!isatom(target))
		return ELEMENT_INCOMPATIBLE

	src.item_paths_to_contexts = item_paths_to_contexts

	var/atom/atom_target = target
	atom_target.atom_flags |= ATOM_FLAG_HAS_CONTEXTUAL_SCREENTIPS
	RegisterSignal(atom_target, COMSIG_ATOM_REQUESTING_CONTEXT_FROM_ITEM, PROC_REF(on_requesting_context_from_item))

/datum/element/contextual_screentip_item_typechecks/Detach(datum/source, ...)
	UnregisterSignal(source, COMSIG_ATOM_REQUESTING_CONTEXT_FROM_ITEM)
	return ..()

/datum/element/contextual_screentip_item_typechecks/proc/on_requesting_context_from_item(datum/source, list/context, obj/item/held_item, mob/user)
	SIGNAL_HANDLER

	if(isnull(held_item))
		return 0

	for(var/item_path in item_paths_to_contexts)
		if(istype(held_item, item_path))
			context += item_paths_to_contexts[item_path]
			return CONTEXTUAL_SCREENTIP_SET

	return 0
