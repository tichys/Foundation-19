/datum/disease
	//Flags
	var/visibility_flags = 0
	var/disease_flags = CURABLE|CAN_CARRY|CAN_RESIST
	var/spread_flags = DISEASE_SPREAD_AIRBORNE | DISEASE_SPREAD_CONTACT_FLUIDS | DISEASE_SPREAD_CONTACT_SKIN
	var/pathogen_class = PATHOGEN_VIRAL
	var/mutable = TRUE

	//Fluff
	var/form = "Virus"
	var/name = "No disease"
	var/desc = ""
	var/agent = "some microbes"
	var/spread_text = ""
	var/cure_text = ""

	//Stages
	var/stage = 1
	var/max_stages = 0
	var/stage_prob = 4

	//Other
	/// Typepaths of viable mobs
	var/list/viable_mobtypes = list()
	var/mob/living/carbon/affected_mob = null
	/// List of cures if the disease has the CURABLE flag, these are reagent ids
	var/list/cures = list()
	var/infectivity = 65
	var/cure_chance = 8
	/// If our host is only a carrier
	var/carrier = FALSE
	/// Does it skip species virus immunity check? Some things may be diseases and not viruses
	var/bypasses_immunity = FALSE
	var/permeability_mod = 1
	var/severity = DISEASE_SEVERITY_NONTHREAT
	var/list/required_organs = list()
	var/needs_all_cures = TRUE
	var/list/strain_data = list() //dna_spread special bullshit
	var/process_dead = FALSE //if this ticks while the host is dead
	var/copy_type = null //if this is null, copies will use the type of the instance being copied

	var/viral_load = 0
	var/max_viral_load = DISEASE_DEFAULT_MAX_LOAD
	var/infectious_threshold = DISEASE_DEFAULT_INFECTIOUS_THRESHOLD
	var/replication_rate = 0
	var/clearance_rate = 0
	var/immune_response = 0
	var/immune_ramp_time = 120
	var/phase = DISEASE_PHASE_INCUBATION
	var/infection_age = 0
	var/incubation_period = 180
	var/prodromal_period = 90
	var/illness_duration = 720
	var/convalescence_period = 180
	var/convalescence_started = 0
	var/shedding_rate = 0
	var/infectious_dose = 10
	var/airborne_range = 2
	var/naturally_clears = TRUE
	var/last_load_update = 0
	var/next_spread = 0
	var/list/contact_cooldowns
	var/drug_resistance = 0
	var/treatment_exposure = 0

/datum/disease/Destroy()
	. = ..()
	if(affected_mob)
		RemoveDisease()
	SSdisease.active_diseases.Remove(src)

//add this disease if the host does not already have too many
/datum/disease/proc/TryInfect(mob/living/target, make_copy = TRUE)
	Infect(target, make_copy)
	return TRUE

//add the disease with no checks
/datum/disease/proc/Infect(mob/living/target, make_copy = TRUE)
	var/datum/disease/D = make_copy ? Copy() : src
	LAZYADD(target.diseases, D)
	D.affected_mob = target
	SSdisease.active_diseases += D //Add it to the active diseases list, now that it's actually in a mob and being processed.

	D.last_load_update = world.time
	D.infection_age = 0
	D.immune_response = 0
	D.phase = DISEASE_PHASE_INCUBATION
	D.convalescence_started = 0
	D.viral_load = D.agent_replicates() ? D.infectious_threshold * 0.1 : D.max_viral_load
	D.contact_cooldowns = null
	D.next_spread = 0

	D.AfterAdd()

	BITSET(target.hud_updateflag, LIFE_HUD)
	BITSET(target.hud_updateflag, STATUS_HUD)

	//log_virus("[key_name(target)] was infected by virus: [src.AdminDetails()] at [loc_name(get_turf(target))]")

//Return a string for admin logging uses, should describe the disease in detail
/datum/disease/proc/AdminDetails()
	return "[src.name] : [src.type]"

/datum/disease/proc/StageAct()
	if(!UpdateProgress())
		return FALSE
	return ShouldShowSymptoms()

/datum/disease/proc/UpdateStage(new_stage)
	new_stage = clamp(new_stage, 1, max(1, max_stages))
	if(new_stage == stage)
		return
	stage = new_stage

/datum/disease/proc/HasCure()
	if(!(disease_flags & CURABLE))
		return FALSE

	. = cures.len
	for(var/C_id in cures)
		if(!(C_id in affected_mob.chem_doses))
			.--
	if(!. || (needs_all_cures && . < cures.len))
		return FALSE

/datum/disease/proc/AntiViralEffect()
	return affected_mob.has_chem_effect(CE_ANTIVIRAL, round(50 / cure_chance))

/datum/disease/proc/IsUnderTreatment()
	var/drug = cure_chem_effect()
	if(!drug)
		return FALSE
	if(drug == CE_ANTIVIRAL)
		return AntiViralEffect()
	return affected_mob.has_chem_effect(drug, 1)

/datum/disease/proc/adjust_severity(step)
	var/static/list/severity_order = list(DISEASE_SEVERITY_POSITIVE, DISEASE_SEVERITY_NONTHREAT, DISEASE_SEVERITY_MINOR, DISEASE_SEVERITY_MEDIUM, DISEASE_SEVERITY_HARMFUL, DISEASE_SEVERITY_DANGEROUS, DISEASE_SEVERITY_BIOHAZARD)
	var/index = severity_order.Find(severity)
	if(!index)
		index = 2
	index = clamp(index + step, 1, severity_order.len)
	severity = severity_order[index]

/datum/disease/proc/CultureEvolve(level_min = 1, level_max = 2)
	if(!mutable)
		return
	var/tier = clamp(level_max, 1, 8)
	replication_rate = max(replication_rate, get_replication_rate())
	replication_rate = min(replication_rate * (1 + 0.12 * tier), max_viral_load / 40)
	shedding_rate = min(get_shedding_rate() * (1 + 0.12 * tier), 150)
	if(tier >= 4 && airborne_range < 3)
		airborne_range = min(airborne_range + 1, 3)
	incubation_period = max(30, incubation_period * 0.92)
	if(tier >= 5)
		adjust_severity(1)

/datum/disease/proc/CultureDevolve(level_min = 1, level_max = 2)
	if(!mutable)
		return
	var/tier = clamp(level_max, 1, 8)
	replication_rate = max(replication_rate, get_replication_rate())
	replication_rate = max(replication_rate * 0.9, max_viral_load / 1000)
	shedding_rate = max(get_shedding_rate() * 0.9, 1)
	incubation_period = min(incubation_period * 1.1, 3600)
	if(tier >= 3)
		adjust_severity(-1)

/datum/disease/proc/CultureAttenuate()
	if(!mutable)
		return
	replication_rate = max(replication_rate, get_replication_rate())
	replication_rate = max(replication_rate * 0.25, max_viral_load / 1000)
	shedding_rate = max(get_shedding_rate() * 0.25, 0.5)
	adjust_severity(-2)

/datum/disease/proc/agent_replicates()
	return TRUE

/datum/disease/proc/immune_susceptible()
	return !bypasses_immunity

/datum/disease/proc/cure_chem_effect()
	return CE_ANTIVIRAL

/datum/disease/proc/produces_toxin()
	return FALSE

/datum/disease/proc/needs_immunosuppression()
	return FALSE

/datum/disease/proc/fatal_irreversible()
	return FALSE

/datum/disease/proc/decontamination_resistance()
	return 0

/datum/disease/proc/ApplyPathogenEffects(dt)
	return

/datum/disease/proc/ApplySystemicResponse(dt)
	if(!immune_susceptible())
		return
	if(phase != DISEASE_PHASE_PRODROMAL && phase != DISEASE_PHASE_ILLNESS)
		return
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return
	var/intensity = immune_response * get_load_fraction()
	if(intensity <= 0.3)
		return
	H.adjust_nutrition(-0.2 * intensity * dt)
	if(prob(2))
		to_chat(H, SPAN_WARNING(pick("You feel feverish and achy.", "A deep fatigue settles over you.", "Your muscles ache.", "You feel chilled and shaky.")))

/datum/disease/proc/get_symptomatic_host()
	if(phase != DISEASE_PHASE_PRODROMAL && phase != DISEASE_PHASE_ILLNESS)
		return null
	var/mob/living/carbon/human/H = affected_mob
	if(!istype(H) || H.stat == DEAD)
		return null
	return H

/datum/disease/proc/syndrome_fever(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H || !H.species)
		return
	H.bodytemperature = min(H.bodytemperature + 1.5 * power * fraction * dt, H.species.heat_level_2)
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("You feel feverish.", "You feel hot and clammy.", "A chill runs through you.")))

/datum/disease/proc/syndrome_respiratory(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	H.adjustOxyLoss(0.1 * power * fraction * dt)
	if(prob(4))
		H.emote(pick("cough", "gasp"))
		to_chat(H, SPAN_WARNING(pick("Your chest feels tight.", "It hurts to breathe.", "You cough up something foul.")))

/datum/disease/proc/syndrome_enteric(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	H.adjust_hydration(-2 * power * fraction * dt)
	H.adjust_nutrition(-1 * power * fraction * dt)
	if(prob(4 * power * fraction))
		H.defecate(power)
	if(prob(4))
		to_chat(H, SPAN_WARNING(pick("Your stomach cramps.", "You feel nauseated.", "Your guts churn.", "You feel a sudden, urgent need for a toilet.")))

/datum/disease/proc/syndrome_neurological(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	H.adjustBrainLoss(0.05 * power * fraction * dt)
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("Your head pounds.", "You feel disoriented.", "Your vision swims.")))

/datum/disease/proc/syndrome_hemorrhagic(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	H.adjustBruteLoss(0.05 * power * fraction * dt)
	if(prob(2))
		H.drip(rand(1, 3))
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("You bruise easily.", "Blood drips from your nose.", "You feel faint.")))

/datum/disease/proc/syndrome_toxin(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	H.adjustToxLoss(0.08 * power * fraction * dt)

/datum/disease/proc/syndrome_dermatologic(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	if(prob(2))
		H.adjustBruteLoss(0.5 * power)
	if(prob(3))
		to_chat(H, SPAN_WARNING(pick("Your skin itches.", "A rash spreads across your skin.", "Your skin feels raw.")))

/datum/disease/proc/syndrome_musculoskeletal(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	H.adjustBruteLoss(0.05 * power * fraction * dt)
	if(prob(2))
		H.custom_pain(pick("Your muscles ache.", "Your joints throb.", "A deep ache settles into your bones."), 10)

/datum/disease/proc/syndrome_paralysis(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H || phase != DISEASE_PHASE_ILLNESS)
		return
	if(prob(0.5 * power * fraction))
		H.Paralyse(rand(2, 5))

/datum/disease/proc/syndrome_blindness(mob/living/carbon/human/H, dt, fraction, power = 1)
	if(!H)
		return
	if(prob(1 * power * fraction))
		H.adjust_temp_blindness(rand(3, 8))
		to_chat(H, SPAN_WARNING("Your vision fades."))

/datum/disease/proc/UpdateProgress()
	var/now = world.time
	var/dt = 0
	if(last_load_update)
		dt = (now - last_load_update) / 10
	last_load_update = now
	if(dt <= 0)
		return TRUE

	infection_age += dt
	UpdateImmuneResponse(dt)
	UpdateDrugResistance(dt)
	UpdateViralLoad(dt)
	ApplyPathogenEffects(dt)
	ApplySystemicResponse(dt)
	if(viral_load <= 1 && (HasCure() || IsUnderTreatment()))
		Cure()
		return FALSE
	if(!UpdatePhase())
		return FALSE
	if(QDELETED(src))
		return FALSE
	UpdateStageFromLoad()
	return TRUE

/datum/disease/proc/UpdateDrugResistance(dt)
	if(drug_resistance >= 0.85)
		return
	if(!IsUnderTreatment())
		treatment_exposure = max(0, treatment_exposure - dt)
		return
	treatment_exposure += dt
	if(treatment_exposure >= 30 && prob(dt * 0.25))
		drug_resistance = min(drug_resistance + 0.02, 0.85)

/datum/disease/proc/UpdateImmuneResponse(dt)
	if(!immune_susceptible())
		immune_response = min(immune_response + dt / max(1, immune_ramp_time * 4), 0.1)
		return
	immune_response = min(immune_response + dt / max(1, immune_ramp_time), 1)

/datum/disease/proc/UpdateViralLoad(dt)
	var/clearing = get_clearance_rate() * get_host_immunity() * immune_response
	if(phase == DISEASE_PHASE_CONVALESCENCE || phase == DISEASE_PHASE_RECOVERED)
		clearing = max_viral_load / max(1, get_convalescence_period())
		viral_load = max(0, viral_load - clearing * dt)
		return
	var/growth = 0
	if(agent_replicates())
		growth = get_replication_rate() * (1 - 0.2 * immune_response) * max(0, 1 - viral_load / max(1, max_viral_load))
		if(needs_immunosuppression())
			growth *= clamp(1.5 - get_host_immunity(), 0.3, 1.5)
	if(HasCure())
		clearing += max_viral_load / 10
	else
		var/drug = cure_chem_effect()
		if(drug)
			if(drug == CE_ANTIVIRAL)
				if(AntiViralEffect())
					clearing += (max_viral_load / 120) * (1 - drug_resistance)
			else if(affected_mob.has_chem_effect(drug, 1))
				clearing += (max_viral_load / 120) * (1 - drug_resistance)
	viral_load = clamp(viral_load + (growth - clearing) * dt, 0, max_viral_load)

/datum/disease/proc/UpdatePhase()
	var/incubation = get_incubation_period()
	var/prodromal = get_prodromal_period()
	var/illness = get_illness_duration()
	var/convalescence = get_convalescence_period()

	if(phase == DISEASE_PHASE_INCUBATION && infection_age >= incubation)
		phase = DISEASE_PHASE_PRODROMAL
	if(phase == DISEASE_PHASE_PRODROMAL && infection_age >= incubation + prodromal)
		phase = DISEASE_PHASE_ILLNESS
	if(phase == DISEASE_PHASE_ILLNESS && naturally_clears)
		if(infection_age >= incubation + prodromal + illness)
			phase = DISEASE_PHASE_CONVALESCENCE
			convalescence_started = infection_age
		else if(immune_response >= 0.6 && viral_load <= infectious_threshold * 0.1)
			phase = DISEASE_PHASE_CONVALESCENCE
			convalescence_started = infection_age
	if(phase == DISEASE_PHASE_CONVALESCENCE && infection_age - convalescence_started >= convalescence)
		phase = DISEASE_PHASE_RECOVERED
		Cure()
		return FALSE
	return TRUE

/datum/disease/proc/UpdateStageFromLoad()
	var/new_stage = 1
	switch(phase)
		if(DISEASE_PHASE_INCUBATION)
			new_stage = 1
		if(DISEASE_PHASE_PRODROMAL)
			new_stage = 2
		if(DISEASE_PHASE_ILLNESS)
			if(max_stages <= 2)
				new_stage = max(1, max_stages)
			else
				var/fraction = clamp(viral_load / max(1, max_viral_load), 0, 1)
				new_stage = clamp(2 + ceil(fraction * (max_stages - 2)), 3, max_stages)
		else
			new_stage = 1
	UpdateStage(new_stage)

/datum/disease/proc/ShouldShowSymptoms()
	if(carrier)
		return FALSE
	return phase == DISEASE_PHASE_PRODROMAL || phase == DISEASE_PHASE_ILLNESS

/datum/disease/proc/get_host_immunity()
	var/mob/living/carbon/C = affected_mob
	if(!istype(C))
		return 1
	return clamp(C.immunity / max(1, C.immunity_norm), 0, 1.5)

/datum/disease/proc/get_replication_rate()
	if(replication_rate > 0)
		return replication_rate
	return max_viral_load / max(60, get_incubation_period() + get_prodromal_period()) * 2

/datum/disease/proc/get_clearance_rate()
	if(clearance_rate > 0)
		return clearance_rate
	return max_viral_load / max(120, get_illness_duration())

/datum/disease/proc/get_shedding_rate()
	if(shedding_rate > 0)
		return shedding_rate
	return 15

/datum/disease/proc/get_incubation_period()
	return incubation_period * DISEASE_TIMESCALE

/datum/disease/proc/get_prodromal_period()
	return prodromal_period * DISEASE_TIMESCALE

/datum/disease/proc/get_illness_duration()
	return illness_duration * DISEASE_TIMESCALE

/datum/disease/proc/get_convalescence_period()
	return convalescence_period * DISEASE_TIMESCALE

/datum/disease/proc/get_load_fraction()
	return clamp(viral_load / max(1, max_viral_load), 0, 1)

/datum/disease/proc/get_phase_name()
	switch(phase)
		if(DISEASE_PHASE_INCUBATION)
			return "Incubation"
		if(DISEASE_PHASE_PRODROMAL)
			return "Prodromal"
		if(DISEASE_PHASE_ILLNESS)
			return "Illness"
		if(DISEASE_PHASE_CONVALESCENCE)
			return "Convalescence"
		if(DISEASE_PHASE_RECOVERED)
			return "Recovered"
	return "Unknown"

/datum/disease/proc/get_treatment_text()
	switch(cure_chem_effect())
		if(CE_ANTIVIRAL)
			return "antivirals"
		if(CE_ANTIBIOTIC)
			return "antibiotics"
		if(CE_ANTIFUNGAL)
			return "antifungals"
		if(CE_ANTIPROTOZOAL)
			return "antiprotozoals"
		if(CE_ANTIPARASITE)
			return "anthelmintics"
	return "none known"

/datum/disease/proc/get_infectious()
	if(viral_load < infectious_threshold)
		return 0
	return clamp(viral_load / max(1, max_viral_load), 0, 1)

/datum/disease/proc/get_shed_dose()
	return get_shedding_rate() * get_infectious()

/datum/disease/proc/GetAirbornePPE(mob/living/C)
	if(!istype(C, /mob/living/carbon/human))
		return 1
	var/mob/living/carbon/human/H = C
	var/factor = 1
	if(H.wear_mask)
		if(H.wear_mask.item_flags & ITEM_FLAG_AIRTIGHT)
			factor *= 0.05
		else if(H.wear_mask.body_parts_covered & FACE)
			factor *= 0.4
	if(H.head && (H.head.item_flags & ITEM_FLAG_AIRTIGHT))
		factor *= 0.1
	return factor

/datum/disease/proc/TryContract(mob/living/target, dose = 0, ppe_factor = 1, make_copy = TRUE)
	if(ppe_factor <= 0 || !target)
		return FALSE
	if(!target.CanContractDisease(src))
		return FALSE
	var/chance = clamp((dose / max(1, infectious_dose)) * 100 * ppe_factor, 0, 100)
	if(!prob(chance))
		return FALSE
	var/datum/disease/D = make_copy ? Copy() : src
	D.Infect(target, FALSE)
	return TRUE

//Airborne spreading
/datum/disease/proc/Spread(force_range = 0)
	if(!affected_mob)
		return
	if(world.time < next_spread)
		return
	if(!(spread_flags & DISEASE_SPREAD_AIRBORNE) && !force_range)
		return
	var/dose = get_shed_dose()
	if(dose <= 0)
		return
	next_spread = world.time + (2 SECONDS)
	if(!affected_mob.CanSpreadAirborneDisease())
		return
	var/range = force_range ? force_range : airborne_range
	var/turf/T = get_turf(affected_mob)
	if(!T)
		return
	for(var/mob/living/carbon/C in view(range, affected_mob))
		if(C == affected_mob)
			continue
		var/ref = "\ref[C]"
		if(contact_cooldowns && contact_cooldowns[ref] > world.time)
			continue
		if(!DiseaseAirSpreadWalk(T, get_turf(C)))
			continue
		var/distance = max(0, get_dist(affected_mob, C))
		var/distance_factor = clamp(1 - 0.15 * distance, 0.4, 1)
		if(TryContract(C, dose * distance_factor, GetAirbornePPE(C)))
			if(!contact_cooldowns)
				contact_cooldowns = list()
			contact_cooldowns[ref] = world.time + (10 SECONDS)
	if(get_load_fraction() >= 0.3 && prob(10))
		contaminate_turf(T, src, get_shed_dose() * 0.5)

/proc/DiseaseAirSpreadWalk(turf/start, turf/end)
	if(!start || !end)
		return FALSE

	for(var/turf/T in getline(start, end)) // Should probably be replaced with something else
		if(T.density)
			return FALSE
		// Shitty check for fulltile windows
		for(var/obj/structure/window/W in T)
			if(W.is_fulltile())
				return FALSE
	return TRUE

/datum/disease/proc/Cure(add_resistance = TRUE)
	if(affected_mob)
		if(add_resistance && (disease_flags & CAN_RESIST))
			affected_mob.disease_resistances |= GetDiseaseID()
	qdel(src)

/datum/disease/proc/IsSame(datum/disease/D)
	if(istype(D, type))
		return TRUE
	return FALSE

/datum/disease/proc/Copy()
	//note that stage is not copied over - the copy starts over at stage 1
	var/static/list/copy_vars = list("name", "visibility_flags", "disease_flags", "spread_flags", "form",
									"desc", "agent", "spread_text", "cure_text", "max_stages", "stage_prob",
									"viable_mobtypes", "cures", "infectivity", "cure_chance",
									"bypasses_immunity", "permeability_mod", "severity", "required_organs",
									"needs_all_cures", "strain_data","process_dead", "viral_load",
									"replication_rate", "clearance_rate", "shedding_rate", "airborne_range",
									"incubation_period", "prodromal_period", "illness_duration", "convalescence_period", "drug_resistance")

	var/datum/disease/D = copy_type ? new copy_type() : new type()
	for(var/V in copy_vars)
		var/val = vars[V]
		if(islist(val))
			var/list/L = val
			val = L.Copy()
		D.vars[V] = val
	return D

/datum/disease/proc/AfterAdd()
	return

/datum/disease/proc/GetDiseaseID()
	return "[type]"

/datum/disease/proc/get_display_name()
	return name

/datum/disease/proc/RemoveDisease()
	if(affected_mob?.diseases)
		affected_mob.diseases -= src	//remove the datum from the list
	BITSET(affected_mob.hud_updateflag, LIFE_HUD)
	BITSET(affected_mob.hud_updateflag, STATUS_HUD)
	affected_mob = null

/**
 * Checks the given typepath against the list of viable mobtypes.
 *
 * Returns TRUE if the mob_type path is derived from of any entry in the viable_mobtypes list.
 * Returns FALSE otherwise.
 *
 * Arguments:
 * * mob_type - Type path to check against the viable_mobtypes list.
 */
/datum/disease/proc/IsViableMobtype(mob_type)
	for(var/viable_type in viable_mobtypes)
		if(ispath(mob_type, viable_type))
			return TRUE
	return FALSE

//Use this to compare severities
/proc/GetDiseaseSeverityValue(severity)
	switch(severity)
		if(DISEASE_SEVERITY_POSITIVE)
			return 1
		if(DISEASE_SEVERITY_NONTHREAT)
			return 2
		if(DISEASE_SEVERITY_MINOR)
			return 3
		if(DISEASE_SEVERITY_MEDIUM)
			return 4
		if(DISEASE_SEVERITY_HARMFUL)
			return 5
		if(DISEASE_SEVERITY_DANGEROUS)
			return 6
		if(DISEASE_SEVERITY_BIOHAZARD)
			return 7
