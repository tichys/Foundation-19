
/obj/item/bodybag/cryobag
	name = "stasis bag"
	desc = "A folded, reusable bag designed to prevent additional damage to an occupant, especially useful if short on time or in \
	a hostile enviroment."
	icon = 'icons/obj/closets/cryobag.dmi'
	icon_state = "bodybag_folded"
	origin_tech = list(TECH_BIO = 4)
	var/stasis_power
	/// deciseconds the deployed bag had left before its next wear step; null on a bag that was never used
	var/degradation_time

/obj/item/bodybag/cryobag/attack_self(mob/user)
	var/obj/structure/closet/body_bag/cryobag/R = new /obj/structure/closet/body_bag/cryobag(user.loc)
	if(stasis_power)
		R.stasis_power = stasis_power
	if(degradation_time)
		R.degradation_time = degradation_time
	R.update_icon()
	R.add_fingerprint(user)
	qdel(src)

/obj/structure/closet/body_bag/cryobag
	name = "stasis bag"
	desc = "A reusable plastic bag designed to prevent additional damage to an occupant, especially useful if short on time or in \
	a hostile enviroment."
	icon = 'icons/obj/closets/cryobag.dmi'
	item_path = /obj/item/bodybag/cryobag

	storage_types = CLOSET_STORAGE_MOBS
	var/datum/gas_mixture/airtank

	var/stasis_power = 20
	/// deciseconds left until stasis_power drops to 75%; counts down only while a human is inside
	var/degradation_time = 150 SECONDS

/obj/structure/closet/body_bag/cryobag/Initialize()
	. = ..()
	airtank = new()
	airtank.temperature = T0C
	airtank.adjust_gas(GAS_OXYGEN, MOLES_O2STANDARD, 0)
	airtank.adjust_gas(GAS_NITROGEN, MOLES_N2STANDARD)
	update_icon()

/obj/structure/closet/body_bag/cryobag/Destroy()
	STOP_PROCESSING(SSobj, src)
	QDEL_NULL(airtank)
	return ..()

/obj/structure/closet/body_bag/cryobag/Entered(atom/movable/AM)
	if(ishuman(AM))
		START_PROCESSING(SSobj, src)
	..()

/obj/structure/closet/body_bag/cryobag/Exited(atom/movable/AM)
	if(ishuman(AM))
		STOP_PROCESSING(SSobj, src)
	. = ..()

/obj/structure/closet/body_bag/cryobag/on_update_icon()
	..()
	cut_overlays()
	var/image/I = image(icon, "indicator[opened]")
	I.appearance_flags = RESET_COLOR
	var/maxstasis = initial(stasis_power)
	if(stasis_power > 0.5 * maxstasis)
		I.color = COLOR_LIME
	else if(stasis_power)
		I.color = COLOR_YELLOW
	else
		I.color = COLOR_RED
	add_overlay(I)

/obj/structure/closet/body_bag/cryobag/proc/get_saturation()
	return -155 * (1 - stasis_power/initial(stasis_power))

/obj/structure/closet/body_bag/cryobag/fold(user)
	var/obj/item/bodybag/cryobag/folded = ..()
	if(istype(folded))
		folded.stasis_power = stasis_power
		folded.degradation_time = degradation_time // keep the wear on the cryobag, even when we fold it.
		folded.color = color_saturation(get_saturation())

/obj/structure/closet/body_bag/cryobag/Process(wait)
	var/mob/living/carbon/human/H = locate() in src
	if(!H)
		return PROCESS_KILL
	degradation_time -= wait // wait is in deciseconds, so the wear rate doesn't depend on how often SSobj fires
	if(degradation_time <= 0)
		degradation_time = initial(degradation_time)
		stasis_power = round(0.75 * stasis_power) // one-arg round() floors; 2x drops to 1x and trips the check below
		animate(src, color = color_saturation(get_saturation()), time = 10)
		update_icon()

	// the field is too weak to hold anyone; throw the occupant out and leave a spent bag behind~
	if(stasis_power < 2)
		dump_contents()
		visible_message(SPAN_WARNING("\The [src] hisses as its stasis field fails, spilling out its contents before shrivelling into a spent husk."))
		new /obj/item/usedcryobag(loc)
		qdel(src)
		return PROCESS_KILL

	if(H.stasis_sources[STASIS_CRYOBAG] != stasis_power)
		H.SetStasis(stasis_power, STASIS_CRYOBAG)

/obj/structure/closet/body_bag/cryobag/return_air() //Used to make stasis bags protect from vacuum.
	if(airtank)
		return airtank
	..()

/obj/structure/closet/body_bag/cryobag/examine(mob/user)
	. = ..()
	to_chat(user,"The stasis meter shows '[stasis_power]x'.")
	if(Adjacent(user)) //The bag's rather thick and opaque from a distance.
		to_chat(user, SPAN_INFO("You peer into \the [src]."))
		for(var/mob/living/L in contents)
			L.examine(arglist(args))

/obj/item/usedcryobag
	name = "used stasis bag"
	desc = "A spent stasis bag. Its cooling lining has given out and it can't be unfolded again."
	w_class = ITEM_SIZE_SMALL
	icon_state = "bodybag_used"
	icon = 'icons/obj/closets/cryobag.dmi'

/obj/structure/closet/body_bag/cryobag/blank
	stasis_power = 60
	degradation_time = 1800 SECONDS // same 30 minutes per step it had when it counted SSobj ticks

/obj/structure/closet/body_bag/cryobag/blank/open()
	. = ..()
	new /obj/item/usedcryobag(loc)
	qdel(src)

/obj/structure/closet/body_bag/cryobag/blank/WillContain()
	return list(/mob/living/carbon/human/blank)

/obj/structure/closet/body_bag/cryobag/blank/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)
