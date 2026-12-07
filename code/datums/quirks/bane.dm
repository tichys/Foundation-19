// Banes — predominantly negative quirks
/datum/quirk/deafness
	name = "Deaf"
	desc = "You have completely lost your hearing."
	quirk_genre = QUIRK_GENRE_BANE
	mob_trait = TRAIT_DEAF
	gain_text = "You can't hear anything."
	lose_text = "You're able to hear again!"
	medical_record_text = "Patient has total hearing loss."

/datum/quirk/item_quirk/blindness
	name = "Blind"
	desc = "You have completely lost your sight."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "You can't see anything."
	lose_text = "You miraculously gain back your vision."
	medical_record_text = "Patient has permanent blindness."
	quirk_flags = QUIRK_HUMAN_ONLY|QUIRK_CHANGES_APPEARANCE

/datum/quirk/item_quirk/blindness/add_unique(client/client_source)
	give_item_to_holder(/obj/item/clothing/glasses/blindfold, list(slot_glasses_str = slot_glasses, slot_back_str = slot_back))

/datum/quirk/item_quirk/blindness/add()
	quirk_holder.become_blind(QUIRK_TRAIT)

/datum/quirk/item_quirk/blindness/remove()
	quirk_holder.cure_blind(QUIRK_TRAIT)

/datum/quirk/item_quirk/nearsighted
	name = "Nearsighted"
	desc = "You are nearsighted without prescription glasses, which you carry on your person."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "Things far away from you start looking blurry."
	lose_text = "You start seeing faraway objects normally again."
	medical_record_text = "Patient requires prescription glasses."
	quirk_flags = QUIRK_HUMAN_ONLY|QUIRK_CHANGES_APPEARANCE

/datum/quirk/item_quirk/nearsighted/add_unique(client/client_source)
	give_item_to_holder(/obj/item/clothing/glasses/prescription, list(slot_glasses_str = slot_glasses, slot_back_str = slot_back))

/datum/quirk/item_quirk/nearsighted/add()
	quirk_holder.become_nearsighted(QUIRK_TRAIT)

/datum/quirk/item_quirk/nearsighted/remove()
	quirk_holder.cure_nearsighted(QUIRK_TRAIT)

/datum/quirk/frail
	name = "Frail"
	desc = "Your bones break easily — incoming brute damage is 50% more severe."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "You feel physically fragile."
	medical_record_text = "Patient presents with reduced physical resilience (osteogenesis)."

/datum/quirk/frail/add()
	ADD_TRAIT(quirk_holder, TRAIT_BRITTLE_BONES, QUIRK_TRAIT)

/datum/quirk/frail/remove()
	REMOVE_TRAIT(quirk_holder, TRAIT_BRITTLE_BONES, QUIRK_TRAIT)

/datum/quirk/fragile_bones
	name = "Brittle Bones"
	desc = "Physical wounds against you are 50% more severe."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "Your bones ache with every step."
	medical_record_text = "Patient presents with osteoporosis."

/datum/quirk/fragile_bones/add()
	ADD_TRAIT(quirk_holder, TRAIT_BRITTLE_BONES, QUIRK_TRAIT)

/datum/quirk/fragile_bones/remove()
	REMOVE_TRAIT(quirk_holder, TRAIT_BRITTLE_BONES, QUIRK_TRAIT)

/datum/quirk/tinnitus
	name = "Tinnitus"
	desc = "You have a constant ringing in your ears that makes hearing whispers difficult."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "A faint ringing hums in your ears."
	medical_record_text = "Patient presents with chronic tinnitus."

/datum/quirk/tinnitus/add()
	quirk_holder.ear_deaf = max(quirk_holder.ear_deaf, 1)

/datum/quirk/pacifist
	name = "Pacifist"
	desc = "You cannot bring yourself to directly harm another living being."
	quirk_genre = QUIRK_GENRE_BANE
	mob_trait = TRAIT_PACIFISM
	gain_text = "You couldn't hurt a fly."
	medical_record_text = "Patient displays firm refusal to commit violence."

/datum/quirk/clumsy
	name = "Clumsy"
	desc = "You are clumsy and liable to mess things up in serious situations."
	quirk_genre = QUIRK_GENRE_BANE
	mob_trait = TRAIT_CLUMSY
	gain_text = "You feel like a bull in a china shop."

/datum/quirk/chem_dependent
	name = "Chem Dependent"
	desc = "You suffer recurring withdrawal headaches unless maintained on chemicals."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "You feel a persistent craving at the back of your mind."
	medical_record_text = "Patient displays chemical dependency markers."

/datum/quirk/chem_dependent/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/chem_dependent/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/chem_dependent/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat == DEAD)
		return
	var/has_chems = FALSE
	for(var/datum/reagent/R in source.reagents.reagent_list)
		has_chems = TRUE
		break
	if(!has_chems && ishuman(source) && prob(3))
		to_chat(source, SPAN_WARNING("Your head pounds. You need something to take the edge off."))
		source.adjustBrainLoss(0.5)

/datum/quirk/phobic
	name = "Arachnophobic"
	desc = "Being near spiders or xeno creatures terrorizes you and erodes your sanity."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "The thought of many-legged things makes your skin crawl."
	medical_record_text = "Patient displays severe arachnophobia."

/datum/quirk/phobic/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/phobic/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/phobic/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat != CONSCIOUS || !ishuman(source))
		return
	if(world.time % 50 > 1)
		return
	var/mob/living/carbon/human/H = source
	for(var/mob/living/M in view(4, H))
		if(M == H || M.stat == DEAD)
			continue
		if(istype(M, /mob/living/simple_animal/hostile/giant_spider) || istype(M, /mob/living/carbon/alien))
			if(H.sanity)
				H.sanity.adjust_sanity(-1, "phobia")
			to_chat(H, SPAN_WARNING("The many-legged thing fills you with dread!"))
			return

/datum/quirk/slow_learner
	name = "Slow Learner"
	desc = "All your skills are one level lower than they would otherwise be."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "Learning has never come easy to you."
	medical_record_text = "Patient displays delayed skill acquisition."
	var/datum/skill_buff/slow_learner/buff

/datum/skill_buff/slow_learner

/datum/quirk/slow_learner/add()
	if(!ishuman(quirk_holder))
		return
	var/list/debuffs = list()
	for(var/decl/hierarchy/skill/S in GLOB.skills)
		debuffs[S.type] = -1
	buff = quirk_holder.buff_skill(debuffs, 0, /datum/skill_buff/slow_learner)

/datum/quirk/slow_learner/remove()
	if(buff)
		buff.remove()
		buff = null

/datum/quirk/manual_blinking_quirk
	name = "Manual Blinker"
	desc = "You have forgotten how to blink automatically. You must *blink regularly or your eyes will be damaged."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "You suddenly realize you're blinking manually."
	medical_record_text = "Patient displays psychogenic reflex suppression (blink)."

/datum/quirk/manual_blinking_quirk/add()
	quirk_holder.AddComponent(/datum/component/manual_blinking)

/datum/quirk/manual_blinking_quirk/remove()
	var/datum/component/manual_blinking/C = quirk_holder.GetComponent(/datum/component/manual_blinking)
	if(C)
		qdel(C)

/datum/quirk/manual_breathing_quirk
	name = "Manual Breather"
	desc = "You have forgotten how to breathe automatically. You must regularly *gasp or *cough or your lungs will be damaged."
	quirk_genre = QUIRK_GENRE_BANE
	gain_text = "You suddenly realize you're breathing manually."
	medical_record_text = "Patient displays psychogenic reflex suppression (respiration)."

/datum/quirk/manual_breathing_quirk/add()
	quirk_holder.AddComponent(/datum/component/manual_breathing)

/datum/quirk/manual_breathing_quirk/remove()
	var/datum/component/manual_breathing/C = quirk_holder.GetComponent(/datum/component/manual_breathing)
	if(C)
		qdel(C)
