/obj/structure/table
	name = "table frame"
	icon = 'icons/obj/smooth_structures/table.dmi'
	icon_state = "table-0"
	smoothing_base_icon_state = "table"
	smoothing_flags = SMOOTH_BITMASK
	smoothing_groups = SMOOTH_GROUP_TABLES
	canSmoothWith = SMOOTH_GROUP_TABLES | SMOOTH_GROUP_WOOD_TABLES | SMOOTH_GROUP_GLASS_TABLES
	desc = "It's a table, for putting things on. Or standing on, if you really want to."
	density = TRUE
	anchored = TRUE
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE | ATOM_FLAG_CLIMBABLE
	layer = TABLE_LAYER
	throwpass = 1
	mob_offset = 12
	health_max = 10
	var/flipped = 0

	// For racks.
	var/can_reinforce = 1
	var/can_plate = 1

	var/manipulating = 0
	var/material/reinforced = null

	// Gambling tables. I'd prefer reinforced with carpet/felt/cloth/whatever, but AFAIK it's either harder or impossible to get /obj/item/stack/material of those.
	// Convert if/when you can easily get stacks of these.
	var/carpeted = 0

/obj/structure/table/New()
	if(istext(material))
		material = SSmaterials.get_material_by_name(material)
	if(istext(reinforced))
		reinforced = SSmaterials.get_material_by_name(reinforced)
	..()

/obj/structure/table/proc/update_material()
	var/new_health = 0
	if(!material)
		new_health = 10
	else
		new_health = material.integrity / 2
		if(reinforced)
			new_health += reinforced.integrity / 2
	set_max_health(new_health)

/obj/structure/table/damage_health(damage, damage_type, skip_death_state_change, severity)
	// If the table is made of a brittle material, and is *not* reinforced with a non-brittle material, damage is multiplied by TABLE_BRITTLE_MATERIAL_MULTIPLIER
	if(material?.is_brittle())
		if(reinforced)
			if(reinforced.is_brittle())
				damage *= TABLE_BRITTLE_MATERIAL_MULTIPLIER
		else
			damage *= TABLE_BRITTLE_MATERIAL_MULTIPLIER
	. = ..()

/obj/structure/table/handle_death_change(new_death_state)
	if(new_death_state)
		visible_message(SPAN_WARNING("\The [src] breaks down!"))
		break_to_parts()

/obj/structure/table/Initialize()
	. = ..()

	// One table per turf.
	for(var/obj/structure/table/T in loc)
		if(T != src)
			// There's another table here that's not us, break to metal.
			// break_to_parts calls qdel(src)
			break_to_parts(full_return = 1)
			return

	// reset color/alpha, since they're set for nice map previews
	if(smoothing_flags & SMOOTH_BITMASK)
		color = null
		alpha = 255
	update_desc()
	update_material()
	if(smoothing_flags & SMOOTH_BITMASK)
		refresh_table_smoothing()

/obj/structure/table/Destroy()
	material = null
	reinforced = null
	. = ..()

/obj/structure/table/attackby(obj/item/W, mob/user, click_params)
	if(!reinforced && !carpeted && material && isWrench(W) && user.a_intent == I_HURT) //robots dont have disarm so it's harm
		remove_material(W, user)
		if(!material)
			refresh_table_smoothing()
			update_desc()
			update_material()
		return 1

	if(!carpeted && !reinforced && !material && isWrench(W) && user.a_intent == I_HURT)
		dismantle(W, user)
		return 1

	if(user.a_intent == I_HURT)
		..()
		return

	if(reinforced && isScrewdriver(W))
		remove_reinforced(W, user)
		if(!reinforced)
			update_desc()
			refresh_table_smoothing()
			update_material()
		return 1

	if(carpeted && isCrowbar(W))
		user.visible_message(SPAN_NOTICE("\The [user] removes the carpet from \the [src]."),
							SPAN_NOTICE("You remove the carpet from \the [src]."))
		new /obj/item/stack/tile/carpet(loc)
		carpeted = 0
		refresh_table_smoothing()
		return 1

	if(!carpeted && material && istype(W, /obj/item/stack/tile/carpet))
		var/obj/item/stack/tile/carpet/C = W
		if(C.use(1))
			user.visible_message(SPAN_NOTICE("\The [user] adds \the [C] to \the [src]."),
								SPAN_NOTICE("You add \the [C] to \the [src]."))
			carpeted = 1
			refresh_table_smoothing()
			return 1
		else
			to_chat(user, SPAN_WARNING("You don't have enough carpet!"))
		return

	if(health_damaged() && isWelder(W))
		var/obj/item/weldingtool/F = W
		if(F.welding)
			to_chat(user, SPAN_NOTICE("You begin reparing damage to \the [src]."))
			playsound(src.loc, 'sounds/items/Welder.ogg', 50, 1)
			if(!do_after(user, 2.5 SECONDS, src, bonus_percentage = 25) || !F.remove_fuel(1, user))
				return
			user.visible_message(SPAN_NOTICE("\The [user] repairs some damage to \the [src]."),
			                              SPAN_NOTICE("You repair some damage to \the [src]."))
			restore_health(get_max_health() / 5) // 20% repair per application
			return 1
		return

	if(!material && can_plate && istype(W, /obj/item/stack/material))
		material = common_material_add(W, user, "plat")
		if(material)
			refresh_table_smoothing()
			update_desc()
			update_material()
		return 1

	if(istype(W, /obj/item/hand)) //playing cards
		var/obj/item/hand/H = W
		if(H.cards && H.cards.len == 1)
			usr.visible_message("\The [user] plays \the [H.cards[1].name].")
		return

	// Handle dismantling or placing things on the table from here on.
	if(isrobot(user))
		return

	if(W.loc != user) // This should stop mounted modules ending up outside the module.
		return

	if(istype(W, /obj/item/melee/energy/blade) || istype(W,/obj/item/psychic_power/psiblade/master/grand/paramount))
		var/datum/effect/effect/system/spark_spread/spark_system = new /datum/effect/effect/system/spark_spread()
		spark_system.set_up(5, 0, src.loc)
		spark_system.start()
		playsound(src.loc, 'sounds/weapons/blade1.ogg', 50, 1)
		playsound(src.loc, SFX_SPARK, 50, 1)
		show_sound_effect(src.loc, user)
		user.visible_message(SPAN_DANGER("\The [src] was sliced apart by [user]!"))
		break_to_parts()
		return

	if(can_plate && !material)
		to_chat(user, SPAN_WARNING("There's nothing to put \the [W] on! Try adding plating to \the [src] first."))
		return

	// Placing stuff on tables
	if(user.unEquip(W, src.loc))
		auto_align(W, click_params)
		return 1

	return ..()

/obj/structure/table/MouseDrop_T(obj/item/stack/material/what)
	if(can_reinforce && isliving(usr) && (!usr.stat) && istype(what) && usr.get_active_hand() == what && Adjacent(usr))
		reinforce_table(what, usr)
	else
		return ..()

/obj/structure/table/proc/reinforce_table(obj/item/stack/material/S, mob/user)
	if(reinforced)
		to_chat(user, SPAN_WARNING("\The [src] is already reinforced!"))
		return

	if(!can_reinforce)
		to_chat(user, SPAN_WARNING("\The [src] cannot be reinforced!"))
		return

	if(!material)
		to_chat(user, SPAN_WARNING("Plate \the [src] before reinforcing it!"))
		return

	if(flipped)
		to_chat(user, SPAN_WARNING("Put \the [src] back in place before reinforcing it!"))
		return

	reinforced = common_material_add(S, user, "reinforc")
	if(reinforced)
		update_desc()
		refresh_table_smoothing()
		update_material()

/obj/structure/table/update_desc()
	desc = initial(desc)
	name = initial(name)
	. = ..()
	if(material)
		name = "[material.display_name] table"

	if(reinforced)
		name = "reinforced [name]"
		desc += " This one seems to be reinforced with [reinforced.display_name]."

// Returns the material to set the table to.
/obj/structure/table/proc/common_material_add(obj/item/stack/material/S, mob/user, verb) // Verb is actually verb without 'e' or 'ing', which is added. Works for 'plate'/'plating' and 'reinforce'/'reinforcing'.
	var/material/M = S.get_material()
	if(!istype(M))
		to_chat(user, SPAN_WARNING("You cannot [verb]e \the [src] with \the [S]."))
		return null

	if(manipulating) return M
	manipulating = 1
	to_chat(user, SPAN_NOTICE("You begin [verb]ing \the [src] with [M.display_name]."))
	if(!do_after(user, 2.5 SECONDS, src, bonus_percentage = 25) || !S.use(1))
		manipulating = 0
		return null
	user.visible_message(SPAN_NOTICE("\The [user] [verb]es \the [src] with [M.display_name]."), SPAN_NOTICE("You finish [verb]ing \the [src]."))
	manipulating = 0
	return M

// Returns the material to set the table to.
/obj/structure/table/proc/common_material_remove(mob/user, material/M, delay, what, type_holding, sound)
	if(!M.stack_type)
		to_chat(user, SPAN_WARNING("You are unable to remove the [what] from this table!"))
		return M

	if(manipulating) return M
	manipulating = 1
	user.visible_message(SPAN_NOTICE("\The [user] begins removing the [type_holding] holding \the [src]'s [M.display_name] [what] in place."),
	                              SPAN_NOTICE("You begin removing the [type_holding] holding \the [src]'s [M.display_name] [what] in place."))
	if(sound)
		playsound(src.loc, sound, 50, 1)
	if(!do_after(user, 5 SECONDS, src, bonus_percentage = 25))
		manipulating = 0
		return M
	user.visible_message(SPAN_NOTICE("\The [user] removes the [M.display_name] [what] from \the [src]."),
	                              SPAN_NOTICE("You remove the [M.display_name] [what] from \the [src]."))
	M.place_sheet(src.loc)
	manipulating = 0
	return null

/obj/structure/table/proc/remove_reinforced(obj/item/screwdriver/S, mob/user)
	reinforced = common_material_remove(user, reinforced, 40, "reinforcements", "screws", 'sounds/items/Screwdriver.ogg')

/obj/structure/table/proc/remove_material(obj/item/wrench/W, mob/user)
	material = common_material_remove(user, material, 20, "plating", "bolts", 'sounds/items/Ratchet.ogg')

/obj/structure/table/proc/dismantle(obj/item/wrench/W, mob/user)
	reset_mobs_offset()
	if(manipulating) return
	manipulating = 1
	user.visible_message(SPAN_NOTICE("\The [user] begins dismantling \the [src]."),
	                              SPAN_NOTICE("You begin dismantling \the [src]."))
	playsound(src.loc, 'sounds/items/Ratchet.ogg', 50, 1)
	if(!do_after(user, 2.5 SECONDS, src, bonus_percentage = 25))
		manipulating = 0
		return
	user.visible_message(SPAN_NOTICE("\The [user] dismantles \the [src]."),
	                              SPAN_NOTICE("You dismantle \the [src]."))
	new /obj/item/stack/material/steel(src.loc)
	qdel(src)
	return

// Returns a list of /obj/item/material/shard objects that were created as a result of this table's breakage.
// Used for !fun! things such as embedding shards in the faces of tableslammed people.

// The repeated
//     S = [x].place_shard(loc)
//     if(S) shards += S
// is to avoid filling the list with nulls, as place_shard won't place shards of certain materials (holo-wood, holo-steel)

/obj/structure/table/proc/break_to_parts(full_return = 0)
	reset_mobs_offset()
	var/list/shards = list()
	var/obj/item/material/shard/S = null
	if(reinforced)
		if(reinforced.stack_type && (full_return || prob(20)))
			reinforced.place_sheet(loc)
		else
			S = reinforced.place_shard(loc)
			if(S) shards += S
	if(material)
		if(material.stack_type && (full_return || prob(20)))
			material.place_sheet(loc)
		else
			S = material.place_shard(loc)
			if(S) shards += S
	if(carpeted && (full_return || prob(50))) // Higher chance to get the carpet back intact, since there's no non-intact option
		new /obj/item/stack/tile/carpet(src.loc)
	if(full_return || prob(20))
		new /obj/item/stack/material/steel(src.loc)
	else
		var/material/M = SSmaterials.get_material_by_name(MATERIAL_STEEL)
		S = M.place_shard(loc)
		if(S) shards += S
	qdel(src)
	return shards

/obj/structure/table/proc/get_table_smooth_style()
	if(!material)
		return null
	if(reinforced)
		if(istype(material, /material/wood))
			return list('icons/obj/smooth_structures/wood_table.dmi', "wood_table", SMOOTH_GROUP_WOOD_TABLES, null)
		if(istype(material, /material/glass))
			return list('icons/obj/smooth_structures/rglass_table.dmi', "rglass_table", SMOOTH_GROUP_GLASS_TABLES, null)
		return list('icons/obj/smooth_structures/reinforced_table.dmi', "reinforced_table", SMOOTH_GROUP_TABLES, null)
	if(carpeted)
		return list('icons/obj/smooth_structures/poker_table.dmi', "poker_table", SMOOTH_GROUP_WOOD_TABLES, null)
	if(istype(material, /material/glass))
		if(material.name == MATERIAL_PHORON_GLASS)
			return list('icons/obj/smooth_structures/plasmaglass_table.dmi', "plasmaglass_table", SMOOTH_GROUP_GLASS_TABLES, null)
		return list('icons/obj/smooth_structures/glass_table.dmi', "glass_table", SMOOTH_GROUP_GLASS_TABLES, null)
	if(istype(material, /material/wood))
		return list('icons/obj/smooth_structures/wood_table.dmi', "wood_table", SMOOTH_GROUP_WOOD_TABLES, null)
	if(material.table_icon_base == "stone" || material.icon_base == "stone")
		return list('icons/obj/smooth_structures/table_greyscale.dmi', "table_greyscale", SMOOTH_GROUP_TABLES, material.icon_colour)
	return list('icons/obj/smooth_structures/table.dmi', "table", SMOOTH_GROUP_TABLES, null)

/obj/structure/table/can_smooth_with(atom/other)
	if(!istype(other, /obj/structure/table) || !material)
		return FALSE
	var/obj/structure/table/T = other
	return !T.flipped && !flipped && T.material == material && T.smoothing_base_icon_state == smoothing_base_icon_state

/obj/structure/table/proc/refresh_table_smoothing()
	update_icon()
	QUEUE_SMOOTH(src)
	QUEUE_SMOOTH_NEIGHBORS(src)

/obj/structure/table/on_update_icon()
	cut_overlays()
	var/list/style = get_table_smooth_style()
	if(!style)
		mob_offset = initial(mob_offset)
		smoothing_base_icon_state = null
		icon = 'icons/obj/tables.dmi'
		icon_state = "frame"
		color = null
		return
	icon = style[1]
	smoothing_base_icon_state = style[2]
	smoothing_groups = style[3]
	color = style[4]
	update_desc()
	if(flipped)
		mob_offset = 0
		icon = 'icons/obj/flipped_tables.dmi'
		icon_state = smoothing_base_icon_state
		return
	mob_offset = initial(mob_offset)
	if(smoothing_junction == null)
		icon_state = "[smoothing_base_icon_state]-0"
	else
		icon_state = "[smoothing_base_icon_state]-[smoothing_junction]"

/obj/structure/table/proc/can_connect()
	return TRUE

/*
/obj/structure/table/CanPathingPass(obj/item/card/id/ID, to_dir, atom/movable/caller, no_id = FALSE)
	. = !density
	if(caller)
		. = . || (caller.pass_flags & PASSTABLE)
*/

#define CORNER_NONE 			0
#define CORNER_COUNTERCLOCKWISE (1<<0)
#define CORNER_DIAGONAL 		(1<<1)
#define CORNER_CLOCKWISE 		(1<<2)

/*
	turn() is weird:
		turn(icon, angle) turns icon by angle degrees clockwise
		turn(matrix, angle) turns matrix by angle degrees clockwise
		turn(dir, angle) turns dir by angle degrees counter-clockwise
*/

/proc/dirs_to_corner_states(list/dirs)
	if(!istype(dirs)) return

	var/list/ret = list(NORTHWEST, SOUTHEAST, NORTHEAST, SOUTHWEST)

	for(var/i = 1 to ret.len)
		var/dir = ret[i]
		. = CORNER_NONE
		if(dir in dirs)
			. |= CORNER_DIAGONAL
		if(turn(dir,45) in dirs)
			. |= CORNER_COUNTERCLOCKWISE
		if(turn(dir,-45) in dirs)
			. |= CORNER_CLOCKWISE
		ret[i] = "[.]"

	return ret

#undef CORNER_NONE
#undef CORNER_COUNTERCLOCKWISE
#undef CORNER_DIAGONAL
#undef CORNER_CLOCKWISE
