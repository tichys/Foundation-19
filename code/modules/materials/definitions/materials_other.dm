/material/waste
	name = MATERIAL_WASTE
	stack_type = null
	icon_colour = "#2e3a07"
	ore_name = "slag"
	ore_desc = "Someone messed up..."
	ore_icon_overlay = "lump"
	hidden_from_codex = TRUE

/material/cult
	name = MATERIAL_CULT
	display_name = "disturbing stone"
	icon_base = "cult"
	icon_colour = "#402821"
	icon_reinf = "reinf_cult"
	shard_type = SHARD_STONE_PIECE
	sheet_singular_name = "brick"
	sheet_plural_name = "bricks"
	conductive = 0
	construction_difficulty = MATERIAL_NORMAL_DIY
	hidden_from_codex = TRUE

/material/cult/place_dismantled_girder(turf/target)
	new /obj/structure/girder/cult(target)

/material/cult/reinf
	name = MATERIAL_REINFORCED_CULT
	display_name = "runic inscriptions"

/material/telekill
	name = MATERIAL_TELEKILL
	display_name = "telekill alloy"
	stack_type = /obj/item/stack/material/telekill
	icon_base = "solid"
	icon_reinf = "reinf_over"
	icon_colour = "#6c6f7a"
	integrity = 400
	melting_point = 2500
	brute_armor = 40
	burn_armor = 20
	hardness = MATERIAL_VERY_HARD
	weight = 20
	explosion_resistance = 15
	stack_origin_tech = list(TECH_MATERIAL = 4)
	construction_difficulty = MATERIAL_HARD_DIY
	chem_products = list(/datum/reagent/telekill_dust = 15)
	value = 25
