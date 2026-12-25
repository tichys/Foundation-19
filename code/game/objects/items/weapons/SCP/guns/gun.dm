/*
	SCP guns: bolt cycling, chambering, cocking and ejected casings (ported from Foundation-19 PR #1167).
	Shot sounds come from the projectile, like every other gun. A gun only sets sil_sound for when it is silenced.
*/

/obj/item/gun/projectile/scp
	/// Bool for determining bolt state
	var/is_bolt_open = FALSE
	/// Bool for determining is gun cocked or not. If it isn't cocked and your gun is in single action, it won't fire after you click it.
	var/is_cocked = FALSE
	/// Single or double action, determines the need to cock gun before firing. Rifles and other auto are single-action, while most pistols are double.
	var/action_type = GUN_SINGLE_ACTION
	/// Side of ejection: left, right or down
	var/ejection_side = GUN_CASING_EJECTION_RIGHT
	var/bolt_back_sound = 'sounds/weapons/guns/interaction/reload_bolt_back.ogg'
	var/bolt_forward_sound = 'sounds/weapons/guns/interaction/reload_bolt_forward.ogg'
	var/trigger_click_sound = 'sounds/weapons/guns/trigger_click.ogg'
	var/trigger_empty_sound = 'sounds/weapons/guns/trigger_empty.ogg'
	/// Sound of gun when it's silenced
	var/sil_sound = 'sounds/weapons/guns/vector45/vector45_shoot_sil.ogg'
	/// Determines the need to draw and `update_icon()` of bolt after cycling
	var/has_bolt_icon = FALSE
	/// Determines the need for rendering stock. Won't render if null.
	var/stock_icon
	/// Determines the need for rendering front end, needed for when gun is too long. Won't render if null.
	var/foreend_icon
	/// Pixel_x offset of stock
	var/stock_offset = -4
	/// Pixel_x offset of foreend
	var/foreend_offset = 20
	/// Time of last bolt cycle, needed for manual bolt cycling cooldown
	var/last_bolt_cycle = 0
	/// Determines if bolt stays open on manual cycle if magazine is empty
	var/bolt_hold = FALSE
	/// Determines if bolt stays open on automatic cycle if magazine is empty
	var/bolt_hold_on_empty_mag = FALSE
	/// When you pull the trigger (i.e click someone), it releases bolt on first attempt if it's open without shooting the gun
	var/bolt_release_on_trigger_pull = FALSE
	/// Determines the need to cycle bolt manually after each shot (pump action shotgun)
	var/manual_action = FALSE
	// world.time of the last empty or unchambered balloon; stops automatic fire on an empty gun stacking them~
	var/tmp/last_empty_alert = 0
	fire_sound = null
	appearance_flags = KEEP_TOGETHER
	codex_special_info = "Use it in hand to work the bolt or pump, which ejects the chambered round and chambers the next one. \
		The first shot needs a round chambered, so work the bolt after loading a fresh magazine if the bolt is closed. \
		Drag it onto one of your hands to take the magazine out into that hand; if the hand is full, the magazine drops to the floor. \
		Revolvers and break-action shotguns open with a use in hand, and dragging them onto a hand empties every chamber."
	abstract_type = /obj/item/gun/projectile/scp
	item_icons = list(
		slot_l_hand_str = 'icons/SCP/guns/onmob/lefthand_guns.dmi',
		slot_r_hand_str = 'icons/SCP/guns/onmob/righthand_guns.dmi',
		)


/obj/item/gun/projectile/scp/MouseDrop(obj/over_object)
	handle_mousedrop_unload(over_object)

/obj/item/gun/projectile/scp/proc/handle_mousedrop_unload(obj/over_object)
	var/mob/living/carbon/human/user = usr
	if(!over_object || !ishuman(user))
		return
	if(loc != user)
		return
	if(user.incapacitated())
		return
	if(!ammo_magazine)
		return

	switch(over_object.name)
		if("r_hand")
			if(!user.put_in_r_hand(ammo_magazine))
				unload_ammo(user, allow_dump = TRUE)
				return
		if("l_hand")
			if(!user.put_in_l_hand(ammo_magazine))
				unload_ammo(user, allow_dump = TRUE)
				return
		else
			return

	user.visible_message("[user] removes [ammo_magazine] from [src].",
	SPAN_NOTICE("You remove [ammo_magazine] from [src]."))
	playsound(src.loc, mag_remove_sound, 80)
	ammo_magazine.update_icon()
	ammo_magazine = null
	update_icon()
	return TRUE

/// With a free hand the magazine goes to that hand. Dumping it (a full hand when drag-unloading) drops it at your feet.
/obj/item/gun/projectile/scp/unload_ammo(mob/user, allow_dump = TRUE)
	if(!ammo_magazine || !allow_dump || is_jammed)
		return ..()
	user.drop_from_inventory(ammo_magazine)
	user.visible_message("[user] ejects [ammo_magazine] from [src].", SPAN_NOTICE("You eject [ammo_magazine] from [src]."))
	playsound(src.loc, mag_remove_sound, 80, 1)
	ammo_magazine.update_icon()
	ammo_magazine = null
	update_icon()

/obj/item/gun/projectile/scp/proc/firemode_switch_action(mob/user)
	var/datum/firemode/new_mode = switch_firemodes(user)
	if(prob(20) && !user.skill_check(SKILL_WEAPONS, SKILL_BASIC))
		new_mode = switch_firemodes(user)
	if(new_mode)
		balloon_alert(user, "set to [new_mode.name]")

/obj/item/gun/projectile/scp/AltClick(mob/user)
	if(!CanPhysicallyInteract(user))
		return ..()
	firemode_switch_action(user)
	return TRUE

/obj/item/gun/projectile/scp/MiddleClick(mob/user)
	if(!CanPhysicallyInteract(user))
		return
	firemode_switch_action(user)
	return TRUE

/obj/item/gun/projectile/scp/attack_self(mob/user)
	if(world.time < last_bolt_cycle + 1 SECOND)
		return
	last_bolt_cycle = world.time
	if(!is_bolt_open)
		cycle_bolt(user, manual = TRUE)
	else
		bolt_forward(user, manual = TRUE)
	if(has_bolt_icon)
		update_icon()


/// Moving back backwards and forward, loading cartridge from magazine. Setting manual variable adds cycling sounds and delay between actions
/obj/item/gun/projectile/scp/proc/cycle_bolt(mob/user, manual)
	bolt_back(user, manual)

	if(check_magazine_empty() && ((ammo_magazine && bolt_hold_on_empty_mag) || (manual && bolt_hold)))
		return

	if(manual)
		sleep(5)
	bolt_forward(user, manual)

/obj/item/gun/projectile/scp/proc/bolt_back(mob/user, manual)
	is_bolt_open = TRUE
	if(manual && bolt_back_sound)
		playsound(src, bolt_back_sound, 70)
	if(chambered)
		ejectCasing(manual)
	is_cocked = TRUE


/obj/item/gun/projectile/scp/proc/bolt_forward(mob/user, manual)
	if(manual && bolt_forward_sound)
		playsound(src, bolt_forward_sound, 70)
	load_round_from_magazine(user)
	is_bolt_open = FALSE

/obj/item/gun/projectile/scp/proc/check_magazine_empty()
	if(length(loaded)) // FIXME switch to magazine/internal instead of loaded list
		return FALSE
	if(ammo_magazine && ammo_magazine.get_stored_ammo_count())
		return FALSE
	return TRUE

/obj/item/gun/projectile/scp/proc/load_round_from_magazine(mob/user)
	if(chambered)
		return
	if(length(loaded))
		chambered = loaded[1]
		loaded -= chambered
		return TRUE
	if(ammo_magazine && ammo_magazine.get_stored_ammo_count())
		if(prob(ammo_magazine.misfeed_chance))
			if(user)
				balloon_alert(user, "misfeed!")
			return
		ammo_magazine.create_stored_ammo()
		chambered = ammo_magazine.stored_ammo[length(ammo_magazine.stored_ammo)]
		ammo_magazine.stored_ammo -= chambered
		return TRUE

/// Rolls jam_chance as a shot is about to go off, like /obj/item/gun/projectile/consume_next_projectile() does. Returns TRUE if the gun is jammed.
/obj/item/gun/projectile/scp/proc/process_jam()
	if(!is_jammed && prob(jam_chance))
		src.visible_message(SPAN_DANGER("\The [src] jams!"))
		is_jammed = TRUE
		var/mob/user = loc
		if(istype(user))
			if(!prob(user.skill_fail_chance(SKILL_WEAPONS, 100, SKILL_MASTER)))
				balloon_alert(user, "jam cleared")
				is_jammed = FALSE
				playsound(src.loc, 'sounds/weapons/flipblade.ogg', 50, 1)
	return is_jammed


/obj/item/gun/projectile/scp/proc/can_fire(mob/user, atom/target)
	if(!user || !target)
		return FALSE
	if(target.z != user.z)
		return FALSE
	if(!waterproof && submerged())
		return FALSE
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		return FALSE
	if(world.time < next_fire_time)
		balloon_alert(user, "can't fire yet!")
		return FALSE
	return TRUE

// tells only the shooter why the trigger just clicked; a balloon over the gun that nobody else sees~
/obj/item/gun/projectile/scp/proc/empty_click_alert(mob/user)
	if(!user || world.time < last_empty_alert + 1 SECOND)
		return
	if(!is_jammed && !is_bolt_open && is_cocked && chambered && !chambered.is_spent) // a live round that didn't fire misfired; expend() already said so~
		return
	last_empty_alert = world.time
	if(is_jammed)
		balloon_alert(user, "jammed!")
	else if(is_bolt_open)
		balloon_alert(user, check_magazine_empty() ? "empty!" : "bolt open!")
	else if(chambered && !chambered.is_spent) // a live round with the hammer down; work the action to cock it~
		balloon_alert(user, "not cocked!")
	else if(!check_magazine_empty()) // nothing in the chamber or only a spent casing; i.e; a pump not worked after a shot~
		balloon_alert(user, "not chambered!")
	else
		balloon_alert(user, "empty!")

/obj/item/gun/projectile/scp/handle_click_empty(mob/user, is_cocked, automatic)
	empty_click_alert(user) // every click gets its reason; bystanders still only hear the click~
	if(is_cocked)
		playsound(src.loc, trigger_click_sound, 40)
		if(user)
			user.visible_message("*click click*", SPAN_DANGER("*click*"))
		show_sound_effect(get_turf(src), user, SFX_ICON_SMALL)
		return
	if(!automatic)
		playsound(src.loc, trigger_empty_sound, 10)
		if(user)
			to_chat(user, SPAN_DANGER("*click*"))

/obj/item/gun/projectile/scp/toggle_safety(mob/user)
	if(user?.is_physically_disabled())
		return

	safety_state = !safety_state
	update_icon()
	if(user)
		user.visible_message(SPAN_WARNING("[user] switches the safety of \the [src] [safety_state ? "on" : "off"]."), SPAN_NOTICE("You switch the safety of \the [src] [safety_state ? "on" : "off"]."), range = 3)
		last_safety_check = world.time
		playsound(src, selector_sound, 20, 1)


/obj/item/gun/projectile/scp/proc/do_fire(atom/target, mob/living/user, clickparams, pointblank = 0, reflex = 0, set_click_cooldown = TRUE, automatic)
	var/held_twohanded = (user.can_wield_item(src) && is_held_twohanded(user))

	//actually attempt to shoot
	var/turf/targloc = get_turf(target) //cache this in case target gets deleted during shooting, e.g. if it was a securitron that got destroyed.
	for(var/i in 1 to burst)
		if(is_bolt_open) // An empty magazine locked the bolt back during the burst
			break
		var/obj/projectile = consume_next_projectile(user)
		if(!projectile)
			handle_click_empty(user, is_cocked, automatic)
			is_cocked = FALSE
			break

		process_accuracy(projectile, user, target, i, held_twohanded)

		var/obj/item/projectile/P = projectile
		if(istype(P)) // only for real projectiles
			P.shot_from = src.name

		if(pointblank)
			process_point_blank(projectile, user, target)

		if(process_projectile(projectile, user, target, user.zone_sel?.selecting, clickparams))
			handle_post_fire(user, target, pointblank, reflex) // updates the icon itself

		if(i < burst)
			sleep(burst_delay)

		if(!(target && target.loc))
			target = targloc
			pointblank = 0

	//update timing
	var/delay = max(burst_delay + 1, fire_delay)
	user.setClickCooldown(min(delay, CLICK_CD_QUICK))
	user.SetMoveCooldown(move_delay)
	next_fire_time = world.time + delay

/// Weapons skill widens or tightens every shot's spread, on top of the firemode's dispersion
/obj/item/gun/projectile/scp/process_accuracy(obj/projectile, mob/living/user, atom/target, burst, held_twohanded)
	..()
	var/obj/item/projectile/P = projectile
	if(!istype(P) || !istype(user))
		return
	var/skill = user.get_skill_value(SKILL_WEAPONS)
	if(skill < SKILL_TRAINED)
		P.dispersion += (SKILL_TRAINED - skill) * GUN_SKILL_DISPERSION_PENALTY
	else if(skill > SKILL_TRAINED)
		P.dispersion = max(0, P.dispersion - (skill - SKILL_TRAINED) * GUN_SKILL_DISPERSION_BONUS)

/obj/item/gun/projectile/scp/Fire(atom/target, mob/living/user, clickparams, pointblank = 0, reflex = 0, set_click_cooldown = TRUE, automatic)
	if(!can_fire(user, target))
		return

	add_fingerprint(user)

	if(user.client?.get_preference_value(/datum/client_preference/facedir_after_shoot) == GLOB.PREF_YES)
		user.set_face_dir(get_cardinal_dir(user, target))

	if(is_bolt_open)
		if(bolt_release_on_trigger_pull && !check_magazine_empty() && ammo_magazine && bolt_hold_on_empty_mag)
			bolt_forward(user, TRUE)
			return
		handle_click_empty(user, FALSE, automatic)
		return

	if(safety())
		if(user.a_intent == I_HURT && !user.skill_fail_prob(SKILL_WEAPONS, 100, SKILL_EXPERIENCED, 0.5)) //reflex un-safeying
			toggle_safety(user)
		else
			handle_click_safety(user)
			return

	if(!special_check(user))
		return

	if(!is_cocked && action_type == GUN_SINGLE_ACTION)
		handle_click_empty(user, is_cocked, automatic)
		return

	if(action_type == GUN_DOUBLE_ACTION)
		is_cocked = TRUE

	last_safety_check = world.time

	if(set_click_cooldown)
		var/shoot_time = (burst - 1) * burst_delay
		user.setClickCooldown(shoot_time) //no clicking on things while shooting
		next_fire_time = world.time + shoot_time

	do_fire(target, user, clickparams, pointblank, reflex, set_click_cooldown, automatic)

/obj/item/gun/projectile/scp/consume_next_projectile(mob/user)
	if(process_jam())
		return
	if(chambered)
		return chambered.expend(user, TRUE)

/obj/item/gun/projectile/scp/handle_post_fire(mob/user, atom/target, pointblank = 0, reflex = 0)
	if(fire_anim)
		flick(fire_anim, src)

	if(combustion)
		var/turf/curloc = get_turf(src)
		if(curloc)
			curloc.hotspot_expose(700, 5)

	if(!user)
		if(!manual_action)
			cycle_bolt()
		update_icon()
		return

	if(istype(user, /mob/living/carbon/human) && user.is_cloaked()) //shooting will disable a rig cloaking device
		var/mob/living/carbon/human/H = user
		if(istype(H.back, /obj/item/rig))
			var/obj/item/rig/R = H.back
			for(var/obj/item/rig_module/stealth_field/S in R.installed_modules)
				S.deactivate()

	var/user_message = SPAN_WARNING("You fire \the [src][pointblank ? " point blank":""] at \the [target][reflex ? " by reflex" : ""]!")
	if(silenced)
		to_chat(user, user_message)
	else
		user.visible_message(
			SPAN_DANGER("\The [user] fires \the [src][pointblank ? " point blank":""] at \the [target][reflex ? " by reflex" : ""]!"),
			user_message,
			SPAN_DANGER("You hear a [fire_sound_text]!")
		)

	if(pointblank && ismob(target))
		admin_attack_log(user, target,
			"shot point blank with \a [type]",
			"shot point blank with \a [type]",
			"shot point blank (\a [type])"
		)

	if(one_hand_penalty)
		if(!src.is_held_twohanded(user))
			switch(one_hand_penalty)
				if(4 to 6)
					if(prob(50)) //don't need to tell them every single time
						to_chat(user, SPAN_WARNING("Your aim wavers slightly."))
				if(6 to 8)
					to_chat(user, SPAN_WARNING("You have trouble keeping \the [src] on target with just one hand."))
				if(8 to INFINITY)
					to_chat(user, SPAN_WARNING("You struggle to keep \the [src] on target with just one hand!"))
		else if(!user.can_wield_item(src))
			switch(one_hand_penalty)
				if(4 to 6)
					if(prob(50)) //don't need to tell them every single time
						to_chat(user, SPAN_WARNING("Your aim wavers slightly."))
				if(6 to 8)
					to_chat(user, SPAN_WARNING("You have trouble holding \the [src] steady."))
				if(8 to INFINITY)
					to_chat(user, SPAN_WARNING("You struggle to hold \the [src] steady!"))

	if(screen_shake)
		var/shake_mult = 3 / max(1, user.get_skill_value(SKILL_WEAPONS))
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(directional_recoil), user, shake_mult * (screen_shake + 1), Get_Angle(user, target))

	if(!manual_action)
		cycle_bolt(user)

	update_icon()

/// Throws the chambered casing (or C) out of the ejection port. Caseless rounds (CLEAR_CASINGS) are spent without a casing.
/obj/item/gun/projectile/scp/proc/ejectCasing(manual, obj/item/ammo_casing/C)
	var/obj/item/ammo_casing/casing
	if(C)
		casing = C
	else
		casing = chambered
		chambered = null
	if(!casing)
		return
	if(handle_casings == CLEAR_CASINGS && casing.is_spent)
		qdel(casing)
		return
	casing.forceMove(get_turf(src))
	casing.setDir(pick(GLOB.alldirs))
	var/hor_eject_vel = rand(45, 55) / 10
	var/vert_eject_vel = rand(40, 45) / 10
	var/angle_of_movement = rand(-20, 20)

	if(manual)
		hor_eject_vel *= 0.5
		vert_eject_vel *= 0.5

	if(istype(casing, /obj/item/ammo_casing/shotgun) && !manual)
		hor_eject_vel *= 0.7
		vert_eject_vel *= 0.7

	switch(ejection_side)
		if(GUN_CASING_EJECTION_DOWN)
			hor_eject_vel = rand(0, 2)
			vert_eject_vel = -2
			angle_of_movement = rand(0, 360)
		if(GUN_CASING_EJECTION_RIGHT)
			angle_of_movement += dir2angle(turn(loc.dir, -90))
		if(GUN_CASING_EJECTION_LEFT)
			angle_of_movement += dir2angle(turn(loc.dir, 90))

	casing.pixel_z = 8
	casing.SpinAnimation(4, 1)
	casing.AddComponent(/datum/component/movable_physics, _horizontal_velocity = hor_eject_vel, \
		_vertical_velocity = vert_eject_vel, _horizontal_friction = rand(20, 24) / 100, _z_gravity = 9.8, \
		_z_floor = 0, _angle_of_movement = angle_of_movement, _physic_flags = QDEL_WHEN_NO_MOVEMENT, \
		_bounce_sounds = casing.fall_sounds)

/obj/item/gun/projectile/scp/on_update_icon()
	..()
	if(stock_icon)
		var/image/stock = image(icon, stock_icon)
		stock.pixel_x = stock_offset
		add_overlay(stock)

	if(foreend_icon)
		var/image/foreend = image(icon, foreend_icon)
		foreend.pixel_x = foreend_offset
		add_overlay(foreend)

	if(ammo_magazine && ammo_magazine.gun_mag_icon)
		var/mag_state = generate_mag_icon_state()
		if(mag_state)
			add_overlay(image(icon, mag_state))

	if(has_bolt_icon)
		add_overlay(image(icon, "bolt_[is_bolt_open ? "open" : "closed"]"))


/obj/item/gun/projectile/scp/proc/generate_mag_icon_state()
	return ammo_magazine.gun_mag_icon

/obj/item/gun/projectile/scp/play_fire_sound(mob/user, obj/item/projectile/P)
	var/shot_sound = fire_sound ? fire_sound : P?.fire_sound
	if(silenced)
		var/silenced_sound = sil_sound ? sil_sound : shot_sound
		if(!silenced_sound)
			return
		playsound(user, silenced_sound, 40, 1)
		show_sound_effect(get_turf(src), user, SFX_ICON_SMALL)
		return
	if(!shot_sound)
		return
	playsound(user, shot_sound, 50, 1)
	show_sound_effect(get_turf(src), user, SFX_ICON_JAGGED)

/obj/item/gun/projectile/scp/get_ammo_count_text()
	return "It has [get_ammo_count()] round\s remaining."

/obj/item/gun/projectile/scp/examine(mob/user)
	. = ..()
	to_chat(user, "Its caliber is [caliber].")
	to_chat(user, get_chamber_text())

// the examine line about what is ready to fire; revolvers and break-actions say what their cylinder holds instead~
/obj/item/gun/projectile/scp/proc/get_chamber_text()
	return "It has [chambered ? "a round chambered" : "no chambered round"]."

#define EXP_TAC_RELOAD 1 SECOND
#define PROF_TAC_RELOAD 0.5 SECONDS
#define EXP_SPD_RELOAD 0.5 SECONDS
#define PROF_SPD_RELOAD 0.25 SECONDS

/obj/item/gun/projectile/scp/proc/handle_casing_insertion(obj/item/ammo_casing/C, mob/user)
	if(caliber != C.caliber)
		return
	if(is_bolt_open && !chambered)
		if(!user.unEquip(C, src))
			return
		chambered = C
		. = TRUE
	else if(load_method & SINGLE_CASING)
		if(length(loaded) >= max_shells)
			balloon_alert(user, "full!")
			return
		if(!user.unEquip(C, src))
			return
		LAZYINITLIST(loaded) // handle_atom_del() can leave it null
		loaded.Insert(1, C) //add to the head of the list
		. = TRUE
	if(!.)
		return
	user.visible_message("[user] inserts \a [C] into [src].", SPAN_NOTICE("You insert \a [C] into [src]."))
	playsound(loc, load_sound, 50, 1)
	update_icon()

/obj/item/gun/projectile/scp/proc/handle_tactical_reload(obj/item/ammo_magazine/AM, mob/user)
	if(user.a_intent == I_HELP || user.a_intent == I_DISARM || !user.skill_check(SKILL_WEAPONS, SKILL_EXPERIENCED))
		balloon_alert(user, "magazine already loaded!")
		return
	if(!can_special_reload)
		to_chat(user, SPAN_WARNING("You can't [user.a_intent == I_GRAB ? "tactically" : "speed"] reload this gun!"))
		return
	var/old_magazine = ammo_magazine
	if(user.a_intent == I_GRAB) //Tactical reloading
		//Experienced gets a 1 second delay, master gets a 0.5 second delay. Timed clicks can cut up to 25% more, as on the old guns
		if(!do_after(user, user.get_skill_value(SKILL_WEAPONS) == SKILL_MASTER ? PROF_TAC_RELOAD : EXP_TAC_RELOAD, src, bonus_percentage = 25))
			return
		if(ammo_magazine != old_magazine || !user.unEquip(AM, src))
			return
		ammo_magazine.update_icon()
		user.put_in_hands(ammo_magazine)
		user.visible_message(SPAN_WARNING("\The [user] reloads \the [src] with \the [AM]!"),\
							SPAN_WARNING("You tactically reload \the [src] with \the [AM]!"))
	else //Speed reloading
		//Experienced gets a 0.5 second delay, master gets a 0.25 second delay. Timed clicks can cut up to 25% more
		if(!do_after(user, user.get_skill_value(SKILL_WEAPONS) == SKILL_MASTER ? PROF_SPD_RELOAD : EXP_SPD_RELOAD, src, bonus_percentage = 25))
			return
		if(ammo_magazine != old_magazine || !user.unEquip(AM, src))
			return
		ammo_magazine.update_icon()
		ammo_magazine.dropInto(user.loc)
		user.visible_message(SPAN_WARNING("\The [user] reloads \the [src] with \the [AM]!"),\
							SPAN_WARNING("You speed reload \the [src] with \the [AM]!"))
	ammo_magazine = AM
	playsound(loc, mag_insert_sound, 80, 1)
	show_sound_effect(loc, user, SFX_ICON_SMALL)
	update_icon()
	AM.update_icon()
	auto_bolt_release(user)

/// Experienced shooters hit the bolt release as part of a reload, so a bolt locked back on an empty magazine closes and chambers a round
/obj/item/gun/projectile/scp/proc/auto_bolt_release(mob/user)
	if(!is_bolt_open || chambered || manual_action)
		return
	if(!user.skill_check(SKILL_WEAPONS, GUN_BOLT_AUTO_RELEASE_SKILL))
		return
	bolt_forward(user, TRUE)
	update_icon()


/obj/item/gun/projectile/scp/proc/handle_magazine_insertion(obj/item/ammo_magazine/AM, mob/user)
	if((ispath(allowed_magazines) && !istype(AM, allowed_magazines)) || (islist(allowed_magazines) && !is_type_in_list(AM, allowed_magazines)))
		to_chat(user, SPAN_WARNING("\The [AM] won't fit into [src]."))
		return
	if(ammo_magazine)
		handle_tactical_reload(AM, user)
		return
	if(!user.unEquip(AM, src))
		return
	ammo_magazine = AM
	user.visible_message("[user] inserts [AM] into [src].", SPAN_NOTICE("You insert [AM] into [src]."))
	playsound(loc, mag_insert_sound, 80, 1)
	show_sound_effect(loc, user, SFX_ICON_SMALL)
	update_icon()
	AM.update_icon()
	auto_bolt_release(user)

/obj/item/gun/projectile/scp/proc/handle_speedloader_reload(obj/item/ammo_magazine/AM, mob/user)
	if(length(loaded) >= max_shells)
		balloon_alert(user, "full!")
		return
	var/count = 0
	AM.create_stored_ammo()
	for(var/obj/item/ammo_casing/C in AM.stored_ammo)
		if(length(loaded) >= max_shells)
			break
		if(C.caliber == caliber)
			C.forceMove(src)
			LAZYADD(loaded, C)
			AM.stored_ammo -= C
			count++
	if(count)
		user.visible_message("[user] reloads [src].", SPAN_NOTICE("You load [count] round\s into [src]."))
		playsound(src.loc, 'sounds/weapons/empty.ogg', 50, 1)
		AM.update_icon()
		update_icon()

/obj/item/gun/projectile/scp/load_ammo(obj/item/A, mob/user)
	if(istype(A, /obj/item/ammo_casing))
		handle_casing_insertion(A, user)
		return TRUE

	if(!istype(A, /obj/item/ammo_magazine))
		return
	. = TRUE
	var/obj/item/ammo_magazine/AM = A
	if(!(load_method & AM.mag_type) || caliber != AM.caliber)
		return //incompatible

	switch(AM.mag_type)
		if(MAGAZINE)
			handle_magazine_insertion(AM, user)
			return
		if(SPEEDLOADER)
			handle_speedloader_reload(AM, user)
			return

#undef EXP_TAC_RELOAD
#undef PROF_TAC_RELOAD
#undef EXP_SPD_RELOAD
#undef PROF_SPD_RELOAD
