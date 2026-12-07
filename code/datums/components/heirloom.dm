// Heirloom: marks an item as a family keepsake and adds an examine line.
// Straight port from daedalusdock minus the obsessed-antagonist branch.
/datum/component/heirloom
	var/datum/mind/owner
	var/family_name

/datum/component/heirloom/Initialize(new_owner, new_family_name)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE

	owner = new_owner
	family_name = new_family_name

	RegisterSignal(parent, COMSIG_ATOM_EXAMINED, PROC_REF(on_examine))

/datum/component/heirloom/Destroy(force, silent)
	owner = null
	return ..()

/datum/component/heirloom/proc/on_examine(datum/source, mob/user)
	SIGNAL_HANDLER

	if(!owner)
		return

	if(user.mind == owner)
		to_chat(user, SPAN_NOTICE("It is your precious [family_name] family heirloom. Keep it safe!"))
		return

	to_chat(user, SPAN_NOTICE("It is the [family_name] family heirloom, belonging to [owner.name]."))
