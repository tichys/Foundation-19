/obj/item/organ/internal/parasite/kois
	name = "k'ois mycosis"
	icon = 'icons/obj/organs/organs.dmi'
	icon_state = "kois-on"
	dead_icon = "kois-off"
	organ_tag = "kois"
	parent_organ = BP_CHEST
	stage_interval = 150
	drug_resistance = TRUE

/obj/item/organ/internal/parasite/kois/parasite_life_effect()
	if(!owner)
		return
	if(prob(8))
		to_chat(owner, SPAN_WARNING("You feel a stinging pain in your abdomen!"))
		owner.adjustHalLoss(5)
	else if(prob(8))
		owner.emote("cough")
	if(stage >= 2 && prob(8))
		owner.emote("gasp")
	if(stage >= 3 && prob(6))
		to_chat(owner, SPAN_WARNING("You feel something squirming inside of you!"))
		owner.adjustToxLoss(1)
	if(stage >= 4 && prob(4))
		to_chat(owner, SPAN_DANGER("You feel something alien coming up your throat!"))
		owner.emote("cough")
		owner.adjustHalLoss(10)
		owner.vomit()
