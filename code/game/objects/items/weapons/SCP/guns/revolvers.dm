/obj/item/gun/projectile/scp/revolver
	abstract_type = /obj/item/gun/projectile/scp/revolver
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2)
	fire_delay = 4 //Revolvers are naturally slower-firing
	mag_insert_sound = 'sounds/weapons/guns/interaction/rev_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/rev_magout.ogg'
	bulk = 3
	accuracy = 2
	accuracy_power = 8
	handle_casings = CYCLE_CASINGS
	load_method = SINGLE_CASING|SPEEDLOADER
	action_type = GUN_DOUBLE_ACTION
	bolt_back_sound = 'sounds/weapons/guns/revolvers/revolver_open1.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/revolvers/revolver_close1.ogg'
	trigger_click_sound = 'sounds/weapons/guns/revolvers/revolver_click.ogg'
	has_bolt_icon = TRUE
	manual_action = TRUE //We cycle action before firing
	ejection_side = GUN_CASING_EJECTION_DOWN
	// what opens with a use in hand as named in its messages; the cylinder or a break-action's breech~
	var/cylinder_name = "cylinder"
	// how it opens in its messages; a cylinder swings out and a break-action breaks~
	var/open_verb = "swing"


/obj/item/gun/projectile/scp/revolver/Initialize()
	. = ..()
	// Every chamber has a slot in loaded, empty chambers are null
	loaded.len = max_shells

/// Empty the chamber instead of removing it, every chamber keeps its place in loaded
/obj/item/gun/projectile/scp/revolver/handle_atom_del(atom/A)
	var/index = loaded ? loaded.Find(A) : 0
	if(index)
		loaded[index] = null
	if(A == chambered)
		chambered = null

/obj/item/gun/projectile/scp/revolver/consume_next_projectile(mob/user)
	rotate_cylinder()
	chambered = loaded[max_shells]
	if(chambered)
		return chambered.expend(user, TRUE)

/obj/item/gun/projectile/scp/revolver/do_fire()
	..()
	chambered = null

/// We're treating cylinder in revolver as bolt, since it also opens and closes... Hacks!
/obj/item/gun/projectile/scp/revolver/attack_self(mob/user)
	if(world.time < last_bolt_cycle + 1 SECOND)
		return
	last_bolt_cycle = world.time
	if(!is_bolt_open)
		bolt_back(user, manual = TRUE)
		if(user)
			user.visible_message(
				SPAN_NOTICE("\The [user] [open_verb]s open the [cylinder_name] of \the [src]."),
				SPAN_NOTICE("You [open_verb] open the [cylinder_name] of \the [src]: [get_cylinder_text()]."),
				range = 3
			)
			balloon_alert(user, "[get_live_count()]/[max_shells] live")
	else
		bolt_forward(user, manual = TRUE)
		if(user)
			user.visible_message(
				SPAN_NOTICE("\The [user] snaps the [cylinder_name] of \the [src] shut."),
				SPAN_NOTICE("You snap the [cylinder_name] of \the [src] shut."),
				range = 3
			)
			balloon_alert(user, "[cylinder_name] closed")
	if(has_bolt_icon)
		update_icon()
	return TRUE

// the trigger does nothing with the cylinder swung out; say why rather than fall through to an empty click~
/obj/item/gun/projectile/scp/revolver/Fire(atom/target, mob/living/user, clickparams, pointblank = 0, reflex = 0, set_click_cooldown = TRUE, automatic)
	if(is_bolt_open)
		if(can_fire(user, target))
			balloon_alert(user, "[cylinder_name] open!")
		return
	return ..()

// names only the chamber that just clicked; a spun cylinder still tells you nothing about the next one~
/obj/item/gun/projectile/scp/revolver/empty_click_alert(mob/user)
	if(!user || world.time < last_empty_alert + 1 SECOND)
		return
	if(chambered && !chambered.is_spent) // a live round that didn't fire misfired; expend() already said so~
		return
	last_empty_alert = world.time
	balloon_alert(user, chambered ? "spent casing!" : "empty chamber!")

/obj/item/gun/projectile/scp/revolver/get_chamber_text()
	if(is_bolt_open)
		return "Its [cylinder_name] is open: [get_cylinder_text()]."
	return "Its [cylinder_name] is closed."

// what the chambers hold as one line; i.e; 4 live rounds and 1 spent casing and 1 empty chamber~
/obj/item/gun/projectile/scp/revolver/proc/get_cylinder_text()
	var/live = get_live_count()
	var/spent = get_ammo_count() - live
	var/empty = max_shells - get_ammo_count()
	var/list/parts = list()
	if(live)
		parts += "[live] live round\s"
	if(spent)
		parts += "[spent] spent casing\s"
	if(empty)
		parts += "[empty] empty chamber\s"
	return english_list(parts, nothing_text = "nothing")

/obj/item/gun/projectile/scp/revolver/bolt_back(mob/user, manual)
	is_bolt_open = TRUE
	if(manual && bolt_back_sound)
		playsound(src, bolt_back_sound, 70)


/obj/item/gun/projectile/scp/revolver/bolt_forward(mob/user, manual)
	if(manual && bolt_forward_sound)
		playsound(src, bolt_forward_sound, 70)
	is_bolt_open = FALSE

/obj/item/gun/projectile/scp/revolver/proc/rotate_cylinder()
	if(!length(loaded))
		return
	var/b = loaded[1]
	loaded.Cut(1,2)
	loaded.Insert(0, b)

/obj/item/gun/projectile/scp/revolver/proc/spin_cylinder()
	for(var/i in 1 to rand(0, max_shells*2))
		rotate_cylinder()

/obj/item/gun/projectile/scp/revolver/AltClick(mob/user)
	if(!CanPhysicallyInteract(user))
		return ..()
	rotate_cylinder()
	to_chat(user, SPAN_NOTICE("You rotate the cylinder counter-clockwise."))
	playsound(src, 'sounds/weapons/guns/revolvers/cylinder_click.ogg', 75)
	return TRUE

/obj/item/gun/projectile/scp/revolver/MiddleClick(mob/user)
	if(!CanPhysicallyInteract(user))
		return
	rotate_cylinder()
	to_chat(user, SPAN_NOTICE("You rotate the cylinder counter-clockwise."))
	playsound(src, 'sounds/weapons/guns/revolvers/cylinder_click.ogg', 75)
	return TRUE

/obj/item/gun/projectile/scp/revolver/handle_casing_insertion(obj/item/ammo_casing/C, mob/user)
	if(caliber != C.caliber)
		return
	if(!(load_method & SINGLE_CASING))
		return
	if(!is_bolt_open)
		balloon_alert(user, "open it first!")
		return
	for(var/i in 1 to loaded.len)
		var/obj/item/ammo_casing/bullet = loaded[i]
		if(bullet)
			continue
		if(!user.unEquip(C, src))
			return
		loaded[i] = C
		user.visible_message("[user] inserts \a [C] into [src].", SPAN_NOTICE("You insert \a [C] into [src]."))
		playsound(loc, load_sound, 50, 1)
		return
	balloon_alert(user, "full!")

/obj/item/gun/projectile/scp/revolver/handle_speedloader_reload(obj/item/ammo_magazine/AM, mob/user)
	if(!is_bolt_open)
		balloon_alert(user, "open it first!")
		return
	var/count = 0
	for(var/i in 1 to loaded.len)
		var/obj/item/ammo_casing/C = loaded[i]
		if(C)
			continue
		if(!AM.get_stored_ammo_count())
			break
		AM.create_stored_ammo()
		C = AM.stored_ammo[1]
		if(C.caliber != caliber)
			to_chat(user, SPAN_WARNING("Calibers don't match!"))
			break
		loaded[i] = C
		C.forceMove(src)
		AM.stored_ammo -= C
		count++
	if(count)
		user.visible_message("[user] reloads [src].", SPAN_NOTICE("You load [count] round\s into [src]."))
		playsound(src.loc, mag_insert_sound, 80, 1)
		AM.update_icon()
		return
	if(AM.get_stored_ammo_count())
		balloon_alert(user, "full!")

/obj/item/gun/projectile/scp/revolver/unload_ammo(mob/user, allow_dump)
	if(!is_bolt_open)
		balloon_alert(user, "open it first!")
		return
	if(allow_dump && (load_method & SPEEDLOADER))
		var/count = 0
		for(var/i in 1 to loaded.len)
			var/obj/item/ammo_casing/C = loaded[i]
			if(!C)
				continue
			ejectCasing(FALSE, C)
			loaded[i] = null
			count++
		if(count)
			user.visible_message("[user] unloads [src].", SPAN_NOTICE("You unload [count] round\s from [src]."))
			update_icon()
			return
	for(var/i in 1 to loaded.len)
		var/obj/item/ammo_casing/C = loaded[i]
		if(!C)
			continue
		loaded[i] = null
		user.put_in_hands(C)
		user.visible_message("[user] removes \a [C] from [src].", SPAN_NOTICE("You remove \a [C] from [src]."))
		playsound(loc, load_sound, 50, 1)
		update_icon()
		return
	balloon_alert(user, "empty!")

/obj/item/gun/projectile/scp/revolver/handle_mousedrop_unload(obj/over_object)
	var/mob/living/carbon/human/user = usr
	if(!over_object || !ishuman(user))
		return
	if(loc != user)
		return
	if(user.incapacitated())
		return

	switch(over_object.name)
		if("r_hand", "l_hand")
			unload_ammo(user, allow_dump = TRUE)
		else
			return

	update_icon()
	return TRUE

/obj/item/gun/projectile/scp/revolver/proc/get_live_count()
	var/counter = 0
	for(var/i in 1 to loaded.len)
		var/obj/item/ammo_casing/C = loaded[i]
		if(C && !C.is_spent)
			counter++
	return counter

/obj/item/gun/projectile/scp/revolver/get_ammo_count()
	var/counter = 0
	for(var/i in 1 to loaded.len)
		var/obj/item/ammo_casing/C = loaded[i]
		if(C)
			counter++
	return counter

/obj/item/gun/projectile/scp/revolver/get_ammo_count_text()
	return "It has [get_ammo_count()] round\s remaining, of which [get_live_count()] are live."

/obj/item/gun/projectile/scp/revolver/verb/spin_cylinder_verb()
	set name = "Spin cylinder"
	set desc = "Fun when you're bored out of your skull."
	set category = "Object"
	set src in usr

	visible_message(SPAN_WARNING("\The [usr] spins the cylinder of \the [src]!"), \
	SPAN_NOTICE("You hear something metallic spin and click."))
	playsound(src.loc, 'sounds/weapons/revolver_spin.ogg', 100, 1)
	show_sound_effect(src.loc, src)
	spin_cylinder()

/obj/item/gun/projectile/scp/revolver/mk27
	name = "\improper MK27 Revolver"
	desc = "The SCPF Mk27 Revolver, reminiscent of the S&W Model 27. This weapon, patented and produced by the SCP Foundation is popular among high-ranking security officers. Uses .357 ammo."
	icon = 'icons/SCP/guns/pistols/sw27.dmi'
	icon_state = "s&w27"
	item_state = "revolver"
	caliber = ".357"
	max_shells = 6
	ammo_type = /obj/item/ammo_casing/pistol/a357

/obj/item/gun/projectile/scp/revolver/mk27/mk44
	name = "\improper S&W Model 29 Revolver"
	desc = "S&W Model 29, anniversary edition. Has engraving and golden leaf inlay. Uses .44 ammo."
	icon = 'icons/SCP/guns/pistols/sw29.dmi'
	icon_state = "s&w29"
	caliber = ".44"
	ammo_type = /obj/item/ammo_casing/pistol/a50

/obj/item/gun/projectile/scp/revolver/mateba
	name = "mateba"
	desc = "Standard issue Foundation revolver based on the Mateba Unica. Chambered in .44 Magnum"
	icon = 'icons/SCP/guns/pistols/mateba.dmi'
	icon_state = "mateba"
	item_state = "revolver"
	caliber = ".44"
	max_shells = 6
	fire_delay = 6
	ammo_type = /obj/item/ammo_casing/pistol/a50
	has_bolt_icon = FALSE //needs official redraw SCP TODO: no open-cylinder sprite

/obj/item/gun/projectile/scp/revolver/mateba/bigiron
	name = "Big Iron"
	desc = "A Mateba Unica chambered in .44 Magnum. Various engravings of fine art adorn the sides of the barrel. On the right side, an engraving reads 'I fought the law and the law won'. A Security Department logo is precisely cut into the grip, with an engraved label of 'Marty Robbins' below it."

/obj/item/gun/projectile/scp/revolver/rhino
	name = "rhino"
	desc = "Standard issue Foundation revolver based on the Chiappa Rhino. Chambered in .357 magnum"
	icon = 'icons/SCP/guns/pistols/rhino.dmi'
	icon_state = "rhino"
	item_state = "revolver"
	caliber = ".357"
	max_shells = 6
	fire_delay = 4
	ammo_type = /obj/item/ammo_casing/pistol/a357
	has_bolt_icon = FALSE //needs official redraw SCP TODO: no open-cylinder sprite
