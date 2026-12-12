/datum/species/scp073
	name = "SCP-073"
	name_plural = "SCP-073s"

	spawn_flags = SPECIES_IS_RESTRICTED
	species_flags = SPECIES_FLAG_NO_PAIN | SPECIES_FLAG_NO_POISON | SPECIES_FLAG_NO_SLIP

	has_organ = list(
		BP_HEART =    /obj/item/organ/internal/heart,
		BP_STOMACH =  /obj/item/organ/internal/stomach,
		BP_LIVER =    /obj/item/organ/internal/liver,
		BP_KIDNEYS =  /obj/item/organ/internal/kidneys,
		BP_BRAIN =    /obj/item/organ/internal/brain,
		BP_APPENDIX = /obj/item/organ/internal/appendix,
		BP_EYES =     /obj/item/organ/internal/eyes
		)

	genders = list(MALE)
	total_health = 300
	blood_color = "#5c1414"
	flesh_color = "#2E2E2E"

	// Icon overrides: cybernetic look, dark skin
	icobase = 'icons/mob/human_races/species/human/preview.dmi'
	deform = null

	// Damage icon overrides
	damage_overlays = null
	damage_mask = null
	blood_mask = null

	// Damage overrides -- his body absorbs; reflection handles the rest
	brute_mod = 0.0
	burn_mod = 0.0
	toxins_mod = 0.0
	radiation_mod = 0.0
	oxy_mod = 0.0
	flash_mod = 0.0

	siemens_coefficient = 0 // fully cybernetic limbs
