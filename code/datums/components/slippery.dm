/datum/component/slippery
	/// If the slip forces you to drop held items.
	var/force_drop_items = FALSE
	/// How long the slip keeps you knocked down.
	var/knockdown_time = 0
	/// If parent is an item, this is the person currently holding/wearing the parent
	var/mob/living/holder
	/// Whitelist of item slots the parent can be equipped in that make the holder slippery. If null or empty, it will always make the holder slippery.
	var/list/slot_whitelist
	/// what we give to connect_loc by default, makes slippable mobs moving over us slip
	var/static/list/default_connections = list(
		COMSIG_ENTERED = PROC_REF(Slip),
	)

/datum/component/slippery/Initialize(knockdown, force_drop = FALSE, slot_whitelist)
	src.knockdown_time = max(knockdown, 0)
	src.force_drop_items = force_drop
	if(slot_whitelist)
		src.slot_whitelist = slot_whitelist

	if(isitem(parent))
		RegisterSignal(parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equip))
		RegisterSignal(parent, COMSIG_ITEM_UNEQUIPPED, PROC_REF(on_drop))
	else if(ismovable(parent))
		AddElement(/datum/element/connect_loc, parent, default_connections)
	else
		RegisterSignal(parent, COMSIG_ENTERED, PROC_REF(Slip))

/datum/component/slippery/proc/add_connect_loc_to_parent()
	if(ismovable(parent) && !isitem(parent))
		AddElement(/datum/element/connect_loc, parent, default_connections)

/datum/component/slippery/proc/Slip(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(arrived == parent)
		return
	if(!isliving(arrived))
		return
	var/mob/living/victim = arrived
	if(victim.slip(parent, knockdown_time) && force_drop_items)
		victim.drop_from_inventory(victim.l_hand)
		victim.drop_from_inventory(victim.r_hand)

/datum/component/slippery/proc/on_equip(datum/source, mob/equipper, slot)
	SIGNAL_HANDLER

	if((!LAZYLEN(slot_whitelist) || (slot in slot_whitelist)) && isliving(equipper))
		holder = equipper
		RemoveElement(/datum/element/connect_loc, parent, default_connections)
		AddElement(/datum/element/connect_loc, parent, list(COMSIG_ENTERED = PROC_REF(Slip_on_wearer)))

/datum/component/slippery/proc/on_drop(datum/source, mob/user)
	SIGNAL_HANDLER

	RemoveElement(/datum/element/connect_loc, parent, list(COMSIG_ENTERED = PROC_REF(Slip_on_wearer)))
	add_connect_loc_to_parent()
	holder = null

/datum/component/slippery/proc/Slip_on_wearer(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(arrived == parent)
		return
	if(holder.lying && !holder.buckled)
		Slip(source, arrived)
