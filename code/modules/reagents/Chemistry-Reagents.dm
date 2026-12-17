/datum/reagent
	var/name = "Reagent"
	var/description = "A non-descript chemical."
	var/taste_description = "old rotten bandaids"
	var/taste_mult = 1 //how this taste compares to others. Higher values means it is more noticable
	var/datum/reagents/holder = null
	var/reagent_state = SOLID
	var/list/data = null
	var/volume = 0
	var/metabolism = REM // This would be 0.2 normally
	var/ingest_met = 0
	var/touch_met = 0
	var/overdose = 0
	var/scannable = 0 // Shows up on health analyzers.
	var/color = "#000000"
	var/color_weight = 1
	var/color_foods = FALSE // If TRUE, this reagent affects the color of food items it's added to
	var/protein_amount = 0 //What *percentage* of this is made of *animal* protein (1 is 100%). Used to calculate how it affects skrell

	// If TRUE, this reagent transfers changes to its 'color' var when moving to other containers
	// Of note: Mixing two reagents of the same type with this var that have different colors
	// will cause them both to take on the color of the form being added into the holder.
	// i.e. if you add red to blue, all of the reagent turns red and vice-versa.
	var/color_transfer = FALSE

	var/alpha = 255
	var/flags = 0
	var/hidden_from_codex

	var/glass_icon = DRINK_ICON_DEFAULT
	var/glass_name = "something"
	var/glass_desc = "It's a glass of... what, exactly?"
	var/glass_icon_state
	var/glass_center_of_mass // String positioning for glasses, e.g. "x=16;y=8"
	// Condiment bottling vars (condiment.dm renderer reads these)
	var/condiment_name
	var/condiment_desc
	var/condiment_icon_state
	var/condiment_center_of_mass
	// Thermal simulation hints used by cooking machines
	var/fallback_specific_heat
	var/list/glass_special = null // null equivalent to list()

	// GAS DATA, generic values copied from base XGM datum type.
	var/gas_specific_heat = 20
	var/gas_molar_mass =    0.032
	var/gas_overlay_limit = 0.7
	var/gas_flags =         0
	var/gas_burn_product
	var/gas_overlay = "generic"
	// END GAS DATA

	// Matter state data.
	var/chilling_point
	var/chilling_message = "crackles and freezes!"
	var/chilling_sound = 'sounds/effects/bubbles.ogg'
	var/chilling_prod_english	// used for codex
	var/list/chilling_products

	var/list/heating_products
	var/heating_prod_english	// used for codex
	var/heating_point
	var/heating_message = "begins to boil!"
	var/heating_sound = 'sounds/effects/bubbles.ogg'

	var/temperature_multiplier = 1
	var/value = 1

	var/scent //refer to _scent.dm
	var/scent_intensity = /decl/scent_intensity/normal
	var/scent_descriptor = SCENT_DESC_SMELL
	var/scent_range = 1

	var/should_admin_log = FALSE

	/// Assoc list with key type of addiction this reagent feeds, and value amount of addiction points added per unit of reagent metabolzied (which means * removed every life())
	var/list/addiction_types = null

	//Fire, hellfire
	var/accelerant_quality = 0
	var/fire_colour = null //In case this reagent would burn a cool different colour

	var/threshold_volume = null
	var/threshold = null
	var/initial_metabolized = FALSE

/datum/reagent/New(datum/reagents/holder)
	if(!istype(holder))
		CRASH("Invalid reagents holder: [log_info_line(holder)]")
	src.holder = holder
	..()

/datum/reagent/proc/remove_self(amount) // Shortcut
	if(QDELETED(src)) // In case we remove multiple times without being careful.
		return
	holder.remove_reagent(type, amount)

/datum/reagent/proc/on_leaving_metabolism(mob/parent, metabolism_class)
	return

/datum/reagent/proc/on_add()
	return

/datum/reagent/proc/on_remove()
	return

/datum/reagent/proc/initial_metabolize(mob/living/carbon/M)
	return

/datum/reagent/proc/check_threshold()
	if(threshold == THRESHOLD_UNDER && volume >= (threshold_volume || metabolism))
		cross_threshold_over()
	else if(threshold == THRESHOLD_OVER && volume < (threshold_volume || metabolism))
		cross_threshold_under()

/datum/reagent/proc/cross_threshold_over()
	threshold = THRESHOLD_OVER

/datum/reagent/proc/cross_threshold_under()
	threshold = THRESHOLD_UNDER

/datum/reagent/proc/on_copy(datum/reagent/new_reagent)
	return

/datum/reagent/proc/on_transfer(datum/reagents/source, datum/reagents/target, trans_amt)
	return

// This doesn't apply to skin contact - this is for, e.g. extinguishers and sprays. The difference is that reagent is not directly on the mob's skin - it might just be on their clothing.
/datum/reagent/proc/touch_mob(mob/M, amount)
	return

/datum/reagent/proc/touch_obj(obj/O, amount) // Acid melting, cleaner cleaning, etc
	return

/datum/reagent/proc/touch_turf(turf/T, amount) // Cleaner cleaning, lube lubbing, etc, all go here
	return

/datum/reagent/proc/on_mob_life(mob/living/carbon/M, alien, location) // Currently, on_mob_life is called on carbons. Any interaction with non-carbon mobs (lube) will need to be done in touch_mob.
	if(QDELETED(src))
		return // Something else removed us.
	if(!istype(M))
		return
	if(!(flags & AFFECTS_DEAD) && M.stat == DEAD && (world.time - M.timeofdeath > 150))
		return
	if(!initial_metabolized)
		initial_metabolized = TRUE
		initial_metabolize(M)
	if(QDELETED(src))
		return
	if(overdose_percentage() > 1)
		overdose(M, alien)

	//determine the metabolism rate
	var/removed = metabolism
	if(ingest_met && (location == CHEM_INGEST))
		removed = ingest_met
	if(touch_met && (location == CHEM_TOUCH))
		removed = touch_met
	removed = M.get_adjusted_metabolism(removed)

	for(var/addiction in addiction_types)
		M.AddAddictionPoints(addiction, addiction_types[addiction] * removed)

	//adjust effective amounts - removed, dose, and max_dose - for mob size
	var/effective = removed
	if(!(flags & IGNORE_MOB_SIZE) && location != CHEM_TOUCH)
		effective *= (MOB_MEDIUM/M.mob_size)

	effective = min(effective, volume)	// can't metabolize more than what's actually there
	M.chem_doses[type] = M.chem_doses[type] + effective
	if(effective >= (metabolism * 0.1) || effective >= 0.1) // If there's too little chemical, don't affect the mob, just remove it
		switch(location)
			if(CHEM_BLOOD)
				affect_blood(M, alien, effective)
			if(CHEM_INGEST)
				affect_ingest(M, alien, effective)
			if(CHEM_TOUCH)
				affect_touch(M, alien, effective)

	if(volume)
		remove_self(removed)

/datum/reagent/proc/affect_blood(mob/living/carbon/M, alien, removed)
	return

/datum/reagent/proc/affect_ingest(mob/living/carbon/M, alien, removed)
	if (alien == IS_SKRELL && protein_amount > 0)
		var/datum/species/skrell/S = M.species
		S.handle_protein(M, src)
	affect_blood(M, alien, removed * 0.5)
	return

/datum/reagent/proc/affect_touch(mob/living/carbon/M, alien, removed)
	return

/datum/reagent/proc/overdose(mob/living/carbon/M, alien) // Overdose effect. Doesn't happen instantly.
	M.add_chemical_effect(CE_TOXIN, 1)
	M.adjustToxLoss(REM)
	return

/datum/reagent/proc/initialize_data(newdata) // Called when the reagent is created.
	if(!isnull(newdata))
		data = newdata
	return

/datum/reagent/proc/mix_data(newdata, newamount) // You have a reagent with data, and new reagent with its own data get added, how do you deal with that?
	return

/datum/reagent/proc/get_data() // Just in case you have a reagent that handles data differently.
	if(data && istype(data, /list))
		return data.Copy()
	else if(data)
		return data
	return null

// Purity of this reagent (0..1). Reactions run off their ideal temperature store a
// "purity" value in data; reagents can scale their potency by it. Defaults to 1.
/datum/reagent/proc/get_purity()
	if(islist(data) && !isnull(data["purity"]))
		return clamp(data["purity"], 0, 1)
	return 1

/datum/reagent/Destroy() // This should only be called by the holder, so it's already handled clearing its references
	holder = null
	. = ..()

/datum/reagent/proc/ex_act(obj/item/reagent_containers/holder, severity)
	return

/// Returns a percentage based on how close we are to overdosing. 0 means overdosing is impossible, 1 means you're exactly at the overdose limit, 2 means you're twice the overdose limit, and so on.
/datum/reagent/proc/overdose_percentage()
	if(isnull(overdose) || overdose == 0)
		return 0

	if(holder && istype(holder, /datum/reagents/metabolism))
		var/datum/reagents/metabolism/m_holder = holder
		if(m_holder.metabolism_class == CHEM_TOUCH)
			return 0

		var/adjusted_overdose = overdose * (flags & IGNORE_MOB_SIZE ? 1 : MOB_MEDIUM / m_holder.parent.mob_size)
		return (volume / adjusted_overdose)

/* DEPRECATED - TODO: REMOVE EVERYWHERE */

/datum/reagent/proc/custom_temperature_effects(temperature)
