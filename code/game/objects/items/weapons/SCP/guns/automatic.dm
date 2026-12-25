/*
	Automatic
*/

/obj/item/gun/projectile/scp/automatic
	abstract_type = /obj/item/gun/projectile/scp/automatic
	bulk = -1
	load_method = MAGAZINE
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 3)
	slot_flags = SLOT_BACK
	multi_aim = 1
	burst_delay = 2
	mag_insert_sound = 'sounds/weapons/guns/interaction/smg_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/smg_magout.ogg'

	//machine pistol, easier to one-hand with
	firemodes = list(
		list(mode_name="3-round bursts", burst=3, fire_delay=null, one_hand_penalty=4, burst_accuracy=list(0,-1,-1),       dispersion=list(0.0, 1.6, 2.4, 2.4)),
		list(mode_name="short bursts",   burst=5, fire_delay=null, one_hand_penalty=5, burst_accuracy=list(0,-1,-1,-1,-2), dispersion=list(1.6, 1.6, 2.0, 2.0, 2.4)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=5, burst_accuracy=list(0,-1,-1,-1,-2), dispersion=list(1.0, 1.0, 1.2, 1.4, 1.6), autofire_enabled=1)
	)

/*
	Rifles
*/
/obj/item/gun/projectile/scp/automatic/m4a1
	name = "\improper M4A1"
	desc = "A Foundation-standard service carbine that takes 5.56x45mm magazines."
	icon = 'icons/SCP/guns/rifles/m4carbine.dmi'
	icon_state = "m4carbine"
	item_state = "m4"
	force = 13
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "5.56x45mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/stanag_mag
	allowed_magazines = /obj/item/ammo_magazine/scp/stanag_mag
	stock_icon = "stock"
	foreend_icon = "fore-end"

	bolt_back_sound = 'sounds/weapons/guns/m4a1/m4a1_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/m4a1/m4a1_forward.ogg'
	mag_insert_sound = 'sounds/weapons/guns/m4a1/m4a1_load.ogg'
	mag_remove_sound = 'sounds/weapons/guns/m4a1/m4a1_unload.ogg'
	has_bolt_icon = TRUE
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=1, one_hand_penalty=3, burst_accuracy=list(0,-1,-2), dispersion=list(0.0, 0.5, 0.8)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-1,-2), dispersion=list(0.1, 0.6, 0.9), autofire_enabled=1),
		)

/obj/item/gun/projectile/scp/automatic/t12
	name = "\improper T12 rifle"
	desc = "An assault rifle produced and used by the Global Occult Coalition, rarely seen loaned to high-intensity Foundation units. Highly lethal and capable of holding up to 50 rounds in its standard magazines. The Coalition makes its caseless rounds for one job: putting down the things they hunt."
	icon = 'icons/SCP/guns/rifles/g36c.dmi'
	icon_state = "g36c"
	item_state = "t12"
	force = 14
	caliber = CALIBER_T12
	origin_tech = list(TECH_COMBAT = 7, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	handle_casings = CLEAR_CASINGS
	magazine_type = /obj/item/ammo_magazine/t12
	allowed_magazines = /obj/item/ammo_magazine/t12
	one_hand_penalty = 6
	accuracy_power = 7
	accuracy = 2
	bulk = GUN_BULK_RIFLE
	wielded_item_state = "t12-wielded"
	stock_icon = "stock"
	foreend_icon = "fore-end"
	has_bolt_icon = TRUE
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE
	bolt_back_sound = 'sounds/weapons/guns/t12/bolt_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/t12/bolt_forward.ogg'
	mag_insert_sound = 'sounds/weapons/guns/t12/m4a1_load.ogg'
	mag_remove_sound = 'sounds/weapons/guns/t12/m4a1_unload.ogg'

	firemodes = list(
		list(mode_name="semi auto",      burst=1,    fire_delay=null, one_hand_penalty=8,  burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3,    fire_delay=null, burst_delay=1.4,     one_hand_penalty=9,  burst_accuracy=list(0,-1),    dispersion=list(0.0, 0.4, 0.8)),
		list(mode_name="full auto",      burst=1,    fire_delay=0,    burst_delay=0.5,     one_hand_penalty=11, burst_accuracy=list(0,-1,-2), dispersion=list(0.1, 0.5, 0.9), autofire_enabled=1)
		)

/obj/item/gun/projectile/scp/automatic/ak12
	name = "\improper AK-12"
	desc = "A 5.45x39mm modernized variant of the AK-74M, exported from Russia."
	icon = 'icons/SCP/guns/rifles/ak12.dmi'
	icon_state = "ak12"
	item_state = "ak74"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "5.45x39mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/ak545
	allowed_magazines = /obj/item/ammo_magazine/scp/ak545
	stock_icon = "stock"
	foreend_icon = "fore-end"
	foreend_offset = 17
	bolt_hold = FALSE
	bolt_hold_on_empty_mag = FALSE
	has_bolt_icon = TRUE
	mag_insert_sound = 'sounds/weapons/guns/ak12/ak12_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/ak12/ak12_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak12/ak12_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak12/ak12_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.6, 1.0)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-2), dispersion=list(0.1, 0.7, 1.1), autofire_enabled=1),
		)

/obj/item/gun/projectile/scp/automatic/ak12/rpk16
	name = "\improper RPK-16"
	desc = "A 5.45x39mm light machine gun, featuring higher rate of fire and lowered recoil compared to its AK-12 counterpart."
	icon = 'icons/SCP/guns/rifles/rpk16.dmi'
	icon_state = "rpk16"
	magazine_type = /obj/item/ammo_magazine/scp/ak545/drum

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, burst_delay=1, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.5, 0.8)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=0, one_hand_penalty=4, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.5, 0.8), autofire_enabled=1),
		)

/*
	SMGs
*/

/obj/item/gun/projectile/scp/automatic/p90
	name = "\improper P90 SMG"
	desc = "A bullpup submachine gun featuring vertical magazine feed, developed by FN Herstal in 1990."
	icon = 'icons/SCP/guns/smgs/p90.dmi'
	icon_state = "p90"
	item_state = "p90"
	force = 10
	caliber = "5.7x28mm"
	slot_flags = SLOT_BELT|SLOT_BACK
	w_class = ITEM_SIZE_LARGE
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/p90_mag/rubber
	allowed_magazines = /obj/item/ammo_magazine/scp/p90_mag
	has_bolt_icon = FALSE
	ejection_side = GUN_CASING_EJECTION_DOWN

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0,    move_delay=null, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, move_delay=4,    one_hand_penalty=3, burst_accuracy=list(0,-1,-1),       dispersion=list(0.0, 0.5, 0.7)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-2), dispersion=list(0.0, 0.5, 0.7), autofire_enabled=1),
		)

/// The P90's magazine sits on top of the gun, so its overlay shows roughly how many rounds are left
/obj/item/gun/projectile/scp/automatic/p90/generate_mag_icon_state()
	return "[ammo_magazine.gun_mag_icon]-[clamp(round(ammo_magazine.get_stored_ammo_count(), 10), 0, 50)]"

/obj/item/gun/projectile/scp/automatic/mp5
	name = "\improper MP5 SMG"
	desc = "A submachine gun developed by H&K in 1960s."
	icon = 'icons/SCP/guns/smgs/mp5.dmi'
	icon_state = "mp5"
	item_state = "mp5"
	force = 10
	caliber = "9mm"
	slot_flags = SLOT_BELT|SLOT_BACK
	w_class = ITEM_SIZE_LARGE
	magazine_type = /obj/item/ammo_magazine/scp/mp5_mag
	allowed_magazines = /obj/item/ammo_magazine/scp/mp5_mag
	has_bolt_icon = TRUE
	bolt_hold = TRUE
	mag_insert_sound = 'sounds/weapons/guns/mp5/mp5_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/mp5/mp5_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/mp5/mp5_bolt_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/mp5/mp5_bolt_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, move_delay=null, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=0, move_delay=4, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.3, 0.5)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-2), dispersion=list(0.0, 0.3, 0.5), autofire_enabled=1),
		)

/obj/item/gun/projectile/scp/automatic/vector45
	name = "\improper KRISS Vector .45 SMG"
	desc = "A submachine gun made by KRISS. Has a suppressor, EOTech holo sight and foregrip mounted."
	icon = 'icons/SCP/guns/smgs/vector45.dmi'
	icon_state = "vector45"
	item_state = "mp5"
	force = 10
	caliber = ".45"
	silenced = TRUE
	slot_flags = SLOT_BELT|SLOT_BACK
	w_class = ITEM_SIZE_LARGE
	magazine_type = /obj/item/ammo_magazine/scp/vectormag
	allowed_magazines = /obj/item/ammo_magazine/scp/vectormag
	has_bolt_icon = TRUE
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE
	foreend_offset = 28
	stock_icon = "stock"
	foreend_icon = "fore-end"
	screen_shake = 0.5
	mag_insert_sound = 'sounds/weapons/guns/vector45/vector_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/vector45/vector_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/vector45/vector_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/vector45/vector_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, move_delay=null, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=0, move_delay=4, burst_delay=1, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.1, 0.2)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=0, one_hand_penalty=4, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.1, 0.2), autofire_enabled=1),
		)

/obj/item/gun/projectile/scp/automatic/saiga12
	name = "\improper Saiga12 Tactical Shotgun"
	desc = "A reliable russian-made semi automatic shotgun often used by Foundation strike and security forces."
	icon = 'icons/SCP/guns/shotguns/saiga12.dmi'
	icon_state = "saiga12"
	item_state = "saiga12"
	w_class = ITEM_SIZE_HUGE
	force = 10
	slot_flags = SLOT_BACK
	caliber = CALIBER_SHOTGUN
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	load_method = MAGAZINE
	magazine_type = /obj/item/ammo_magazine/scp/saiga12
	allowed_magazines = /obj/item/ammo_magazine/scp/saiga12
	screen_shake = 2.5

	stock_icon = "stock"
	foreend_icon = "fore-end"
	foreend_offset = 18
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE
	has_bolt_icon = TRUE
	mag_insert_sound = 'sounds/weapons/guns/saiga12/mag_in.ogg'
	mag_remove_sound = 'sounds/weapons/guns/saiga12/mag_out.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak12/ak74_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak12/ak74_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null))

/obj/item/gun/projectile/scp/automatic/saiga12/beanbag
	magazine_type = /obj/item/ammo_magazine/scp/saiga12/beanbag

/obj/item/gun/projectile/scp/automatic/saiga12/buckshot
	magazine_type = /obj/item/ammo_magazine/scp/saiga12/buckshot

/obj/item/gun/projectile/scp/automatic/saiga12/stunshell
	magazine_type = /obj/item/ammo_magazine/scp/saiga12/stunshell

/obj/item/gun/projectile/scp/automatic/saiga12/rubbershot
	magazine_type = /obj/item/ammo_magazine/scp/saiga12/rubbershot

/obj/item/gun/projectile/scp/automatic/saiga12/flash
	magazine_type = /obj/item/ammo_magazine/scp/saiga12/flash

/obj/item/gun/projectile/scp/automatic/saiga12/emp
	magazine_type = /obj/item/ammo_magazine/scp/saiga12/emp

/*
	Guns from PR #1167's to-do list, finished after the port
*/

//needs official redraw SCP TODO - placeholder: the old diagonal ak74 sprite from icons/obj/gun.dmi, magazine cut from its -empty state, drum from Civ13
/obj/item/gun/projectile/scp/automatic/ak74
	name = "\improper AK-74"
	desc = "The Soviet 5.45x39mm rifle that the AK-12 grew out of. Cheap, rugged and everywhere, which is why so many Chaos Insurgency caches hold them."
	icon = 'icons/SCP/guns/rifles/ak74.dmi'
	icon_state = "ak74"
	item_state = "ak74"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "5.45x39mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/ak545
	allowed_magazines = /obj/item/ammo_magazine/scp/ak545
	bolt_hold = FALSE
	bolt_hold_on_empty_mag = FALSE
	mag_insert_sound = 'sounds/weapons/guns/ak-74/reload_mag_in.ogg'
	mag_remove_sound = 'sounds/weapons/guns/ak-74/reload_mag_out.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak-74/ak74_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak-74/ak74_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.6, 1.0)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-2), dispersion=list(0.1, 0.7, 1.1), autofire_enabled=1),
		)

//needs official redraw SCP TODO - placeholder: the old diagonal galil sprite from icons/obj/gun.dmi, magazine cut from its -empty state
/obj/item/gun/projectile/scp/automatic/galil
	name = "\improper IWI Galil ACE"
	desc = "An intermediate cartridge infantry assault rifle first produced by and for Israeli Forces. The Foundation found a use for these reliable rifles in the hands of Foundation operatives and guards."
	icon = 'icons/SCP/guns/rifles/galil.dmi'
	icon_state = "galil"
	item_state = "galil"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "5.56x45mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/stanag_mag
	allowed_magazines = /obj/item/ammo_magazine/scp/stanag_mag
	// The Galil runs a Kalashnikov-pattern bolt on AR-15 magazines
	mag_insert_sound = 'sounds/weapons/guns/m4a1/m4a1_load.ogg'
	mag_remove_sound = 'sounds/weapons/guns/m4a1/m4a1_unload.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak-74/ak74_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak-74/ak74_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=1, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.5, 0.8)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-1,-2), dispersion=list(0.1, 0.6, 0.9), autofire_enabled=1),
		)

/obj/item/gun/projectile/scp/automatic/fnfal
	name = "\improper FN FAL"
	desc = "'The Right Arm Of Freedom', the standard issue firearm for the UNGOC and some other countries. This weapon has seen mutliple big conflicts."
	icon = 'icons/SCP/guns/rifles/fnfal.dmi'
	icon_state = "fnfal"
	item_state = "fnfal"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "a762nato"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/fnfal
	allowed_magazines = /obj/item/ammo_magazine/scp/fnfal
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE
	mag_insert_sound = 'sounds/weapons/guns/sa58/reload_mag_in.ogg'
	mag_remove_sound = 'sounds/weapons/guns/sa58/reload_mag_out.ogg'
	bolt_back_sound = 'sounds/weapons/guns/sa58/reload_bolt_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/sa58/reload_bolt_forward.ogg'
	sil_sound = 'sounds/weapons/guns/sa58/sa58_shoot_sil.ogg'

	firemodes = list(
		list(mode_name="semiauto",  burst=1, fire_delay=0, one_hand_penalty=5, burst_accuracy=null, dispersion=null),
		list(mode_name="full auto", burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=6, burst_accuracy=list(0,-1,-1,-2), dispersion=list(0.2, 0.7, 1.0), autofire_enabled=1),
		)

//needs official redraw SCP TODO - the G3 has no sprite yet. Uncomment once icons/SCP/guns/rifles/g3.dmi exists; it already takes the FAL's 7.62x51mm magazines.
/*
/obj/item/gun/projectile/scp/automatic/fnfal/g3
	name = "\improper HK G3"
	desc = "A West German 7.62x51mm battle rifle with a roller-delayed action. This one has been reworked to take FN FAL magazines."
	icon = 'icons/SCP/guns/rifles/g3.dmi'
	icon_state = "g3"
	item_state = "fnfal"
	bolt_hold = FALSE
	bolt_hold_on_empty_mag = FALSE
	mag_insert_sound = 'sounds/weapons/guns/interaction/ltrifle_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/ltrifle_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/interaction/rifle_boltback.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/interaction/rifle_boltforward.ogg'
*/

//needs official redraw SCP TODO - placeholder: the old diagonal svd sprite from icons/obj/gun.dmi, magazine cut from its -empty state
/obj/item/gun/projectile/scp/automatic/svd
	name = "\improper SVD"
	desc = "The Dragunov designated marksman rifle. Its long barrel and PSO-1 scope carry a 7.62x54mmR round well past an assault rifle's reach."
	icon = 'icons/SCP/guns/rifles/svd.dmi'
	icon_state = "svd"
	item_state = "fnfal"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "7.62x54mmR"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/svd
	allowed_magazines = /obj/item/ammo_magazine/scp/svd
	accuracy = 2
	scoped_accuracy = 6
	scope_zoom = 1.5
	one_hand_penalty = 6
	bulk = GUN_BULK_RIFLE
	bolt_hold_on_empty_mag = TRUE
	mag_insert_sound = 'sounds/weapons/guns/svd/reload_mag_in.ogg'
	mag_remove_sound = 'sounds/weapons/guns/svd/reload_mag_out.ogg'
	bolt_back_sound = 'sounds/weapons/guns/svd/reload_bolt_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/svd/reload_bolt_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto", burst=1, fire_delay=0, one_hand_penalty=6, burst_accuracy=null, dispersion=null),
		)

//needs official redraw SCP TODO - placeholder: Civ13's diagonal m249 sprite, no magazine art
/obj/item/gun/projectile/scp/automatic/m249
	name = "\improper M249 SAW"
	desc = "A 5.56x45mm squad automatic weapon. It feeds from 200-round belt boxes, or from STANAG rifle magazines in a pinch."
	icon = 'icons/SCP/guns/rifles/m249.dmi'
	icon_state = "m249"
	item_state = "rpk"
	force = 12
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "5.56x45mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/m249_box
	allowed_magazines = list(/obj/item/ammo_magazine/scp/m249_box, /obj/item/ammo_magazine/scp/stanag_mag)
	one_hand_penalty = 10
	bulk = GUN_BULK_RIFLE
	mag_insert_sound = 'sounds/weapons/guns/interaction/lmg_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/lmg_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/interaction/rifle_boltback.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/interaction/rifle_boltforward.ogg'

	firemodes = list(
		list(mode_name="short bursts", burst=5, fire_delay=null, one_hand_penalty=10, burst_accuracy=list(0,-1,-1,-2,-2), dispersion=list(0.6, 1.0, 1.0, 1.0, 1.2)),
		list(mode_name="full auto",    burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=12, burst_accuracy=list(0,-1,-2), dispersion=list(0.8, 1.0, 1.2), autofire_enabled=1),
		)

//needs official redraw SCP TODO - placeholder: Civ13's diagonal pkmp sprite, no magazine art
/obj/item/gun/projectile/scp/automatic/pkm
	name = "\improper PKM"
	desc = "A Soviet general-purpose machine gun firing 7.62x54mmR from 100-round belt boxes. It is the Chaos Insurgency's machine gun of choice."
	icon = 'icons/SCP/guns/rifles/pkm.dmi'
	icon_state = "pkm"
	item_state = "rpk"
	force = 14
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "7.62x54mmR"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/pkm_box
	allowed_magazines = /obj/item/ammo_magazine/scp/pkm_box
	one_hand_penalty = 12
	bulk = GUN_BULK_RIFLE
	mag_insert_sound = 'sounds/weapons/guns/interaction/lmg_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/lmg_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/interaction/rifle_boltback.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/interaction/rifle_boltforward.ogg'

	firemodes = list(
		list(mode_name="short bursts", burst=5, fire_delay=null, one_hand_penalty=12, burst_accuracy=list(0,-1,-1,-2,-2), dispersion=list(0.7, 1.1, 1.1, 1.2, 1.4)),
		list(mode_name="full auto",    burst=1, fire_delay=0, burst_delay=1.5, one_hand_penalty=14, burst_accuracy=list(0,-1,-2), dispersion=list(0.9, 1.1, 1.3), autofire_enabled=1),
		)

/*
	Old SCP guns moved onto the new system
*/

/obj/item/gun/projectile/scp/automatic/uzi
	name = "\improper UZI"
	desc = "The Uzi is a family of Israeli open-bolt, blowback-operated submachine guns and machine pistols first designed by Major Uziel ``Uzi`` Gal in the late 1940s, shortly after the establishment of the State of Israel. It is one of the first weapons to incorporate a telescoping bolt design, which allows the magazine to be housed in the pistol grip for a shorter weapon. Chambered in 9x19mm."
	icon = 'icons/SCP/guns/smgs/uzi.dmi'
	icon_state = "uzi"
	item_state = "mp5"
	force = 8
	slot_flags = SLOT_BELT|SLOT_BACK
	w_class = ITEM_SIZE_LARGE
	caliber = "9mm"
	origin_tech = list(TECH_COMBAT = 5, TECH_MATERIAL = 2)
	magazine_type = /obj/item/ammo_magazine/scp/uzim9mm
	allowed_magazines = /obj/item/ammo_magazine/scp/uzim9mm

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=0, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.5, 0.7)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-1,-2), dispersion=list(0.2, 0.6, 0.8), autofire_enabled=1),
		)

/obj/item/gun/projectile/scp/automatic/uzi/silenced
	name = "silenced UZI"
	desc = "The Uzi is a family of Israeli open-bolt, blowback-operated submachine guns and machine pistols first designed by Major Uziel ``Uzi`` Gal in the late 1940s, shortly after the establishment of the State of Israel. It is one of the first weapons to incorporate a telescoping bolt design, which allows the magazine to be housed in the pistol grip for a shorter weapon. Chambered in 9x19mm. This one has a silencer."
	icon = 'icons/SCP/guns/smgs/uzi_silenced.dmi'
	icon_state = "uzis"
	silenced = TRUE

/obj/item/gun/projectile/scp/automatic/jericho
	name = "\improper Jericho-114 pistol"
	desc = "Jericho-114 Pistol, a boss of a pistol"
	icon = 'icons/SCP/guns/smgs/jericho.dmi'
	icon_state = "jericho"
	item_state = "ierichon"
	force = 8
	slot_flags = SLOT_BELT
	w_class = ITEM_SIZE_NORMAL
	caliber = ".45"
	origin_tech = list(TECH_COMBAT = 5, TECH_MATERIAL = 2, TECH_ESOTERIC = 3)
	magazine_type = /obj/item/ammo_magazine/scp/ierichon
	allowed_magazines = /obj/item/ammo_magazine/scp/ierichon
	mag_insert_sound = 'sounds/weapons/guns/interaction/pistol_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/pistol_magout.ogg'
	// An automatic pistol, so it borrows the Stechkin APS slide sounds
	bolt_back_sound = 'sounds/weapons/guns/pistol/aps_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/pistol/aps_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=0, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, one_hand_penalty=1, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.6, 1.0)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=2, burst_accuracy=list(0,-1,-2), dispersion=list(0.1, 0.7, 1.1), autofire_enabled=1),
		)

//needs official redraw SCP TODO - placeholder: the old diagonal ak47 sprite from icons/obj/gun.dmi, magazine cut from its -empty state
/obj/item/gun/projectile/scp/automatic/ak47
	name = "\improper AK-47"
	desc = "The most produced rifle in the world. Used in almost every conflict since 1950."
	icon = 'icons/SCP/guns/rifles/ak47.dmi'
	icon_state = "ak47"
	item_state = "ak47"
	wielded_item_state = "ak47-wielded"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "7.62x39mm"
	origin_tech = list(TECH_COMBAT = 5, TECH_MATERIAL = 1, TECH_ESOTERIC = 4)
	magazine_type = /obj/item/ammo_magazine/scp/ak
	allowed_magazines = /obj/item/ammo_magazine/scp/ak
	bolt_hold = FALSE
	bolt_hold_on_empty_mag = FALSE
	mag_insert_sound = 'sounds/weapons/guns/ak-74/reload_mag_in.ogg'
	mag_remove_sound = 'sounds/weapons/guns/ak-74/reload_mag_out.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak-74/ak74_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak-74/ak74_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, one_hand_penalty=3, burst_accuracy=list(0,0,-1), dispersion=list(0.1, 0.6, 1.0)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-2), dispersion=list(0.3, 0.8, 1.2), autofire_enabled=1),
		)

//needs official redraw SCP TODO - placeholder: the old diagonal ak742 sprite from icons/obj/gun.dmi, magazine cut from its -empty state
/obj/item/gun/projectile/scp/automatic/ak19
	name = "\improper AK-19"
	desc = "A 7.62x39mm modernized variant of the original AK-47, exported from Russia. This one has a front grip and updated internals to fire quite a bit faster than it's brother."
	icon = 'icons/SCP/guns/rifles/ak19.dmi'
	icon_state = "ak19"
	item_state = "ak742"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "7.62x39mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/ak
	allowed_magazines = /obj/item/ammo_magazine/scp/ak
	bolt_hold = FALSE
	bolt_hold_on_empty_mag = FALSE
	mag_insert_sound = 'sounds/weapons/guns/ak12/ak12_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/ak12/ak12_magout.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak12/ak12_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak12/ak12_forward.ogg'

	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=null, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.6, 1.0)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-2), dispersion=list(0.1, 0.7, 1.1), autofire_enabled=1),
		)

//needs official redraw SCP TODO - placeholder: the old diagonal rpk sprite from icons/obj/gun.dmi, magazine cut from its -empty state
/obj/item/gun/projectile/scp/automatic/rpk
	name = "\improper RPK-74"
	desc = "A heavy modification of the AK platform sporting a far more machinegun-oriented style and larger burst potential."
	icon = 'icons/SCP/guns/rifles/rpk.dmi'
	icon_state = "rpk"
	item_state = "rpk"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "7.62x39mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/ak
	allowed_magazines = /obj/item/ammo_magazine/scp/ak
	bolt_hold = FALSE
	bolt_hold_on_empty_mag = FALSE
	mag_insert_sound = 'sounds/weapons/guns/ak-74/reload_mag_in.ogg'
	mag_remove_sound = 'sounds/weapons/guns/ak-74/reload_mag_out.ogg'
	bolt_back_sound = 'sounds/weapons/guns/ak-74/ak74_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/ak-74/ak74_forward.ogg'

	firemodes = list(
		list(mode_name="short bursts", burst=5, one_hand_penalty=8, burst_accuracy = list(0,-1,-1,-2,-2), dispersion = list(0.6, 1.0, 1.0, 1.0, 1.2)),
		list(mode_name="long bursts", burst=8, one_hand_penalty=9, burst_accuracy = list(0,-1,-1,-2,-2,-2,-3,-3), dispersion = list(1.0, 1.0, 1.0, 1.0, 1.2)),
		list(mode_name="full auto", burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=10, burst_accuracy = list(0,-1,-2,-2,-2,-3,-3,-4), dispersion = list(1.1, 1.2, 1.3, 1.4, 1.5), autofire_enabled=1),
		)

//needs official redraw SCP TODO - placeholder: the old diagonal m16 sprite from icons/obj/gun.dmi, magazine cut from its -empty state
/obj/item/gun/projectile/scp/automatic/m16
	name = "\improper M16A2"
	desc = "A Foundation-standard service rifle that takes 5.56x45mm straight magazines. Like many reliable firearms of old, the Foundation has found a use for them in the hands of Security Department operatives."
	icon = 'icons/SCP/guns/rifles/m16.dmi'
	icon_state = "m16"
	item_state = "m16"
	force = 10
	slot_flags = SLOT_BACK
	w_class = ITEM_SIZE_HUGE
	caliber = "5.56x45mm"
	origin_tech = list(TECH_COMBAT = 6, TECH_MATERIAL = 1, TECH_ESOTERIC = 5)
	magazine_type = /obj/item/ammo_magazine/scp/stanag_mag
	allowed_magazines = /obj/item/ammo_magazine/scp/stanag_mag
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE
	mag_insert_sound = 'sounds/weapons/guns/m4a1/m4a1_load.ogg'
	mag_remove_sound = 'sounds/weapons/guns/m4a1/m4a1_unload.ogg'
	bolt_back_sound = 'sounds/weapons/guns/m4a1/m4a1_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/m4a1/m4a1_forward.ogg'

	//Assault rifle, burst fire degrades quicker than SMG, worse one-handing penalty
	firemodes = list(
		list(mode_name="semiauto",       burst=1, fire_delay=0, one_hand_penalty=2, burst_accuracy=null, dispersion=null),
		list(mode_name="3-round bursts", burst=3, fire_delay=1, one_hand_penalty=3, burst_accuracy=list(0,-1,-1), dispersion=list(0.0, 0.5, 0.8)),
		list(mode_name="full auto",      burst=1, fire_delay=0, burst_delay=1, one_hand_penalty=4, burst_accuracy=list(0,-1,-1,-2), dispersion=list(0.1, 0.6, 0.9), autofire_enabled=1),
		)

//needs official redraw SCP TODO - PR #1167 also listed an MP7, a UMP and a PP-19 Bizon (as the Chaos Insurgency SMG).
// No sprite exists for any of them (none in F19, PR #1167 or Civ13), so they stay commented out until icons are drawn.
/*
/obj/item/gun/projectile/scp/automatic/mp7
	name = "\improper MP7A1"
	desc = "A compact Heckler & Koch personal defence weapon. Its small 4.6x30mm rounds punch through soft armour."
	icon = 'icons/SCP/guns/smgs/mp7.dmi'
	icon_state = "mp7"
	item_state = "mp5"
	w_class = ITEM_SIZE_NORMAL
	caliber = "4.6x30mm" // needs its own casing, projectile and 40-round magazine

/obj/item/gun/projectile/scp/automatic/ump45
	name = "\improper UMP45"
	desc = "A Heckler & Koch submachine gun chambered in .45 ACP, built as a cheaper, lighter successor to the MP5."
	icon = 'icons/SCP/guns/smgs/ump45.dmi'
	icon_state = "ump45"
	item_state = "mp5"
	w_class = ITEM_SIZE_LARGE
	caliber = ".45" // needs a 25-round .45 magazine

/obj/item/gun/projectile/scp/automatic/pp19
	name = "\improper PP-19 Bizon"
	desc = "A Russian 9mm submachine gun fed from a 64-round helical magazine under the barrel. Favoured by Chaos Insurgency cells."
	icon = 'icons/SCP/guns/smgs/pp19.dmi'
	icon_state = "pp19"
	item_state = "mp5"
	w_class = ITEM_SIZE_LARGE
	caliber = "9mm" // needs a 64-round helical magazine
*/
