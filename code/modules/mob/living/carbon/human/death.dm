/mob/living/carbon/human/gib()
	for(var/obj/item/organ/I in internal_organs)
		I.removed()
		if(!QDELETED(I) && isturf(loc))
			I.throw_at(get_edge_target_turf(src,pick(GLOB.alldirs)),rand(1,3),30)

	for(var/obj/item/organ/external/E in src.organs)
		E.droplimb(0, DROPLIMB_EDGE, 1, ignore_last_organ = TRUE) // We're taking every limb ourselves

	sleep(1)
	if(QDELETED(src)) // Something else finished us off in the meantime
		return

	for(var/obj/item/I in src)
		drop_from_inventory(I)
		if(!QDELETED(I))
			I.throw_at(get_edge_target_turf(src,pick(GLOB.alldirs)), rand(1,3), round(30/I.w_class))

	..(species.gibbed_anim)
	gibs(loc, dna, null, species.get_flesh_colour(src), GetBloodColor())

/mob/living/carbon/human/dust()
	if(species)
		..(species.dusted_anim, species.remains_type)
	else
		..()

/mob/living/carbon/human/death(gibbed,deathmessage="seizes up and falls limp...", show_dead_message = "You have died.")

	if(stat == DEAD) return

	BITSET(hud_updateflag, HEALTH_HUD)
	BITSET(hud_updateflag, STATUS_HUD)
	BITSET(hud_updateflag, LIFE_HUD)

	//Handle species-specific deaths.
	species.handle_death(src)

	animate_tail_stop()

	//Handle brain slugs.
	var/obj/item/organ/external/head = get_organ(BP_HEAD)
	var/mob/living/simple_animal/borer/B

	if(head)
		for(var/I in head.implants)
			if(istype(I,/mob/living/simple_animal/borer))
				B = I
		if(B)
			if(!B.ckey && ckey && B.controlling)
				B.ckey = ckey
				B.controlling = 0
			if(B.host_brain.ckey)
				ckey = B.host_brain.ckey
				B.host_brain.ckey = null
				B.host_brain.SetName("host brain")
				B.host_brain.real_name = "host brain"

			remove_verb(src, /mob/living/carbon/proc/release_control)

	callHook("death", list(src, gibbed))

	if(SSticker.mode)
		SSticker.mode.check_win()

	if(wearing_rig)
		wearing_rig.notify_ai(SPAN_DANGER("Warning: user death event. Mobility control passed to integrated intelligence system."))

	. = ..(gibbed,"no message")
	if(!gibbed)
		handle_organs()
		if(species.death_sound)
			playsound(loc, species.death_sound, 80, 1, 1)
	handle_hud_list()

/mob/living/carbon/human/proc/ChangeToHusk()
	if(MUTATION_HUSK in mutations)	return

	if(species.name in HUMAN_SPECIES) //Only change hair, and not say, tentacles
		if(f_style)
			f_style = "Shaved"		//we only change the icon_state of the hair datum, so it doesn't mess up their UI/UE
		if(h_style)
			h_style = "Bald"
		update_hair(0)

	mutations.Add(MUTATION_HUSK)
	for(var/obj/item/organ/external/E in organs)
		E.status |= ORGAN_DISFIGURED
	update_body(1)
	return

/mob/living/carbon/human/proc/Drain()
	ChangeToHusk()
	mutations |= MUTATION_HUSK
	return

/mob/living/carbon/human/proc/ChangeToSkeleton()
	if(MUTATION_SKELETON in src.mutations)	return

	if(f_style)
		f_style = "Shaved"
	if(h_style)
		h_style = "Bald"
	update_hair(0)

	mutations.Add(MUTATION_SKELETON)
	for(var/obj/item/organ/external/E in organs)
		E.status |= ORGAN_DISFIGURED
	update_body(1)
	return

/// Once nothing but the torso is left (stumps don't count), the rest of the body falls apart
/mob/living/carbon/human/proc/CheckFullDismemberment(droplimb_type = DROPLIMB_BLUNT)
	if(QDELETED(src))
		return FALSE
	var/limbs_left = 0
	for(var/obj/item/organ/external/limb in organs)
		if(!limb.is_stump())
			limbs_left++
	if(limbs_left > 1)
		return FALSE
	physically_destroyed(FALSE, droplimb_type)
	return TRUE

/// Drops every limb and everything the mob is carrying, then deletes the mob unless skip_qdel is set
/mob/living/carbon/human/proc/physically_destroyed(skip_qdel, droplimb_type = DROPLIMB_BLUNT)
	if(QDELETED(src))
		return
	// Back to front, so hands, feet and stumps come off before the limbs they hang from
	var/list/limbs = organs.Copy()
	for(var/i in length(limbs) to 1 step -1)
		var/obj/item/organ/external/limb = limbs[i]
		if(QDELETED(limb) || limb.owner != src)
			continue
		// The torso can't normally be amputated, so let everything come off this once
		var/limb_can_amputate = (limb.limb_flags & ORGAN_FLAG_CAN_AMPUTATE)
		limb.limb_flags |= ORGAN_FLAG_CAN_AMPUTATE
		limb.droplimb(TRUE, droplimb_type, TRUE, TRUE, ignore_last_organ = TRUE)
		if(!QDELETED(limb) && !limb_can_amputate)
			limb.limb_flags &= ~ORGAN_FLAG_CAN_AMPUTATE
	for(var/obj/item/I in src)
		drop_from_inventory(I)
	if(!skip_qdel && !QDELETED(src))
		qdel(src)
