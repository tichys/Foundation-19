/datum/extension/holster
	base_type = /datum/extension/holster
	var/atom/atom_holder
	var/obj/item/storage/storage
	var/sound_in = 'sounds/effects/holster/holsterin.ogg'
	var/sound_out = 'sounds/effects/holster/holsterout.ogg'
	var/list/can_holster = null
	var/obj/item/holstered = null

/datum/extension/holster/New(holder, storage, sound_in, sound_out, can_holster)
	..()
	atom_holder = holder
	src.storage = storage
	src.sound_in = sound_in || src.sound_in
	src.sound_out = sound_out || src.sound_out
	src.can_holster = can_holster

	atom_holder.verbs += /atom/proc/holster_verb

/datum/extension/holster/Destroy()
	. = ..()
	atom_holder.verbs -= /atom/proc/holster_verb

/datum/extension/holster/proc/can_holster(obj/item/I)
	if(can_holster)
		if(is_type_in_list(I,can_holster))
			return 1
		return 0
	if(I.slot_flags & SLOT_HOLSTER)
		return 1
	return 0

/datum/extension/holster/proc/holster(obj/item/I, mob/living/user)
	if(!storage)
		return 1
	if(!holstered && storage.storage_slots != null && storage.contents.len >= storage.storage_slots - 1)
		if(!can_holster(I))
			to_chat(user, SPAN_NOTICE("\The [I] won't fit in \the [atom_holder]'s holster!."))
			return TRUE
	if(can_holster(I))
		if(holstered && istype(user))
			to_chat(user, SPAN_WARNING("There is already \a [holstered] holstered here!"))
			return TRUE
		// holstering from our hands costs the item's time_to_equip; spawn code holsters straight in without a wait~
		// the holster can be filled or the item dropped meanwhile so both are checked again~
		if(istype(user) && (I == user.get_active_hand() || I == user.get_inactive_hand()) && (!user.do_equip_delay(I, I.time_to_equip, FALSE, " in [where_for(user, TRUE)]", " in [where_for(user, FALSE)]") || holstered || I.loc != user))
			return TRUE
		if(sound_in)
			playsound(get_turf(atom_holder), sound_in, 50)
		if(istype(user))
			user.stop_aiming(no_message=1)
		holstered = I
		storage.handle_item_insertion(holstered, 1)
		holstered.add_fingerprint(user)
		user.visible_message(SPAN_NOTICE("\The [user] holsters \the [holstered] in [where_for(user, FALSE)]."), SPAN_NOTICE("You holster \the [holstered] in [where_for(user, TRUE)]."))
		set_holstered(I)
		return TRUE
	return FALSE

/// Marks I, already inside our storage, as the holstered item. No sound or message, so pre-filled holsters use it too.
/datum/extension/holster/proc/set_holstered(obj/item/I)
	holstered = I
	storage.w_class = max(storage.w_class, I.w_class)
	atom_holder.SetName("occupied [initial(atom_holder.name)]")
	atom_holder.update_icon()
	RegisterSignal(I, COMSIG_MOVED, PROC_REF(check_holster))
	RegisterSignal(I, COMSIG_PARENT_QDELETING, PROC_REF(clear_holster))

/datum/extension/holster/proc/clear_holster()
	UnregisterSignal(holstered, COMSIG_MOVED)
	UnregisterSignal(holstered, COMSIG_PARENT_QDELETING)
	holstered = null
	storage.w_class = initial(storage.w_class)
	atom_holder.SetName(initial(atom_holder.name))

/datum/extension/holster/proc/unholster(mob/user as mob, avoid_intent = FALSE)
	if(!holstered)
		return 0
	if(user.get_active_hand() && user.get_inactive_hand())
		to_chat(user, SPAN_WARNING("You need an empty hand to draw \the [holstered]!"))
		return 1
	var/using_intent_preference = user.client ? user.client.get_preference_value(/datum/client_preference/holster_on_intent) == GLOB.PREF_YES : FALSE
	if(avoid_intent || (using_intent_preference && user.a_intent != I_HELP))
		// drawing costs the item's time_to_unequip; it can be taken or our hands filled meanwhile~
		var/obj/item/drawn = holstered
		if(!user.do_equip_delay(drawn, drawn.time_to_unequip, TRUE, " from [where_for(user, TRUE)]", " from [where_for(user, FALSE)]") || holstered != drawn || (user.get_active_hand() && user.get_inactive_hand()))
			return 1
		var/sound_vol = 25
		if(user.a_intent == I_HURT)
			sound_vol = 50
			if(istype(holstered, /obj/item/gun))
				var/obj/item/gun/G = holstered
				G.check_accidents(user)
				if(G.safety() && !user.skill_fail_prob(SKILL_WEAPONS, 100, SKILL_EXPERIENCED, 0.5)) //Experienced shooter will disable safety before shooting.
					G.toggle_safety(user)
			user.visible_message(
				SPAN_DANGER("\The [user] draws \the [holstered] from [where_for(user, FALSE)], ready to go!"),
				SPAN_WARNING("You draw \the [holstered] from [where_for(user, TRUE)], ready to go!")
				)
		else
			user.visible_message(
				SPAN_NOTICE("\The [user] draws \the [holstered] from [where_for(user, FALSE)], pointing it at the ground."),
				SPAN_NOTICE("You draw \the [holstered] from [where_for(user, TRUE)], pointing it at the ground.")
				)
		if(sound_out)
			playsound(get_turf(atom_holder), sound_out, sound_vol)
		holstered.add_fingerprint(user)
		holstered.queue_icon_update()
		user.put_in_hands(holstered)
		storage.w_class = initial(storage.w_class)
		atom_holder.update_icon()
		return 1
	return 0

/// Names this holster in a message about user: "your hip holster" (self = TRUE), "his hip holster" (self = FALSE),
/// or "the hip holster" when user isn't wearing it. Uses the plain name, not the "occupied" one.
/datum/extension/holster/proc/where_for(mob/user, self)
	var/label = initial(atom_holder.name)
	if(user?.contains(atom_holder))
		return self ? "your [label]" : "[user.p_their()] [label]"
	return "the [label]"

/datum/extension/holster/proc/examine_holster(mob/user)
	if (holstered)
		to_chat(user, "\A [holstered] is holstered here.")
	else
		to_chat(user, "It is empty.")

/datum/extension/holster/proc/check_holster()
	if(holstered.loc != storage)
		clear_holster()

/atom/proc/holster_verb(holster_name in get_holsters())
	set name = "Holster"
	set category = "Object"
	set src in usr

	if(usr.incapacitated())
		return

	var/datum/extension/holster/H = get_holsters()[holster_name]
	if(!H)
		return

	if(!H.holstered)
		var/obj/item/W = usr.get_active_hand()
		if(!istype(W, /obj/item))
			to_chat(usr, SPAN_WARNING("You're not holding anything to holster."))
			return
		H.holster(W, usr)
	else
		H.unholster(usr, 1)

/atom/proc/get_holsters()
	. = list()
	if(has_extension(src, /datum/extension/holster))
		.[name] = get_extension(src, /datum/extension/holster)

/obj/item/clothing/under/get_holsters()
	. = ..()
	var/holster_accessories_by_name = list()
	for(var/obj/accessory in accessories)
		if(has_extension(accessory, /datum/extension/holster))
			group_by(holster_accessories_by_name , accessory.name, accessory)

	for(var/accessory_name in holster_accessories_by_name)
		var/list/holster_accessories = holster_accessories_by_name[accessory_name]
		if(holster_accessories.len == 1)
			.[accessory_name] = get_extension(holster_accessories[1], /datum/extension/holster)
		else
			for(var/i = 1 to holster_accessories.len)
				var/holster_name = "[accessory_name] [i]"
				.[holster_name] = get_extension(holster_accessories[i], /datum/extension/holster)
