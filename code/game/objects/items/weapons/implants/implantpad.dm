/obj/item/implantpad
	name = "implant pad"
	desc = "Used to reprogramm implants."
	icon = 'icons/obj/items.dmi'
	icon_state = "implantpad-0"
	item_state = "electronic"
	w_class = ITEM_SIZE_SMALL
	var/obj/item/implant/imp

/obj/item/implantpad/on_update_icon()
	if (imp)
		icon_state = "implantpad-1"
	else
		icon_state = "implantpad-0"

/obj/item/implantpad/attack_hand(mob/user)
	if ((imp && (user.l_hand == src || user.r_hand == src)))
		user.put_in_active_hand(imp)
		imp.add_fingerprint(user)
		add_fingerprint(user)

		imp = null
		update_icon()
	else
		return ..()

/obj/item/implantpad/attackby(obj/item/I, mob/user)
	..()
	if(istype(I, /obj/item/implantcase))
		var/obj/item/implantcase/case = I
		if(!imp && case.imp)
			case.imp.forceMove(src)
			imp = case.imp
			case.imp = null
		else if(imp && !case.imp)
			imp.forceMove(case)
			case.imp = imp
			imp = null
		case.update_icon()
	else if(istype(I, /obj/item/implanter))
		var/obj/item/implanter/implanter = I
		if(!imp && implanter.imp)
			implanter.imp.forceMove(src)
			imp = implanter.imp
			implanter.imp = null
		else if(imp && !implanter.imp)
			imp.forceMove(implanter)
			implanter.imp = imp
			imp = null
		implanter.update_icon()
	else if(istype(I, /obj/item/implant) && user.unEquip(I, src))
		imp = I
	update_icon()

/obj/item/implantpad/attack_self(mob/user)
	if (imp)
		imp.interact(user)
	else
		to_chat(user,SPAN_WARNING("There's no implant loaded in \the [src]."))
