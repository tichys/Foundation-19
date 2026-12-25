/datum/reagent/blood
	data = new/list(
		"donor" = null,
		"viruses" = null,
		"resistances" = null,
		"species" = SPECIES_HUMAN,
		"blood_DNA" = null,
		"blood_type" = null,
		"blood_colour" = COLOR_BLOOD_HUMAN,
		"trace_chem" = null,
		"dose_chem" = null,
		"has_oxy" = 1
	)
	name = "Blood"
	description = "A red (or blue) liquid commonly found inside animals, most of whom are pretty insistent about it being left where you found it."
	reagent_state = LIQUID
	metabolism = REM * 5
	color = "#c80000"
	scannable = 1
	taste_description = "iron"
	taste_mult = 1.3
	glass_name = "tomato juice"
	glass_desc = "Are you sure this is tomato juice?"
	value = 2

	chilling_products = list(/datum/reagent/coagulated_blood)
	chilling_prod_english = "<span codexlink='coagulated blood (chemical)'>coagulated blood</span>"
	chilling_point = 249
	chilling_message = "coagulates and clumps together."

	heating_products = list(/datum/reagent/coagulated_blood)
	heating_prod_english = "<span codexlink='coagulated blood (chemical)'>coagulated blood</span>"
	heating_point = 51 CELSIUS
	heating_message = "coagulates and clumps together."

/datum/reagent/blood/initialize_data(newdata)
	..()
	if(data && data["blood_colour"])
		color = data["blood_colour"]
	return

/datum/reagent/blood/proc/sync_to(mob/living/carbon/C)
	data = C.get_blood_data()
	color = data["blood_colour"]

/datum/reagent/blood/get_data() // Just in case you have a reagent that handles data differently.
	var/t = data.Copy()
	return t

/datum/reagent/blood/touch_turf(turf/simulated/T)
	if(!istype(T) || volume < 3)
		return
	var/weakref/W = data["donor"]
	if (!W)
		blood_splatter(T, src, 1)
		return
	W = W.resolve()
	if(ishuman(W))
		blood_splatter(T, src, 1)
	else if(isalien(W))
		var/obj/effect/decal/cleanable/blood/B = blood_splatter(T, src, 1)
		if(B)
			B.blood_DNA["UNKNOWN DNA STRUCTURE"] = "X*"

/datum/reagent/blood/affect_ingest(mob/living/carbon/M, alien, removed)
	if(M.chem_doses[type] > 5)
		M.adjustToxLoss(removed)
	if(M.chem_doses[type] > 15)
		M.adjustToxLoss(removed)

	if(data && data["viruses"])
		for(var/thing in data["viruses"])
			var/datum/disease/strain = thing

			if((strain.spread_flags & DISEASE_SPREAD_SPECIAL) || (strain.spread_flags & DISEASE_SPREAD_NON_CONTAGIOUS))
				continue

			if(strain.spread_flags & DISEASE_SPREAD_CONTACT_FLUIDS)
				M.ForceContractDisease(strain)

/datum/reagent/blood/affect_touch(mob/living/carbon/M, alien, removed)
	if(data && data["viruses"])
		for(var/thing in data["viruses"])
			var/datum/disease/strain = thing

			if((strain.spread_flags & DISEASE_SPREAD_SPECIAL) || (strain.spread_flags & DISEASE_SPREAD_NON_CONTAGIOUS))
				continue

			if(strain.spread_flags & DISEASE_SPREAD_CONTACT_FLUIDS)
				M.ContactContractDisease(strain)

/datum/reagent/blood/affect_blood(mob/living/carbon/M, alien, removed)
	M.inject_blood(src, volume)
	remove_self(volume)
	if(data && data["viruses"])
		for(var/thing in data["viruses"])
			var/datum/disease/strain = thing

			if((strain.spread_flags & DISEASE_SPREAD_SPECIAL) || (strain.spread_flags & DISEASE_SPREAD_NON_CONTAGIOUS))
				continue

			M.ForceContractDisease(strain)

/datum/reagent/blood/mix_data(mix_data, new_amount)
	if(data && mix_data)
		if(data["viruses"] || mix_data["viruses"])

			var/list/mix1 = data["viruses"]
			var/list/mix2 = mix_data["viruses"]

			// Stop issues with the list changing during mixing.
			var/list/to_mix = list()

			for(var/datum/disease/advance/AD in mix1)
				to_mix += AD
			for(var/datum/disease/advance/AD in mix2)
				to_mix += AD

			var/datum/disease/advance/AD = AdvanceMix(to_mix)
			if(AD)
				var/list/preserve = list(AD)
				for(var/D in data["viruses"])
					if(!istype(D, /datum/disease/advance))
						preserve += D
				data["viruses"] = preserve

/datum/reagent/blood/proc/GetDiseases()
	. = list()
	if(data && data["viruses"])
		for(var/thing in data["viruses"])
			var/datum/disease/D = thing
			. += D

// Water!
#define WATER_LATENT_HEAT 9500 // How much heat is removed when applied to a hot turf, in J/unit (9500 makes 120 u of water roughly equivalent to 2L
/datum/reagent/water
	name = "Water"
	description = "A ubiquitous chemical substance composed of hydrogen and oxygen."
	reagent_state = LIQUID
	color = "#3073b6"
	alpha = 120
	scannable = 1
	metabolism = REM * 10
	taste_description = "water"
	glass_name = "water"
	glass_desc = "The father of all refreshments."
	chilling_products = list(/datum/reagent/drink/ice)
	chilling_prod_english = "<span codexlink='ice (chemical)'>ice</span>"
	chilling_point = T0C
	chilling_message = null
	chilling_sound = null
	heating_products = list(/datum/reagent/water/boiling)
	heating_prod_english = "<span codexlink='boiling water (chemical)'>boiling water</span>"
	heating_point = T100C
	heating_message = null
	heating_sound = null
	value = 0

/datum/reagent/water/affect_blood(mob/living/carbon/M, alien, removed)
	if(!istype(M, /mob/living/carbon/slime) && alien != IS_SLIME)
		return
	M.adjustToxLoss(2 * removed)

/datum/reagent/water/affect_ingest(mob/living/carbon/M, alien, removed)
	if(!istype(M, /mob/living/carbon/slime) && alien != IS_SLIME)
		return
	M.adjustToxLoss(2 * removed)

/datum/reagent/water/affect_ingest(mob/living/carbon/M, alien, removed)
	M.adjust_hydration(removed * 10)

/datum/reagent/water/touch_turf(turf/simulated/T)
	if(!istype(T))
		return

	var/datum/gas_mixture/environment = T.return_air()
	var/min_temperature = T20C + rand(0, 20) // Room temperature + some variance. An actual diminishing return would be better, but this is *like* that. In a way. . This has the potential for weird behavior, but I says fuck it. Water grenades for everyone.

	var/hotspot = (locate(/obj/hotspot) in T)
	if(hotspot && !isspaceturf(T))
		var/datum/gas_mixture/lowertemp = T.remove_air(T:air:total_moles)
		lowertemp.temperature = max(min(lowertemp.temperature-2000, lowertemp.temperature / 2), 0)
		lowertemp.react()
		T.assume_air(lowertemp)
		qdel(hotspot)

	if (environment && environment.temperature > min_temperature) // Abstracted as steam or something
		var/removed_heat = between(0, volume * WATER_LATENT_HEAT, -environment.get_thermal_energy_change(min_temperature))
		environment.add_thermal_energy(-removed_heat)
		if (prob(5) && environment && environment.temperature > T100C)
			T.visible_message(SPAN_WARNING("The water sizzles as it lands on \the [T]!"))
	if(volume >= 2)
		// Splash fractions from spray particles are small (a 40u particle
		// lands ~8u per step), so the gate is low and strength scales up.
		// Wetting is deliberately allowed in hot rooms - water pooling is
		// SCP-457 counterplay, flash-boil flavor is kept above T100C only.
		var/duration = min(30 SECONDS, volume * 3 SECONDS)
		if(volume >= 6)
			add_wet_floor(T, 2, duration, 15 SECONDS)
		else
			add_wet_floor(T, 1, duration, 10 SECONDS)

	// Wet floors are anti-fire terrain: 457's flames cannot spread onto or
	// be laid on wet tiles (CanSpreadToTurf rejects them). His own chamber
	// getting hosed denies him his trail -- suppression terrain control.
	if(istype(T) && T.wet)
		for(var/obj/effect/scp457_fire/FL in T)
			var/lifetime_left = (FL.creation_time + FL.fire_duration) - world.time
			if(lifetime_left <= volume * 4)
				FL.visible_message(SPAN_DANGER("[FL] gutters and dies with a hiss!"))
				playsound(FL, 'sounds/effects/extinguish.ogg', 50, 1, -6)
				if(FL.owner)
					FL.owner.ConsumeHeat(volume * 0.25)
				qdel(FL)
			else
				FL.fire_duration -= volume * 4
				FL.visible_message(SPAN_WARNING("Water hisses against [FL], weakening it!"))
				playsound(FL, 'sounds/effects/extinguish.ogg', 50, 1, -6)
				if(FL.owner)
					FL.owner.ConsumeHeat(volume * 0.15)

/// Applies a wet_floor component to a turf, reusing an existing one.
/proc/add_wet_floor(turf/simulated/T, strength, duration_minimum, duration_add)
	var/datum/component/wet_floor/WF = T.GetComponent(/datum/component/wet_floor)
	if(WF)
		WF.add_wet(strength, duration_minimum, duration_add)
	else
		T.AddComponent(/datum/component/wet_floor, strength, duration_minimum, duration_add)

/datum/reagent/water/touch_obj(obj/O)
	if(istype(O, /obj/item/reagent_containers/food/snacks/monkeycube))
		var/obj/item/reagent_containers/food/snacks/monkeycube/cube = O
		if(!cube.wrapped)
			cube.Expand()
	if(istype(O, /obj/effect/turf_fire))
		var/obj/effect/turf_fire/TF = O
		TF.AddPower(-volume)
		if(TF.fire_power <= 0)
			qdel(TF)
	// Living flames (SCP-457): water cuts their remaining lifetime.
	// Small/basic flames are quenched outright by a solid spray; bigger
	// fire tiers take several extinguisher hits (each unit of water
	// shaves 2 seconds off the remaining burn time).
	if(istype(O, /obj/effect/scp457_fire))
		var/obj/effect/scp457_fire/FL = O
		var/turf/simulated/T = get_turf(FL)
		if(istype(T) && T.wet)
			volume *= 2 // already-wet ground: double quenching power
		var/lifetime_left = (FL.creation_time + FL.fire_duration) - world.time
		if(lifetime_left <= volume * 2)
			FL.visible_message(SPAN_DANGER("[FL] gutters and dies with a hiss!"))
			playsound(FL, 'sounds/effects/extinguish.ogg', 50, 1, -6)
			// Quenching his flames cools HIM -- his fires are his heat reserve.
			if(FL.owner)
				FL.owner.ConsumeHeat(volume * 0.25)
			qdel(FL)
		else
			FL.fire_duration -= volume * 2
			FL.visible_message(SPAN_WARNING("Water hisses against [FL], weakening it!"))
			playsound(FL, 'sounds/effects/extinguish.ogg', 50, 1, -6)
			if(FL.owner)
				FL.owner.ConsumeHeat(volume * 0.1)
		remove_self(volume)
		return

/datum/reagent/water/touch_mob(mob/living/L, amount)
	var/mob/living/carbon/human/H = L
	if(istype(H))
		var/obj/item/clothing/mask/smokable/S = H.wear_mask
		if (istype(S) && S.lit)
			var/obj/item/clothing/C = H.head
			if (!istype(C) || !(C.body_parts_covered & FACE))
				S.extinguish()

	if(istype(L, /mob/living/simple_animal/hostile/scp457))
		L.adjustBruteLoss(amount * 4)
		// Water saps the entity's heat directly -- sustained extinguisher
		// use douses the flames (suppression counterplay). 1 heat per
		// unit: a direct 120-unit extinguisher blast costs him his whole
		// 120 max heat, so a couple of good sprays strip him down through
		// the fire tiers and start guttering his health.
		var/mob/living/simple_animal/hostile/scp457/S = L
		S.ConsumeHeat(amount * 1)
		L.visible_message(SPAN_DANGER("The [L]'s flame sizzles violently under the water!"), SPAN_DANGER("The water is agony - your flames are being torn away!"))
		remove_self(amount)
		return

	if(istype(L))
		var/needed = L.fire_stacks * 10
		if(amount > needed)
			L.fire_stacks = 0
			L.ExtinguishMob()
			remove_self(needed)
		else
			L.adjust_fire_stacks(-(amount / 10))
			remove_self(amount)

/datum/reagent/water/affect_touch(mob/living/carbon/M, alien, removed)
	if(!istype(M, /mob/living/carbon/slime) && alien != IS_SLIME)
		return
	M.adjustToxLoss(10 * removed)	// Babies have 150 health, adults have 200; So, 15 units and 20
	var/mob/living/carbon/slime/S = M
	if(!S.client && istype(S))
		if(S.Target) // Like cats
			S.Target = null
		if(S.Victim)
			S.Feedstop()
	if(M.chem_doses[type] == removed)
		M.visible_message(SPAN_WARNING("[S]'s flesh sizzles where the water touches it!"), SPAN_DANGER("Your flesh burns in the water!"))
		M.set_confusion_if_lower(2 SECONDS)

/datum/reagent/water/boiling
	name = "Boiling water"
	chilling_products = list(/datum/reagent/water)
	chilling_prod_english = "<span codexlink='water (chemical)'>water</span>"
	chilling_point =   99 CELSIUS
	chilling_message = "stops boiling."
	heating_products =  list(null)
	heating_point =    null

// Ice is a drink for some reason.
/datum/reagent/drink/ice
	name = "Ice"
	description = "Frozen water, your dentist wouldn't like you chewing this."
	taste_description = "ice"
	taste_mult = 1.5
	reagent_state = SOLID
	color = "#619494"
	adj_temp = -5
	hydration = 10

	glass_name = "ice"
	glass_desc = "Generally, you're supposed to put something else in there too..."
	glass_icon = DRINK_ICON_NOISY

	heating_message = null
	heating_products = list(/datum/reagent/water)
	heating_prod_english = "<span codexlink='water (chemical)'>water</span>"
	heating_point = 299 // This is about 26C, higher than the actual melting point of ice but allows drinks to be made properly without weird workarounds.

// Fuel.
/datum/reagent/fuel
	name = "Welding fuel"
	description = "A stable hydrazine-based compound whose exact manufacturing specifications are a closely-guarded secret. One of the most common fuels in human space. Extremely flammable."
	taste_description = "gross metal"
	reagent_state = LIQUID
	color = "#660000"
	touch_met = 5

	glass_name = "welder fuel"
	glass_desc = "Unless you are an industrial tool, this is probably not safe for consumption."
	value = 6.8
	accelerant_quality = 10

/datum/reagent/fuel/touch_turf(turf/T)
	new /obj/effect/decal/cleanable/liquid_fuel(T, volume)
	remove_self(volume)
	return

/datum/reagent/fuel/affect_blood(mob/living/carbon/M, alien, removed)
	M.adjustToxLoss(2 * removed)

/datum/reagent/fuel/touch_mob(mob/living/L, amount)
	if(istype(L))
		L.adjust_fire_stacks(amount / 10) // Splashing people with welding fuel to make them easy to ignite!

/datum/reagent/fuel/ex_act(obj/item/reagent_containers/holder, severity)
	if(volume <= 50)
		return
	var/turf/T = get_turf(holder)
	/* Commented out due to extreme lethality of fires. Will decide what to do with this code later depending on fate of atmos. ~Tsurupeta
	var/datum/gas_mixture/products = new(_temperature = 5 * PHORON_FLASHPOINT)
	var/gas_moles = 3 * volume
	products.adjust_multi(GAS_NO, 0.1 * gas_moles, GAS_NO2, 0.1 * gas_moles, GAS_NITROGEN, 0.6 * gas_moles, GAS_HYDROGEN, 0.02 * gas_moles)
	T.assume_air(products) */
	if(volume > 500)
		explosion(T,1,2,4)
	else if(volume > 100)
		explosion(T,0,1,3)
	else if(volume > 50)
		explosion(T,-1,1,2)
	remove_self(volume)

/datum/reagent/coagulated_blood
	name = "Coagulated Blood"
	color = "#aa0000"
	taste_description = "chewy iron"
	taste_mult = 1.5
	description = "When exposed to unsuitable conditions, such as the floor or an oven, blood becomes coagulated and useless for transfusions. It's great for making blood pudding, though."
	glass_name = "tomato salsa"
	glass_desc = "Are you sure this is tomato salsa?"
