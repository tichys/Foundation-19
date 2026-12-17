/obj/item/implantcase
	name = "glass case"
	desc = "A case containing an implant."
	icon = 'icons/obj/items.dmi'
	icon_state = "implantcase-0"
	item_state = "implantcase"
	throw_speed = 1
	throw_range = 5
	w_class = ITEM_SIZE_TINY
	var/obj/item/implant/imp = null

/obj/item/implantcase/New()
	if(ispath(imp))
		imp = new imp(src)
		update_desc()
	..()
	update_icon()

/obj/item/implantcase/update_desc()
	. = ..()
	if (imp)
		desc = "A case containing \a [imp]."
		origin_tech = imp.origin_tech
	else
		desc = "A case for implants."
		origin_tech.Cut()

/obj/item/implantcase/on_update_icon()
	if (imp)
		icon_state = "implantcase-[imp.implant_color]"
	else
		icon_state = "implantcase-0"
	return

/obj/item/implantcase/attackby(obj/item/I, mob/user)
	if (istype(I, /obj/item/pen))
		var/label = input(user, "What would you like the label to be?", src.name, null)
		// input() sleeps; check the pen and the case are still in reach~
		if(user.get_active_hand() != I)
			return TRUE
		if(!in_range(src, user) && loc != user)
			return TRUE
		label = sanitizeSafe(label, MAX_NAME_LEN)
		if(label)
			SetName("glass case - '[label]'")
			desc = "A case containing \a [label] implant."
		else
			SetName(initial(name))
			desc = "A case containing an implant."
	else if(istype(I, /obj/item/reagent_containers/syringe))
		if(istype(imp,/obj/item/implant/chem))
			imp.attackby(I, user)
	else if (istype(I, /obj/item/implanter))
		var/obj/item/implanter/implanter = I
		if(implanter.imp && !imp && !implanter.imp.implanted)
			implanter.imp.forceMove(src)
			imp = implanter.imp
			implanter.imp = null
		else if(imp && !implanter.imp)
			imp.forceMove(implanter)
			implanter.imp = imp
			imp = null
		update_desc()
		update_icon()
		implanter.update_icon()
	else if (istype(I, /obj/item/implant) && user.unEquip(I, src))
		to_chat(user, SPAN_NOTICE("You slide \the [I] into \the [src]."))
		imp = I
		update_desc()
		update_icon()
	else
		return ..()
