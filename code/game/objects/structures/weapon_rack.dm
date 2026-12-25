/obj/structure/weapon_rack
	name = "weapon rack"
	desc = "A sturdy rack for storing and recharging security weapons."
	icon = 'icons/obj/objects.dmi'
	icon_state = "gunrack"
	anchored = TRUE
	density = TRUE
	req_access = list(ACCESS_ARMORY)
	var/max_slots = 4
	var/amount = 4
	var/contained_weapon = /obj/item/gun/energy/taser
	var/contained_weapon_name = "taser gun"
	var/recharges_contents = FALSE
	var/charge_per_tick = 25
	var/hacked = FALSE
	var/panel_open = FALSE

/obj/structure/weapon_rack/Initialize()
	. = ..()
	if(recharges_contents)
		START_PROCESSING(SSobj, src)
	update_icon()

/obj/structure/weapon_rack/Destroy()
	if(recharges_contents)
		STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/weapon_rack/proc/valid_item(obj/item/I)
	return istype(I, contained_weapon)

/obj/structure/weapon_rack/examine(mob/user, distance)
	. = ..()
	if(distance > 2)
		return
	var/plural = amount == 1 ? "" : "s"
	. += SPAN_NOTICE("It holds [amount] [contained_weapon_name][plural] (max [max_slots]).")
	if(recharges_contents)
		. += SPAN_NOTICE("It is [hacked ? "bypassing" : "using"] its charging cradle.")

/obj/structure/weapon_rack/on_update_icon()
	cut_overlays()
	var/slot = 0
	for(var/obj/item/gun/G in contents)
		if(!valid_item(G))
			continue
		if(G.icon && G.icon_state)
			var/image/I = image(G.icon, G.icon_state)
			I.pixel_x = (slot - 1) * 5
			I.pixel_y = 2
			I.layer = ABOVE_OBJ_LAYER
			add_overlay(I)
		slot++
		if(slot >= max_slots)
			break

/obj/structure/weapon_rack/attackby(obj/item/W, mob/user)
	if(isScrewdriver(W))
		panel_open = !panel_open
		to_chat(user, SPAN_NOTICE("You [panel_open ? "open" : "close"] the maintenance panel of \the [src]."))
		return TRUE
	if(panel_open && isMultitool(W))
		hacked = !hacked
		to_chat(user, SPAN_NOTICE("You [hacked ? "bypass" : "restore"] the access lock of \the [src]."))
		return TRUE
	if(!istype(W, /obj/item/gun) || !valid_item(W))
		return ..()
	if(amount >= max_slots)
		to_chat(user, SPAN_WARNING("\The [src] is full."))
		return TRUE
	if(!user.unEquip(W, src))
		return TRUE
	amount = min(amount + 1, max_slots)
	user.visible_message(
		SPAN_NOTICE("[user] places \the [W] into \the [src]."),
		SPAN_NOTICE("You place \the [W] into \the [src]."))
	update_icon()
	return TRUE

/obj/structure/weapon_rack/attack_hand(mob/user)
	if(!ishuman(user) && !issilicon(user))
		return
	if(!hacked && length(req_access) && !allowed(user))
		to_chat(user, SPAN_WARNING("Access denied."))
		return
	var/obj/item/gun/G = null
	for(var/obj/item/gun/C in contents)
		if(valid_item(C))
			G = C
			break
	if(!G && amount > 0)
		G = new contained_weapon(loc)
	if(!G)
		to_chat(user, SPAN_NOTICE("\The [src] is empty."))
		return
	amount = max(0, amount - 1)
	if(!user.put_in_active_hand(G))
		G.dropInto(user.loc)
	add_fingerprint(user)
	user.visible_message(
		SPAN_NOTICE("[user] takes \a [G] from \the [src]."),
		SPAN_NOTICE("You take \the [G] out of \the [src]."))
	update_icon()

/obj/structure/weapon_rack/Process()
	if(!recharges_contents)
		return
	for(var/obj/item/gun/energy/E in contents)
		if(!valid_item(E) || !E.power_supply)
			continue
		if(E.power_supply.charge >= E.power_supply.maxcharge)
			continue
		E.power_supply.give(charge_per_tick)
		E.update_icon()

/obj/structure/weapon_rack/emag_act(remaining_charges, mob/user, emag_source)
	if(hacked)
		return FALSE
	hacked = TRUE
	if(user)
		to_chat(user, SPAN_NOTICE("You bypass the access lock on \the [src]."))
	return TRUE

/obj/structure/weapon_rack/taser
	name = "taser rack"
	desc = "A storage rack that fits 4 taser guns."
	contained_weapon = /obj/item/gun/energy/taser
	contained_weapon_name = "taser gun"
	req_access = list(ACCESS_SECURITY)
	max_slots = 4
	amount = 4

/obj/structure/weapon_rack/recharger
	name = "security weapon recharger rack"
	desc = "A weapon rack that recharges up to 3 security energy weapons."
	contained_weapon = /obj/item/gun/energy/taser
	contained_weapon_name = "security weapon"
	req_access = list(ACCESS_SECURITY)
	max_slots = 3
	amount = 3
	recharges_contents = TRUE

/obj/structure/weapon_rack/recharger/valid_item(obj/item/I)
	return istype(I, /obj/item/gun/energy)

/obj/structure/weapon_rack/laser
	name = "laser rack"
	desc = "A storage rack that fits 4 laser guns."
	contained_weapon = /obj/item/gun/energy/laser
	contained_weapon_name = "laser gun"
	req_access = list(ACCESS_ARMORY)
	max_slots = 4
	amount = 4

/obj/structure/weapon_rack/laser/recharger
	name = "laser recharger rack"
	desc = "A weapon rack that recharges up to 3 laser guns."
	max_slots = 3
	amount = 3
	recharges_contents = TRUE

/obj/structure/weapon_rack/shotgun
	name = "shotgun rack"
	desc = "A rack for holding 3 riot shotguns."
	contained_weapon = /obj/item/gun/projectile/shotgun/pump/combat
	contained_weapon_name = "riot shotgun"
	req_access = list(ACCESS_ARMORY)
	max_slots = 3
	amount = 3
