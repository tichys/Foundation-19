/obj/item/wrench
	name = "wrench"
	desc = "A good, durable combination wrench, with self-adjusting, universal open- and ring-end mechanisms to match a wide variety of nuts and bolts."
	icon = 'icons/obj/tools.dmi'
	icon_state = "wrench"
	item_state = "wrench"
	obj_flags = OBJ_FLAG_CONDUCTIBLE
	slot_flags = SLOT_BELT
	force = 7
	throwforce = 7.0
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_MATERIAL = 1, TECH_ENGINEERING = 1)
	matter = list(MATERIAL_STEEL = 150)
	center_of_mass = "x=17;y=16"
	attack_verb = list("bashed", "battered", "bludgeoned", "whacked")
	pickup_sound = 'sounds/items/pickup/wrench.ogg'
	throw_impact_sound = 'sounds/items/drop/wrench.ogg'

/obj/item/wrench/Initialize()
	if(icon_state == "wrench")
		icon_state = "wrench[pick("","_red","_black","_green","_blue")]"
	. = ..()

/obj/item/wrench/makeshift
	name = "improvised wrench"
	desc = "It might have a hard time actually fitting around the bolt..."
	icon_state = "wrench_makeshift"
