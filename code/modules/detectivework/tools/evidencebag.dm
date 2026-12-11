//CONTAINS: Evidence bags and fingerprint cards

/obj/item/evidencebag
	name = "evidence bag"
	desc = "An empty evidence bag."
	icon = 'icons/obj/storage.dmi'
	icon_state = "evidenceobj"
	item_state = ""
	w_class = ITEM_SIZE_SMALL
	var/obj/item/stored_item = null

/obj/item/evidencebag/MouseDrop(obj/item/I)
	if(!ishuman(usr) || !istype(I))
		return
	var/mob/living/carbon/human/user = usr
	if(user.l_hand != src && user.r_hand != src)
		return // the bag has to be held~
	if(!can_bag(I, user))
		return

	// take the item out the way its holder expects; a storage refreshes its slots and the mob its hands~
	if(istype(I.loc, /obj/item/storage))
		var/obj/item/storage/S = I.loc
		if(!S.remove_from_storage(I, src))
			return
	else if(I.loc == user)
		if(!user.unEquip(I, src))
			return

	user.visible_message("[user] puts [I] into [src]", "You put [I] inside [src].",	"You hear a rustle as someone puts something into a plastic bag.")
	if(!user.skill_check(SKILL_FORENSICS, SKILL_BASIC))
		I.add_fingerprint(user)
	insert(I)
	SEND_SIGNAL(user, COMSIG_BAGGED_EVIDENCE, src, I)

/// TRUE if the user can bag the item where it is now; every check runs before the item is moved so nothing is lost~
/obj/item/evidencebag/proc/can_bag(obj/item/I, mob/living/carbon/human/user)
	if(I.anchored)
		return FALSE
	if(isturf(I.loc))
		if(!user.Adjacent(I))
			return FALSE
	else if(istype(I.loc, /obj/item/storage))
		var/depth = I.storage_depth(user)
		if(depth == -1 || depth > 1)
			return FALSE // too deep inside other storage to reach~
	else if(I.loc != user)
		return FALSE
	if(istype(I, /obj/item/evidencebag))
		to_chat(user, SPAN_NOTICE("You find putting an evidence bag in another evidence bag to be slightly absurd."))
		return FALSE
	if(I.w_class > ITEM_SIZE_NORMAL)
		to_chat(user, SPAN_NOTICE("[I] won't fit in [src]."))
		return FALSE
	if(stored_item)
		to_chat(user, SPAN_NOTICE("[src] already has something inside it."))
		return FALSE
	return TRUE

/// puts the item in the bag; the one place stored_item is set~
/obj/item/evidencebag/proc/insert(obj/item/I)
	I.forceMove(src)
	stored_item = I
	w_class = I.w_class
	update_icon()

/obj/item/evidencebag/Exited(atom/movable/AM, atom/new_loc)
	. = ..()
	if(AM == stored_item) // the item left by any means; a hand or a microscope~
		stored_item = null
		w_class = initial(w_class)
		update_icon()

/obj/item/evidencebag/on_update_icon()
	underlays.Cut()
	if(stored_item)
		icon_state = "evidence"
		desc = "\A [name] containing \a [stored_item]." // sample bags keep their own name~
		var/mutable_appearance/MA = new(stored_item)
		MA.pixel_x = 0
		MA.pixel_y = 0
		MA.pixel_z = 0
		var/image/I = new
		I.appearance = MA
		I.plane = FLOAT_PLANE
		I.layer = FLOAT_LAYER
		underlays += I
	else
		icon_state = "evidenceobj"
		desc = initial(desc)

/obj/item/evidencebag/attack_self(mob/user)
	if(stored_item)
		user.visible_message("[user] takes [stored_item] out of [src]", "You take [stored_item] out of [src].",\
		"You hear someone rustle around in a plastic bag, and remove something.")

		user.put_in_hands(stored_item) // Exited() empties the bag~
	else
		to_chat(user, "[src] is empty.")
		update_icon()

/obj/item/evidencebag/sample
	name = "sample bag"
	desc = "A bag for holding research samples."

/obj/item/evidencebag/examine(mob/user)
	. = ..()
	if (stored_item)
		user.examinate(stored_item)
