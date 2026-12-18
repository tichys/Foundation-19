/*
Add fingerprints to items when we put them in our hands.
This saves us from having to call add_fingerprint() any time something is put in a human's hands programmatically.
*/

/mob/living/carbon/human/verb/quick_equip()
	set name = "quick-equip"
	set hidden = 1

	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		var/obj/item/I = H.get_active_hand()
		if(!I)
			// An empty hand draws a gun from suit storage first, so a slung rifle comes before a holstered sidearm.
			// then from the belt's holster, or the uniform's if the belt has none or it is empty~
			// with no holstered gun it takes a gun from the belt slot then inside the belt~
			if(!H.incapacitated() && (H.draw_suit_storage_gun() || H.draw_from_holsters(belt_first = TRUE) || H.draw_worn_gun()))
				return
			to_chat(H, SPAN_NOTICE("You are not holding anything to equip."))
			return
		if(istype(I, /obj/item/underwear))
			var/obj/item/underwear/U = I
			U.EquipUnderwear(H, H)
			return
		// Stuck to our hand: every step below would fail, and some would still claim success.
		if(!H.canUnEquip(I))
			to_chat(H, SPAN_WARNING("You can't let go of \the [I]!"))
			return
		// Only real earwear goes on the ears first. Screwdrivers, pens, cigarettes and the like
		// go to the belt or storage, and use an ear only if nothing else has room.
		var/skip_ears = !istype(I, /obj/item/clothing/ears) && !istype(I, /obj/item/device/radio/headset)
		// A free holster beats wearing a gun in the belt slot, and a belt holster comes before a uniform's.
		// Things we can actually wear, like a pet on the head, still go on first.
		var/datum/extension/holster/free_holster = H.free_holster_for(I, belt_first = TRUE)
		// Small things that fit an ear AND the belt slot (screwdrivers, pens, autoinjectors) would
		// otherwise be worn as the belt when no belt is on. They try storage first too.
		var/skip_belt = (skip_ears && (I.slot_flags & SLOT_EARS)) || free_holster
		// find the worn slot first so a wait only starts when the item will really go on; "unable to equip" comes at once otherwise~
		var/worn_slot = H.get_appropriate_slot(I, skip_store = TRUE, skip_ears = skip_ears, skip_belt = skip_belt) // suit storage and pockets come later, after the belt
		if(worn_slot && !H.do_equip_delay(I, I.time_to_equip))
			return
		var/placed = FALSE
		if(worn_slot && H.equip_to_slot_if_possible(I, worn_slot, del_on_fail = 0, disable_warning = 1, redraw_mob = 1))
			placed = TRUE
			if(H.belt == I && !(I.item_flags & ITEM_FLAG_IS_BELT)) // a baton or gun hung where a belt goes
				H.stow_message(I, "You clip \the [I] to your waist.", "\The [H] clips \the [I] to [H.p_their()] waist.")
		else if(free_holster && free_holster.holster(I, H)) // holster() says where it went
			placed = TRUE
		else if(H.equip_to_storage_active(I)) // says where it went
			placed = TRUE
		else if(skip_ears && (H.equip_to_slot_if_possible(I, slot_l_ear, del_on_fail = 0, disable_warning = 1, redraw_mob = 1) || H.equip_to_slot_if_possible(I, slot_r_ear, del_on_fail = 0, disable_warning = 1, redraw_mob = 1)))
			placed = TRUE
			H.stow_message(I, "You tuck \the [I] behind your ear.", "\The [H] tucks \the [I] behind [H.p_their()] ear.")
		else if(skip_belt && H.equip_to_slot_if_possible(I, slot_belt, del_on_fail = 0, disable_warning = 1, redraw_mob = 1))
			placed = TRUE
			H.stow_message(I, "You clip \the [I] to your waist.", "\The [H] clips \the [I] to [H.p_their()] waist.")
		if(!placed)
			to_chat(H, SPAN_WARNING("You are unable to equip that."))
			return
		if(hand)
			update_inv_l_hand(0)
		else
			update_inv_r_hand(0)

// Where quick-equip puts an item that couldn't be worn or holstered, in order:
// the storage we have open, the belt, suit storage and pockets, then the backpack
// and anything else we carry (the /mob version), then jacket pockets and webbing.
// Each step tells us, and anyone close enough to notice, where the item went.
/mob/living/carbon/human/equip_to_storage_active(obj/item/I, silent = FALSE)
	// The storage we have open, if we can still reach it and it isn't the item itself or inside it.
	if(s_active && s_active.Adjacent(src))
		var/atom/A = s_active
		while(A && A != I && !isturf(A))
			A = A.loc
		// A holster's pouch only takes what the holster takes, and holster() handles that, not plain storage.
		var/datum/extension/holster/pouch_of = get_extension(s_active.loc, /datum/extension/holster)
		if(A != I && pouch_of?.storage != s_active && quick_store(s_active, I, silent))
			return TRUE

	if(quick_store(belt, I, silent))
		return TRUE

	if(wear_suit && I.mob_can_equip(src, slot_s_store, TRUE))
		// suit storage is a worn slot so it costs time_to_equip like clicking it; a cancelled wait still counts as handled~
		if(!do_equip_delay(I, I.time_to_equip) || !equip_to_slot_if_possible(I, slot_s_store, disable_warning = TRUE))
			return TRUE
		if(!silent)
			stow_message(I, "You attach \the [I] to your [wear_suit.name].", "\The [src] attaches \the [I] to [p_their()] [wear_suit.name].")
		return TRUE
	if(equip_to_slot_if_possible(I, slot_l_store, disable_warning = TRUE) || equip_to_slot_if_possible(I, slot_r_store, disable_warning = TRUE))
		if(!silent)
			stow_message(I, "You put \the [I] in your pocket.", "\The [src] puts \the [I] in [p_their()] pocket.")
		return TRUE

	if(..(I, TRUE)) // backpack, boxes in it, then any storage we carry; we say where, not the storage
		if(!silent && istype(I.loc, /obj/item/storage))
			announce_stored(I.loc, I)
		return TRUE

	return quick_store_in_clothing(wear_suit, I, silent) || quick_store_in_clothing(w_uniform, I, silent)

/// The holsters clipped to our uniform, in the order they were attached.
/mob/living/carbon/human/proc/uniform_holsters()
	. = list()
	var/obj/item/clothing/under/uniform = w_uniform
	if(!istype(uniform))
		return
	for(var/obj/item/clothing/accessory/storage/holster/acc in uniform.accessories)
		var/datum/extension/holster/H = get_extension(acc, /datum/extension/holster)
		if(H)
			. += H

/// Our belt's holster, if the belt is a holster belt.
/mob/living/carbon/human/proc/belt_holster()
	RETURN_TYPE(/datum/extension/holster)
	if(istype(belt, /obj/item/storage/belt/holster))
		return get_extension(belt, /datum/extension/holster)

/// Our holsters, the uniform's first and the belt's last, or the belt's first with belt_first.
/mob/living/carbon/human/proc/all_holsters(belt_first = FALSE)
	. = uniform_holsters()
	var/datum/extension/holster/B = belt_holster()
	if(B)
		if(belt_first)
			. = list(B) + .
		else
			. += B

/// The first free holster that can take I, in the order all_holsters() gives.
/mob/living/carbon/human/proc/free_holster_for(obj/item/I, belt_first = FALSE)
	RETURN_TYPE(/datum/extension/holster)
	for(var/datum/extension/holster/H in all_holsters(belt_first))
		if(H.storage && !H.holstered && H.can_holster(I))
			return H
	return null

/// Draws from the first of our holsters with something in it, in the order all_holsters() gives. TRUE if we drew.
/mob/living/carbon/human/proc/draw_from_holsters(belt_first = FALSE)
	for(var/datum/extension/holster/H in all_holsters(belt_first))
		if(H.holstered)
			H.unholster(src, TRUE)
			return TRUE
	return FALSE

// Draws the gun in suit storage. TRUE if there was one to reach for.
// it goes through attack_hand() so it pays the same time_to_unequip as clicking it~
/mob/living/carbon/human/proc/draw_suit_storage_gun()
	if(!istype(s_store, /obj/item/gun))
		return FALSE
	s_store.attack_hand(src)
	return TRUE

// draws a gun clipped to the belt slot or carried inside the belt; TRUE if we reached for one~
// it goes through attack_hand() so it pays the same time_to_unequip as clicking it~
/mob/living/carbon/human/proc/draw_worn_gun()
	var/obj/item/gun/G
	if(istype(belt, /obj/item/gun))
		G = belt
	else if(istype(belt, /obj/item/storage))
		G = locate(/obj/item/gun) in belt
	if(!G)
		return FALSE
	G.attack_hand(src)
	return TRUE

/// Puts I into storage S with the storage's sound, and says so unless silent. FALSE if S is missing, can't take I, or I can't leave our hand.
/mob/living/carbon/human/proc/quick_store(obj/item/storage/S, obj/item/I, silent = FALSE)
	if(!istype(S) || !S.can_be_inserted(I, null, TRUE) || !S.handle_item_insertion(I, TRUE)) // TRUE: we give the message, not the storage
		return FALSE
	if(S.use_sound)
		playsound(S.loc, S.use_sound, 50, 1, -5)
	if(!silent)
		announce_stored(S, I)
	return TRUE

/// Puts I into the pockets of a suit or a storage accessory (webbing, pouches) on clothing C. Holsters are skipped.
/mob/living/carbon/human/proc/quick_store_in_clothing(obj/item/clothing/C, obj/item/I, silent = FALSE)
	if(!istype(C))
		return FALSE
	if(istype(C, /obj/item/clothing/suit/storage))
		var/obj/item/clothing/suit/storage/coat = C
		if(quick_store(coat.pockets, I, silent))
			return TRUE
	for(var/obj/item/clothing/accessory/storage/A in C.accessories)
		if(!istype(A, /obj/item/clothing/accessory/storage/holster) && quick_store(A.container, I, silent))
			return TRUE
	return FALSE

/// "You put the pen into your backpack." to us, "John puts the pen into his backpack." to anyone close enough to notice.
/mob/living/carbon/human/proc/announce_stored(obj/item/storage/S, obj/item/I)
	// A holster belt is renamed "occupied ..." while it holds a gun; leave that out.
	var/label = has_extension(S, /datum/extension/holster) ? initial(S.name) : S.name
	if(contains(S))
		stow_message(I, "You put \the [I] into your [label].", "\The [src] puts \the [I] into [p_their()] [label].")
	else
		stow_message(I, "You put \the [I] into the [label].", "\The [src] puts \the [I] into the [label].")

/// Shows self_message to us and others_message to anyone within I's size in tiles, the same rule storage uses:
/// a tiny item is only noticed from the next tile, a bulky one from across the room.
/mob/living/carbon/human/proc/stow_message(obj/item/I, self_message, others_message)
	visible_message(SPAN_NOTICE(others_message), SPAN_NOTICE(self_message), range = max(1, I.w_class))

/mob/living/carbon/human/proc/equip_in_one_of_slots(obj/item/W, list/slots, del_on_fail = 1)
	for (var/slot in slots)
		if (equip_to_slot_if_possible(W, slots[slot], del_on_fail = 0))
			return slot
	if (del_on_fail)
		qdel(W)
	return null

//Puts the item into our active hand if possible. returns 1 on success.
/mob/living/carbon/human/put_in_active_hand(obj/item/W)
	return (hand ? put_in_l_hand(W) : put_in_r_hand(W))

//Puts the item into our inactive hand if possible. returns 1 on success.
/mob/living/carbon/human/put_in_inactive_hand(obj/item/W)
	return (hand ? put_in_r_hand(W) : put_in_l_hand(W))

/mob/living/carbon/human/put_in_hands(obj/item/W)
	if(!W)
		return 0
	if(put_in_active_hand(W) || put_in_inactive_hand(W))
		W.update_held_icon()
		return 1
	return ..()

/mob/living/carbon/human/put_in_l_hand(obj/item/W)
	if(!..() || l_hand)
		return 0
	var/obj/item/organ/external/hand = organs_by_name["l_hand"]
	if(!hand || !hand.is_usable())
		return 0
	equip_to_slot(W,slot_l_hand)
	W.add_fingerprint(src)
	return 1

/mob/living/carbon/human/put_in_r_hand(obj/item/W)
	if(!..() || r_hand)
		return 0
	var/obj/item/organ/external/hand = organs_by_name["r_hand"]
	if(!hand || !hand.is_usable())
		return 0

	equip_to_slot(W,slot_r_hand)
	W.add_fingerprint(src)
	return 1

/mob/living/carbon/human/proc/has_organ(name)
	var/obj/item/organ/external/O = organs_by_name[name]
	return (O && !O.is_stump())

/mob/living/carbon/human/proc/has_organ_for_slot(slot)
	switch(slot)
		if(slot_back)
			return has_organ(BP_CHEST)
		if(slot_wear_mask)
			return has_organ(BP_HEAD)
		if(slot_handcuffed)
			return has_organ(BP_L_HAND) && has_organ(BP_R_HAND)
		if(slot_legcuffed)
			return has_organ(BP_L_FOOT) && has_organ(BP_R_FOOT)
		if(slot_l_hand)
			return has_organ(BP_L_HAND)
		if(slot_r_hand)
			return has_organ(BP_R_HAND)
		if(slot_belt)
			return has_organ(BP_CHEST)
		if(slot_wear_id)
			// the only relevant check for this is the uniform check
			return 1
		if(slot_l_ear)
			return has_organ(BP_HEAD)
		if(slot_r_ear)
			return has_organ(BP_HEAD)
		if(slot_glasses)
			return has_organ(BP_HEAD)
		if(slot_gloves)
			return has_organ(BP_L_HAND) || has_organ(BP_R_HAND)
		if(slot_head)
			return has_organ(BP_HEAD)
		if(slot_shoes)
			return has_organ(BP_L_FOOT) || has_organ(BP_R_FOOT)
		if(slot_wear_suit)
			return has_organ(BP_CHEST)
		if(slot_w_uniform)
			return has_organ(BP_CHEST)
		if(slot_l_store)
			return has_organ(BP_CHEST)
		if(slot_r_store)
			return has_organ(BP_CHEST)
		if(slot_s_store)
			return has_organ(BP_CHEST)
		if(slot_in_backpack)
			return 1
		if(slot_in_belt)
			return 1
		if(slot_tie)
			return 1

/mob/living/carbon/human/u_equip(obj/W as obj)
	if(!W)	return 0

	if (W == wear_suit)
		if(s_store)
			drop_from_inventory(s_store)
		wear_suit = null
		update_inv_wear_suit()
	else if (W == w_uniform)
		if (r_store)
			drop_from_inventory(r_store)
		if (l_store)
			drop_from_inventory(l_store)
		if (wear_id)
			drop_from_inventory(wear_id)
		if (belt)
			drop_from_inventory(belt)
		w_uniform = null
		update_inv_w_uniform()
	else if (W == gloves)
		gloves = null
		update_inv_gloves()
	else if (W == glasses)
		glasses = null
		update_inv_glasses()
	else if (W == head)
		head = null
		if(istype(W, /obj/item))
			var/obj/item/I = W
			if(I.flags_inv & (HIDEMASK|BLOCKHAIR|BLOCKHEADHAIR))
				update_hair(0)	//rebuild hair
				update_inv_ears(0)
				update_inv_wear_mask(0)
		if(src)
			var/obj/item/clothing/mask/wear_mask = src.get_equipped_item(slot_wear_mask)
			if(!(wear_mask && (wear_mask.item_flags & ITEM_FLAG_AIRTIGHT)))
				set_internals(null)
		update_inv_head()
	else if (W == l_ear)
		l_ear = null
		if(r_ear == W) //check for items that get equipped to both ear slots
			r_ear = null
		update_inv_ears()
	else if (W == r_ear)
		r_ear = null
		if(l_ear == W)
			l_ear = null
		update_inv_ears()
	else if (W == shoes)
		shoes = null
		update_inv_shoes()
	else if (W == belt)
		belt = null
		update_inv_belt()
	else if (W == wear_mask)
		wear_mask = null
		if(istype(W, /obj/item))
			var/obj/item/I = W
			if(I.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR))
				update_hair(0)	//rebuild hair
				update_inv_ears(0)
		var/obj/item/clothing/mask/head = src.get_equipped_item(slot_head)
		if(!(head && (head.item_flags & ITEM_FLAG_AIRTIGHT)))
			set_internals(null)
		update_inv_wear_mask()
	else if (W == wear_id)
		wear_id = null
		update_inv_wear_id()
	else if (W == r_store)
		r_store = null
		update_inv_pockets()
	else if (W == l_store)
		l_store = null
		update_inv_pockets()
	else if (W == s_store)
		s_store = null
		update_inv_s_store()
	else if (W == back)
		back = null
		update_inv_back()
	else if (W == handcuffed)
		handcuffed = null
		if(buckled && buckled.buckle_require_restraints)
			buckled.unbuckle_mob()
		update_inv_handcuffed()
	else if (W == r_hand)
		r_hand = null
		if(l_hand)
			l_hand.update_twohanding()
			update_inv_l_hand()
		update_inv_r_hand()
	else if (W == l_hand)
		l_hand = null
		if(r_hand)
			r_hand.update_twohanding()
			update_inv_l_hand()
		update_inv_l_hand()
	else
		return 0

	if(istype(W, /obj/item/clothing) && !QDELETED(src))
		var/obj/item/clothing/C = W
		if(C.needs_vision_update())
			handle_vision() // taking off goggles or a welding mask changes sight now; not on the next Life() tick~
	update_action_buttons()
	return 1



//This is an UNSAFE proc. Use mob_can_equip() before calling this one! Or rather use equip_to_slot_if_possible() or advanced_equip_to_slot_if_possible()
//set redraw_mob to 0 if you don't wish the hud to be updated - if you're doing it manually in your own proc.
/mob/living/carbon/human/equip_to_slot(obj/item/W as obj, slot, redraw_mob = 1)

	if(!slot) return
	if(!istype(W)) return
	if(!has_organ_for_slot(slot)) return
	if(!species || !species.hud || !(slot in species.hud.equip_slots)) return
	W.forceMove(src)

	var/obj/item/old_item = get_equipped_item(slot)

	switch(slot)
		if(slot_back)
			src.back = W
			W.equipped(src, slot)
			update_inv_back(redraw_mob)
		if(slot_wear_mask)
			src.wear_mask = W
			if(wear_mask.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR))
				update_hair(redraw_mob)	//rebuild hair
				update_inv_ears(0)
			W.equipped(src, slot)
			update_inv_wear_mask(redraw_mob)
		if(slot_handcuffed)
			src.handcuffed = W
			drop_r_hand()
			drop_l_hand()
			stop_pulling()
			update_inv_handcuffed(redraw_mob)
		if(slot_l_hand)
			src.l_hand = W
			W.equipped(src, slot)
			W.screen_loc = ui_lhand
			update_inv_l_hand(redraw_mob)
			if(hand)
				W.on_active_hand(src)
		if(slot_r_hand)
			src.r_hand = W
			W.equipped(src, slot)
			W.screen_loc = ui_rhand
			update_inv_r_hand(redraw_mob)
			if(!hand)
				W.on_active_hand(src)
		if(slot_belt)
			src.belt = W
			W.equipped(src, slot)
			update_inv_belt(redraw_mob)
		if(slot_wear_id)
			src.wear_id = W
			W.equipped(src, slot)
			update_inv_wear_id(redraw_mob)
		if(slot_l_ear)
			src.l_ear = W
			if(l_ear.slot_flags & SLOT_TWOEARS)
				src.r_ear = W
			W.equipped(src, slot)
			update_inv_ears(redraw_mob)
		if(slot_r_ear)
			src.r_ear = W
			if(r_ear.slot_flags & SLOT_TWOEARS)
				src.l_ear = W
			W.equipped(src, slot)
			update_inv_ears(redraw_mob)
		if(slot_glasses)
			src.glasses = W
			W.equipped(src, slot)
			update_inv_glasses(redraw_mob)
		if(slot_gloves)
			src.gloves = W
			W.equipped(src, slot)
			update_inv_gloves(redraw_mob)
		if(slot_head)
			src.head = W
			if(head.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR|HIDEMASK))
				update_hair(redraw_mob)	//rebuild hair
				update_inv_ears(0)
				update_inv_wear_mask(0)
			if(istype(W,/obj/item/clothing/head/kitty))
				W.update_icon(src)
			W.equipped(src, slot)
			update_inv_head(redraw_mob)
		if(slot_shoes)
			src.shoes = W
			W.equipped(src, slot)
			update_inv_shoes(redraw_mob)
		if(slot_wear_suit)
			src.wear_suit = W
			if(wear_suit.flags_inv & HIDESHOES)
				update_inv_shoes(0)
			if(wear_suit.flags_inv & HIDEGLOVES)
				update_inv_gloves(0)
			if(wear_suit.flags_inv & HIDEJUMPSUIT)
				update_inv_w_uniform(0)
			W.equipped(src, slot)
			update_inv_wear_suit(redraw_mob)
		if(slot_w_uniform)
			src.w_uniform = W
			if(w_uniform.flags_inv & HIDESHOES)
				update_inv_shoes(0)
			W.equipped(src, slot)
			update_inv_w_uniform(redraw_mob)
		if(slot_l_store)
			src.l_store = W
			W.equipped(src, slot)
			update_inv_pockets(redraw_mob)
		if(slot_r_store)
			src.r_store = W
			W.equipped(src, slot)
			update_inv_pockets(redraw_mob)
		if(slot_s_store)
			src.s_store = W
			W.equipped(src, slot)
			update_inv_s_store(redraw_mob)
		if(slot_in_backpack)
			if(src.get_active_hand() == W)
				src.remove_from_mob(W)
			W.forceMove(src.back)
		if(slot_in_belt)
			if(src.get_active_hand() == W)
				src.remove_from_mob(W)
			W.forceMove(src.belt)
		if(slot_tie)
			var/obj/item/clothing/under/uniform = src.w_uniform
			if(uniform)
				uniform.attackby(W,src)
		else
			to_chat(src, SPAN_DANGER("You are trying to eqip this item to an unsupported inventory slot. If possible, please write a ticket with steps to reproduce. Slot was: [slot]"))
			return

	if((W == src.l_hand) && (slot != slot_l_hand))
		src.l_hand = null
		update_inv_l_hand() //So items actually disappear from hands.
		if(r_hand)
			r_hand.update_twohanding()
	else if((W == src.r_hand) && (slot != slot_r_hand))
		src.r_hand = null
		update_inv_r_hand()
		if(l_hand)
			l_hand.update_twohanding()

	W.hud_layerise()
	for(var/s in species.hud.gear)
		var/list/gear = species.hud.gear[s]
		if(gear["slot"] == slot)
			W.screen_loc = gear["loc"]
	if(W.action_button_name)
		handle_actions() // grants the item's action button now; Life() would only do it on its next tick~
		update_action_buttons()

	// if we replaced an item, delete the old item. do this at the end to make the replacement seamless
	if(old_item)
		qdel(old_item)

	return 1

//Checks if a given slot can be accessed at this time, either to equip or unequip I
/mob/living/carbon/human/slot_is_accessible(slot, obj/item/I, mob/user=null)
	var/obj/item/covering = null
	var/check_flags = 0

	switch(slot)
		if(slot_wear_mask)
			covering = src.head
			check_flags = FACE
		if(slot_glasses)
			covering = src.head
			check_flags = EYES
		if(slot_gloves, slot_w_uniform)
			covering = src.wear_suit

	if(covering && (covering.body_parts_covered & (I.body_parts_covered|check_flags)))
		to_chat(user, SPAN_WARNING("\The [covering] is in the way."))
		return 0
	return 1

/mob/living/carbon/human/get_equipped_item(slot)
	switch(slot)
		if(slot_handcuffed) return handcuffed
		if(slot_l_store)    return l_store
		if(slot_r_store)    return r_store
		if(slot_wear_id)    return wear_id
		if(slot_glasses)    return glasses
		if(slot_gloves)     return gloves
		if(slot_head)       return head
		if(slot_shoes)      return shoes
		if(slot_belt)       return belt
		if(slot_wear_suit)  return wear_suit
		if(slot_w_uniform)  return w_uniform
		if(slot_s_store)    return s_store
		if(slot_l_ear)      return l_ear
		if(slot_r_ear)      return r_ear
	return ..()

/mob/living/carbon/human/get_slot_by_item(obj/item/looking_for)
	if(looking_for == handcuffed)
		return slot_handcuffed
	if(looking_for == l_store)
		return slot_l_store
	if(looking_for == r_store)
		return slot_r_store
	if(looking_for == wear_id)
		return slot_wear_id
	if(looking_for == glasses)
		return slot_glasses
	if(looking_for == gloves)
		return slot_gloves
	if(looking_for == head)
		return slot_head
	if(looking_for == shoes)
		return slot_shoes
	if(looking_for == belt)
		return slot_belt
	if(looking_for == wear_suit)
		return slot_wear_suit
	if(looking_for == w_uniform)
		return slot_w_uniform
	if(looking_for == s_store)
		return slot_s_store
	if(looking_for == l_ear)
		return slot_l_ear
	if(looking_for == r_ear)
		return slot_r_ear
	return ..()

/mob/living/carbon/human/get_equipped_items(include_carried = 0)
	. = ..()
	if(belt)      . += belt
	if(l_ear)     . += l_ear
	if(r_ear)     . += r_ear
	if(glasses)   . += glasses
	if(gloves)    . += gloves
	if(head)      . += head
	if(shoes)     . += shoes
	if(wear_id)   . += wear_id
	if(wear_suit) . += wear_suit
	if(w_uniform) . += w_uniform

	if(include_carried)
		if(l_store)    . += l_store
		if(r_store)    . += r_store
		if(handcuffed) . += handcuffed
		if(s_store)    . += s_store

//Same as get_covering_equipped_items, but using target zone instead of bodyparts flags
/mob/living/carbon/human/proc/get_covering_equipped_item_by_zone(zone)
	var/obj/item/organ/external/O = get_organ(zone)
	if(O)
		return get_covering_equipped_item(O.body_part)

