/obj/item/organ/internal/kidneys
	name = "kidneys"
	icon_state = "kidneys"
	gender = PLURAL
	organ_tag = BP_KIDNEYS
	parent_organ = BP_GROIN
	max_damage = 70
	relative_size = 10
	/// Reagents that hurt you while your kidneys are damaged
	var/static/list/bad_reagents = list(
		/datum/reagent/drink/coffee,
		)

/obj/item/organ/internal/kidneys/robotize()
	. = ..()
	icon_state = "kidneys-prosthetic"

/obj/item/organ/internal/kidneys/Process()
	..()

	if(!owner)
		return

	// Don't drink bad reagents with busted kidneys
	if(is_bruised())
		for(var/datum/reagent/R as anything in owner.reagents.reagent_list)
			if(!is_type_in_list(R, bad_reagents))
				continue
			owner.adjustToxLoss(is_broken() ? 0.3 : 0.1)
			break

	if(is_bruised())
		if(prob(5) && reagents.get_reagent_amount(/datum/reagent/potassium) < 5)
			reagents.add_reagent(/datum/reagent/potassium, REM*5)
	if(is_broken())
		if(owner.reagents.get_reagent_amount(/datum/reagent/potassium) < 15)
			owner.reagents.add_reagent(/datum/reagent/potassium, REM*2)

	//If your kidneys aren't working, your body's going to have a hard time cleaning your blood.
	if(!owner.chem_effects[CE_ANTITOX])
		if(prob(33))
			if(is_broken())
				owner.adjustToxLoss(0.5)
			if(status & ORGAN_DEAD)
				owner.adjustToxLoss(1)


