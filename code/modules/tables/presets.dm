/obj/structure/table/standard
	material = DEFAULT_FURNITURE_MATERIAL

/obj/structure/table/plastic
	material = MATERIAL_PLASTIC

/obj/structure/table/steel
	material = MATERIAL_STEEL

/obj/structure/table/marble
	icon = 'icons/obj/smooth_structures/table_greyscale.dmi'
	icon_state = "table_greyscale-0"
	material = MATERIAL_MARBLE

/obj/structure/table/reinforced
	icon = 'icons/obj/smooth_structures/reinforced_table.dmi'
	icon_state = "reinforced_table-0"
	material = DEFAULT_FURNITURE_MATERIAL
	reinforced = MATERIAL_STEEL

/obj/structure/table/steel_reinforced
	icon = 'icons/obj/smooth_structures/reinforced_table.dmi'
	icon_state = "reinforced_table-0"
	material = MATERIAL_STEEL
	reinforced = MATERIAL_STEEL

/obj/structure/table/gamblingtable
	icon = 'icons/obj/smooth_structures/poker_table.dmi'
	icon_state = "poker_table-0"
	carpeted = 1
	material = MATERIAL_WALNUT

/obj/structure/table/glass
	icon = 'icons/obj/smooth_structures/glass_table.dmi'
	icon_state = "glass_table-0"
	material = MATERIAL_GLASS

/obj/structure/table/glass/pglass
	icon = 'icons/obj/smooth_structures/plasmaglass_table.dmi'
	icon_state = "plasmaglass_table-0"
	material = MATERIAL_PHORON_GLASS

/obj/structure/table/holotable

/obj/structure/table/holotable/New()
	material = "holo[DEFAULT_FURNITURE_MATERIAL]"
	..()

/obj/structure/table/holo_woodentable

/obj/structure/table/holo_woodentable/New()
	material = "holo[MATERIAL_WOOD]"
	..()

//wood wood wood
/obj/structure/table/woodentable
	icon = 'icons/obj/smooth_structures/wood_table.dmi'
	icon_state = "wood_table-0"
	material = MATERIAL_WOOD

/obj/structure/table/woodentable_reinforced
	icon = 'icons/obj/smooth_structures/wood_table.dmi'
	icon_state = "wood_table-0"
	material = MATERIAL_WOOD
	reinforced = MATERIAL_WOOD

/obj/structure/table/woodentable_reinforced/walnut
	material = MATERIAL_WALNUT
	reinforced = MATERIAL_WALNUT

/obj/structure/table/woodentable_reinforced/walnut/maple
	reinforced = MATERIAL_MAPLE

/obj/structure/table/woodentable_reinforced/mahogany
	material = MATERIAL_MAHOGANY
	reinforced = MATERIAL_MAHOGANY

/obj/structure/table/woodentable_reinforced/mahogany/walnut
	reinforced = MATERIAL_WALNUT

/obj/structure/table/woodentable_reinforced/ebony
	material = MATERIAL_EBONY
	reinforced = MATERIAL_WALNUT

/obj/structure/table/woodentable_reinforced/ebony/walnut
	reinforced = MATERIAL_WALNUT

/obj/structure/table/woodentable/mahogany
	material = MATERIAL_MAHOGANY

/obj/structure/table/woodentable/maple
	material = MATERIAL_MAPLE

/obj/structure/table/woodentable/ebony
	material = MATERIAL_EBONY

/obj/structure/table/woodentable/walnut
	material = MATERIAL_WALNUT
