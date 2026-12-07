// Armor plate: stack upgrade sheets onto structures/objects, raising their
// max health. Adapted from daedalusdock's armor_plate; our atoms use the
// health_max system rather than tg armor datums.
/datum/component/armor_plate
	var/amount = 0
	var/maxamount = 3
	var/upgrade_item = /obj/item/stack/material/steel
	var/health_per_plate = 50
	var/upgrade_name

/datum/component/armor_plate/Initialize(_maxamount, obj/item/_upgrade_item, _health_per_plate)
	if(!isobj(parent))
		return COMPONENT_INCOMPATIBLE

	RegisterSignal(parent, COMSIG_ATOM_EXAMINED, PROC_REF(examine))
	RegisterSignal(parent, COMSIG_ATOM_ATTACKBY, PROC_REF(applyplate))
	RegisterSignal(parent, COMSIG_PARENT_PREQDELETED, PROC_REF(dropplates))

	if(_maxamount)
		maxamount = _maxamount
	if(_upgrade_item)
		upgrade_item = _upgrade_item
	if(_health_per_plate)
		health_per_plate = _health_per_plate

	var/obj/item/typecast = upgrade_item
	upgrade_name = initial(typecast.name)

/datum/component/armor_plate/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_ATOM_EXAMINED, COMSIG_ATOM_ATTACKBY, COMSIG_PARENT_PREQDELETED))

/datum/component/armor_plate/proc/examine(datum/source, mob/user, ...)
	SIGNAL_HANDLER

	if(amount)
		to_chat(user, SPAN_NOTICE("It has been strengthened with [amount]/[maxamount] [upgrade_name]."))
	else
		to_chat(user, SPAN_NOTICE("It can be strengthened with up to [maxamount] [upgrade_name]."))

/datum/component/armor_plate/proc/applyplate(datum/source, obj/item/I, mob/user, click_parameters)
	SIGNAL_HANDLER

	if(!istype(I, upgrade_item))
		return
	if(amount >= maxamount)
		to_chat(user, SPAN_WARNING("You can't strengthen [parent] any further!"))
		return

	if(istype(I, /obj/item/stack))
		var/obj/item/stack/S = I
		if(!S.use(1))
			return
	else
		qdel(I)

	var/obj/O = parent
	amount++
	O.health_max += health_per_plate
	O.restore_health(health_per_plate)
	to_chat(user, SPAN_NOTICE("You strengthen [O] with [upgrade_name], reinforcing its structure."))

/datum/component/armor_plate/proc/dropplates(datum/source, force)
	SIGNAL_HANDLER

	for(var/i in 1 to amount)
		new upgrade_item(get_turf(parent))
