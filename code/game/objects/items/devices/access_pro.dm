/obj/item/device/access_pro
	name = "Access Pro"
	desc = "A device that can reprogram electronic access requirements. Swipe an ID card on it to copy its access codes, then use it on a door."
	icon = 'icons/obj/device.dmi'
	icon_state = "modkit"
	w_class = ITEM_SIZE_SMALL
	req_access = list(ACCESS_CHANGE_IDS)
	var/list/selected_accesses = list()

/obj/item/device/access_pro/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("It currently holds [length(selected_accesses)] access code(s).")

/obj/item/device/access_pro/attack_self(mob/user)
	selected_accesses = list()
	to_chat(user, SPAN_NOTICE("You clear the access codes loaded in \the [src]."))

/obj/item/device/access_pro/attackby(obj/item/C, mob/user)
	if(istype(C, /obj/item/card/id))
		if(!allowed(user))
			playsound(src, 'sounds/machines/chime.ogg', 25, 1)
			to_chat(user, SPAN_WARNING("Your ID fails \the [src]'s check!"))
			return 1
		var/obj/item/card/id/ID = C
		selected_accesses = ID.access.Copy()
		playsound(src, 'sounds/machines/chime.ogg', 35, 1)
		to_chat(user, SPAN_NOTICE("You copy [length(selected_accesses)] access code(s) from \the [ID] into \the [src]."))
		return 1
	return ..()

/obj/item/device/access_pro/afterattack(atom/target, mob/user, proximity)
	if(!proximity)
		return ..()
	if(!istype(target, /obj/machinery/door))
		playsound(src, 'sounds/machines/chime.ogg', 25, 1)
		to_chat(user, SPAN_NOTICE("\The [src] can't reprogram this."))
		return
	if(!allowed(user))
		playsound(src, 'sounds/machines/chime.ogg', 25, 1)
		to_chat(user, SPAN_WARNING("Your ID fails \the [src]'s check!"))
		return
	if(!length(selected_accesses))
		playsound(src, 'sounds/machines/chime.ogg', 25, 1)
		to_chat(user, SPAN_NOTICE("You need to copy an ID's access codes into \the [src] first."))
		return
	var/obj/machinery/door/D = target
	user.visible_message(SPAN_NOTICE("\The [user] begins reprogramming \the [D]'s access requirements with \the [src]."),
		SPAN_NOTICE("You begin reprogramming \the [D]'s access requirements..."))
	if(!do_after(user, 5 SECONDS, D, bonus_percentage = 25))
		return
	if(!user.Adjacent(D))
		return
	D.req_access = selected_accesses.Copy()
	playsound(src, 'sounds/machines/chime.ogg', 50, 1)
	user.visible_message(SPAN_NOTICE("\The [user] reprograms \the [D]'s access requirements."),
		SPAN_NOTICE("You reprogram \the [D]'s access requirements to: [jointext(selected_accesses, ", ") ? jointext(selected_accesses, ", ") : "none"]."))
	log_game("[key_name(user)] reprogrammed access on [D] ([D.type]) at [D.x],[D.y],[D.z] to: [jointext(selected_accesses, ", ")]")
