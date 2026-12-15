

/datum/disease/prion/spongiform
	name = "Spongiform Encephalopathy"
	desc = "A prion disease that slowly vacuolates the brain, causing progressive neurological decline."
	agent = "prion protein"
	incubation_period = 600
	prodromal_period = 180

/datum/disease/prion/spongiform/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	if(phase != DISEASE_PHASE_ILLNESS)
		return
	var/fraction = get_load_fraction()
	H.adjustBrainLoss(fraction * 0.08 * dt)
	if(prob(6))
		to_chat(H, SPAN_WARNING(pick("Your hands tremble.", "You lose your train of thought.", "A wave of dizziness washes over you.", "You feel unsteady on your feet.")))
	if(prob(2))
		H.emote(pick("shiver", "twitch"))

/datum/disease/protozoan/amoeba
	name = "Amoebic Meningoencephalitis"
	desc = "A fulminant amoebic infection of the brain, contracted from contaminated warm water."
	agent = "Naegleria-like amoeba"
	incubation_period = 120
	prodromal_period = 60
	illness_duration = 900

/datum/disease/protozoan/amoeba/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD || phase == DISEASE_PHASE_INCUBATION)
		return
	var/fraction = get_load_fraction()
	H.adjustBrainLoss(fraction * 0.2 * dt)
	if(prob(5))
		to_chat(H, SPAN_DANGER(pick("Your head is pounding!", "Your neck feels stiff.", "Bright light is agony.", "You cannot stop shivering.")))

/datum/disease/protozoan/dysentery
	name = "Amebic Dysentery"
	desc = "An intestinal amoebic infection causing severe diarrhea and dehydration."
	agent = "Entamoeba-like amoeba"
	incubation_period = 240
	prodromal_period = 90
	illness_duration = 900

/datum/disease/protozoan/dysentery/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	syndrome_enteric(H, dt, get_load_fraction(), 1)

/datum/disease/bacterial/sepsis
	name = "Sepsis"
	desc = "A systemic bacterial infection causing fever, hypotension and widespread organ stress."
	agent = "opportunistic bacteria"
	incubation_period = 120
	prodromal_period = 60
	illness_duration = 720
	toxin_damage_rate = 0.08

/datum/disease/bacterial/sepsis/ApplyPathogenEffects(dt)
	..()
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD || phase != DISEASE_PHASE_ILLNESS)
		return
	var/fraction = get_load_fraction()
	H.bodytemperature = min(H.species.heat_level_2, H.bodytemperature + 2 * fraction * dt)
	if(prob(4))
		to_chat(H, SPAN_WARNING(pick("You feel feverish and weak.", "Your skin is clammy.", "Your heart is racing.", "You feel short of breath.")))

/datum/disease/bacterial/cholera
	name = "Cholera"
	desc = "A waterborne bacterial infection causing profuse watery diarrhea and rapid dehydration."
	agent = "Vibrio-like bacteria"
	incubation_period = 180
	prodromal_period = 60
	illness_duration = 900
	toxin_damage_rate = 0.02

/datum/disease/bacterial/cholera/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = get_symptomatic_host()
	if(!H)
		return
	var/fraction = get_load_fraction()
	syndrome_enteric(H, dt, fraction, 1.3)
	syndrome_toxin(H, dt, fraction, 0.5)

/datum/disease/fungal/aspergillosis
	name = "Invasive Aspergillosis"
	desc = "A fungal infection of the lungs that spreads aggressively in immunocompromised hosts."
	agent = "Aspergillus-like fungus"
	incubation_period = 300
	prodromal_period = 120
	illness_duration = 1200

/datum/disease/fungal/aspergillosis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD || phase != DISEASE_PHASE_ILLNESS)
		return
	var/fraction = get_load_fraction()
	H.adjustOxyLoss(fraction * 0.1 * dt)
	if(prob(4))
		to_chat(H, SPAN_WARNING(pick("You cough up something dark.", "Your chest feels tight.", "It hurts to breathe.")))

/datum/disease/helminth/ascariasis
	name = "Ascariasis"
	desc = "A roundworm infestation of the intestines that can obstruct the bowel."
	agent = "Ascaris-like roundworm"
	incubation_period = 300
	prodromal_period = 120
	naturally_clears = FALSE

/datum/disease/helminth/ascariasis/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	var/fraction = get_load_fraction()
	H.adjust_nutrition(-1.5 * fraction * dt)
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("Your abdomen aches.", "You feel something moving in your gut.", "You feel bloated and nauseous.")))

/datum/disease/helminth/hookworm
	name = "Hookworm Infestation"
	desc = "Intestinal hookworms that feed on blood, causing chronic anemia."
	agent = "Hookworm"
	incubation_period = 360
	prodromal_period = 120
	naturally_clears = FALSE

/datum/disease/helminth/hookworm/ApplyPathogenEffects(dt)
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	var/fraction = get_load_fraction()
	H.adjust_nutrition(-1 * fraction * dt)
	if(prob(2))
		H.adjustBruteLoss(1)
		to_chat(H, SPAN_WARNING("You feel faint and short of breath."))
