/obj/item/gun/projectile/scp/pistol
	abstract_type = /obj/item/gun/projectile/scp/pistol
	w_class = ITEM_SIZE_NORMAL
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2)
	load_method = MAGAZINE
	action_type = GUN_DOUBLE_ACTION
	bolt_back_sound = 'sounds/weapons/guns/pistol/grach_bolt_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/pistol/grach_bolt_forward.ogg'
	has_bolt_icon = TRUE
	bolt_hold = TRUE
	bolt_hold_on_empty_mag = TRUE

/obj/item/gun/projectile/scp/pistol/mk9
	name = "\improper MK9 Foundation pistol"
	desc = "Standard issue 9mm pistol of the SCP Foundation. Based on the HK VP9."
	icon = 'icons/SCP/guns/pistols/mk9.dmi'
	icon_state = "mk9"
	caliber = "9mm"
	fire_delay = 2
	magazine_type = /obj/item/ammo_magazine/scp/mk9
	allowed_magazines = list(/obj/item/ammo_magazine/scp/mk9)

/obj/item/gun/projectile/scp/pistol/m1911
	name = "\improper M1911 pistol"
	desc = "A classic Model 1911 pistol. Still effective even today, generally used as a surplus sidearm for Foundation security staff."
	icon = 'icons/SCP/guns/pistols/m1911.dmi'
	icon_state = "colt"
	caliber = ".45"
	fire_delay = 3
	magazine_type = /obj/item/ammo_magazine/scp/m1911
	allowed_magazines = list(/obj/item/ammo_magazine/scp/m1911)
	action_type = GUN_SINGLE_ACTION

/obj/item/gun/projectile/scp/pistol/usp45tac
	name = "\improper MK45 Tactical pistol"
	desc = "Sidearm assigned to certain operatives and guards of the Foundation. Chambered in .45ACP, based on the HK USP45 Tactical."
	icon = 'icons/SCP/guns/pistols/usp45.dmi'
	icon_state = "usp45-tactical"
	caliber = ".45"
	fire_delay = 3
	magazine_type = /obj/item/ammo_magazine/scp/usp45
	allowed_magazines = list(/obj/item/ammo_magazine/scp/usp45)

/obj/item/gun/projectile/scp/pistol/grach
	name = "\improper MP-443 Grach"
	desc = "The Russian army's 9mm service pistol. Chaos Insurgency operatives carry it as their sidearm."
	icon = 'icons/SCP/guns/pistols/grach.dmi'
	icon_state = "grach"
	caliber = "9mm"
	fire_delay = 2
	magazine_type = /obj/item/ammo_magazine/scp/grach
	allowed_magazines = list(/obj/item/ammo_magazine/scp/grach)
	mag_insert_sound = 'sounds/weapons/guns/pistol/grach_load.ogg'
	mag_remove_sound = 'sounds/weapons/guns/pistol/grach_unload.ogg'

/*
	Old SCP pistols moved onto the new system
*/

/obj/item/gun/projectile/scp/pistol/glock
	name = "\improper Glock 19"
	desc = "The Glock is a brand of polymer-framed, short recoil-operated, striker-fired, locked-breech semi-automatic pistols designed and produced by Austrian manufacturer Glock Ges.m.b.H. The firearm entered Austrian military and police service by 1982 after becoming the top performer in reliability and safety tests. Chambered in 9x19mm."
	icon = 'icons/SCP/guns/pistols/glock.dmi'
	icon_state = "glock"
	caliber = "9mm"
	fire_delay = 3
	magazine_type = /obj/item/ammo_magazine/scp/mk9
	allowed_magazines = list(/obj/item/ammo_magazine/scp/mk9)
	bolt_back_sound = 'sounds/weapons/guns/pistol/pistol2_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/pistol/pistol2_forward.ogg'

/obj/item/gun/projectile/scp/pistol/glock/glock30
	name = "\improper Glock 30"
	desc = "The Glock is a brand of polymer-framed, short recoil-operated, striker-fired, locked-breech semi-automatic pistols designed and produced by Austrian manufacturer Glock Ges.m.b.H. The firearm entered Austrian military and police service by 1982 after becoming the top performer in reliability and safety tests. This one is made to fire faster, and control better. Chambered in 9x19mm."
	icon = 'icons/SCP/guns/pistols/glock30.dmi'
	icon_state = "glock30"
	fire_delay = 1

/obj/item/gun/projectile/scp/pistol/makarov
	name = "\improper Makarov pistol"
	desc = "Shortly after the Second World War, the Soviet Union reactivated its plans to replace the TT pistols and Nagant M1895 revolvers. The adoption of the future AK assault rifle relegated the pistol to a light, handy self-defense weapon. The TT was unsuited for such a role, as it was heavy and bulky. Also, the Tokarev pistols omitted a safety and magazines were deemed too easy to lose. As a result, in December 1945, two separate contests for a new service pistol were created, respectively for a 7.62mm and 9mm pistol. It was later judged that the new 9.2x18mm cartridge, designed by B. V. Semin, was the best round suited for the intended role. The lower pressures of the cartridge allowed practical straight blowback operation, while retaining low recoil and good stopping power. This version is chambered in 9x19mm."
	icon = 'icons/SCP/guns/pistols/makarov.dmi'
	icon_state = "makarov"
	caliber = "9mm"
	fire_delay = 2
	magazine_type = /obj/item/ammo_magazine/scp/a9mm
	allowed_magazines = list(/obj/item/ammo_magazine/scp/a9mm)
	bolt_back_sound = 'sounds/weapons/guns/pistol/pm_back.ogg'
	bolt_forward_sound = 'sounds/weapons/guns/pistol/pm_forward.ogg'

/obj/item/gun/projectile/scp/pistol/p232
	name = "\improper Sig Sauer P232"
	desc = "The Sig P232 draws it's lineage from the older P-230, which in itself comes from the Sauer 38H. The old Sauer 38H was a blowback pistol intended to compete with the Walther PPK and Mauser HSC handguns. Due to Germany's pressing need for every last handgun they could get their hands on in the Second World War, Sauer would produce the 38H until the factory was captured by the Allies in 1945. The Sig P232, carries on the legacy of the Sauer 38H in spirit, as it is very much a modernized variant of the old handgun. This version is chambered in .380 ACP."
	icon = 'icons/SCP/guns/pistols/p232.dmi'
	icon_state = "p232"
	caliber = ".380"
	fire_delay = 2
	magazine_type = /obj/item/ammo_magazine/scp/a380
	allowed_magazines = list(/obj/item/ammo_magazine/scp/a380)

/obj/item/gun/projectile/scp/pistol/m1911/gold
	name = "gold trimmed M1911"
	desc = "A classic Model 1911 pistol. A trusty sidearm even to this day, usually seen by administrative staff. Now trimmed in a luxury gold."
	icon = 'icons/SCP/guns/pistols/m1911_gold.dmi'
	icon_state = "colt_gold"
	fire_delay = 2

/obj/item/gun/projectile/scp/pistol/silenced
	name = "silenced pistol"
	desc = "A handgun with an integral silencer. Uses .45 rounds."
	icon = 'icons/SCP/guns/pistols/silenced_pistol.dmi'
	icon_state = "silenced_pistol"
	item_state = "gun"
	caliber = ".45"
	silenced = TRUE
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2, TECH_ESOTERIC = 8)
	magazine_type = /obj/item/ammo_magazine/c45m
	allowed_magazines = list(/obj/item/ammo_magazine/c45m)
	has_bolt_icon = FALSE //needs official redraw SCP TODO: no slide-back sprite

/obj/item/gun/projectile/scp/pistol/gyrojet
	name = "prototype pistol"
	desc = "A bulky foundation prototype pistol designed to fire self propelled rounds."
	icon = 'icons/SCP/guns/pistols/gyrojet.dmi'
	icon_state = "gyrojet"
	item_state = "gun"
	slot_flags = SLOT_BELT
	caliber = CALIBER_GYROJET
	origin_tech = list(TECH_COMBAT = 3)
	fire_delay = 25
	magazine_type = /obj/item/ammo_magazine/gyrojet
	allowed_magazines = list(/obj/item/ammo_magazine/gyrojet)
	handle_casings = CLEAR_CASINGS //the projectile is the casing
	auto_eject = TRUE
	auto_eject_sound = 'sounds/weapons/smg_empty_alarm.ogg'
	mag_insert_sound = 'sounds/weapons/guns/interaction/hpistol_magin.ogg'
	mag_remove_sound = 'sounds/weapons/guns/interaction/hpistol_magout.ogg'
	has_bolt_icon = FALSE //needs official redraw SCP TODO: no slide-back sprite
