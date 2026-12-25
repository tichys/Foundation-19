/datum/keybinding/human
	category = CATEGORY_HUMAN

/datum/keybinding/human/can_use(client/user)
	return ishuman(user.mob)

/datum/keybinding/human/quick_equip
	hotkey_keys = list("E")
	classic_keys = list("Unbound")
	name = "quick_equip"
	full_name = "Quick Equip"
	description = "Quickly puts an item in the best slot available"

/datum/keybinding/human/quick_equip/down(client/user)
	var/mob/living/carbon/human/H = user.mob
	H.quick_equip()
	return TRUE

/datum/keybinding/human/holster
	hotkey_keys = list("J")
	classic_keys = list("Unbound")
	name = "holster"
	full_name = "Holster"
	description = "Draw or holster weapon"

/datum/keybinding/human/holster/down(client/user)
	var/mob/living/carbon/human/H = user.mob
	if(H.incapacitated())
		return

	var/obj/item/holster_item = H.get_active_hand()
	// The belt's holster comes first, then the uniform's (which also has its own key, Shift+E):
	// holster what we hold in the first free one that takes it, or draw from the first with something in it.
	if(holster_item && H.canUnEquip(holster_item))
		var/datum/extension/holster/free = H.free_holster_for(holster_item, belt_first = TRUE)
		if(free)
			free.holster(holster_item, H)
			return

	if(H.draw_from_holsters(belt_first = TRUE))
		return

	if(!length(H.all_holsters()))
		return TRUE
	if(holster_item)
		to_chat(H, SPAN_WARNING("You can't holster \the [holster_item]."))
	else
		to_chat(H, SPAN_WARNING("You're not holding anything to holster."))

/datum/keybinding/human/uniform_holster
	hotkey_keys = list("ShiftE")
	classic_keys = list("Unbound")
	name = "uniform_holster"
	full_name = "Uniform Holster"
	description = "Holster into the holster on your uniform, or draw from it (from the belt if it is empty)"

/datum/keybinding/human/uniform_holster/down(client/user)
	var/mob/living/carbon/human/H = user.mob
	if(H.incapacitated())
		return
	var/list/holsters = H.uniform_holsters()
	var/obj/item/I = H.get_active_hand()
	if(I)
		if(!length(holsters))
			to_chat(H, SPAN_WARNING("There's no holster on your uniform."))
			return TRUE
		if(!H.canUnEquip(I))
			to_chat(H, SPAN_WARNING("You can't let go of \the [I]!"))
			return TRUE
		for(var/datum/extension/holster/E in holsters)
			if(E.storage && !E.holstered && E.can_holster(I))
				E.holster(I, H)
				return TRUE
		to_chat(H, SPAN_WARNING("The holster on your uniform is full or can't take \the [I]."))
		return TRUE
	// Draw from the uniform's holster, or from the belt's if the uniform has none or it is empty.
	if(H.draw_from_holsters())
		return TRUE
	if(length(H.all_holsters()))
		to_chat(H, SPAN_WARNING("Your holsters are empty."))
	return TRUE

/datum/keybinding/human/give
	hotkey_keys = list("G")
	classic_keys = list("Unbound")
	name = "give_item"
	full_name = "Give Item"
	description = "Give the item you're currently holding"

/datum/keybinding/human/give/down(client/user)
	var/mob/living/carbon/human/H = user.mob
	var/list/valid_mobs = list()
	for(var/mob/living/carbon/human/target in orange(1, H))
		if(!istype(target) || target.incapacitated() || target.client == null)
			continue
		valid_mobs += target
	if(!LAZYLEN(valid_mobs))
		to_chat(H, SPAN_WARNING("There's nobody nearby to give items to."))
		return
	H.give(pick(valid_mobs))
	return TRUE

/datum/keybinding/human/delay_blink
	hotkey_keys = list("Space")
	classic_keys = list("Unbound")
	name = "d_blink"
	full_name = "Delay Blink"
	description = "Spam in order to delay blinking."

/datum/keybinding/human/delay_blink/down(client/user)
	var/mob/living/carbon/human/H = user.mob
	var/obj/item/organ/internal/eyes/h_eyes = H.internal_organs_by_name[BP_EYES]
	h_eyes?.delay_blink()
	return TRUE

