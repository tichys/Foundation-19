// Label: a single named label applied by a hand labeler or pen, shown in
// the atom's name. Adapted from daedalusdock; one label per atom.
/datum/component/label
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	var/label_name

/datum/component/label/Initialize(_label_name)
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	label_name = _label_name
	apply_label()
	RegisterSignal(parent, COMSIG_ATOM_EXAMINED, PROC_REF(Examine))

/datum/component/label/Destroy()
	remove_label()
	return ..()

/datum/component/label/InheritComponent(datum/component/label/new_comp, i_am_original, _label_name)
	remove_label()
	if(new_comp)
		label_name = new_comp.label_name
	else
		label_name = _label_name
	apply_label()

/datum/component/label/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_ATOM_EXAMINED)

/datum/component/label/proc/apply_label()
	var/atom/A = parent
	if(!label_name)
		return
	A.name += " ([label_name])"

/datum/component/label/proc/remove_label()
	var/atom/A = parent
	if(label_name)
		var/label_text = " ([label_name])"
		if(findtext(A.name, label_text, -length(A.name)))
			A.name = copytext(A.name, 1, length(A.name) - length(label_text) + 1)

/datum/component/label/proc/Examine(datum/source, mob/user)
	SIGNAL_HANDLER

	if(label_name)
		to_chat(user, SPAN_NOTICE("It has a label reading '[label_name]'."))
