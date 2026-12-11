// SCP-610 flesh creatures implant organ parasites when they strike the living.

/proc/scp610_parasite_infect(mob/living/carbon/human/H)
	if(!ishuman(H) || H.stat == DEAD)
		return
	if(!prob(35))
		return
	var/obj/item/organ/external/organ = H.get_organ(pick(BP_CHEST, BP_L_ARM, BP_R_ARM, BP_L_LEG, BP_R_LEG))
	if(!organ)
		return
	var/parasite_type = pick(
		/obj/item/organ/internal/parasite/nerveworm,
		/obj/item/organ/internal/parasite/heartworm,
		/obj/item/organ/internal/parasite/benign_tumour,
	)
	H.infest_with_parasite(parasite_type, organ, 100)

/mob/living/simple_animal/hostile/scp610_fleshman/apply_melee_effects(atom/A)
	. = ..()
	if(ishuman(A))
		scp610_parasite_infect(A)

/mob/living/simple_animal/hostile/scp610_flesh_walker/apply_melee_effects(atom/A)
	. = ..()
	if(ishuman(A))
		scp610_parasite_infect(A)

/mob/living/simple_animal/hostile/scp610_half_infested/apply_melee_effects(atom/A)
	. = ..()
	if(ishuman(A))
		scp610_parasite_infect(A)
