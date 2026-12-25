/obj/item/gun/projectile/pistol
	icon = 'icons/obj/gun.dmi'
	name = "MK3 Prologue"
	desc = "A somewhat outdated 9mm pistol of the SCP Foundation, based on the Makarov."
	icon_state = "pistol"
	caliber = "9mm"
	silenced = FALSE
	magazine_type = /obj/item/ammo_magazine/scp
	allowed_magazines = /obj/item/ammo_magazine/scp
	accuracy_power = 7
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2, TECH_ESOTERIC = 2)
	fire_delay = 5 //making it pretty shit
	load_method = MAGAZINE
	w_class = ITEM_SIZE_NORMAL
	var/empty_icon = TRUE  //If it should change icon when empty
	var/ammo_indicator = FALSE

/obj/item/gun/projectile/pistol/on_update_icon()
	..()
	if(empty_icon)
		if(ammo_magazine && ammo_magazine.get_stored_ammo_count())
			icon_state = initial(icon_state)
		else
			icon_state = "[initial(icon_state)]-e"
	if(ammo_indicator)
		if(!ammo_magazine || !ammo_magazine.get_stored_ammo_count())
			add_overlay(image(icon, "ammo_bad"))
		else if(ammo_magazine.get_stored_ammo_count() <= 0.5 * ammo_magazine.max_ammo)
			add_overlay(image(icon, "ammo_warn"))
			return
		else
			add_overlay(image(icon, "ammo_ok"))

/obj/item/gun/projectile/pistol/military
	name = "GOC Glock pistol"
	desc = "Standard issue pistol for GOC personnel. Chambered in 10mm."
	magazine_type = /obj/item/ammo_magazine/pistol/double
	allowed_magazines = /obj/item/ammo_magazine/pistol/double
	icon = 'icons/obj/guns/military_pistol.dmi'
	icon_state = "military"
	item_state = "secgundark"
	caliber = "10mm"
	safety_icon = "safety"
	origin_tech = list(TECH_COMBAT = 3, TECH_MATERIAL = 2)
	fire_delay = 7
	ammo_indicator = TRUE

/obj/item/gun/projectile/pistol/military/alt
	name = "surplus pistol"
	desc = "The HelTek Optimus, recalled after demand for it died down due to its infamous usage in many terror strikes across the USA. Some gun shops still sell it a cheap price as surplus, illegaly of course."
	icon = 'icons/obj/guns/military_pistol2.dmi'
	icon_state = "military-alt"
	safety_icon = "safety"
	origin_tech = list(TECH_COMBAT = 4, TECH_MATERIAL = 2, TECH_ESOTERIC = 8)
	fire_delay = 8

/obj/item/gun/projectile/pistol/sec
	name = "pistol"
	desc = "The NT Mk58 is a cheap, ubiquitous sidearm, produced by a Lockheed Martin subsidiary. Pretty much every military organization uses these to some degree."
	icon = 'icons/obj/guns/pistol.dmi'
	icon_state = "secguncomp"
	safety_icon = "safety"
	magazine_type = /obj/item/ammo_magazine/pistol/rubber
	allowed_magazines = /obj/item/ammo_magazine/pistol/rubber
	accuracy = -1
	fire_delay = 6
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2)

/obj/item/gun/projectile/pistol/sec/lethal
	magazine_type = /obj/item/ammo_magazine/pistol

/obj/item/gun/projectile/pistol/magnum_pistol
	name = "magnum pistol"
	desc = "The HelTek Magnus, a robust handgun that uses high-caliber ammo."
	icon = 'icons/obj/guns/magnum_pistol.dmi'
	icon_state = "magnum"
	item_state = "magnum"
	safety_icon = "safety"
	force = 9
	caliber = CALIBER_PISTOL_MAGNUM
	fire_delay = 12
	screen_shake = 2
	magazine_type = /obj/item/ammo_magazine/magnum
	allowed_magazines = /obj/item/ammo_magazine/magnum
	mag_insert_sound = 'sounds/weapons/guns/interaction/hpistol_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/hpistol_magout.ogg'
	accuracy = 2
	one_hand_penalty = 2
	bulk = 3
	ammo_indicator = TRUE

/obj/item/gun/projectile/pistol/throwback
	name = "pistol"
	desc = "A product of one of thousands of illegal workshops from around Eastern Europe. These guns are usually found in hands of terrorists and criminals."
	icon = 'icons/obj/guns/pistol_throwback.dmi'
	icon_state = "pistol1"
	magazine_type = /obj/item/ammo_magazine/pistol/throwback
	allowed_magazines = /obj/item/ammo_magazine/pistol/throwback
	accuracy_power = 5
	one_hand_penalty = 2
	fire_delay = 7
	caliber = CALIBER_PISTOL_ANTIQUE
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2)
	var/base_icon = "pistol1"

/obj/item/gun/projectile/pistol/throwback/Initialize()
	. = ..()
	base_icon = "pistol[rand(1,4)]"
	update_icon()

/obj/item/gun/projectile/pistol/throwback/on_update_icon()
	..()
	if(ammo_magazine && ammo_magazine.get_stored_ammo_count())
		icon_state = base_icon
	else
		icon_state = "[base_icon]-e"

/obj/item/gun/projectile/pistol/gyropistol
	name = "gyrojet pistol"
	desc = "A bulky pistol designed to fire self propelled rounds."
	icon = 'icons/obj/guns/gyropistol.dmi'
	icon_state = "gyropistol"
	max_shells = 8
	caliber = CALIBER_GYROJET
	origin_tech = list(TECH_COMBAT = 3)
	magazine_type = /obj/item/ammo_magazine/gyrojet
	allowed_magazines = /obj/item/ammo_magazine/gyrojet
	handle_casings = CLEAR_CASINGS	//the projectile is the casing
	fire_delay = 25
	auto_eject = 1
	auto_eject_sound = 'sounds/weapons/smg_empty_alarm.ogg'
	mag_insert_sound = 'sounds/weapons/guns/interaction/hpistol_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/hpistol_magout.ogg'
	empty_icon = FALSE

/obj/item/gun/projectile/pistol/gyropistol/on_update_icon()
	..()
	if(ammo_magazine)
		icon_state = "gyropistolloaded"
	else
		icon_state = "gyropistol"

/obj/item/gun/projectile/pistol/holdout
	name = "holdout pistol"
	desc = "The Lumoco Arms P3 Whisper. A small, easily concealable gun."
	icon = 'icons/obj/guns/holdout_pistol.dmi'
	icon_state = "pistol"
	item_state = null
	w_class = ITEM_SIZE_SMALL
	caliber = CALIBER_PISTOL_SMALL
	fire_delay = 4
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2, TECH_ESOTERIC = 2)
	magazine_type = /obj/item/ammo_magazine/pistol/small
	allowed_magazines = /obj/item/ammo_magazine/pistol/small
	var/obj/item/silencer/silencer
	item_flags = ITEM_FLAG_CAN_HIDE_IN_SHOES

/obj/item/gun/projectile/pistol/holdout/attack_hand(mob/user)
	if(user.get_inactive_hand() == src)
		if(silenced)
			if(user.l_hand != src && user.r_hand != src)
				..()
				return
			if (silencer)
				to_chat(user, SPAN_NOTICE("You unscrew \the [silencer] from \the [src]."))
				user.put_in_hands(silencer)
				silencer = null
			silenced = FALSE
			w_class = initial(w_class)
			update_icon()
			return
	..()

/obj/item/gun/projectile/pistol/holdout/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/silencer))
		if(user.l_hand != src && user.r_hand != src)	//if we're not in his hands
			to_chat(user, SPAN_WARNING("You'll need \the [src] in your hands to do that."))
			return
		if (silenced)
			to_chat(user, SPAN_WARNING("\The [src] is already silenced."))
			return
		if(!user.unEquip(I, src))
			return//put the silencer into the gun
		to_chat(user, SPAN_NOTICE("You screw \the [I] onto \the [src]."))
		silenced = TRUE
		silencer = I
		w_class = ITEM_SIZE_NORMAL
		update_icon()
		return
	..()

/obj/item/gun/projectile/pistol/holdout/on_update_icon()
	..()
	if(silenced)
		icon_state = "pistol-silencer"
	else
		icon_state = "pistol"
	if(!(ammo_magazine && ammo_magazine.get_stored_ammo_count()))
		icon_state = "[icon_state]-e"

/obj/item/silencer
	name = "silencer"
	desc = "A silencer."
	icon = 'icons/obj/guns/holdout_pistol.dmi'
	icon_state = "silencer"
	w_class = ITEM_SIZE_SMALL
