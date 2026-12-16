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