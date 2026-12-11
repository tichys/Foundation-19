
/datum/element/series
	element_flags = ELEMENT_BESPOKE | ELEMENT_DETACH
	id_arg_index = 2
	var/list/subtype_list
	var/series_name

/datum/element/series/Attach(datum/target, subtype, series_name)
	. = ..()
	if(!isatom(target))
		return ELEMENT_INCOMPATIBLE
	if(!subtype)
		return ELEMENT_INCOMPATIBLE
	subtype_list = subtypesof(subtype)
	src.series_name = series_name
	RegisterSignal(target, COMSIG_ATOM_EXAMINED, PROC_REF(on_examine))

/datum/element/series/Detach(datum/target)
	. = ..()
	UnregisterSignal(target, COMSIG_ATOM_EXAMINED)

/datum/element/series/proc/on_examine(datum/source, mob/user)
	SIGNAL_HANDLER

	var/series_number = subtype_list.Find(source.type)
	to_chat(user, SPAN_BOLD("[source] is part of the \"[series_name]\" series!"))
	to_chat(user, SPAN_INFO("Collect them all: [series_number]/[length(subtype_list)]."))
