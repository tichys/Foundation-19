#define DAMAGE_CORE_BRUTE   "brute"
#define DAMAGE_CORE_BURN    "burn"
#define DAMAGE_CORE_TOX     "tox"
#define DAMAGE_CORE_OXY     "oxy"
#define DAMAGE_CORE_CLONE   "clone"
#define DAMAGE_CORE_STAMINA "stamina"
#define DAMAGE_CORE_SANITY  "sanity"
#define DAMAGE_CORE_PAIN    "pain"
#define DAMAGE_CORE_RAD     "rad"

#define DAMAGE_ABSTRACT_BLADE        "blade"
#define DAMAGE_ABSTRACT_BLUNT        "blunt"
#define DAMAGE_ABSTRACT_PIERCE       "pierce"
#define DAMAGE_ABSTRACT_LASER        "laser"
#define DAMAGE_ABSTRACT_ENERGY       "energy"
#define DAMAGE_ABSTRACT_BURN         "burn"
#define DAMAGE_ABSTRACT_COLD         "cold"
#define DAMAGE_ABSTRACT_ACID         "acid"
#define DAMAGE_ABSTRACT_TOXIC        "toxic"
#define DAMAGE_ABSTRACT_RAD          "radiation"
#define DAMAGE_ABSTRACT_EXPLOSIVE    "explosive"
#define DAMAGE_ABSTRACT_COGNITOHAZARD "cognitohazard"
#define DAMAGE_ABSTRACT_MEMETIC      "memetic"
#define DAMAGE_ABSTRACT_ANOMALOUS    "anomalous"
#define DAMAGE_ABSTRACT_BIOLOGICAL   "biological"
#define DAMAGE_ABSTRACT_ELECTRICAL   "electrical"

#define DAMAGE_PENETRATION_FULL 1.0
#define DAMAGE_PENETRATION_HALF 0.5
#define DAMAGE_PENETRATION_LOW  0.25

var/list/scp_damage_type_registry

/datum/damage_type
	var/name = "unknown"
	var/desc = "Undefined damage type"
	var/list/damage_conversion = list()
	var/armor_penetration = 0
	var/can_block = TRUE
	var/hit_message = "is hit"
	var/hit_sound = null
	var/triggers_combat = TRUE

/datum/damage_type/proc/apply_damage(atom/target, amount, mob/attacker, obj/item/weapon, def_zone, blocked)
	if(!target || amount <= 0)
		return FALSE
	var/final_amount = calculate_armor(target, amount, blocked)
	if(final_amount <= 0)
		return FALSE
	return apply_core_damage(target, final_amount, attacker, def_zone)

/datum/damage_type/proc/calculate_armor(atom/target, amount, blocked)
	var/final_amount = amount
	if(blocked && !can_block)
		return final_amount
	if(blocked)
		final_amount *= (1 - blocked / 100)
	return max(0, final_amount)

/datum/damage_type/proc/apply_core_damage(atom/target, amount, mob/attacker, def_zone)
	if(!damage_conversion || !length(damage_conversion))
		return FALSE
	if(!isliving(target))
		return FALSE
	var/mob/living/L = target
	var/applied = FALSE
	for(var/core_type in damage_conversion)
		var/core_amount = amount * damage_conversion[core_type]
		if(core_amount <= 0)
			continue
		switch(core_type)
			if(DAMAGE_CORE_BRUTE)
				L.adjustBruteLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_BURN)
				L.adjustFireLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_TOX)
				L.adjustToxLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_OXY)
				L.adjustOxyLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_CLONE)
				if(iscarbon(L))
					L.adjustCloneLoss(core_amount)
					applied = TRUE
			if(DAMAGE_CORE_RAD)
				L.adjustToxLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_STAMINA)
				L.adjustHalLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_PAIN)
				L.adjustHalLoss(core_amount)
				applied = TRUE
			if(DAMAGE_CORE_SANITY)
				if(ishuman(L))
					var/mob/living/carbon/human/H = L
					H.adjust_sanity(-core_amount, "scp_damage")
					applied = TRUE
	if(applied)
		L.updatehealth()
	return applied

/datum/damage_type/proc/get_hit_message(mob/attacker, mob/target, obj/item/weapon)
	return "[target] [hit_message] by [attacker][weapon ? " with [weapon]" : ""]"

/proc/get_scp_damage_type(damage_type_name)
	if(!scp_damage_type_registry)
		scp_damage_type_registry = list()
		for(var/T in subtypesof(/datum/damage_type))
			var/datum/damage_type/DT = new T()
			if(DT.name && DT.name != "unknown")
				scp_damage_type_registry[DT.name] = DT
	return scp_damage_type_registry[damage_type_name]

/proc/apply_damage_type(atom/target, amount, damage_type_name, mob/attacker, obj/item/weapon, def_zone, blocked)
	var/datum/damage_type/DT = get_scp_damage_type(damage_type_name)
	if(!DT)
		return FALSE
	return DT.apply_damage(target, amount, attacker, weapon, def_zone, blocked)

/datum/damage_type/blade
	name = DAMAGE_ABSTRACT_BLADE
	desc = "Sharp edged trauma"
	damage_conversion = list(DAMAGE_CORE_BRUTE = 1.0)
	hit_message = "is slashed"

/datum/damage_type/blunt
	name = DAMAGE_ABSTRACT_BLUNT
	desc = "Blunt force trauma"
	damage_conversion = list(DAMAGE_CORE_BRUTE = 1.0)
	hit_message = "is bludgeoned"

/datum/damage_type/pierce
	name = DAMAGE_ABSTRACT_PIERCE
	desc = "Penetrating trauma"
	damage_conversion = list(DAMAGE_CORE_BRUTE = 1.0)
	hit_message = "is pierced"

/datum/damage_type/laser
	name = DAMAGE_ABSTRACT_LASER
	desc = "Focused light burns"
	damage_conversion = list(DAMAGE_CORE_BURN = 1.0)
	hit_message = "is lashed by coherent light"

/datum/damage_type/energy
	name = DAMAGE_ABSTRACT_ENERGY
	desc = "Directed energy"
	damage_conversion = list(DAMAGE_CORE_BURN = 0.7, DAMAGE_CORE_PAIN = 0.3)
	hit_message = "is scorched by energy"

/datum/damage_type/burn
	name = DAMAGE_ABSTRACT_BURN
	desc = "Thermal burns"
	damage_conversion = list(DAMAGE_CORE_BURN = 1.0)
	hit_message = "is burned"

/datum/damage_type/cold
	name = DAMAGE_ABSTRACT_COLD
	desc = "Cryogenic exposure"
	damage_conversion = list(DAMAGE_CORE_BURN = 0.5, DAMAGE_CORE_PAIN = 0.5)
	hit_message = "is frozen"

/datum/damage_type/acid
	name = DAMAGE_ABSTRACT_ACID
	desc = "Corrosive chemical burns"
	damage_conversion = list(DAMAGE_CORE_BURN = 0.6, DAMAGE_CORE_TOX = 0.4)
	hit_message = "is dissolved by acid"

/datum/damage_type/toxic
	name = DAMAGE_ABSTRACT_TOXIC
	desc = "Poisonous exposure"
	damage_conversion = list(DAMAGE_CORE_TOX = 1.0)
	hit_message = "is poisoned"

/datum/damage_type/radiation
	name = DAMAGE_ABSTRACT_RAD
	desc = "Ionizing radiation"
	damage_conversion = list(DAMAGE_CORE_RAD = 1.0)
	hit_message = "is irradiated"

/datum/damage_type/explosive
	name = DAMAGE_ABSTRACT_EXPLOSIVE
	desc = "Blast and shrapnel"
	damage_conversion = list(DAMAGE_CORE_BRUTE = 0.6, DAMAGE_CORE_BURN = 0.4)
	hit_message = "is torn by an explosion"

/datum/damage_type/biological
	name = DAMAGE_ABSTRACT_BIOLOGICAL
	desc = "Biological contamination"
	damage_conversion = list(DAMAGE_CORE_TOX = 0.5, DAMAGE_CORE_BRUTE = 0.3, DAMAGE_CORE_SANITY = 0.2)
	hit_message = "is sickened by contamination"

/datum/damage_type/electrical
	name = DAMAGE_ABSTRACT_ELECTRICAL
	desc = "Electrical shock"
	damage_conversion = list(DAMAGE_CORE_BURN = 0.5, DAMAGE_CORE_BRUTE = 0.3, DAMAGE_CORE_PAIN = 0.2)
	hit_message = "is electrocuted"

/datum/damage_type/anomalous
	name = DAMAGE_ABSTRACT_ANOMALOUS
	desc = "Reality-distorting damage from anomalous sources"
	damage_conversion = list(DAMAGE_CORE_BRUTE = 0.2, DAMAGE_CORE_BURN = 0.2, DAMAGE_CORE_SANITY = 0.4, DAMAGE_CORE_PAIN = 0.2)
	armor_penetration = DAMAGE_PENETRATION_FULL
	can_block = FALSE
	hit_message = "is wracked by anomalous energy"

/datum/damage_type/cognitohazard
	name = DAMAGE_ABSTRACT_COGNITOHAZARD
	desc = "Information-based hazard that damages through perception"
	damage_conversion = list(DAMAGE_CORE_SANITY = 0.6, DAMAGE_CORE_PAIN = 0.3, DAMAGE_CORE_BRUTE = 0.1)
	armor_penetration = DAMAGE_PENETRATION_FULL
	can_block = FALSE
	hit_message = "mind reels from a cognitohazardous stimulus"

/datum/damage_type/cognitohazard/calculate_armor(atom/target, amount, blocked)
	var/final_amount = ..()
	if(ishuman(target))
		var/mob/living/carbon/human/H = target
		var/datum/status_effect/cognitohazard_exposure/CE = H.has_status_effect(/datum/status_effect/cognitohazard_exposure)
		if(CE)
			final_amount *= (1 - CE.protection_level)
	return max(0, final_amount)

/datum/damage_type/memetic
	name = DAMAGE_ABSTRACT_MEMETIC
	desc = "Self-propagating information pattern that damages the mind"
	damage_conversion = list(DAMAGE_CORE_SANITY = 0.8, DAMAGE_CORE_PAIN = 0.2)
	armor_penetration = DAMAGE_PENETRATION_FULL
	can_block = FALSE
	hit_message = "mind is assaulted by a memetic pattern"
