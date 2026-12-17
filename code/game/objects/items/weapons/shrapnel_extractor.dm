/obj/item/shrapnel_extractor
	name = "shrapnel extractor"
	desc = "A handheld suction tool used to pull bullets, shrapnel, and other foreign objects out of wounds."
	icon = 'icons/obj/surgery.dmi'
	icon_state = "hemostat"
	matter = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_PLASTIC = 2000)
	obj_flags = OBJ_FLAG_CONDUCTIBLE
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_MATERIAL = 1, TECH_BIO = 2)
	attack_verb = list("probed", "extracted")

/obj/item/shrapnel_extractor/attack(mob/living/carbon/human/M, mob/living/user)
	if(!ishuman(M) || !isliving(user))
		return ..()
	if(user.a_intent != I_HELP)
		return ..()
	if(!user.zone_sel)
		return
	var/obj/item/organ/external/affected = M.get_organ(user.zone_sel.selecting)
	if(!affected || affected.is_stump())
		to_chat(user, SPAN_WARNING("There is no limb there to extract from."))
		return
	var/list/embedded = list()
	for(var/datum/wound/wound in affected.wounds)
		if(LAZYLEN(wound.embedded_objects))
			embedded |= wound.embedded_objects
	if(!length(embedded))
		to_chat(user, SPAN_NOTICE("You find nothing embedded in \the [M]'s [affected.name]."))
		return
	user.visible_message(SPAN_NOTICE("\The [user] begins probing \the [M]'s [affected.name] with \the [src]."),
		SPAN_NOTICE("You begin probing \the [M]'s [affected.name] with \the [src]."))
	if(!do_after(user, 4 SECONDS, M, bonus_percentage = 25))
		return
	embedded = list()
	for(var/datum/wound/wound in affected.wounds)
		if(LAZYLEN(wound.embedded_objects))
			embedded |= wound.embedded_objects
	if(!length(embedded))
		to_chat(user, SPAN_NOTICE("There is nothing left embedded in \the [M]'s [affected.name]."))
		return
	var/atom/movable/removed = pick(embedded)
	M.remove_implant(removed, TRUE, affected)
	M.custom_pain("Something is pulled free from your [affected.name]!", 20, affecting = affected)
	user.visible_message(SPAN_NOTICE("\The [user] pulls \the [removed] out of \the [M]'s [affected.name] with \the [src]."),
		SPAN_NOTICE("You pull \the [removed] out of \the [M]'s [affected.name]."))
	playsound(M.loc, 'sounds/effects/squelch1.ogg', 15, 1)
	if(!(user.l_hand && user.r_hand))
		user.put_in_hands(removed)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.bloody_hands(M)
