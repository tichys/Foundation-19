/obj/item/paper_bin
	name = "paper bin"
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper_bin1"
	item_state = "sheet-metal"
	randpixel = 0
	throwforce = 1
	w_class = ITEM_SIZE_NORMAL
	throw_speed = 3
	throw_range = 7
	layer = BELOW_OBJ_LAYER
	var/amount = 30					//How much paper is in the bin.
	var/list/papers = new/list()	//List of papers put in the bin for reference.
	///The pen stored in the bin, if any. Drawn as an overlay on top of it.
	var/obj/item/pen/bin_pen

/obj/item/paper_bin/Initialize(mapload)
	. = ..()
	if(mapload)
		var/obj/item/pen/pen = locate(/obj/item/pen) in loc //map making compatibility
		if(pen)
			pen.forceMove(src)
			bin_pen = pen
	update_icon()

/obj/item/paper_bin/Destroy()
	QDEL_NULL(bin_pen)
	return ..()

/obj/item/paper_bin/Exited(atom/movable/gone, atom/new_loc)
	. = ..()
	if(gone == bin_pen)
		bin_pen = null
		update_icon()

/obj/item/paper_bin/MouseDrop(mob/user as mob)
	if((user == usr && (!( usr.restrained() ) && (!( usr.stat ) && (list_find(usr.contents, src) || in_range(src, usr))))))
		if(!istype(usr, /mob/living/carbon/slime) && !istype(usr, /mob/living/simple_animal))
			if( !usr.get_active_hand() )		//if active hand is empty
				var/mob/living/carbon/human/H = user
				var/obj/item/organ/external/temp = H.organs_by_name[BP_R_HAND]

				if (H.hand)
					temp = H.organs_by_name[BP_L_HAND]
				if(temp && !temp.is_usable())
					to_chat(user, SPAN_NOTICE("You try to move your [temp.name], but cannot!"))
					return

				to_chat(user, SPAN_NOTICE("You pick up \the [src]."))
				user.put_in_hands(src)

	return

/obj/item/paper_bin/attack_hand(mob/user as mob)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		var/obj/item/organ/external/temp = H.organs_by_name[BP_R_HAND]
		if (H.hand)
			temp = H.organs_by_name[BP_L_HAND]
		if(temp && !temp.is_usable())
			to_chat(user, SPAN_NOTICE("You try to move your [temp.name], but cannot!"))
			return
	if(bin_pen) //The pen sits on top, so it comes out before any paper.
		var/obj/item/pen/pen = bin_pen
		pen.add_fingerprint(user)
		pen.forceMove(user.loc) //Exited() clears bin_pen and updates the icon
		user.put_in_hands(pen)
		to_chat(user, SPAN_NOTICE("You take \the [pen] out of \the [src]."))
		add_fingerprint(user)
		return
	var/response = ""
	if(!papers.len > 0)
		response = alert(user, "Do you take regular paper, or Carbon copy paper?", "Paper type request", "Regular", "Carbon-Copy", "Cancel")
		if (response != "Regular" && response != "Carbon-Copy")
			add_fingerprint(user)
			return
	if(amount >= 1)
		amount--
		if(!amount)
			update_icon()

		var/obj/item/paper/P
		if(papers.len > 0)	//If there's any custom paper on the stack, use that instead of creating a new paper.
			P = papers[papers.len]
			papers.Remove(P)
		else
			if(response == "Regular")
				P = new /obj/item/paper
			else if (response == "Carbon-Copy")
				P = new /obj/item/paper/carbon
		user.put_in_hands(P)
		to_chat(user, SPAN_NOTICE("You take \the [P] out of \the [src]."))
	else
		to_chat(user, SPAN_NOTICE("[src] is empty!"))

	add_fingerprint(user)
	return


/obj/item/paper_bin/attackby(obj/item/i as obj, mob/user as mob)
	if(istype(i, /obj/item/paper))
		if(!user.unEquip(i, src))
			return
		to_chat(user, SPAN_NOTICE("You put \the [i] in \the [src]."))
		papers.Add(i)
		update_icon()
		amount++
	else if(istype(i, /obj/item/pen) && !bin_pen)
		if(!user.unEquip(i, src))
			return
		to_chat(user, SPAN_NOTICE("You put \the [i] in \the [src]."))
		bin_pen = i
		update_icon()
	else if(istype(i, /obj/item/paper_bundle))
		to_chat(user, SPAN_NOTICE("You loosen \the [i] and add its papers into \the [src]."))
		var/was_there_a_photo = 0
		for(var/obj/item/bundleitem in i) //loop through items in bundle
			if(istype(bundleitem, /obj/item/paper)) //if item is paper, add into the bin
				papers.Add(bundleitem)
				update_icon()
				amount++
			else if(istype(bundleitem, /obj/item/photo)) //if item is photo, drop it on the ground
				was_there_a_photo = 1
				bundleitem.dropInto(user.loc)
				bundleitem.reset_plane_and_layer()
		qdel(i)
		if(was_there_a_photo)
			to_chat(user, SPAN_NOTICE("The photo cannot go into \the [src]."))


/obj/item/paper_bin/examine(mob/user, distance)
	. = ..()
	if(distance <= 1)
		if(amount)
			to_chat(user, SPAN_NOTICE("There " + (bin_pen ? "is \a [bin_pen] and " + (amount > 1 ? "there are [amount] papers" : "there is one paper") : (amount > 1 ? "are [amount] papers" : "is one paper")) + " in the bin."))
		else
			to_chat(user, SPAN_NOTICE("There are no papers in the bin."))


/obj/item/paper_bin/on_update_icon()
	cut_overlays()
	if(amount < 1)
		icon_state = "paper_bin0"
	else
		icon_state = "paper_bin1"
	if(bin_pen)
		add_overlay(mutable_appearance(bin_pen.icon, bin_pen.icon_state))
