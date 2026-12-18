// TODO: make this its own subtype

/obj/structure/table/rack
	name = "rack"
	desc = "Different from the Middle Ages version."
	icon = 'icons/obj/objects.dmi'
	icon_state = "rack"
	smoothing_flags = NONE
	smoothing_groups = NONE
	can_plate = 0
	can_reinforce = 0
	flipped = -1

	material = DEFAULT_FURNITURE_MATERIAL

/obj/structure/table/rack/New()
	..()
	verbs -= /obj/structure/table/verb/do_flip
	verbs -= /obj/structure/table/proc/do_put

/obj/structure/table/rack/Initialize()
	auto_align()
	. = ..()

/obj/structure/table/rack/update_desc()
	. = ..()
	name = initial(name)	// hotfix until this is actually its own type

/obj/structure/table/rack/on_update_icon()
	return

/obj/structure/table/rack/can_connect()
	return FALSE

/obj/structure/table/rack/holorack/dismantle(obj/item/wrench/W, mob/user)
	to_chat(user, SPAN_WARNING("You cannot dismantle \the [src]."))
	return

/obj/structure/table/rack/dark
	color = COLOR_GRAY40

/obj/structure/table/rack/shelf
	name = "shelf"
	desc = "A shelf, for storing things on. Convenient!"
	icon_state = "shelf"

/obj/structure/table/rack/gunrack
	name = "gun rack"
	desc = "A gun rack for storing guns."
	icon_state = "gunrack"

/obj/structure/table/rack/wood
	name = "shelf"
	desc = "Different from the Middle Ages version. Well.. Barely."
	icon_state = "wood_shelf"

	material = MATERIAL_WOOD
