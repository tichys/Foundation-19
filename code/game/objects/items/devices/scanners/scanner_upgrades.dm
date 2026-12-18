/obj/item/device/scanner_upgrade
	name = "scanner upgrade"
	desc = "A small module that can be fitted to a handheld scanner."
	icon = 'icons/obj/device.dmi'
	icon_state = "modkit"
	w_class = ITEM_SIZE_TINY

/obj/item/device/scanner_upgrade/proc/apply_to(obj/item/device/scanner/scanner, mob/user)
	return FALSE

/obj/item/device/scanner_upgrade/range
	name = "scanner range upgrade"
	desc = "A small rangefinder module that lets a gas analyzer scan targets from several tiles away."

/obj/item/device/scanner_upgrade/range/apply_to(obj/item/device/scanner/scanner, mob/user)
	if(!istype(scanner, /obj/item/device/scanner/gas))
		to_chat(user, SPAN_WARNING("\The [src] cannot be fitted to \the [scanner]."))
		return FALSE
	if(scanner.scan_range >= 3)
		to_chat(user, SPAN_WARNING("\The [scanner] already has a range upgrade."))
		return FALSE
	scanner.scan_range = 3
	to_chat(user, SPAN_NOTICE("You fit \the [src] to \the [scanner]."))
	qdel(src)
	return TRUE
