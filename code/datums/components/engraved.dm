// Engraved: permanent wall engravings with examine text; removable with a
// welder. Adapted from daedalusdock minus the SSPersistence save hook.
/datum/component/engraved
	var/engraved_description
	var/icon_state_append

/datum/component/engraved/Initialize(engraved_description)
	if(!isturf(parent))
		return COMPONENT_INCOMPATIBLE

	src.engraved_description = engraved_description
	icon_state_append = rand(1, 4)
	RegisterSignal(parent, COMSIG_ATOM_EXAMINED, PROC_REF(on_examine))
	engraving_overlay = mutable_appearance('icons/effects/writing.dmi', "writing[icon_state_append]")
	var/turf/T = parent
	T.add_overlay(engraving_overlay)

/datum/component/engraved/Destroy(force, silent)
	var/turf/T = parent
	if(!QDELING(T) && engraving_overlay)
		T.cut_overlay(engraving_overlay)
	return ..()

/datum/component/engraved/var/mutable_appearance/engraving_overlay

/datum/component/engraved/proc/on_examine(datum/source, mob/user)
	SIGNAL_HANDLER

	to_chat(user, SPAN_NOTICE("[engraved_description]"))
	to_chat(user, SPAN_NOTICE("You can probably remove this with a <b>welding tool</b>."))

/datum/component/engraved/proc/on_welder_act(datum/source, mob/user, obj/item/tool)
	SIGNAL_HANDLER

	to_chat(user, SPAN_NOTICE("You begin to remove the engraving."))
	playsound(src, 'sounds/items/Welder.ogg', 50, TRUE)
	if(!do_after(user, 4 SECONDS, parent))
		return
	to_chat(user, SPAN_NOTICE("You remove the engraving."))
	qdel(src)
