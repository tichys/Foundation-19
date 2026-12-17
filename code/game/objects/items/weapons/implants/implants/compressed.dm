/obj/item/implant/compressed
	name = "compressed matter implant"
	desc = "Based on compressed matter technology, can store a single item."
	icon_state = "implant_evil"
	origin_tech = list(TECH_MATERIAL = 4, TECH_BIO = 2, TECH_ESOTERIC = 2)
	hidden = TRUE
	var/activation_emote
	var/obj/item/scanned

/obj/item/implant/compressed/trigger(emote, mob/source)
	if(!scanned)
		return FALSE

	if(emote == activation_emote)
		to_chat(source, "The air glows as \the [scanned] uncompresses.")
		activate()

/obj/item/implant/compressed/activate()
	if(malfunction)
		return
	if(imp_in)
		imp_in.put_in_hands(scanned)
	else
		scanned.forceMove(get_turf(src))
	qdel(src)

/obj/item/implant/compressed/implanted(mob/living/source)
	activation_emote = input("Choose activation emote:") in list("blink", "blink_r", "eyebrow", "chuckle", "twitch_v", "frown", "nod", "blush", "giggle", "grin", "groan", "shrug", "smile", "pale", "sniff", "whimper", "wink")
	var/activation_string = "can be activated by using the [activation_emote] emote, <B>say *[activation_emote]</B> to attempt to activate."
	if(source.mind)
		source.StoreMemory("\A [src] [activation_string]", /decl/memory_options/system)
	to_chat(source, "\The [src] [activation_string]")
	return TRUE

/obj/item/implanter/compressed
	name = "implanter (C)"
	icon_state = "cimplanter1"
	desc = "The matter compressor safety is on."
	imp = /obj/item/implant/compressed
	var/const/SAFETY_OFF = 0
	var/const/SAFETY_ON = 1
	/// an item is compressed inside; the safety can't be toggled any more~
	var/const/SAFETY_USED = 2
	var/safe = SAFETY_ON

/obj/item/implanter/compressed/on_update_icon()
	if(istype(imp, /obj/item/implant/compressed))
		var/obj/item/implant/compressed/compression_implant = imp
		icon_state = compression_implant.scanned ? "cimplanter2" : "cimplanter1"
	else
		icon_state = "cimplanter0"

/obj/item/implanter/compressed/attack(mob/M, mob/user)
	var/obj/item/implant/compressed/compression_implant = imp
	if(!istype(compression_implant))
		return
	if(!compression_implant.scanned)
		to_chat(user, SPAN_WARNING("Please compress an object with the implanter first."))
		return
	..()

/obj/item/implanter/compressed/afterattack(obj/item/used_item, mob/user, proximity)
	if(!proximity || !istype(used_item))
		return
	if(!istype(imp, /obj/item/implant/compressed))
		to_chat(user, SPAN_WARNING("There is no compressed matter implant in \the [src]!"))
		return
	var/obj/item/implant/compressed/compression_implant = imp
	if(compression_implant.scanned)
		if(!istype(used_item, /obj/item/storage))
			to_chat(user, SPAN_WARNING("Something is already compressed inside the implant!"))
		return
	else if(safe >= SAFETY_ON)
		if(!istype(used_item, /obj/item/storage))
			to_chat(user, SPAN_WARNING("The matter compressor safeties prevent you from doing that."))
		return
	if(ishuman(used_item.loc))
		var/mob/living/carbon/human/holder = used_item.loc
		if(!holder.unEquip(used_item))
			return
	else if(istype(used_item.loc, /obj/item/storage))
		var/obj/item/storage/container = used_item.loc
		container.remove_from_storage(used_item)
	compression_implant.scanned = used_item
	used_item.forceMove(src) // stored inside the implanter~
	safe = SAFETY_USED
	desc = "It currently contains some matter."
	update_icon()

/obj/item/implanter/compressed/attack_self(mob/user)
	if(!imp || safe == SAFETY_USED)
		return ..()

	safe = safe == SAFETY_ON ? SAFETY_OFF : SAFETY_ON
	to_chat(user, SPAN_NOTICE("You [safe ? "enable" : "disable"] the matter compressor safety."))
	desc = "The matter compressor safety is [safe ? "on" : "off"]."
