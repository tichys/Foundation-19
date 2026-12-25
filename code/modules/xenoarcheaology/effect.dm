/datum/artifact_effect
	var/name = "unknown"
	var/effect = EFFECT_TOUCH
	var/effectrange = 4
	var/atom/holder
	var/activated = FALSE
	var/chargelevel = 0
	var/chargelevelmax = 10
	var/artifact_id = ""
	var/effect_type = 0
	var/toggled = FALSE
	var/on_time //time artifact should stay on for when toggled

	var/datum/artifact_trigger/trigger

/datum/artifact_effect/New(atom/location)
	..()
	holder = location
	effect = rand(0, MAX_EFFECT)
	var/triggertype = pick(subtypesof(/datum/artifact_trigger))
	if (effect == EFFECT_TOUCH && !istype(triggertype, /datum/artifact_trigger/touch)) // touch effect and touch trigger only work when paired
		triggertype = pick(typesof(/datum/artifact_trigger/touch))
	trigger = new triggertype

	on_time = rand(5, 20) SECONDS

	//this will be replaced by the excavation code later, but it's here just in case
	artifact_id = "[pick("kappa","sigma","antaeres","beta","omicron","iota","epsilon","omega","gamma","delta","tau","alpha")]-[rand(100,999)]"

	//random charge time and distance
	switch(pick(100;1, 50;2, 25;3))
		if(1)
			//short range, short charge time
			chargelevelmax = rand(3, 20)
			effectrange = rand(1, 3)
		if(2)
			//medium range, medium charge time
			chargelevelmax = rand(15, 40)
			effectrange = rand(5, 15)
		if(3)
			//large range, long charge time
			chargelevelmax = rand(20, 120)
			effectrange = rand(20, 200)

/datum/artifact_effect/Destroy()
	QDEL_NULL(trigger)
	. = ..()

/datum/artifact_effect/proc/ToggleActivate(reveal_toggle = 1)
	addtimer(CALLBACK(src, PROC_REF(DoActivation), reveal_toggle), 0)

/datum/artifact_effect/proc/DoActivation(reveal_toggle = 1)
	if (toggled && activated)
		return

	if(activated)
		activated = FALSE
	else
		addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/artifact_effect, toggle_off)), on_time)
		activated = TRUE
		toggled = TRUE
	if(reveal_toggle && holder)
		if(istype(holder, /obj/machinery/artifact))
			var/obj/machinery/artifact/A = holder
			A.icon_state = "ano[A.icon_num][activated]"

		var/display_msg
		if(activated)
			display_msg = pick("momentarily glows brightly!","distorts slightly for a moment!","flickers slightly!","vibrates!","shimmers slightly for a moment!")
		else
			display_msg = pick("grows dull!","fades in intensity!","suddenly becomes very still!","suddenly becomes very quiet!")

		var/atom/toplevelholder = holder
		while(!isnull(toplevelholder.loc) && !istype(toplevelholder.loc, /turf))
			toplevelholder = toplevelholder.loc
		toplevelholder.visible_message(SPAN_WARNING("[icon2html(toplevelholder, viewers(get_turf(toplevelholder)))] [toplevelholder] [display_msg]"))


/datum/artifact_effect/proc/DoEffectTouch(mob/user)
/datum/artifact_effect/proc/DoEffectAura(atom/holder)
/datum/artifact_effect/proc/DoEffectPulse(atom/holder)
/datum/artifact_effect/proc/UpdateMove()

/datum/artifact_effect/proc/process()
	if(chargelevel < chargelevelmax)
		chargelevel++

	if(activated)
		if(effect == EFFECT_AURA)
			DoEffectAura()
		else if(effect == EFFECT_PULSE && chargelevel >= chargelevelmax)
			chargelevel = 0
			DoEffectPulse()


/datum/artifact_effect/proc/getDescription()
	. = "<b>"
	switch(effect_type)
		if(EFFECT_ENERGY)
			. += "Concentrated energy emissions"
		if(EFFECT_PSIONIC)
			. += "Intermittent psionic wavefront"
		if(EFFECT_ELECTRO)
			. += "Electromagnetic energy"
		if(EFFECT_PARTICLE)
			. += "High frequency particles"
		if(EFFECT_ORGANIC)
			. += "Organically reactive exotic particles"
		if(EFFECT_BLUESPACE)
			. += "Interdimensional/bluespace? phasing"
		if(EFFECT_SYNTH)
			. += "Atomic synthesis"
		else
			. += "Low level energy emissions"

	. += "</b> have been detected <b>"

	switch(effect)
		if(EFFECT_TOUCH)
			. += "interspersed throughout substructure and shell."
		if(EFFECT_AURA)
			. += "emitting in an ambient energy field."
		if(EFFECT_PULSE)
			. += "emitting in periodic bursts."
		else
			. += "emitting in an unknown way."

	. += "</b>"

	. += " Activation index involves [trigger]."

/datum/artifact_effect/proc/toggle_off()
	toggled = FALSE
	ToggleActivate(TRUE)

//returns 0..1, with 1 being no protection and 0 being fully protected
/proc/GetAnomalySusceptibility(mob/living/carbon/human/H)
	if(!istype(H))
		return 1

	var/protected = 0

	//anomaly suits give best protection, but excavation suits are almost as good
	if(istype(H.back,/obj/item/rig/hazmat) || istype(H.back, /obj/item/rig/hazard))
		var/obj/item/rig/rig = H.back
		if(rig.suit_is_deployed() && !rig.offline)
			protected += 1

	if(istype(H.wear_suit,/obj/item/clothing/suit/bio_suit/anomaly))
		protected += 0.7
	else if(istype(H.wear_suit,/obj/item/clothing/suit/space/void/excavation))
		protected += 0.6

	if(istype(H.head,/obj/item/clothing/head/bio_hood/anomaly))
		protected += 0.3
	else if(istype(H.head,/obj/item/clothing/head/helmet/space/void/excavation))
		protected += 0.2

	//latex gloves and science goggles also give a bit of bonus protection
	if(istype(H.gloves,/obj/item/clothing/gloves/latex))
		protected += 0.1

	if(istype(H.glasses,/obj/item/clothing/glasses/science))
		protected += 0.1

	return 1 - protected


/datum/artifact_effect/animate_anomaly
	name = "animate anomaly"
	effect_type = EFFECT_PSIONIC
	var/mob/living/target

/datum/artifact_effect/animate_anomaly/New(atom/location)
	..(location)
	effectrange = max(3, effectrange)

/datum/artifact_effect/animate_anomaly/ToggleActivate(reveal_toggle = 1)
	. = ..()
	find_target()

/datum/artifact_effect/animate_anomaly/DoEffectTouch(mob/living/user)
	var/obj/O = holder
	if(!istype(O) || !user)
		return
	var/turf/T = get_step_away(O, user)
	if(target && istype(T) && istype(O.loc, /turf))
		O.Move(T)
		O.visible_message(SPAN_CLASS("alien", "\The [O] lurches away from [user]."))

/datum/artifact_effect/animate_anomaly/DoEffectAura()
	var/obj/O = holder
	if(!istype(O))
		return
	find_target()
	if(!target)
		return
	O.dir = get_dir(O, target)
	if(istype(O.loc, /turf) && get_dist(O.loc, target.loc) > 1)
		O.Move(get_step_to(O, target))
		O.visible_message(SPAN_CLASS("alien", "\The [O] lurches toward [target]."))

/datum/artifact_effect/animate_anomaly/DoEffectPulse()
	DoEffectAura()

/datum/artifact_effect/animate_anomaly/proc/find_target()
	if(!holder)
		return
	if(!target || QDELETED(target) || target.z != holder.z || get_dist(target, holder) > effectrange)
		var/mob/living/closest_mob = null
		for(var/mob/living/L in range(effectrange, get_turf(holder)))
			if(!L.mind)
				continue
			if(!closest_mob)
				closest_mob = L
				continue
			if(!L.stat && get_dist(holder, L) < get_dist(holder, closest_mob))
				closest_mob = L
		target = closest_mob

/datum/artifact_effect/berserk
	name = "berserk"
	effect_type = EFFECT_PSIONIC

/datum/artifact_effect/berserk/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		apply_berserk(user)

/datum/artifact_effect/berserk/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		if(prob(10))
			apply_berserk(L)

/datum/artifact_effect/berserk/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		apply_berserk(L)

/datum/artifact_effect/berserk/proc/apply_berserk(mob/living/L)
	if(!istype(L))
		return FALSE
	var/already_active = L.has_status_effect(/datum/status_effect/artifact_berserk)
	L.apply_status_effect(/datum/status_effect/artifact_berserk, 30 SECONDS)
	if(!already_active)
		to_chat(L, SPAN_DANGER("An otherworldly feeling seems to enter your mind, and it ignites your mind in fury!"))
		L.adjustBrainLoss(3)
		to_chat(L, SPAN_DANGER("The inside of your head hurts..."))
	else
		to_chat(L, SPAN_WARNING("An otherworldly feeling seems to enter your mind again, and it fans your inner flame, extending your rage."))
	return TRUE

/datum/artifact_effect/blast_shielding
	name = "blast shielding"
	effect_type = EFFECT_ENERGY

/datum/artifact_effect/blast_shielding/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		user.apply_status_effect(/datum/status_effect/artifact_blastshield, 2 MINUTES)

/datum/artifact_effect/blast_shielding/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		if(prob(10))
			L.apply_status_effect(/datum/status_effect/artifact_blastshield, 10 SECONDS)

/datum/artifact_effect/blast_shielding/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		L.apply_status_effect(/datum/status_effect/artifact_blastshield, 30 SECONDS)

/datum/artifact_effect/cannibal
	name = "cannibalfeeling"
	effect_type = EFFECT_PSIONIC
	var/list/messages = list(
		"You feel peckish.",
		"Something doesn't feel right.",
		"You get a strange feeling in your gut.",
		"You feel particularly hungry.",
		"You taste blood.",
		"There's a strange feeling in the air.",
		"There's a strange smell in the air.",
		"The tips of your fingers feel tingly.",
		"You feel twitchy.",
		"You feel empty.",
		"You've got a good feeling about this.",
		"Your tongue prickles.",
		"Are they clean?",
		"You feel weak.",
		"The ground is getting closer.",
		"Something is missing.",
	)
	var/list/drastic_messages = list(
		"They look delicious.",
		"They'll take what's yours!",
		"They're full of meat.",
		"What's happening to you?",
		"Butcher them!",
		"Feast!",
	)

/datum/artifact_effect/cannibal/DoEffectTouch(mob/living/user)
	if(!user || !ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(prob(50))
		if(prob(75))
			to_chat(H, SPAN_DANGER("[pick(drastic_messages)]"))
		else
			to_chat(H, SPAN_WARNING("[pick(messages)]"))
	if(prob(50))
		H.adjust_dizzy(rand(3, 5) SECONDS)
		H.nutrition = max(0, H.nutrition / 1.5)

/datum/artifact_effect/cannibal/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/carbon/human/H in range(effectrange, get_turf(holder)))
		if(prob(5))
			if(prob(75))
				to_chat(H, SPAN_WARNING("[pick(messages)]"))
			else
				to_chat(H, SPAN_DANGER("[pick(drastic_messages)]"))
		if(prob(10))
			H.adjust_dizzy(rand(3, 5) SECONDS)
			H.nutrition = max(0, H.nutrition / 2)

/datum/artifact_effect/cannibal/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/carbon/human/H in range(effectrange, get_turf(holder)))
		if(prob(50))
			if(prob(95))
				to_chat(H, SPAN_DANGER("[pick(drastic_messages)]"))
			else
				to_chat(H, SPAN_WARNING("[pick(messages)]"))
		if(prob(50))
			H.adjust_dizzy(rand(3, 5) SECONDS)
		else if(prob(25))
			H.adjust_dizzy(rand(5, 15) SECONDS)
			H.nutrition = max(0, H.nutrition / 4)

/datum/artifact_effect/disarmament
	name = "disarmament"
	effect_type = EFFECT_PSIONIC

/datum/artifact_effect/disarmament/proc/disarm(mob/living/L)
	if(!istype(L))
		return
	var/obj/item/Item = L.get_active_hand()
	if(istype(Item))
		to_chat(L, SPAN_WARNING("Something forces you to drop \the [Item]."))
		L.drop_from_inventory(Item)

/datum/artifact_effect/disarmament/DoEffectTouch(mob/living/user)
	if(!user)
		return
	var/weakness = GetAnomalySusceptibility(user)
	if(prob(weakness * 100))
		disarm(user)

/datum/artifact_effect/disarmament/DoEffectPulse()
	if(!holder)
		return
	var/turf/T = get_turf(holder)
	for(var/mob/living/L in oview(effectrange, T))
		var/weakness = GetAnomalySusceptibility(L)
		if(prob(weakness * 100))
			disarm(L)

/datum/artifact_effect/disarmament/DoEffectAura()
	if(!holder)
		return
	var/turf/T = get_turf(holder)
	for(var/mob/living/L in oview(effectrange, T))
		var/weakness = GetAnomalySusceptibility(L)
		if(prob(10) && prob(weakness * 100))
			disarm(L)

/datum/artifact_effect/electric_field
	name = "electric field"
	effect_type = EFFECT_ENERGY

/datum/artifact_effect/electric_field/DoEffectTouch(mob/living/user)
	shock_nearby(effectrange, 25, 40, user)

/datum/artifact_effect/electric_field/DoEffectAura()
	shock_nearby(effectrange, 1, 10)

/datum/artifact_effect/electric_field/DoEffectPulse()
	shock_nearby(effectrange, 10, 30)

/datum/artifact_effect/electric_field/proc/shock_nearby(range_override, min_damage, max_damage, mob/living/exclude = null)
	if(!holder)
		return
	var/turf/T = get_turf(holder)
	var/list/nearby_mobs = list()
	for(var/mob/living/L in oview(range_override, T))
		if(L == exclude || L.stat)
			continue
		nearby_mobs |= L
	for(var/obj/machinery/light/light in range(range_override, T))
		light.flicker()
	for(var/mob/living/L in nearby_mobs)
		if(L.isSynthetic())
			to_chat(L, SPAN_DANGER("ERROR: Electrical fault detected!"))
			L.adjust_stutter(3 SECONDS)
		if(ishuman(L))
			var/mob/living/carbon/human/H = L
			var/obj/item/organ/external/affected = H.get_organ(BP_CHEST)
			H.electrocute_act(rand(min_damage, max_damage), holder, H.get_siemens_coefficient_organ(affected), affected)
		else
			L.electrocute_act(rand(min_damage, max_damage), holder, 0.75, BP_CHEST)

/datum/artifact_effect/extinguisher
	name = "Extinguisher"
	effect_type = EFFECT_UNKNOWN

/datum/artifact_effect/extinguisher/New(atom/location)
	..(location)
	effect = pick(EFFECT_PULSE, EFFECT_TOUCH)

/datum/artifact_effect/extinguisher/DoEffectTouch(mob/living/user)
	if(user)
		user.ExtinguishMob()
		user.fire_stacks = clamp(user.fire_stacks - 1, -25, 25)

/datum/artifact_effect/extinguisher/DoEffectPulse()
	if(!holder)
		return
	for(var/turf/simulated/T in range(1, get_turf(holder)))
		if(prob(10))
			T.wet_floor()
		for(var/atom/movable/AM in T)
			AM.water_act(2)

/datum/artifact_effect/faraday
	name = "faraday"
	effect_type = EFFECT_ELECTRO

/datum/artifact_effect/faraday/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		user.apply_status_effect(/datum/status_effect/artifact_faraday, 2 MINUTES)

/datum/artifact_effect/faraday/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		if(prob(10))
			L.apply_status_effect(/datum/status_effect/artifact_faraday, 10 SECONDS)

/datum/artifact_effect/faraday/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		L.apply_status_effect(/datum/status_effect/artifact_faraday, 30 SECONDS)

/datum/artifact_effect/feysight
	name = "feysight"
	effect_type = EFFECT_PSIONIC

/datum/artifact_effect/feysight/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		apply_feysight(user)

/datum/artifact_effect/feysight/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		if(prob(10))
			apply_feysight(L)

/datum/artifact_effect/feysight/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		apply_feysight(L)

/datum/artifact_effect/feysight/proc/apply_feysight(mob/living/L)
	if(!istype(L))
		return
	to_chat(L, SPAN_CLASS("alien", "An otherworldly feeling seems to enter your mind, and disjointed visions fill your sight."))
	L.adjustHalLoss(10)
	if(iscarbon(L))
		var/mob/living/carbon/C = L
		C.adjust_hallucination(30 SECONDS, 4)
	to_chat(L, SPAN_DANGER("The inside of your head hurts..."))

/datum/artifact_effect/fortify
	name = "fortify"
	effect_type = EFFECT_ENERGY

/datum/artifact_effect/fortify/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		user.apply_status_effect(/datum/status_effect/artifact_fortify, 2 MINUTES)

/datum/artifact_effect/fortify/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		if(prob(10))
			L.apply_status_effect(/datum/status_effect/artifact_fortify, 10 SECONDS)

/datum/artifact_effect/fortify/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		L.apply_status_effect(/datum/status_effect/artifact_fortify, 30 SECONDS)

/datum/artifact_effect/gaia
	name = "gaia"
	effect_type = EFFECT_ORGANIC

/datum/artifact_effect/gaia/DoEffectTouch(mob/living/user)
	if(!holder)
		return
	if(user)
		to_chat(user, SPAN_CLASS("alien", "You feel the presence of something long forgotten."))
	for(var/obj/machinery/portable_atmospherics/hydroponics/Tray in view(world.view, get_turf(holder)))
		age_plantlife(Tray)

/datum/artifact_effect/gaia/DoEffectAura()
	if(!holder)
		return
	for(var/obj/machinery/portable_atmospherics/hydroponics/Tray in view(effectrange, get_turf(holder)))
		age_plantlife(Tray)

/datum/artifact_effect/gaia/DoEffectPulse()
	if(!holder)
		return
	for(var/obj/machinery/portable_atmospherics/hydroponics/Tray in view(effectrange, get_turf(holder)))
		age_plantlife(Tray)

/datum/artifact_effect/gaia/proc/age_plantlife(obj/machinery/portable_atmospherics/hydroponics/Tray)
	if(!istype(Tray) || !Tray.seed)
		return
	Tray.health += rand(1, 3) * HYDRO_SPEED_MULTIPLIER
	Tray.age += 1
	if(Tray.health > 0 && Tray.dead)
		Tray.dead = FALSE
	Tray.check_health()
	if(!Tray.dead && Tray.seed && Tray.age > Tray.seed.get_trait(TRAIT_MATURATION) && (Tray.age - Tray.lastproduce) > Tray.seed.get_trait(TRAIT_PRODUCTION) && !Tray.harvest)
		Tray.harvest = 1
		Tray.lastproduce = Tray.age

/datum/artifact_effect/gasco2
	name = "CO2 creation"
	effect_type = EFFECT_SYNTH

/datum/artifact_effect/gasco2/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_AURA)
	effect_type = pick(EFFECT_BLUESPACE, EFFECT_SYNTH)

/datum/artifact_effect/gasco2/DoEffectTouch(mob/living/user)
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_CO2, rand(2, 15))

/datum/artifact_effect/gasco2/DoEffectAura()
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_CO2, pick(0, 0, 0.1, rand()))

/datum/artifact_effect/gasnitro
	name = "N2 creation"
	effect_type = EFFECT_SYNTH

/datum/artifact_effect/gasnitro/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_AURA)
	effect_type = pick(EFFECT_BLUESPACE, EFFECT_SYNTH)

/datum/artifact_effect/gasnitro/DoEffectTouch(mob/living/user)
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_NITROGEN, rand(2, 15))

/datum/artifact_effect/gasnitro/DoEffectAura()
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_NITROGEN, pick(0, 0, 0.1, rand()))

/datum/artifact_effect/gasoxy
	name = "O2 creation"
	effect_type = EFFECT_SYNTH

/datum/artifact_effect/gasoxy/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_AURA)
	effect_type = pick(EFFECT_BLUESPACE, EFFECT_SYNTH)

/datum/artifact_effect/gasoxy/DoEffectTouch(mob/living/user)
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_OXYGEN, rand(2, 15))

/datum/artifact_effect/gasoxy/DoEffectAura()
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_OXYGEN, pick(0, 0, 0.1, rand()))

/datum/artifact_effect/gasphoron
	name = "phoron creation"
	effect_type = EFFECT_SYNTH

/datum/artifact_effect/gasphoron/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_AURA)
	effect_type = pick(EFFECT_BLUESPACE, EFFECT_SYNTH)

/datum/artifact_effect/gasphoron/DoEffectTouch(mob/living/user)
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_PHORON, rand(2, 15))

/datum/artifact_effect/gasphoron/DoEffectAura()
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_PHORON, pick(0, 0, 0.1, rand()))

/datum/artifact_effect/gassleeping
	name = "N2O creation"
	effect_type = EFFECT_SYNTH

/datum/artifact_effect/gassleeping/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_AURA)
	effect_type = pick(EFFECT_BLUESPACE, EFFECT_SYNTH)

/datum/artifact_effect/gassleeping/DoEffectTouch(mob/living/user)
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_N2O, rand(2, 15))

/datum/artifact_effect/gassleeping/DoEffectAura()
	if(holder)
		var/turf/T = get_turf(holder)
		if(T)
			T.assume_gas(GAS_N2O, pick(0, 0, 0.1, rand()))

/datum/artifact_effect/gravity_wave
	name = "gravity wave"
	effect_type = EFFECT_ENERGY
	var/last_wave_pull = 0
	var/pull_power = 2

/datum/artifact_effect/gravity_wave/New(atom/location)
	..(location)
	effect_type = pick(EFFECT_ENERGY, EFFECT_BLUESPACE, EFFECT_PSIONIC)
	switch(pick(100;1, 50;2, 25;3))
		if(1)
			effectrange = rand(2, 4)
		if(2)
			effectrange = rand(5, 9)
		if(3)
			effectrange = rand(9, 14)
	pull_power = rand(1, 4)

/datum/artifact_effect/gravity_wave/DoEffectTouch(mob/living/user)
	if(!holder)
		return
	gravwave(user, effectrange, pull_power)

/datum/artifact_effect/gravity_wave/DoEffectAura()
	if(!holder)
		return
	var/seconds_since_last_pull = max(0, round((last_wave_pull - world.time) / 10))
	if(prob(10 + seconds_since_last_pull))
		holder.visible_message(SPAN_CLASS("alien", "\The [holder] distorts as local gravity intensifies, and shifts toward it."))
		last_wave_pull = world.time
		gravwave(get_turf(holder), effectrange, pull_power)

/datum/artifact_effect/gravity_wave/DoEffectPulse()
	if(!holder)
		return
	holder.visible_message(SPAN_CLASS("alien", "\The [holder] distorts as local gravity intensifies, and shifts toward it."))
	gravwave(get_turf(holder), effectrange, pull_power)

/datum/artifact_effect/gravity_wave/proc/gravwave(atom/target, pull_range = 7, wave_power = 2)
	if(!target)
		return
	for(var/atom/A as anything in oview(pull_range, target))
		A.singularity_pull(target, wave_power)

/datum/artifact_effect/spines
	name = "spines"
	effect_type = EFFECT_ORGANIC
	var/obj/item/projectile/projectile_type = /obj/item/projectile/bullet

/datum/artifact_effect/spines/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_PULSE)

/datum/artifact_effect/spines/proc/shoot(list/exempt = list())
	if(!holder)
		return
	holder.visible_message(SPAN_DANGER("\The [holder] fires spines wildly in all directions!"))
	for(var/i in 1 to rand(1, round(chargelevel / 3)))
		var/atom/target = pick(oview(world.view, get_turf(holder)))
		if(!target || (target in exempt))
			continue
		var/obj/item/projectile/P = new projectile_type(get_turf(holder))
		P.launch(target, BP_CHEST, null)
		chargelevel -= 3

/datum/artifact_effect/spines/DoEffectTouch(mob/living/user)
	if(chargelevel < 3)
		return
	shoot(list(user))

/datum/artifact_effect/spines/DoEffectPulse()
	if(chargelevel < 3)
		return
	shoot()

/datum/artifact_effect/spines/spore
	name = "bombarding"
	projectile_type = /obj/item/projectile/bullet

/datum/artifact_effect/lifedrain
	name = "lifesteal"
	effect_type = EFFECT_ENERGY
	var/list/datum/beam/active_beams = list()

/datum/artifact_effect/lifedrain/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_PULSE)

/datum/artifact_effect/lifedrain/proc/steal(mob/living/carrier)
	if(!istype(carrier) || !holder)
		return
	var/list/nearby_mobs = list()
	for(var/mob/living/L in oview(world.view, holder))
		if(!L.stat && L != carrier)
			nearby_mobs += L
	if(!length(nearby_mobs))
		return
	listclearnulls(active_beams)
	for(var/mob/living/L in nearby_mobs)
		if(!prob(5) || GetAnomalySusceptibility(L) < 0.5)
			continue
		var/beamtarget_exists = FALSE
		for(var/datum/beam/Beam in active_beams)
			if(Beam.target == L)
				beamtarget_exists = TRUE
				break
		if(beamtarget_exists)
			continue
		carrier.visible_message(SPAN_DANGER("A sickly beam lashes out from \the [holder] at \the [L]!"))
		var/datum/beam/drain_beam = carrier.Beam(L, icon_state = "drain_life", time = 10 SECONDS)
		active_beams |= drain_beam
		addtimer(CALLBACK(src, PROC_REF(finish_drain), weakref(carrier), weakref(L), drain_beam), 9 SECONDS)

/datum/artifact_effect/lifedrain/proc/finish_drain(weakref/carrier_ref, weakref/victim_ref, datum/beam/drain_beam)
	var/mob/living/carrier = carrier_ref?.resolve()
	var/mob/living/L = victim_ref?.resolve()
	if(!holder || !carrier || !L)
		return
	carrier.visible_message(SPAN_CLASS("alien", "\The [holder] siphons energy from \the [L]."))
	var/total_heal = 0
	if(carrier.getBruteLoss())
		carrier.adjustBruteLoss(-5)
		total_heal += 5
	if(carrier.getFireLoss())
		carrier.adjustFireLoss(-5)
		total_heal += 5
	if(carrier.getToxLoss())
		carrier.adjustToxLoss(-5)
		total_heal += 5
	if(carrier.getOxyLoss())
		carrier.adjustOxyLoss(-5)
		total_heal += 5
	if(carrier.getCloneLoss())
		carrier.adjustCloneLoss(-5)
		total_heal += 5
	if(total_heal)
		L.adjust_dizzy((total_heal / 5) SECONDS)
	if(drain_beam && !QDELETED(drain_beam))
		qdel(drain_beam)

/datum/artifact_effect/lifedrain/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		steal(user)

/datum/artifact_effect/lifedrain/DoEffectPulse()
	if(!holder)
		return
	var/mob/living/target = locate() in oview(world.view, get_turf(holder))
	if(target)
		steal(target)

/datum/artifact_effect/lifemerger
	name = "lifemerger"
	effect_type = EFFECT_ENERGY
	var/list/datum/beam/active_beams = list()
	var/merging = FALSE

/datum/artifact_effect/lifemerger/DoEffectTouch()
	mergelife()

/datum/artifact_effect/lifemerger/DoEffectPulse()
	mergelife()

/datum/artifact_effect/lifemerger/DoEffectAura()
	mergelife()

/datum/artifact_effect/lifemerger/proc/mergelife()
	if(!holder)
		return
	var/turf/T = get_turf(holder)
	if(!T)
		return
	var/list/nearby_mobs = list()
	for(var/mob/living/L in view(world.view, T))
		if(L.stat != DEAD)
			nearby_mobs |= L
	if(length(nearby_mobs) > 2)
		listclearnulls(active_beams)
		for(var/mob/living/L in nearby_mobs)
			if(!prob(5) || GetAnomalySusceptibility(L) < 0.5)
				continue
			var/beamtarget_exists = FALSE
			for(var/datum/beam/Beam in active_beams)
				if(Beam.target == L)
					beamtarget_exists = TRUE
					break
			if(beamtarget_exists)
				continue
			holder.visible_message(SPAN_DANGER("A bright beam lashes out from \the [holder] at \the [L]!"))
			var/datum/beam/drain_beam = holder.Beam(L, icon_state = "medbeam", time = 3 SECONDS * length(nearby_mobs))
			active_beams |= drain_beam
		if(!merging)
			merging = TRUE
			addtimer(CALLBACK(src, PROC_REF(averagelife)), 2 SECONDS)

/datum/artifact_effect/lifemerger/proc/averagelife()
	listclearnulls(active_beams)
	if(length(active_beams) >= 2)
		var/list/remaining_mobs = list()
		var/brute_avg = 0
		var/burn_avg = 0
		var/oxy_avg = 0
		var/tox_avg = 0
		for(var/datum/beam/Beam in active_beams)
			if(isliving(Beam.target))
				var/mob/living/L = Beam.target
				remaining_mobs |= L
				brute_avg += L.getBruteLoss()
				burn_avg += L.getFireLoss()
				oxy_avg += L.getOxyLoss()
				tox_avg += L.getToxLoss()
		if(length(remaining_mobs))
			brute_avg /= length(remaining_mobs)
			burn_avg /= length(remaining_mobs)
			oxy_avg /= length(remaining_mobs)
			tox_avg /= length(remaining_mobs)
		for(var/mob/living/L in remaining_mobs)
			L.adjustBruteLoss(brute_avg - L.getBruteLoss())
			L.adjustFireLoss(burn_avg - L.getFireLoss())
			L.adjustOxyLoss(oxy_avg - L.getOxyLoss())
			L.adjustToxLoss(tox_avg - L.getToxLoss())
		for(var/datum/beam/Beam in active_beams)
			if(!QDELETED(Beam))
				qdel(Beam)
		listclearnulls(active_beams)
	merging = FALSE

/datum/artifact_effect/lifesteal
	name = "lifesteal"
	effect_type = EFFECT_ENERGY

/datum/artifact_effect/lifesteal/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_PULSE)

/datum/artifact_effect/lifesteal/proc/steal(mob/living/carrier)
	if(!istype(carrier) || !holder)
		return
	var/list/nearby_mobs = list()
	for(var/mob/living/L in oview(world.view, holder))
		if(!L.stat && L != carrier)
			nearby_mobs += L
	if(!length(nearby_mobs))
		return
	for(var/mob/living/victim in nearby_mobs)
		var/need_beam = FALSE
		if(carrier.getBruteLoss())
			need_beam = TRUE
			victim.adjustBruteLoss(3 / length(nearby_mobs))
			carrier.adjustBruteLoss(-3 / length(nearby_mobs))
		if(carrier.getFireLoss())
			need_beam = TRUE
			victim.adjustFireLoss(3 / length(nearby_mobs))
			carrier.adjustFireLoss(-3 / length(nearby_mobs))
		if(need_beam)
			carrier.Beam(victim, icon_state = "lichbeam", time = 2 SECONDS)

/datum/artifact_effect/lifesteal/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		steal(user)

/datum/artifact_effect/lifesteal/DoEffectPulse()
	if(!holder)
		return
	var/mob/living/target = locate() in oview(world.view, get_turf(holder))
	if(target)
		steal(target)

/datum/artifact_effect/noxious
	name = "noxious gas"
	effect_type = EFFECT_PARTICLE

/datum/artifact_effect/noxious/proc/offgas()
	if(!holder)
		return
	var/mob/living/L = locate() in oview(world.view, holder)
	if(!istype(L) || L.stat || !prob(20))
		return
	var/turf/T = get_turf(holder)
	if(!T)
		return
	holder.visible_message(SPAN_CLASS("alien", "\The [holder] disgorges a cloud of noxious gas!"))
	var/datum/effect/effect/system/smoke_spread/bad/smoke = new /datum/effect/effect/system/smoke_spread/bad()
	smoke.attach(T)
	smoke.set_up(3, 0, T)
	playsound(T, 'sounds/effects/smoke.ogg', 50, 1, -3)
	smoke.start()

/datum/artifact_effect/noxious/DoEffectTouch()
	offgas()

/datum/artifact_effect/noxious/DoEffectAura()
	offgas()

/datum/artifact_effect/noxious/DoEffectPulse()
	offgas()

/datum/artifact_effect/poltergeist
	name = "poltergeist"
	effect_type = EFFECT_ENERGY

/datum/artifact_effect/poltergeist/DoEffectTouch(mob/living/user)
	throw_at_mob(user, rand(10, 30))

/datum/artifact_effect/poltergeist/DoEffectAura()
	find_and_throw(rand(15, 30))

/datum/artifact_effect/poltergeist/DoEffectPulse()
	find_and_throw(chargelevelmax)

/datum/artifact_effect/poltergeist/proc/find_and_throw(damage = 20)
	if(!holder)
		return
	var/turf/T = get_turf(holder)
	var/mob/living/target = null
	for(var/mob/living/L in oview(effectrange, T))
		if(L.stat || !L.mind)
			continue
		if(target && get_dist(T, L) > get_dist(T, target))
			continue
		target = L
	if(target)
		throw_at_mob(target, damage)

/datum/artifact_effect/poltergeist/proc/throw_at_mob(mob/living/target, damage = 20)
	if(!istype(target))
		return
	var/list/valid_targets = list()
	for(var/obj/O in oview(world.view, target))
		if(!O.anchored && isturf(O.loc))
			valid_targets |= O
	if(length(valid_targets))
		var/obj/obj_to_throw = pick(valid_targets)
		obj_to_throw.visible_message(SPAN_CLASS("alien", "\The [obj_to_throw] levitates, before hurtling toward [target]!"))
		obj_to_throw.throw_at(target, world.view, min(40, max(1, damage * GetAnomalySusceptibility(target))))

/datum/artifact_effect/radiate
	name = "radiation"
	effect_type = EFFECT_PARTICLE
	var/radiation_amount = 5

/datum/artifact_effect/radiate/New(atom/location)
	..(location)
	radiation_amount = rand(1, 10)
	effect_type = pick(EFFECT_PARTICLE, EFFECT_ORGANIC)

/datum/artifact_effect/radiate/DoEffectTouch(mob/living/user)
	if(user)
		user.apply_effect(radiation_amount * 5, IRRADIATE, 0)
		user.updatehealth()

/datum/artifact_effect/radiate/DoEffectAura()
	if(holder)
		SSradiation.flat_radiate(holder, radiation_amount, effectrange)

/datum/artifact_effect/radiate/DoEffectPulse()
	if(holder)
		SSradiation.radiate(holder, sqrt(effectrange) * radiation_amount * 4)

/datum/artifact_effect/resurrect
	name = "resurrect"
	effect_type = EFFECT_ORGANIC
	var/stored_life = 0

/datum/artifact_effect/resurrect/DoEffectTouch(mob/living/user)
	if(!holder)
		return
	for(var/mob/living/L in oview(effectrange, get_turf(holder)))
		stored_life += 4 * steal_life(L)
	give_life_on_turf()

/datum/artifact_effect/resurrect/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in oview(effectrange, get_turf(holder)))
		stored_life += steal_life(L)
	give_life_on_turf()

/datum/artifact_effect/resurrect/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in oview(effectrange, get_turf(holder)))
		stored_life += 2 * steal_life(L)
	give_life_on_turf()

/datum/artifact_effect/resurrect/proc/give_life_on_turf()
	var/turf/T = get_turf(holder)
	if(!T)
		return
	for(var/mob/living/L in T)
		if(L.stat == DEAD)
			give_life(L)
			break

/datum/artifact_effect/resurrect/proc/steal_life(mob/living/target)
	if(!holder || !istype(target))
		return 0
	if(target.stat != DEAD && stored_life < 200)
		holder.Beam(target, icon_state = "drain_life", time = 1 SECOND)
		target.apply_damage(5, BURN, BP_CHEST)
		return 5
	return 0

/datum/artifact_effect/resurrect/proc/give_life(mob/living/target)
	if(!holder || !istype(target))
		return
	if(target.stat == DEAD && stored_life)
		holder.Beam(target, icon_state = "lichbeam", time = 1 SECOND)
		target.adjustBruteLoss(-5)
		target.adjustFireLoss(-5)
		target.adjustCloneLoss(-5)
		target.adjustOxyLoss(-5)
		target.adjustHalLoss(-5)
		target.adjustToxLoss(-5)
		stored_life = max(0, stored_life - 5)
		if(target.health > (target.maxHealth / 4))
			attempt_revive(target)
			stored_life = 0

/datum/artifact_effect/resurrect/proc/attempt_revive(mob/living/L)
	if(!holder)
		return
	if(istype(L, /mob/living/simple_animal))
		var/mob/living/simple_animal/SM = L
		SM.adjustBruteLoss(-40)
		SM.adjustFireLoss(-40)
		SM.revive()
		holder.visible_message(SPAN_CLASS("alien", "\The [SM]'s eyes open in a flash of light!"))
	else if(ishuman(L))
		var/mob/living/carbon/human/H = L
		if(!H.client && H.mind)
			for(var/mob/observer/ghost/ghost in GLOB.player_list)
				if(ghost.mind == H.mind)
					to_chat(ghost, SPAN_DANGER("An artifact is trying to revive you. Return to your body if you want to be resurrected!"))
					break
		H.adjustBruteLoss(-40)
		H.adjustFireLoss(-40)
		if(H.client)
			H.revive()
			holder.visible_message(SPAN_CLASS("alien", "\The [H]'s eyes open in a flash of light!"))

/datum/artifact_effect/sprinting
	name = "sprinting"
	effect_type = EFFECT_ENERGY

/datum/artifact_effect/sprinting/DoEffectTouch(mob/living/user)
	if(user && isliving(user))
		user.apply_status_effect(/datum/status_effect/speed_boost, 2 MINUTES)

/datum/artifact_effect/sprinting/DoEffectAura()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		if(prob(10))
			L.apply_status_effect(/datum/status_effect/speed_boost, 10 SECONDS)

/datum/artifact_effect/sprinting/DoEffectPulse()
	if(!holder)
		return
	for(var/mob/living/L in range(effectrange, get_turf(holder)))
		L.apply_status_effect(/datum/status_effect/speed_boost, 30 SECONDS)

/datum/artifact_effect/sweating
	name = "sweating"
	effect_type = EFFECT_ORGANIC
	var/list/reagents = list()

/datum/artifact_effect/sweating/New(atom/location)
	..(location)
	reagents += list(list(pick(/datum/reagent/water, /datum/reagent/blood, /datum/reagent/ethanol), 0.4))
	if(prob(33))
		reagents += list(list(/datum/reagent/blood, 0.6))
	effect = EFFECT_TOUCH

/datum/artifact_effect/sweating/proc/disgorge(turf/T, min_chargelevel = 0.25)
	if(!T || chargelevel < chargelevelmax * min_chargelevel)
		return
	new /obj/effect/decal/cleanable/blood/splatter(T)
	chargelevel = round(0.8 * chargelevel)

/datum/artifact_effect/sweating/UpdateMove()
	if(holder)
		disgorge(get_turf(holder))

/datum/artifact_effect/sweating/DoEffectTouch(mob/living/carbon/human/user)
	if(!istype(user))
		return
	user.bloody_hands()
	if(chargelevel >= 40 && prob(20))
		user.visible_message(SPAN_CLASS("alium", "\The [holder] shudders at \the [user]'s touch, before spraying a disgusting ooze everywhere."))
		user.bloody_body()
		disgorge(get_turf(user), 0)

/datum/artifact_effect/tesla
	name = "tesla"
	effect_type = EFFECT_ELECTRO

/datum/artifact_effect/tesla/New(atom/location)
	..(location)
	effect = pick(EFFECT_TOUCH, EFFECT_PULSE)

/datum/artifact_effect/tesla/proc/arc(list/exempt = list())
	if(!holder)
		return
	holder.visible_message(SPAN_DANGER("\The [holder] discharges energy wildly in all directions!"))
	for(var/mob/living/L in oview(world.view, get_turf(holder)))
		if(chargelevel < 3)
			break
		if(L in exempt)
			continue
		var/obj/item/projectile/P = new /obj/item/projectile/beam/stun/shock(get_turf(holder))
		P.launch(L, BP_CHEST, null)
		chargelevel -= 3

/datum/artifact_effect/tesla/DoEffectTouch(mob/living/user)
	if(chargelevel < 3)
		return
	arc(list(user))

/datum/artifact_effect/tesla/DoEffectPulse()
	if(chargelevel < 3)
		return
	arc()

/datum/artifact_effect/vampire
	name = "vampire"
	effect_type = EFFECT_ORGANIC
	var/last_bloodcall = 0
	var/bloodcall_interval = 50
	var/last_eat = 0
	var/eat_interval = 100
	var/charges = 0
	var/list/nearby_mobs = list()

/datum/artifact_effect/vampire/DoEffectTouch(mob/living/user)
	bloodcall(user)
	DoEffectAura()

/datum/artifact_effect/vampire/DoEffectAura()
	if(!holder)
		return
	nearby_mobs.Cut()
	var/turf/T = get_turf(holder)
	if(!T)
		return
	for(var/mob/living/L in oview(effectrange, T))
		if(!L.stat && L.mind)
			nearby_mobs |= L
	if(world.time >= last_bloodcall + bloodcall_interval && length(nearby_mobs))
		var/mob/living/carbon/human/M = pick(nearby_mobs)
		if(istype(M) && get_dist(M, T) <= effectrange && M.health > 20)
			bloodcall(M)
			holder.Beam(M, icon_state = "drainbeam", time = 1 SECOND)
	if(world.time >= last_eat + eat_interval)
		var/obj/effect/decal/cleanable/blood/B = locate() in range(2, holder)
		if(B)
			last_eat = world.time
			if(istype(B, /obj/effect/decal/cleanable/blood/drip))
				charges += 0.25
			else
				charges += 1
				playsound(holder, 'sounds/effects/splat.ogg', 50, 1, -3)
			qdel(B)
	if(charges >= 1 && length(nearby_mobs) && prob(15 * length(nearby_mobs)))
		var/mob/living/L = pick(nearby_mobs)
		holder.Beam(L, icon_state = "drainbeam", time = 1 SECOND)
		L.adjustToxLoss(2)
	if(charges >= 0.1 && prob(5))
		holder.visible_message(SPAN_CLASS("alien", "\The [holder] gleams a bloody red!"))
		charges -= 0.1

/datum/artifact_effect/vampire/DoEffectPulse()
	DoEffectAura()

/datum/artifact_effect/vampire/proc/bloodcall(mob/living/carbon/human/M)
	if(!holder || !istype(M))
		return
	last_bloodcall = world.time
	playsound(holder, pick('sounds/hallucinations/wail.ogg', 'sounds/hallucinations/veryfar_noise.ogg', 'sounds/hallucinations/far_noise.ogg'), 50, 1, -3)
	var/target = pick(M.organs_by_name)
	M.apply_damage(rand(5, 10), BURN, target)
	to_chat(M, SPAN_DANGER("The skin on your [parse_zone(target)] feels like it's ripping apart, and a stream of blood flies out."))
	var/obj/effect/decal/cleanable/blood/splatter/B = new(M.loc)
	B.basecolor = M.species.get_blood_colour(M)
	B.color = M.species.get_blood_colour(M)
	B.blood_DNA = list()
	if(M.dna)
		B.blood_DNA[M.dna.unique_enzymes] = M.dna.b_type
	if(M.vessel)
		M.vessel.remove_reagent(/datum/reagent/blood, rand(10, 30))

/datum/movespeed_modifier/artifact_berserk
	id = "artifact_berserk"
	priority = 60
	multiplicative_slowdown = -0.35

/datum/status_effect/artifact_berserk
	id = "artifact_berserk"
	status_type = STATUS_EFFECT_REPLACE

/datum/status_effect/artifact_berserk/on_creation(mob/living/new_owner, set_duration)
	if(isnum(set_duration))
		duration = set_duration
	. = ..()

/datum/status_effect/artifact_berserk/on_apply()
	owner.add_movespeed_modifier(/datum/movespeed_modifier/artifact_berserk, update = TRUE)
	return ..()

/datum/status_effect/artifact_berserk/on_remove()
	owner.remove_movespeed_modifier(/datum/movespeed_modifier/artifact_berserk, update = TRUE)

/datum/status_effect/artifact_blastshield
	id = "artifact_blastshield"
	status_type = STATUS_EFFECT_REPLACE

/datum/status_effect/artifact_blastshield/on_creation(mob/living/new_owner, set_duration)
	if(isnum(set_duration))
		duration = set_duration
	. = ..()

/datum/status_effect/artifact_blastshield/on_apply()
	owner.ExtinguishMob()
	owner.fire_stacks = 0
	return ..()

/datum/status_effect/artifact_faraday
	id = "artifact_faraday"
	status_type = STATUS_EFFECT_REPLACE

/datum/status_effect/artifact_faraday/on_creation(mob/living/new_owner, set_duration)
	if(isnum(set_duration))
		duration = set_duration
	. = ..()

/datum/status_effect/artifact_fortify
	id = "artifact_fortify"
	status_type = STATUS_EFFECT_REPLACE
	tick_interval = 1 SECOND

/datum/status_effect/artifact_fortify/on_creation(mob/living/new_owner, set_duration)
	if(isnum(set_duration))
		duration = set_duration
	. = ..()

/datum/status_effect/artifact_fortify/tick()
	if(owner)
		owner.adjustBruteLoss(-0.5)
		owner.adjustFireLoss(-0.5)
		owner.adjustToxLoss(-0.5)
		owner.adjustOxyLoss(-0.5)
		owner.updatehealth()


/obj/machinery/artifact/hungry_statue
	name = "alien statue"
	desc = "A large alien statue that seems to shift when you are not looking directly at it."

/obj/machinery/artifact/hungry_statue/Initialize()
	. = ..()
	QDEL_NULL(my_effect)
	QDEL_NULL(secondary_effect)
	my_effect = new /datum/artifact_effect/animate_anomaly(src)
	secondary_effect = new /datum/artifact_effect/vampire(src)
	secondary_effect.ToggleActivate(0)
	icon_num = 0
	icon_state = "ano[icon_num]0"
