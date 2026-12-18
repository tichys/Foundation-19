//This proc is called whenever someone clicks an inventory ui slot.
/mob/proc/attack_ui(slot)
	var/obj/item/W = get_active_hand()
	var/obj/item/E = get_equipped_item(slot)
	if (istype(E))
		if(istype(W))
			E.attackby(W,src)
		else
			E.attack_hand(src)
	else
		// a worn slot costs the item's time_to_equip; only wait if it fits so nobody waits just to be told it doesn't~
		if(W?.time_to_equip && W.mob_can_equip(src, slot, TRUE) && !do_equip_delay(W, W.time_to_equip))
			return
		equip_to_slot_if_possible(W, slot)

// waits out time_to_equip or time_to_unequip with a message for us and onlookers; FALSE when cancelled or one is already running~
// self_where and others_where finish the sentence; i.e; " from your hip holster" and " from his hip holster"~
/mob/proc/do_equip_delay(obj/item/I, delay, taking_off = FALSE, self_where = "", others_where = null)
	if(delay <= 0)
		return TRUE
	// an item already in our hands comes out instantly~
	if(taking_off && (I == get_active_hand() || I == get_inactive_hand()))
		return TRUE
	// one equip wait at a time; spam clicks are dropped here so messages and waits never stack~
	if(DOING_INTERACTION(src, "equip_delay"))
		return FALSE
	if(isnull(others_where))
		others_where = self_where
	var/action = I.equip_delay_action(taking_off)
	visible_message(SPAN_NOTICE("\The [src] starts [action] \the [I][others_where]."), SPAN_NOTICE("You start [action] \the [I][self_where]."), range = max(1, I.w_class))
	// walking is fine; swapping hands or the held item or getting stunned cancels it~
	if(do_after(src, delay, do_flags = DO_DEFAULT | DO_USER_CAN_MOVE, interaction_key = "equip_delay"))
		return TRUE
	if(!QDELETED(src) && !QDELETED(I))
		to_chat(src, SPAN_WARNING("You stop [action] \the [I]."))
	return FALSE

/mob/proc/put_in_any_hand_if_possible(obj/item/W as obj, del_on_fail = 0, disable_warning = 1, redraw_mob = 1)
	if(equip_to_slot_if_possible(W, slot_l_hand, del_on_fail, disable_warning, redraw_mob))
		return 1
	else if(equip_to_slot_if_possible(W, slot_r_hand, del_on_fail, disable_warning, redraw_mob))
		return 1
	return 0

//This is a SAFE proc. Use this instead of equip_to_slot()!
//set del_on_fail to have it delete W if it fails to equip
//set disable_warning to disable the 'you are unable to equip that' warning.
//unset redraw_mob to prevent the mob from being redrawn at the end.
//set force to replace items in the slot and ignore blocking overwear
/mob/proc/equip_to_slot_if_possible(obj/item/W as obj, slot, del_on_fail = 0, disable_warning = 0, redraw_mob = 1, force = 0)
	if(!istype(W)) return 0

	if(!W.mob_can_equip(src, slot, disable_warning, force))
		if(del_on_fail)
			qdel(W)
		else
			if(!disable_warning)
				to_chat(src, SPAN_WARNING("You are unable to equip that."))//Only print if del_on_fail is false

		return 0

	if(!canUnEquip(W))
		return 0

	equip_to_slot(W, slot, redraw_mob) //This proc should not ever fail.
	return 1

//This is an UNSAFE proc. It merely handles the actual job of equipping. All the checks on whether you can or can't eqip need to be done before! Use mob_can_equip() for that task.
//In most cases you will want to use equip_to_slot_if_possible()
/mob/proc/equip_to_slot(obj/item/W as obj, slot)
	return

//This is just a commonly used configuration for the equip_to_slot_if_possible() proc, used to equip people when the rounds tarts and when events happen and such.
/mob/proc/equip_to_slot_or_del(obj/item/W as obj, slot)
	return equip_to_slot_if_possible(W, slot, 1, 1, 0)

/mob/proc/equip_to_slot_or_store_or_drop(obj/item/W as obj, slot)
	var/store = equip_to_slot_if_possible(W, slot, 0, 1, 0)
	if(!store)
		return equip_to_storage_or_drop(W)
	return store

//The list of slots by priority. equip_to_appropriate_slot() uses this list. Doesn't matter if a mob type doesn't have a slot.
var/list/slot_equipment_priority = list( \
		slot_back,\
		slot_wear_id,\
		slot_w_uniform,\
		slot_wear_suit,\
		slot_wear_mask,\
		slot_head,\
		slot_shoes,\
		slot_gloves,\
		slot_l_ear,\
		slot_r_ear,\
		slot_glasses,\
		slot_belt,\
		slot_s_store,\
		slot_tie,\
		slot_l_store,\
		slot_r_store\
	)

//Checks if a given slot can be accessed at this time, either to equip or unequip I
/mob/proc/slot_is_accessible(slot, obj/item/I, mob/user=null)
	return 1

//puts the item "W" into an appropriate slot in a human's inventory
//returns 0 if it cannot, 1 if successful
/mob/proc/equip_to_appropriate_slot(obj/item/W, skip_store = 0, skip_ears = 0, skip_belt = 0)
	if(!istype(W)) return 0

	var/slot = get_appropriate_slot(W, skip_store, skip_ears, skip_belt)
	if(slot && equip_to_slot_if_possible(W, slot, del_on_fail=0, disable_warning=1, redraw_mob=1))
		return 1

	return 0

// the first slot in slot_equipment_priority that W fits without equipping it; null when none does~
// quick-equip uses it to know whether a wait is worth starting before it starts one~
/mob/proc/get_appropriate_slot(obj/item/W, skip_store = 0, skip_ears = 0, skip_belt = 0)
	for(var/slot in slot_equipment_priority)
		if(skip_store && (slot == slot_s_store || slot == slot_l_store || slot == slot_r_store))
			continue
		if(skip_ears && (slot == slot_l_ear || slot == slot_r_ear))
			continue
		if(skip_belt && slot == slot_belt)
			continue
		if(W.mob_can_equip(src, slot, TRUE))
			return slot

/mob/proc/equip_to_storage(obj/item/newitem)
	// Try put it in their backpack
	if(istype(src.back,/obj/item/storage))
		var/obj/item/storage/backpack = src.back
		if(backpack.can_be_inserted(newitem, null, 1))
			newitem.forceMove(src.back)
			return backpack

	// Try to place it in any item that can store stuff, on the mob.
	for(var/obj/item/storage/S in src.contents)
		if(S.can_be_inserted(newitem, null, 1))
			newitem.forceMove(S)
			return S

// This proc is for inserting items when game is active, as opposed to proc above, which I think is used for outfits.
// Humans try holsters, open storage, the belt and pockets before this; see /mob/living/carbon/human/equip_to_storage_active().
// silent: skip the storage's own "puts X into Y" message, for callers that say where it went themselves.
/mob/proc/equip_to_storage_active(obj/item/I, silent = FALSE)
	// Try put it in their backpack
	if(istype(src.back,/obj/item/storage))
		var/obj/item/storage/backpack = src.back
		if(backpack.can_be_inserted(I, null, 1))
			backpack.handle_item_insertion(I, silent)
			if (backpack.use_sound) // Play sound if item is inserted into the backpack.
				playsound(backpack.loc, backpack.use_sound, 50, 1, -5)
			return TRUE
		// If you can't insert object into the backpack - look for other storage spaces inside of it, like boxes.
		for(var/obj/item/storage/S in backpack.contents)
			if(S.can_be_inserted(I, null, 1))
				S.handle_item_insertion(I, silent)
				if (S.use_sound)
					playsound(S.loc, S.use_sound, 50, 1, -5)
				return TRUE

	// Try to place it in any item that can store stuff, on the mob.
	for(var/obj/item/storage/S in src.contents)
		if(S == I) // never into itself
			continue
		if(S.can_be_inserted(I, null, 1))
			S.handle_item_insertion(I, silent)
			if (S.use_sound)
				playsound(S.loc, S.use_sound, 50, 1, -5)
			return TRUE

	return FALSE

/mob/proc/equip_to_storage_or_drop(obj/item/newitem)
	var/stored = equip_to_storage(newitem)
	if(!stored && newitem)
		newitem.dropInto(loc)
	return stored

//These procs handle putting s tuff in your hand. It's probably best to use these rather than setting l_hand = ...etc
//as they handle all relevant stuff like adding it to the player's screen and updating their overlays.

//Returns the thing in our active hand
/mob/proc/get_active_hand()
	RETURN_TYPE(/obj/item)
	if(hand)	return l_hand
	else		return r_hand

//Returns the thing in our inactive hand
/mob/proc/get_inactive_hand()
	if(hand)	return r_hand
	else		return l_hand

//Puts the item into your l_hand if possible and calls all necessary triggers/updates. returns 1 on success.
/mob/proc/put_in_l_hand(obj/item/W)
	if(lying || !istype(W))
		return 0
	return 1

//Puts the item into your r_hand if possible and calls all necessary triggers/updates. returns 1 on success.
/mob/proc/put_in_r_hand(obj/item/W)
	if(lying || !istype(W))
		return 0
	return 1

//Puts the item into our active hand if possible. returns 1 on success.
/mob/proc/put_in_active_hand(obj/item/W)
	return 0 // Moved to human procs because only they need to use hands.

//Puts the item into our inactive hand if possible. returns 1 on success.
/mob/proc/put_in_inactive_hand(obj/item/W)
	return 0 // As above.

//Puts the item our active hand if possible. Failing that it tries our inactive hand. Returns 1 on success.
//If both fail it drops it on the floor and returns 0.
//This is probably the main one you need to know :)
/mob/proc/put_in_hands(obj/item/W)
	if(!W)
		return 0
	drop_from_inventory(W)
	return 0

// Removes an item from inventory and places it in the target atom.
// If canremove or other conditions need to be checked then use unEquip instead.
/mob/proc/drop_from_inventory(obj/item/W, atom/target = null)
	if(W)
		remove_from_mob(W, target)
		if(!(W?.loc)) return 1 // self destroying objects (tk, grabs)
		update_icons()
		return 1
	return 0

//Drops the item in our left hand
/mob/proc/drop_l_hand(atom/Target)
	return drop_from_inventory(l_hand, Target)

//Drops the item in our right hand
/mob/proc/drop_r_hand(atom/Target)
	return drop_from_inventory(r_hand, Target)

//Drops the item in our active hand.
/mob/proc/drop_active_hand(atom/Target)
	if(hand)	return drop_l_hand(Target)
	else		return drop_r_hand(Target)

/*
	Removes the object from any slots the mob might have, calling the appropriate icon update proc.
	Does nothing else.

	*** DO NOT CALL THIS PROC DIRECTLY ***

	It is meant to be called only by other inventory procs.
	It's probably okay to use it if you are transferring the item between slots on the same mob,
	but chances are you're safer calling remove_from_mob() or drop_from_inventory() anyways.

	As far as I can tell the proc exists so that mobs with different inventory slots can override
	the search through all the slots, without having to duplicate the rest of the item dropping.
*/
/mob/proc/u_equip(obj/W as obj)
	if (W == r_hand)
		r_hand = null
		update_inv_r_hand(0)
	else if (W == l_hand)
		l_hand = null
		update_inv_l_hand(0)
	else if (W == back)
		back = null
		update_inv_back(0)
	else if (W == wear_mask)
		wear_mask = null
		update_inv_wear_mask(0)
	return

/mob/proc/isEquipped(obj/item/I)
	if(!I)
		return 0
	return get_inventory_slot(I) != 0

/mob/proc/canUnEquip(obj/item/I)
	if(!I) //If there's nothing to drop, the drop is automatically successful.
		return 1
	var/slot = get_inventory_slot(I)
	if(!slot && !istype(I.loc, /obj/item/rig_module))
		return 1 //already unequipped, so success
	return I.mob_can_unequip(src, slot)

/mob/proc/get_inventory_slot(obj/item/I)
	var/slot = 0
	for(var/s in slot_first to slot_last) //kind of worries me
		if(get_equipped_item(s) == I)
			slot = s
			break
	return slot

//gets the object or mob whos loc is turf and not another object of the passed moveable atom. If the passed moveable atom is already on turf, it returns itself.
/atom/proc/get_holder_or_object()
	if(isturf(loc) || !ismovable(loc))
		return src
	return loc.get_holder_or_object()

//This differs from remove_from_mob() in that it checks if the item can be unequipped first. Use drop_from_inventory if you don't want to check.
/mob/proc/unEquip(obj/item/I, atom/target)
	if(!canUnEquip(I))
		return
	drop_from_inventory(I, target)
	return 1

/mob/proc/unequip_item(atom/target)
	if(!canUnEquip(get_active_hand()))
		return
	drop_active_hand(target)
	return 1

//Attemps to remove an object on a mob.
/mob/proc/remove_from_mob(obj/O, atom/target)
	if(!O) // Nothing to remove, so we succeed.
		return 1
	src.u_equip(O)
	if (src.client)
		src.client.screen -= O
	O.reset_plane_and_layer()
	O.screen_loc = null
	if(istype(O, /obj/item))
		var/obj/item/I = O
		if(target)
			I.forceMove(target)
		else
			I.dropInto(loc)
		I.dropped(src)
	return 1


/// Returns the item equipped to the specified slot, if any.
/mob/proc/get_equipped_item(slot)
	switch(slot)
		if(slot_l_hand) return l_hand
		if(slot_r_hand) return r_hand
		if(slot_back) return back
		if(slot_wear_mask) return wear_mask
	return null

/// Gets what slot the item on the mob is held in.
/// Returns null if the item isn't in any slots on our mob.
/// Does not check if the passed item is null, which may result in unexpected outcomes.
/mob/proc/get_slot_by_item(obj/item/looking_for)
	if(looking_for == l_hand)
		return slot_l_hand
	if(looking_for == r_hand)
		return slot_r_hand
	if(looking_for == back)
		return slot_back
	if(looking_for == wear_mask)
		return slot_wear_mask
	return null

/mob/proc/get_equipped_items(include_carried = 0)
	. = list()
	if(back)      . += back
	if(wear_mask) . += wear_mask

	if(include_carried)
		if(l_hand) . += l_hand
		if(r_hand) . += r_hand

/mob/proc/delete_inventory(include_carried = FALSE)
	for(var/entry in get_equipped_items(include_carried))
		drop_from_inventory(entry)
		qdel(entry)

// Returns all currently covered body parts
/mob/proc/get_covered_body_parts()
	. = 0
	for(var/entry in get_equipped_items())
		var/obj/item/I = entry
		. |= I.body_parts_covered

// Returns the first item which covers any given body part
/mob/proc/get_covering_equipped_item(body_parts)
	for(var/entry in get_equipped_items())
		var/obj/item/I = entry
		if(I.body_parts_covered & body_parts)
			return I

// Returns all items which covers any given body part
/mob/proc/get_covering_equipped_items(body_parts)
	. = list()
	for(var/entry in get_equipped_items())
		var/obj/item/I = entry
		if(I.body_parts_covered & body_parts)
			. += I
