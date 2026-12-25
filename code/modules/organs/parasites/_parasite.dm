// Internal-organ parasite framework. Effect logic is driven off the owner's
// COMSIG_CARBON_LIFE so it works whether or not the organ itself is processed.

/obj/item/organ/internal/parasite
	name = "parasite"
	organ_tag = "parasite"
	var/stage = 1
	var/max_stage = 4
	var/stage_ticker = 0
	var/recession = 0
	var/infection_speed = 2
	var/infect_speed_high = 35
	var/infect_speed_low = 15
	var/stage_interval = 300
	var/subtle = FALSE
	var/drug_resistance = FALSE

/obj/item/organ/internal/parasite/proc/get_infect_speed()
	infection_speed = rand(infect_speed_low, infect_speed_high) / 10

/obj/item/organ/internal/parasite/replaced(mob/living/carbon/human/target, obj/item/organ/external/affected)
	. = ..()
	if(.)
		get_infect_speed()
		if(target)
			RegisterSignal(target, COMSIG_CARBON_LIFE, PROC_REF(on_parasite_life))

/obj/item/organ/internal/parasite/removed(mob/living/user, drop_organ = 1, detach = 1)
	if(owner)
		UnregisterSignal(owner, COMSIG_CARBON_LIFE)
	. = ..()

/obj/item/organ/internal/parasite/Destroy()
	if(owner)
		UnregisterSignal(owner, COMSIG_CARBON_LIFE)
	. = ..()

/obj/item/organ/internal/parasite/handle_rejection()
	if(subtle)
		return ..()
	if(rejecting)
		rejecting = 0
	return

/obj/item/organ/internal/parasite/proc/on_parasite_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(!owner || source != owner)
		return

	if(owner.chem_effects[CE_ANTIPARASITE] && !drug_resistance)
		recession = owner.chem_effects[CE_ANTIPARASITE] / 10

	if((stage < max_stage) && !recession)
		stage_ticker = clamp(stage_ticker + infection_speed, 0, stage_interval * max_stage)
		if(stage_ticker >= stage * stage_interval)
			stage = min(stage + 1, max_stage)
			get_infect_speed()
			stage_effect()

	if(recession)
		stage_ticker = clamp(stage_ticker - recession, 0, stage_interval * max_stage)
		if(stage_ticker <= stage * stage_interval - stage_interval)
			stage = max(stage - 1, 1)
			stage_effect()
		if(!owner.chem_effects[CE_ANTIPARASITE] || drug_resistance)
			recession = 0
		if(stage_ticker <= 0)
			qdel(src)
			return

	INVOKE_ASYNC(src, PROC_REF(parasite_life_effect))

/obj/item/organ/internal/parasite/proc/stage_effect()
	return

/obj/item/organ/internal/parasite/proc/parasite_life_effect()
	return

/obj/item/organ/internal/parasite/proc/remove_parasite()
	recession = 1000
	stage = 1
	stage_ticker = 0
	drug_resistance = FALSE

/mob/living/carbon/human/proc/infest_with_parasite(obj/item/organ/internal/parasite/parasite_type, obj/item/organ/external/organ, chance = 100)
	if(!ishuman(src) || !organ || !ispath(parasite_type))
		return FALSE
	if(BP_IS_ROBOTIC(organ))
		return FALSE
	if(!prob(chance))
		return FALSE
	var/count = 0
	for(var/obj/item/organ/internal/parasite/existing in internal_organs)
		if(istype(existing, parasite_type))
			return FALSE
		count++
	if(count >= 3)
		return FALSE
	var/obj/item/organ/internal/parasite/new_par = new parasite_type()
	new_par.parent_organ = organ.organ_tag
	new_par.replaced(src, organ)
	return TRUE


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
