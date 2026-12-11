/obj/aura/personal_shield
	name = "personal shield"

/obj/aura/personal_shield/added_to(mob/living/L)
	..()
	playsound(user,'sounds/weapons/flash.ogg',35,1)
	to_chat(user,SPAN_NOTICE("You feel your body prickle as \the [src] comes online."))

/obj/aura/personal_shield/bullet_act(obj/item/projectile/P, def_zone)
	user.visible_message(SPAN_WARNING("\The [user]'s [src.name] flashes before \the [P] can hit them!"))
	new /obj/effect/temp_visual/temporary(get_turf(src), 2 SECONDS,'icons/obj/machines/shielding.dmi',"shield_impact")
	playsound(user,'sounds/effects/basscannon.ogg',35,1)
	return AURA_FALSE|AURA_CANCEL

/obj/aura/personal_shield/removed()
	to_chat(user,SPAN_WARNING("\The [src] goes offline!"))
	playsound(user,'sounds/mecha/internaldmgalarm.ogg',25,1)
	..()

/obj/aura/personal_shield/device
	var/obj/item/device/personal_shield/shield

/obj/aura/personal_shield/device/bullet_act()
	. = ..()
	if(shield)
		shield.take_charge()

/obj/aura/personal_shield/device/New(mob/living/user, user_shield)
	..()
	shield = user_shield

/obj/aura/personal_shield/device/added_to(mob/living/L)
	..()
	// /mob/living/Destroy() only unlinks auras; this one deletes itself so the device and the mob can be freed~
	RegisterSignal(user, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/obj/aura/personal_shield/device, on_user_deleted))

/obj/aura/personal_shield/device/proc/on_user_deleted()
	SIGNAL_HANDLER
	qdel(src)

/obj/aura/personal_shield/device/Destroy()
	if(user)
		UnregisterSignal(user, COMSIG_PARENT_QDELETING)
	// turned off or its mob deleted or removed by an admin; the device must never think it's still on~
	var/obj/item/device/personal_shield/device = shield
	shield = null
	if(device?.shield == src)
		device.shield = null
		if(!QDELETED(device))
			device.update_name()
			device.update_icon()
	return ..()
