/obj/item/organ/internal/parasite/nerveworm
	name = "bundle of nerve flukes"
	icon = 'icons/obj/organs/organs.dmi'
	icon_state = "helminth"
	dead_icon = "helminth_dead"
	organ_tag = "nerveworm"
	parent_organ = BP_L_ARM
	subtle = TRUE

/obj/item/organ/internal/parasite/nerveworm/parasite_life_effect()
	if(!owner)
		return
	if(stage >= 2 && prob(5))
		to_chat(owner, SPAN_WARNING(pick("You feel a tingly sensation in your fingers.", "Is that pins and needles?", "An electric sensation jolts its way up your left arm.")))
	if(stage >= 3)
		if(prob(3))
			owner.emote(pick("twitch", "shiver"))
		if(prob(2))
			owner.adjustHalLoss(10)
	if(stage >= 4 && prob(1))
		owner.seizure()
		owner.adjustHalLoss(15)
		to_chat(owner, SPAN_WARNING("An <b>extreme</b>, nauseating pain erupts from deep within your left arm!"))

/obj/item/organ/internal/parasite/heartworm
	name = "bundle of heart flukes"
	icon = 'icons/obj/organs/organs.dmi'
	icon_state = "helminth"
	dead_icon = "helminth_dead"
	organ_tag = "heartworm"
	parent_organ = BP_CHEST
	subtle = TRUE
	stage_interval = 450

/obj/item/organ/internal/parasite/heartworm/parasite_life_effect()
	if(!owner)
		return
	var/obj/item/organ/internal/heart/heart = owner.internal_organs_by_name[BP_HEART]
	if(!heart)
		return
	if(BP_IS_ROBOTIC(heart))
		recession = max(recession, 10)
		return
	if(stage >= 2 && prob(2))
		owner.emote("cough")
	if(stage >= 3)
		if(prob(7))
			heart.take_internal_damage(rand(2, 5))
		if(prob(5))
			to_chat(owner, SPAN_WARNING(pick("Your chest feels tight.", "Your chest is aching.", "You feel a stabbing pain in your chest!")))
			owner.adjustHalLoss(15)
