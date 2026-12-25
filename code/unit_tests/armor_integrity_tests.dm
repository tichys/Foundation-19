/datum/unit_test/armor_integrity
	name = "ARMOR INTEGRITY template"
	template = /datum/unit_test/armor_integrity
	async = 0

/datum/unit_test/armor_integrity/proc/dress(suit_type)
	var/mob/living/carbon/human/H = new(get_safe_turf())
	if(suit_type)
		H.equip_to_slot_or_del(new suit_type(H), slot_wear_suit)
	return H

/datum/unit_test/armor_integrity/proc/shoot(mob/living/carbon/human/H, round_type, zone)
	var/obj/item/projectile/P = new round_type(get_turf(H))
	P.starting = get_turf(H)
	H.bullet_act(P, zone)
	if(!QDELETED(P))
		qdel(P)

/datum/unit_test/armor_integrity/plate_wears_and_breaks
	name = "ARMOR INTEGRITY - Plates wear down, break once and signal it"
	var/hit_signals = 0
	var/break_signals = 0

/datum/unit_test/armor_integrity/plate_wears_and_breaks/proc/count_hit()
	SIGNAL_HANDLER
	hit_signals++

/datum/unit_test/armor_integrity/plate_wears_and_breaks/proc/count_break()
	SIGNAL_HANDLER
	break_signals++

/datum/unit_test/armor_integrity/plate_wears_and_breaks/start_test()
	var/list/failures = list()
	var/mob/living/carbon/human/H = dress(/obj/item/clothing/suit/armor/pcarrier/scp/tactical)
	var/obj/item/clothing/suit/armor/pcarrier/carrier = H.wear_suit
	var/obj/item/clothing/accessory/armorplate/plate = locate() in carrier.accessories
	var/obj/item/clothing/accessory/armguards/guards = locate() in carrier.accessories
	var/datum/extension/armor/ablative/integrity/plate_armor = get_extension(plate, /datum/extension/armor)
	var/datum/extension/armor/ablative/integrity/guard_armor = get_extension(guards, /datum/extension/armor)
	RegisterSignal(plate, COMSIG_ITEM_ARMOR_HIT, PROC_REF(count_hit))
	RegisterSignal(plate, COMSIG_ITEM_ARMOR_BROKEN, PROC_REF(count_break))

	if(carrier.get_armor_condition() || plate.get_armor_condition())
		failures += "fresh armor looks damaged"
	for(var/i in 1 to 16)
		shoot(H, /obj/item/projectile/bullet/rifle/a556, BP_CHEST)
	if(plate_armor.integrity != 0)
		failures += "plate has [plate_armor.integrity] integrity left after 16 rifle rounds"
	if(hit_signals != 13 || break_signals != 1)
		failures += "expected 13 hit signals and 1 break signal, got [hit_signals] and [break_signals]"
	if(!plate.get_armor_condition())
		failures += "broken plate does not look broken"
	if(guard_armor.integrity != guard_armor.max_integrity)
		failures += "chest hits wore down the arm guards"
	if(plate_armor.get_value("bullet") != ARMOR_BALLISTIC_RESISTANT * ARMOR_INTEGRITY_FLOOR)
		failures += "broken plate has bullet armor [plate_armor.get_value("bullet")]"
	shoot(H, /obj/item/projectile/bullet/rifle/a556, BP_L_HAND)
	if(guard_armor.integrity != guard_armor.max_integrity - 60)
		failures += "a hand hit did not reach the arm guards"
	qdel(H)
	if(length(failures))
		fail(jointext(failures, ", "))
	else
		pass("Plates and guards wear down separately and break once.")
	return TRUE

/datum/unit_test/armor_integrity/hits_to_drop
	name = "ARMOR INTEGRITY - Tiers take the intended number of 5.56 hits"

// torso hits until pain and shock reach the knockout point
/datum/unit_test/armor_integrity/hits_to_drop/proc/count_hits(suit_type)
	var/mob/living/carbon/human/H = dress(suit_type)
	. = 0
	while(. < 40 && H.get_shock() < 150)
		shoot(H, /obj/item/projectile/bullet/rifle/a556, BP_CHEST)
		.++
	qdel(H)

/datum/unit_test/armor_integrity/hits_to_drop/start_test()
	var/list/expected = list(
		/obj/item/clothing/suit/armor/pcarrier/scp/medium = list(6, 9),
		/obj/item/clothing/suit/armor/pcarrier/scp/command = list(8, 11),
		/obj/item/clothing/suit/armor/hos/coat = list(8, 11),
		/obj/item/clothing/suit/armor/vest/scp/lczcomm = list(8, 11),
		/obj/item/clothing/suit/armor/mtftactical = list(8, 11),
		/obj/item/clothing/suit/armor/mtfalpha1 = list(10, 14)
	)
	var/list/failures = list()
	log_unit_test("no armor: [count_hits(null)] hits")
	for(var/suit_type in expected)
		var/list/range = expected[suit_type]
		var/total = 0
		for(var/i in 1 to 10)
			total += count_hits(suit_type)
		var/average = total / 10
		log_unit_test("[suit_type]: [average] hits")
		if(average < range[1] || average > range[2])
			failures += "[suit_type] took [average] hits, expected [range[1]] to [range[2]]"
	if(length(failures))
		fail(jointext(failures, ", "))
	else
		pass("Every tier is inside its range.")
	return TRUE

/datum/unit_test/armor_integrity/shotgun_staggers
	name = "ARMOR INTEGRITY - A point blank slug staggers through heavy armor once"

/datum/unit_test/armor_integrity/shotgun_staggers/start_test()
	var/mob/living/carbon/human/H = dress(/obj/item/clothing/suit/armor/mtfalpha1)
	var/obj/item/projectile/bullet/shotgun/P = new(get_turf(H))
	P.starting = get_turf(H)
	P.point_blank = TRUE
	H.bullet_act(P, BP_CHEST)
	var/staggered = H.stunned
	var/pain = H.get_shock()
	P.point_blank = FALSE
	var/mob/living/carbon/human/far = dress(/obj/item/clothing/suit/armor/mtfalpha1)
	far.bullet_act(P, BP_CHEST)
	var/far_staggered = far.stunned
	qdel(P)
	qdel(H)
	qdel(far)
	if(!staggered || far_staggered || pain < 20 || pain >= 150)
		fail("stagger [staggered], stagger at range [far_staggered], pain [pain]")
	else
		pass("Staggers up close only, with [pain] pain through the vest.")
	return TRUE

/datum/unit_test/armor_integrity/no_cliff
	name = "ARMOR INTEGRITY - Protection never jumps as armor thins"

/datum/unit_test/armor_integrity/no_cliff/start_test()
	var/obj/item/clothing/accessory/armorplate/medium/plate = new(get_safe_turf())
	var/datum/extension/armor/ablative/integrity/armor_datum = get_extension(plate, /datum/extension/armor)
	var/last_blocked
	var/worst = 0
	for(var/left = armor_datum.max_integrity, left >= 0, left -= 10)
		armor_datum.set_integrity(left)
		var/blocked = armor_datum.get_blocked(BRUTE, DAM_BULLET | DAM_SHARP, 17, 38)
		if(!isnull(last_blocked))
			if(blocked > last_blocked)
				worst = 1
			worst = max(worst, last_blocked - blocked)
		last_blocked = blocked
	qdel(plate)
	if(worst > 0.05)
		fail("Protection dropped by [worst * 100]% in a single step.")
	else
		pass("Biggest single step was [worst * 100]%.")
	return TRUE
