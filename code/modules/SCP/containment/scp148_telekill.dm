// SCP-148 Telekill alloy equipment and memetic/cognitohazard shielding.

/datum/status_effect/telekill_shield
	id = "telekill_shield"
	duration = 5 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/telekill_shield/strong
	id = "telekill_shield_strong"
	duration = 5 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/mob/living/proc/get_telekill_shield_level()
	var/level = TELEKILL_SHIELD_NONE
	if(!istype(src, /mob/living/carbon/human))
		return level
	var/mob/living/carbon/human/H = src
	if(HAS_TRAIT(H, TRAIT_MEMETIC_SHIELDING))
		return TELEKILL_SHIELD_FULL
	if(H.has_status_effect(/datum/status_effect/telekill_shield/strong))
		return TELEKILL_SHIELD_FULL
	if(H.has_status_effect(/datum/status_effect/telekill_shield))
		level = TELEKILL_SHIELD_PARTIAL
	var/gear_shielding = 0
	if(istype(H.head, /obj/item/clothing/head/helmet/telekill))
		gear_shielding++
	if(istype(H.wear_suit, /obj/item/clothing/suit/armor/vest/telekill))
		gear_shielding++
	if(gear_shielding >= 2)
		return TELEKILL_SHIELD_FULL
	if(gear_shielding == 1)
		level = max(level, TELEKILL_SHIELD_PARTIAL)
	return level

/obj/item/clothing/head/helmet/telekill
	name = "Telekill helmet"
	desc = "A helmet lined with Telekill alloy. Provides resistance to memetic and cognitohazardous effects."
	icon_state = "helmet"
	armor = list(
		melee = ARMOR_MELEE_RESISTANT,
		bullet = ARMOR_BALLISTIC_RESISTANT,
		laser = ARMOR_LASER_HANDGUNS,
		energy = ARMOR_ENERGY_SMALL,
		bomb = ARMOR_BOMB_PADDED
	)
	siemens_coefficient = 0.5

/obj/item/clothing/suit/armor/vest/telekill
	name = "Telekill vest"
	desc = "An armored vest lined with Telekill alloy. Provides resistance to memetic and cognitohazardous effects."
	icon_state = "kvest"
	armor = list(
		melee = ARMOR_MELEE_RESISTANT,
		bullet = ARMOR_BALLISTIC_RESISTANT,
		laser = ARMOR_LASER_HANDGUNS,
		energy = ARMOR_ENERGY_SMALL,
		bomb = ARMOR_BOMB_PADDED
	)

/obj/structure/telekill_barrier
	name = "Telekill barrier"
	desc = "A floor-mounted Telekill alloy barrier that shields nearby personnel from memetic effects."
	icon = 'icons/obj/structures.dmi'
	icon_state = "table"
	density = FALSE
	anchored = TRUE
	var/shield_radius = 4

/obj/structure/telekill_barrier/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/telekill_barrier/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/telekill_barrier/Process()
	if(QDELETED(src))
		return
	for(var/mob/living/carbon/human/H in range(shield_radius, src))
		H.apply_status_effect(/datum/status_effect/telekill_shield)

/obj/item/storage/box/telekill_kit
	name = "Telekill anti-memetic kit"
	desc = "A sealed Foundation kit containing Telekill alloy equipment for memetic hazard response."
	max_w_class = ITEM_SIZE_LARGE
	max_storage_space = DEFAULT_LARGEBOX_STORAGE
	startswith = list(
		/obj/item/clothing/head/helmet/telekill = 1,
		/obj/item/clothing/suit/armor/vest/telekill = 1,
		/obj/item/stack/material/telekill/ten = 1,
	)

/datum/reagent/telekill_dust
	name = "Telekill Dust"
	description = "A powdered form of Telekill alloy. Causes minor organ strain but temporarily grants strong memetic shielding."
	color = "#c0c0d0"
	taste_description = "metal"
	reagent_state = SOLID

/datum/reagent/telekill_dust/affect_blood(mob/living/carbon/M, alien, removed)
	. = ..()
	if(!istype(M))
		return
	M.apply_status_effect(/datum/status_effect/telekill_shield/strong)
	if(prob(20))
		M.adjustBrainLoss(1)
