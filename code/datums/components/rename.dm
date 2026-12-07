// Rename: a pen-applied custom name and description, revertible by
// clearing the fields. Adapted from daedalusdock.
/datum/component/rename
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	var/custom_name
	var/custom_desc
	var/original_name
	var/original_desc

/datum/component/rename/Initialize(custom_name, custom_desc)
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	src.custom_name = custom_name
	src.custom_desc = custom_desc
	apply_rename()

/datum/component/rename/Destroy()
	revert_rename()
	return ..()

/datum/component/rename/InheritComponent(datum/component/rename/new_comp, i_am_original, custom_name, custom_desc)
	revert_rename()
	if(new_comp)
		src.custom_name = new_comp.custom_name
		src.custom_desc = new_comp.custom_desc
	else
		src.custom_name = custom_name
		src.custom_desc = custom_desc
	apply_rename()

/datum/component/rename/proc/apply_rename()
	var/atom/owner = parent
	original_name = owner.name
	original_desc = owner.desc
	if(custom_name)
		owner.name = custom_name
	if(custom_desc)
		owner.desc = custom_desc

/datum/component/rename/proc/revert_rename()
	var/atom/owner = parent
	if(original_name)
		owner.name = original_name
	if(original_desc)
		owner.desc = original_desc
