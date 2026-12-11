/obj/item/organ/internal/parasite/benign_tumour
	name = "benign tumour"
	icon = 'icons/obj/organs/organs.dmi'
	icon_state = "tumour"
	dead_icon = "tumour"
	organ_tag = "benign_tumour"
	parent_organ = BP_CHEST
	subtle = TRUE
	max_stage = 3
	stage_interval = 300

/obj/item/organ/internal/parasite/benign_tumour/parasite_life_effect()
	if(!owner)
		return
	if(stage >= 2 && prob(3))
		owner.adjustHalLoss(5 * stage)

/obj/item/organ/internal/parasite/malignant_tumour
	name = "malignant tumour"
	icon = 'icons/obj/organs/organs.dmi'
	icon_state = "black_tumour"
	dead_icon = "black_tumour"
	organ_tag = "malignant_tumour"
	parent_organ = BP_CHEST
	subtle = TRUE
	max_stage = 4
	stage_interval = 300

/obj/item/organ/internal/parasite/malignant_tumour/parasite_life_effect()
	if(!owner)
		return
	if(prob(2))
		owner.adjustHalLoss(5)
	if(stage >= 2 && prob(3))
		to_chat(owner, SPAN_WARNING(pick("You feel a tightness in your chest.", "You feel a little lightheaded.", "You feel very lethargic.")))
	if(stage >= 3)
		for(var/obj/item/organ/internal/O in owner.internal_organs)
			if(O == src || O.parent_organ != parent_organ || BP_IS_ROBOTIC(O))
				continue
			if(prob(2))
				O.take_internal_damage(stage)
