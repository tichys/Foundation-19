/obj/machinery/r_n_d/weapons_analyzer
	name = "weapons analyzer"
	desc = "A research device used to assess the effectiveness of an object as a weapon and print a report."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "d_analyzer"
	base_type = /obj/machinery/r_n_d/weapons_analyzer
	construct_state = /decl/machine_construction/default/panel_closed
	machine_name = "weapons analyzer"
	machine_desc = "Analyzes an inserted weapon or object and prints a report on its combat statistics."
	idle_power_usage = 60
	active_power_usage = 2000

	var/obj/item/analyzed_item

/obj/machinery/r_n_d/weapons_analyzer/Destroy()
	if(analyzed_item)
		analyzed_item.forceMove(get_turf(src))
		analyzed_item = null
	return ..()

/obj/machinery/r_n_d/weapons_analyzer/dismantle()
	if(analyzed_item)
		analyzed_item.forceMove(get_turf(src))
		analyzed_item = null
	return ..()

/obj/machinery/r_n_d/weapons_analyzer/attackby(obj/item/O, mob/user)
	if(component_attackby(O, user))
		return TRUE
	if(panel_open)
		to_chat(user, SPAN_NOTICE("You can't load \the [src] while it's opened."))
		return TRUE
	if(!istype(O, /obj/item) || (!istype(O, /obj/item/gun) && O.force <= 0))
		return ..()
	if(analyzed_item)
		analyzed_item.forceMove(get_turf(src))
		to_chat(user, SPAN_NOTICE("You swap \the [analyzed_item] out."))
	analyzed_item = O
	O.forceMove(src)
	to_chat(user, SPAN_NOTICE("You insert \the [O] into \the [src]."))
	return TRUE

/obj/machinery/r_n_d/weapons_analyzer/interface_interact(mob/user)
	. = TRUE
	if(!Adjacent(user))
		return
	if(stat & (BROKEN | NOPOWER))
		to_chat(user, SPAN_WARNING("\The [src] has no power."))
		return
	if(!analyzed_item)
		to_chat(user, SPAN_NOTICE("\The [src] has nothing to analyze."))
		return
	var/turf/T = get_turf(src)
	if(!T)
		return
	use_power_oneoff(active_power_usage)
	visible_message(SPAN_NOTICE("\The [src] whirs as it analyzes \the [analyzed_item]."))
	var/obj/item/paper/P = new /obj/item/paper(T)
	P.set_content(get_report(), "Weapon Analysis: [analyzed_item.name]")

/obj/machinery/r_n_d/weapons_analyzer/proc/get_report()
	var/dat = "<b>Weapon Analysis: [analyzed_item.name]</b><br>"
	dat += "Melee force: [analyzed_item.force]<br>"
	if(istype(analyzed_item, /obj/item/gun))
		var/obj/item/gun/G = analyzed_item
		dat += "Burst: [G.burst]<br>"
		if(istype(G, /obj/item/gun/energy))
			var/obj/item/gun/energy/E = G
			dat += "Max shots: [E.max_shots]<br>"
			dat += "Self-recharging: [E.self_recharge ? "yes" : "no"]<br>"
			dat += "Recharge time: [E.recharge_time]<br>"
			if(E.projectile_type)
				var/obj/item/projectile/P = E.projectile_type
				dat += "Projectile: [initial(P.name)]<br>"
				dat += "Damage: [initial(P.damage)] ([damage_type_label(initial(P.damage_type))])<br>"
				dat += "Stun: [initial(P.stun) ? "yes" : "no"]<br>"
		else if(istype(G, /obj/item/gun/projectile))
			var/obj/item/gun/projectile/PG = G
			dat += "Max shells: [PG.max_shells]<br>"
			if(PG.ammo_type)
				var/obj/item/ammo_casing/C = PG.ammo_type
				var/obj/item/projectile/P = initial(C.projectile_type)
				if(P)
					dat += "Loaded projectile: [initial(P.name)]<br>"
					dat += "Damage: [initial(P.damage)] ([damage_type_label(initial(P.damage_type))])<br>"
					dat += "Stun: [initial(P.stun) ? "yes" : "no"]<br>"
	return dat

/obj/machinery/r_n_d/weapons_analyzer/proc/damage_type_label(dtype)
	switch(dtype)
		if(BRUTE)
			return "brute"
		if(BURN)
			return "burn"
		if(TOX)
			return "toxin"
		if(OXY)
			return "oxygen"
		if(CLONE)
			return "clone"
		if(ELECTROCUTE)
			return "electrocution"
	return "unknown"

/obj/machinery/r_n_d/weapons_analyzer/verb/eject_item()
	set name = "Eject Inserted Item"
	set category = "Object"
	set src in view(1)
	if(!analyzed_item)
		to_chat(usr, SPAN_WARNING("\The [src] is empty."))
		return
	analyzed_item.forceMove(get_turf(src))
	analyzed_item = null
	to_chat(usr, SPAN_NOTICE("You eject the item."))
