/datum/quirk/item_quirk/spiritual
	name = "Spiritual"
	desc = "You gain comfort from the presence of holy people."
	quirk_genre = QUIRK_GENRE_BOON
	gain_text = "You have faith in a higher power."
	lose_text = "You lose faith!"

/datum/quirk/item_quirk/spiritual/add_unique(client/client_source)
	give_item_to_holder(/obj/item/flame/candle, list(slot_back_str = slot_back))
	give_item_to_holder(/obj/item/storage/box/matches, list(slot_back_str = slot_back))

/datum/quirk/iron_fist
	name = "Iron Fist"
	desc = "Your unarmed blows carry extra weight behind them."
	quirk_genre = QUIRK_GENRE_BOON
	gain_text = "Your fists feel heavy and hard."
	medical_record_text = "Patient demonstrates above-average bone density in the hands."
	var/list/datum/unarmed_attack/buffed_attacks

/datum/quirk/iron_fist/add()
	if(!ishuman(quirk_holder))
		return
	var/mob/living/carbon/human/H = quirk_holder
	LAZYINITLIST(buffed_attacks)
	for(var/attack_type in H.species.unarmed_types)
		var/datum/unarmed_attack/attack = new attack_type()
		attack.damage += 3
		LAZYADD(buffed_attacks, attack)
	H.species.unarmed_attacks |= buffed_attacks

/datum/quirk/iron_fist/remove()
	if(!ishuman(quirk_holder))
		return
	var/mob/living/carbon/human/H = quirk_holder
	if(LAZYLEN(buffed_attacks))
		H.species.unarmed_attacks -= buffed_attacks
		QDEL_NULL_LIST(buffed_attacks)

/datum/quirk/quick_recovery
	name = "Quick Recovery"
	desc = "You get back on your feet slightly faster after being knocked down."
	quirk_genre = QUIRK_GENRE_BOON
	gain_text = "You know how to roll with a hit."

/datum/quirk/quick_recovery/add()
	RegisterSignal(quirk_holder, COMSIG_MOB_STATCHANGE, PROC_REF(on_stat_change))

/datum/quirk/quick_recovery/remove()
	UnregisterSignal(quirk_holder, COMSIG_MOB_STATCHANGE)

/datum/quirk/quick_recovery/proc/on_stat_change(mob/source, new_stat, old_stat)
	SIGNAL_HANDLER
	if(new_stat == CONSCIOUS && old_stat != CONSCIOUS && source.weakened > 2)
		source.AdjustWeakened(-2)
