/obj/item/clothing/accessory/stethoscope
	name = "stethoscope"
	desc = "An outdated medical apparatus for listening to the sounds of the human body. It also makes you look like you know what you're doing."
	icon_state = "stethoscope"
	high_visibility = 1

/obj/item/clothing/accessory/stethoscope/proc/diagnose_lungs(mob/living/carbon/human/M, mob/living/user)
	var/obj/item/organ/internal/lungs/L = M.internal_organs_by_name[BP_LUNGS]
	if(M.stat == DEAD)
		to_chat(user, SPAN_WARNING("You hear nothing inside \the [M]'s chest."))
		return
	if(!L)
		to_chat(user, SPAN_WARNING("You hear nothing in \the [M]'s lungs other than a faint heartbeat."))
		return
	if(BP_IS_ROBOTIC(L))
		if(L.is_bruised())
			to_chat(user, SPAN_WARNING("You hear the uneven whirr of malfunctioning air pumps in \the [M]'s chest."))
		else
			to_chat(user, SPAN_NOTICE("You hear the steady whirr of an air pump in \the [M]'s chest."))
		return
	if(L.is_bruised())
		to_chat(user, SPAN_WARNING("You hear coarse crackling noises inside \the [M]'s lungs."))
		return
	var/toxic = FALSE
	var/sedated = FALSE
	var/stimulated = FALSE
	var/ethanol = 0
	if(M.reagents)
		for(var/datum/reagent/reagent in M.reagents.reagent_list)
			if(reagent.volume <= 0)
				continue
			if(istype(reagent, /datum/reagent/toxin))
				toxic = TRUE
			if(istype(reagent, /datum/reagent/soporific) || istype(reagent, /datum/reagent/chloral_hydrate) || istype(reagent, /datum/reagent/vecuronium_bromide))
				sedated = TRUE
			if(istype(reagent, /datum/reagent/medicine/stimulant))
				stimulated = TRUE
			if(istype(reagent, /datum/reagent/ethanol))
				ethanol += reagent.volume
	if(L.get_oxygen_deprivation() > 80)
		to_chat(user, SPAN_WARNING("You hear twitchy, labored breathing interspersed with short gasps inside \the [M]'s lungs."))
	else if(toxic)
		to_chat(user, SPAN_WARNING("You hear a distorted, high-pitched wheeze inside \the [M]'s lungs."))
	else if(sedated || ethanol > 25)
		to_chat(user, SPAN_NOTICE("You hear very slow, shallow breathing inside \the [M]'s lungs."))
	else if(stimulated)
		to_chat(user, SPAN_NOTICE("You hear fast breathing inside \the [M]'s lungs."))
	else if(L.get_oxygen_deprivation() > 20)
		to_chat(user, SPAN_NOTICE("You hear hyperventilation[L.get_oxygen_deprivation() > 60 ? " with an irregular pattern" : ""] inside \the [M]'s lungs."))
	else if(M.sleeping)
		to_chat(user, SPAN_NOTICE("You hear extremely slow breathing interspersed with light snoring inside \the [M]'s lungs."))
	else
		to_chat(user, SPAN_NOTICE("You hear normal breathing inside \the [M]'s lungs."))

/obj/item/clothing/accessory/stethoscope/attack(mob/living/carbon/human/M, mob/living/user)
	if(ishuman(M) && isliving(user))
		if(user.a_intent == I_HELP)
			if(user.zone_sel && user.zone_sel.selecting == BP_CHEST)
				user.visible_message("\The [user] places \the [src] against \the [M]'s chest and listens attentively.",
									 "You place \the [src] against \the [M]'s chest and begin listening.")
				if(do_after(user, 2 SECONDS, M, bonus_percentage = 25))
					diagnose_lungs(M, user)
					return
				return
			var/obj/item/organ/organ = M.get_organ(user.zone_sel ? user.zone_sel.selecting : null)
			if(organ)
				user.visible_message("\The [user] places \the [src] against \the [M]'s [organ.name] and listens attentively.",
									 "You place \the [src] against \the [M]'s [organ.name]. You hear \a [english_list(organ.listen())].")
				return
	return ..(M,user)
