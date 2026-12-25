/*
Handles checks to see if a human can see or hear something based on various factors.
Also handles the blinking mechanics.

Made by TheDarkElites
*/
#define AUDIBLE_RANGE_FULL       14
#define AUDIBLE_RANGE_DECREASED  2
#define AUDIBLE_RANGE_NONE       -1 //Prevent it from being heard even on the same tile

//View distance debuffs for sizes of objects/mobs passed through can_identify

#define DEBUFF_SMALL		1
#define DEBUFF_TINY			2
#define DEBUFF_MINISCULE	3

// AUDIO MEMETICS

/mob/living/carbon/human/can_hear(atom/origin, return_granulated = 0, range_override = null) //Checks if a human can hear something. If theres no origin, just checks if the human can hear. Return granulated returns a number from 0-100 on how much something can be heard.
	var/hearable_range

	switch(get_audio_insul())
		if(A_INSL_PERFECT) hearable_range = AUDIBLE_RANGE_NONE
		if(A_INSL_IMPERFECT) hearable_range = range_override ? range_override : AUDIBLE_RANGE_DECREASED
		if(A_INSL_NONE) hearable_range = range_override ? range_override : AUDIBLE_RANGE_FULL

	// Spawn-queue/mannequin mobs can lack a turf entirely; distance math
	// below would deref null.x/.y (memetic_spasm scans GLOB lists).
	if(!isturf(loc) && !isturf(get_turf(src)))
		return return_granulated ? 0 : FALSE

	if(!origin)
		if(hearable_range == AUDIBLE_RANGE_NONE)
			if(return_granulated)
				return 0
			return FALSE
		else
			if(return_granulated)
				return 100
			return TRUE

	if(!isturf(origin) && !isturf(origin.loc)) //Are we inside something that may decrease our audio range?
		if(hearable_range > AUDIBLE_RANGE_DECREASED)
			hearable_range = AUDIBLE_RANGE_DECREASED

	var/turf/listener_turf = get_turf(src)
	var/turf/origin_turf = get_turf(origin)
	if(listener_turf && origin_turf && listener_turf.z != origin_turf.z)
		var/cross_z_range = range_override ? range_override : hearable_range
		if(hearable_range == AUDIBLE_RANGE_NONE || !can_hear_through_openspace(src, origin, cross_z_range))
			return return_granulated ? 0 : FALSE

	if(return_granulated)
		var/cut_off = hearable_range //How far before we begin to drop off granulated amount based on distance
		if(hearable_range == AUDIBLE_RANGE_FULL) //Adjusts cut-off to make results consistent with non-granulated checks.
			cut_off -= 4
		else if(hearable_range == AUDIBLE_RANGE_DECREASED)
			cut_off -= 1
		var/distance_from_origin = range_override ? range_override : get_dist(src, origin)
		var/origin_turf_dist = get_turf(origin) ? get_dist_euclidian(get_turf(src), get_turf(origin)) : AUDIBLE_RANGE_FULL + 1
		if(hearable_range == AUDIBLE_RANGE_NONE || AUDIBLE_RANGE_FULL < origin_turf_dist)
			return 0
		if(distance_from_origin <= cut_off)
			return 100
		return clamp((((AUDIBLE_RANGE_FULL - clamp((distance_from_origin - cut_off)**2, 0, AUDIBLE_RANGE_FULL))/AUDIBLE_RANGE_FULL)  * 100), 0, 100)
	else
		var/origin_turf_dist = get_turf(origin) ? get_dist_euclidian(get_turf(src), get_turf(origin)) : AUDIBLE_RANGE_FULL + 1
		if(hearable_range >= origin_turf_dist)
			return TRUE
		else
			return FALSE

/mob/living/carbon/human/proc/get_audio_insul() //gets total insulation from clothing/disabilities without any calculations.
	if((sdisabilities & DEAFENED) || ear_deaf || incapacitated(INCAPACITATION_KNOCKOUT) || HAS_TRAIT(src, TRAIT_DEAF)) // cant hear if you're deaf.
		return A_INSL_PERFECT
	return audible_insulation

// VISUAL MEMETICS

/mob/living/carbon/human/can_see(atom/origin, visual_memetic = 0) //Checks if origin can be seen by a human. visiual_memetics should be one if you're checking for a visual memetic hazard as opposed to say someone looking at scp 173. If origin is null, checks for if the human can see in general.
	var/turf/origin_turf
	var/area/origin_area
	if(stat) //Unconscious humans cant see.
		return FALSE
	if(origin)
		if(!ismovable(origin) || (origin.get_holder_or_object() == src)) //We can always see turf (and other immovable atoms) and ourselves. We can also see stuff on us (not really 'see' but you can feel a headset in your hands even if its pitch black).
			return TRUE
		if(origin.InCone(src, turn(src.dir, 180))) // Cant see whats behind you.
			return FALSE
		if(istype(origin.loc, /obj/item/storage)) //Cant see stuff in a backpack or hidden in a container
			return FALSE
		if(!(origin.get_holder_or_object() in dview(9, src))) //Cant see whats not in view. View dosent pick up stuff worn or held by mobs. Therefore, if origin is is held or worn by a mob it checks if we can see the mob instead.
			return FALSE
		if(is_blind())
			return FALSE

		origin_turf = get_turf(origin)
		origin_area = get_area(origin)

		if((is_dark(origin_turf)) && (see_in_dark <= 2) && (see_invisible != SEE_INVISIBLE_NOLIGHTING) && (origin_area.dynamic_lighting != 0)) //Cant see whats in the dark (unless you have nightvision). Also regular view does check light level, but here we do it ourselves to allow flexibility for what we consider dark + integration with night vision goggles, etc.
			return FALSE
		if(ismob(origin))
			var/mob/origin_mob = origin
			if(origin_mob.is_invisible_to(src)) //self explanitory
				return FALSE

	var/visual_insulation_calculated = get_visual_insul()
	if(!visual_memetic) //If not memetic, we should still see objects even if wearing something with memetic insulation but no tint.
		if((equipment_tint_total != TINT_BLIND) && (visual_insulation_calculated == V_INSL_PERFECT))
			visual_insulation_calculated = V_INSL_NONE

	if(visual_insulation_calculated == V_INSL_PERFECT)
		return FALSE

	if(visual_memetic)
		var/telekill_level = get_telekill_shield_level()
		if(telekill_level >= TELEKILL_SHIELD_FULL)
			return FALSE
		if(telekill_level == TELEKILL_SHIELD_PARTIAL && prob(50))
			return FALSE

	return TRUE

/mob/living/carbon/human/proc/can_identify(atom/movable/origin, visual_memetic = 0) //Like can_see but takes into account distance, nearsightedness, and other factors. Meant to be used for if you can actually decipher what an object is or read it rather than just see it. visual_memetic is same as in can_see.
	if(!can_see(origin, visual_memetic)) //cant read or otherwise identify something if you cant see it
		return FALSE
	if(!(isobj(origin) || ismob(origin)))
		return TRUE //if its not an object or mob it can always be identified/read (technically this should never happen but better safe than sorry)

	var/viewdistance = is_nearsighted_currently() ? 2 : 7 //cant read if you're nearsighted
	var/visual_insulation_calculated = get_visual_insul()
	if(!visual_memetic) //If not memetic, we should still see objects even if wearing something with memetic insulation but no tint.
		if((equipment_tint_total == TINT_NONE) && (visual_insulation_calculated != V_INSL_NONE))
			visual_insulation_calculated = V_INSL_NONE

	viewdistance -= equipment_tint_total //Higher tint lowers viewdistance

	var/size_class
	if(isobj(origin))
		var/obj/origin_Obj = origin
		size_class = origin_Obj.w_class
		switch(size_class)
			if(ITEM_SIZE_SMALL) viewdistance -= DEBUFF_SMALL
			if(ITEM_SIZE_TINY) viewdistance -= DEBUFF_TINY
	else if(ismob(origin))
		var/mob/origin_Mob = origin
		size_class = origin_Mob.mob_size
		switch(size_class)
			if(MOB_SMALL) viewdistance -= DEBUFF_SMALL
			if(MOB_TINY) viewdistance -= DEBUFF_TINY
			if(MOB_MINISCULE) viewdistance -= DEBUFF_MINISCULE

	if(get_dist_euclidian(get_turf(src), get_turf(origin)) <= clamp(viewdistance, 0, 7))
		if((visual_insulation_calculated == V_INSL_IMPERFECT) && visual_memetic)
			return prob(40) //If its a memetic check and your protection is imperfect/faulty there is a 40% chance of you being affected by a memetic hazard
		return TRUE

	return FALSE

/mob/living/carbon/human/proc/get_visual_insul(include_tint = 1) //gets total insulation from clothing/disabilities without any calculations. Include_tint is for if you want to include tints in your insulation.
	if((is_blind()) || incapacitated(INCAPACITATION_KNOCKOUT)) // cant see if you're blind.
		return V_INSL_PERFECT
	if(include_tint)
		if(equipment_tint_total >= TINT_BLIND) //Checks tints. Tints are different from insulation in that they graphicaly obstruct your view, whereas insulation just insulates you from memetic hazards without obstructing your view.
			return V_INSL_PERFECT
	return visual_insulation

// BLINK MECHANICS

/mob/living/carbon/human/proc/enable_blink(atom/movable/blink_reason) //blink_reason is usually src from whatever is calling this proc. Example, if 173 calls this on a human, blink_reason should be 173.
	if(!(blink_reason in blink_causers))
		if(!is_blinking)
			is_blinking = TRUE
			add_verb(src, /mob/living/carbon/human/verb/manual_blink)
		blink_causers += blink_reason

/mob/living/carbon/human/proc/disable_blink(atom/movable/blink_reason)
	if(blink_reason in blink_causers)
		blink_causers -= blink_reason
	if(!LAZYLEN(blink_causers))
		is_blinking = FALSE
		remove_verb(src, /mob/living/carbon/human/verb/manual_blink)

/mob/living/carbon/human/proc/cause_blink() //This cant be handled in the eyes as eye processing and human life() processing are out of sync, causing weird bugs.
	set_temp_blindness_if_lower(2 SECONDS)
	visible_message(SPAN_NOTICE("[src] blinks."), SPAN_NOTICE("You blink."))
	to_chat(src, SPAN_NOTICE("You blink.")) //Cant use visible_message's self function as you're technically blind when blinking.
	BITSET(hud_updateflag, BLINK_HUD)
	if(is_blinking)
		blink_total = rand(8, 10)
		blink_current = blink_total

/mob/living/carbon/human/verb/manual_blink()
	set name = "Blink"
	set desc = "Your eyes will close for a moment, giving them some rest."
	set category = "IC"

	cause_blink()

#undef AUDIBLE_RANGE_FULL
#undef AUDIBLE_RANGE_DECREASED
#undef AUDIBLE_RANGE_NONE
#undef DEBUFF_SMALL
#undef DEBUFF_TINY
#undef DEBUFF_MINISCULE


