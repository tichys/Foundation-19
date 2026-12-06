/*
	apply_damage() args
	damage - How much damage to take
	damage_type - What type of damage to take, brute, burn
	def_zone - Where to take the damage if its brute or burn

	Returns
	standard 0 if fail
*/
/mob/living/proc/apply_damage(damage = 0,damagetype = BRUTE, def_zone = null, damage_flags = 0, used_weapon = null, armor_pen, silent = FALSE)
	if(!damage)
		return FALSE

	var/list/after_armor = modify_damage_by_armor(def_zone, damage, damagetype, damage_flags, src, armor_pen, silent)
	damage = after_armor[1]
	damagetype = after_armor[2]
	damage_flags = after_armor[3] // args modifications in case of parent calls
	if(!damage)
		return FALSE

	if(damage > 0 && damagetype == BRUTE && HAS_TRAIT(src, TRAIT_BRITTLE_BONES))
		damage *= 1.5

	switch(damagetype)
		if(BRUTE)
			adjustBruteLoss(damage)
		if(BURN)
			if(MUTATION_COLD_RESISTANCE in mutations)
				damage = 0
			adjustFireLoss(damage)
		if(TOX)
			adjustToxLoss(damage)
		if(OXY)
			adjustOxyLoss(damage)
		if(CLONE)
			adjustCloneLoss(damage)
		if(PAIN)
			adjustHalLoss(damage)
		if(ELECTROCUTE)
			electrocute_act(damage, used_weapon, 1, def_zone)
		if(IRRADIATE)
			apply_radiation(damage)

	updatehealth()
	return TRUE


/mob/living/proc/apply_radiation(damage = 0)
	if(!damage)
		return FALSE

	radiation += damage
	return TRUE


/mob/living/proc/apply_damages(brute = 0, burn = 0, tox = 0, oxy = 0, clone = 0, halloss = 0, def_zone = null, damage_flags = 0)
	if(brute)	apply_damage(brute, BRUTE, def_zone)
	if(burn)	apply_damage(burn, BURN, def_zone)
	if(tox)		apply_damage(tox, TOX, def_zone)
	if(oxy)		apply_damage(oxy, OXY, def_zone)
	if(clone)	apply_damage(clone, CLONE, def_zone)
	if(halloss) apply_damage(halloss, PAIN, def_zone)
	return TRUE


/mob/living/proc/apply_effect(effect = 0,effecttype = STUN, blocked = 0)
	if(!effect || (blocked >= 100))	return FALSE

	switch(effecttype)
		if(STUN)
			Stun(effect * blocked_mult(blocked))
		if(WEAKEN)
			Weaken(effect * blocked_mult(blocked))
		if(PARALYZE)
			Paralyse(effect * blocked_mult(blocked))
		if(PAIN)
			adjustHalLoss(effect * blocked_mult(blocked))
	updatehealth()
	return TRUE

/mob/living/proc/apply_effects(stun = 0, weaken = 0, paralyze = 0, agony = 0, blocked = 0)
	if(stun)		apply_effect(stun,      STUN, blocked)
	if(weaken)		apply_effect(weaken,    WEAKEN, blocked)
	if(paralyze)	apply_effect(paralyze,  PARALYZE, blocked)
	if(agony)		apply_effect(agony,     PAIN, blocked)
	return TRUE
