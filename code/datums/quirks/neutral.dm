// Neutral quirks — trade-offs, not strictly good or bad
/datum/quirk/glass_jaw
	name = "Glass Jaw"
	desc = "A solid hit that knocks you out also knocks you down more often."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "You feel like you have a glass jaw."
	medical_record_text = "Patient has below-average resilience to cranial trauma."

/datum/quirk/glass_jaw/add()
	RegisterSignal(quirk_holder, COMSIG_MOB_STATCHANGE, PROC_REF(on_stat_change))

/datum/quirk/glass_jaw/remove()
	UnregisterSignal(quirk_holder, COMSIG_MOB_STATCHANGE)

/datum/quirk/glass_jaw/proc/on_stat_change(mob/source, new_stat, old_stat)
	SIGNAL_HANDLER
	if(new_stat == UNCONSCIOUS && old_stat == CONSCIOUS && prob(50))
		source.AdjustWeakened(2)
		source.visible_message(SPAN_WARNING("[source] crumples like a wet paper bag!"), SPAN_WARNING("Everything goes dark!"))

/datum/quirk/mule
	name = "Mule"
	desc = "You can carry heavy loads with ease, but you cannot wear exosuits or backpacks comfortably."
	quirk_genre = QUIRK_GENRE_NEUTRAL
	gain_text = "Your shoulders feel broad and sturdy."

/datum/quirk/night_owl
	name = "Night Owl"
	desc = "You see marginally better in darkness, but bright light stings your eyes."
	quirk_genre = QUIRK_GENRE_NEUTRAL
	gain_text = "The dark has always felt like home."
