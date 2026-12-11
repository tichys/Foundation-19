/// a sealed single dose of up to 15u printed by the chem master; snapped open then drawn up with a syringe or poured out~
/// the glass base already drinks and pours and splashes and shatters when thrown; this adds the seal and the sharp neck~
/obj/item/reagent_containers/glass/ampule
	name = "glass ampule"
	desc = "A small sealed glass ampule holding a single dose, the neck is designed to be snapped off before use. Not suitable for direct drinking."
	icon = 'icons/obj/ampule.dmi'
	icon_state = "ampule"
	item_state = "beaker"
	matter = list(MATERIAL_GLASS = 50)
	volume = 15
	amount_per_transfer_from_this = 15
	possible_transfer_amounts = "5;10;15"
	w_class = ITEM_SIZE_TINY
	atom_flags = 0 // sealed glass; pours and syringes can't reach it until the neck is snapped~

/// half the bag space of a syringe; storage sums these costs as numbers so a fraction is fine~
/obj/item/reagent_containers/glass/ampule/get_storage_cost()
	return 0.7 //0.5* // to adjust for the current icon size.

/obj/item/reagent_containers/glass/ampule/attack_self(mob/user)
	if(is_open_container()) // the neck is gone; there's no lid to put back on~
		return

	// the same medical skill a syringe asks for; untrained hands crush it like a syringe snaps its needle~
	if(!user.skill_check(SKILL_MEDICAL, SKILL_BASIC) && prob(50)) // 50% chance to fumble if untrained, lucky or not...
		crush_in_hand(user)
		return

	atom_flags |= ATOM_FLAG_OPEN_CONTAINER
	playsound(src, SFX_GLASS_CRACK, 40, TRUE)
	user.visible_message(SPAN_NOTICE("\The [user] snaps the neck off \the [src]."), SPAN_NOTICE("You snap the neck off \the [src]."))
	update_icon()

/// the fumble for snapping it without medical training; cuts the hand holding it and spills the dose~
/obj/item/reagent_containers/glass/ampule/proc/crush_in_hand(mob/user)
	user.visible_message(SPAN_DANGER("\The [user] fumbles with \the [src] and crushes it!"), SPAN_DANGER("You fumble with \the [src] and crush it in your hand!"))
	if(isliving(user))
		var/mob/living/holder = user
		holder.apply_damage(3, BRUTE, holder.hand ? BP_L_HAND : BP_R_HAND, DAM_SHARP, used_weapon = src) // same w the syringe fumble's 3 brute; in the hand holding it~

	if(reagents.total_volume)
		reagents.splash(user, reagents.total_volume)

	playsound(src, SFX_SHATTER, 70, TRUE)
	new /obj/item/material/shard(get_turf(user))
	qdel(src)

/obj/item/reagent_containers/glass/ampule/standard_feed_mob(mob/user, mob/target)
	var/volume_before = reagents.total_volume
	. = ..()

	// the snapped neck is sharp; it's why the label warns against drinking straight from it~
	if(reagents.total_volume < volume_before && isliving(target) && prob(25))
		var/mob/living/drinker = target
		drinker.apply_damage(2, BRUTE, BP_HEAD, DAM_SHARP, used_weapon = src)
		to_chat(drinker, SPAN_WARNING("You cut your lip on the broken neck of \the [src]."))
		drinker.custom_emote("winces in pain as they cut their lip on the broken neck of \the [src].")

/obj/item/reagent_containers/glass/ampule/on_reagent_change()
	update_icon()

/obj/item/reagent_containers/glass/ampule/on_update_icon()
	cut_overlays()
	icon_state = is_open_container() ? "ampule_open" : "ampule"
	if(reagents?.total_volume)
		add_overlay(overlay_image(icon, "ampule_fill", reagents.get_color(), RESET_COLOR))
