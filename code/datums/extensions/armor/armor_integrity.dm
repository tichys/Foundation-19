// armor that wears down as it stops rounds, one pool per item
// plates and limb guards are items of their own, each keeps its own pool
/datum/extension/armor/ablative/integrity
	var/integrity = 0
	var/max_integrity = 0
	// share of the listed armor value that still works, stored so a hit does not have to work it out
	var/condition_mult = 1
	// how well the next hit lands, rolled once per hit so its damage, stun and pain all see the same result
	var/hit_roll = 1

/datum/extension/armor/ablative/integrity/New(atom/movable/holder, list/armor)
	..()
	var/obj/item/I = holder
	max_integrity = I.armor_integrity
	integrity = max_integrity

// wear comes from wear_down() once the hit is resolved, never from the blocking itself
/datum/extension/armor/ablative/integrity/on_blocking(damage, damage_type, damage_flags, armor_pen, blocked)
	return

/datum/extension/armor/ablative/integrity/get_value(key)
	. = ..()
	if(key != "bio" && key != "rad")
		. = min(. * condition_mult * hit_roll, 100)

/datum/extension/armor/ablative/integrity/get_visible_damage()
	return

/datum/extension/armor/ablative/integrity/proc/set_integrity(new_integrity)
	integrity = clamp(new_integrity, 0, max_integrity)
	condition_mult = ARMOR_INTEGRITY_FLOOR + (1 - ARMOR_INTEGRITY_FLOOR) * integrity / max_integrity

// a small spread on every hit, worn armor may also take the round on a crack
/datum/extension/armor/ablative/integrity/proc/roll_next_hit()
	hit_roll = rand(100 - ARMOR_HIT_SPREAD, 100 + ARMOR_HIT_SPREAD) / 100
	if(prob(ARMOR_CRACK_CHANCE * (1 - integrity / max_integrity)))
		hit_roll *= ARMOR_CRACK_MULT

// takes the wear of one hit
/datum/extension/armor/ablative/integrity/proc/wear_down(amount, mob/living/victim)
	if(amount <= 0 || integrity <= 0)
		return
	set_integrity(integrity - amount)
	if(integrity > 0)
		roll_next_hit()
		SEND_SIGNAL(holder, COMSIG_ITEM_ARMOR_HIT, victim, amount)
		return
	hit_roll = 1
	SEND_SIGNAL(holder, COMSIG_ITEM_ARMOR_BROKEN, victim)
	to_chat(victim, SPAN_DANGER("Your [holder] gives out and needs replacing!"))

// what someone looking at the item can tell, null while it is untouched
/datum/extension/armor/ablative/integrity/proc/get_condition_text()
	if(integrity >= max_integrity)
		return
	if(integrity <= 0)
		return SPAN_DANGER("broken")
	switch(100 * integrity / max_integrity)
		if(75 to INFINITY)
			return SPAN_NOTICE("scuffed")
		if(50 to 75)
			return SPAN_WARNING("dented")
		if(25 to 50)
			return SPAN_WARNING("cracked")
	return SPAN_DANGER("close to breaking")
