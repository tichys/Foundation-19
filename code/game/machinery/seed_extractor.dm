/obj/machinery/seed_extractor
	name = "seed extractor"
	desc = "Extracts and bags seeds from produce."
	icon = 'icons/obj/hydroponics_machines.dmi'
	icon_state = "sextractor"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_ACTIVE
	idle_power_usage = 10
	active_power_usage = 2000
	construct_state = /decl/machine_construction/default/panel_closed
	uncreated_component_parts = null
	stat_immune = 0
	machine_name = "seed extractor"
	machine_desc = "Extracts a number of growable seed packets from a provided plant sample. The sample is destroyed in the process."
	/// Seed packets extracted and held internally until taken out.
	var/list/stored_seeds = list()

/obj/machinery/seed_extractor/attackby(obj/item/O, mob/user)
	if((. = component_attackby(O, user)))
		return
	// Fruits and vegetables.
	if(istype(O, /obj/item/reagent_containers/food/snacks/grown))
		if(!user.unEquip(O))
			return

		var/obj/item/reagent_containers/food/snacks/grown/F = O
		var/datum/seed/new_seed_type = SSplants.seeds[F.plantname]

		if(new_seed_type)
			to_chat(user, SPAN_NOTICE("You extract some seeds from [O]."))
			var/produce = rand(1,4)
			for(var/i = 0;i<=produce;i++)
				var/obj/item/seeds/seeds = new(src)
				seeds.seed_type = new_seed_type.name
				seeds.update_seed()
				stored_seeds += seeds
		else
			to_chat(user, "[O] doesn't seem to have any usable seeds inside it.")

		qdel(O)

	//Grass.
	else if(istype(O, /obj/item/stack/tile/grass))
		var/obj/item/stack/tile/grass/S = O
		if (S.use(1))
			to_chat(user, SPAN_NOTICE("You extract some seeds from the grass tile."))
			stored_seeds += new /obj/item/seeds/grassseed(src)

	else if(istype(O, /obj/item/fossil/plant)) // Fossils
		var/obj/item/seeds/random/R = new(src)
		stored_seeds += R
		to_chat(user, "\The [src] scans \the [O] and stores \a [R].")
		qdel(O)

	return

/obj/machinery/seed_extractor/interface_interact(mob/user)
	show_seeds(user)
	return TRUE

// Direct empty-hand / silicon access so the take-list opens reliably, independent
// of the legacy NanoUI CanUseTopic gate.
/obj/machinery/seed_extractor/attack_hand(mob/user)
	if(..())
		return TRUE
	if(Adjacent(user) && ishuman(user))
		show_seeds(user)
		return TRUE

/obj/machinery/seed_extractor/attack_ai(mob/user)
	show_seeds(user)
	return TRUE

/obj/machinery/seed_extractor/attack_robot(mob/user)
	if(Adjacent(user))
		show_seeds(user)
		return TRUE
	return ..()

/obj/machinery/seed_extractor/proc/show_seeds(mob/user)
	var/list/counts = list()
	for(var/obj/item/seeds/S in stored_seeds)
		counts[S.seed_type] = (counts[S.seed_type] || 0) + 1
	if(!length(counts))
		to_chat(user, SPAN_NOTICE("\The [src] has no stored seeds."))
		return
	var/list/choices = list()
	for(var/seed_type in counts)
		choices["[counts[seed_type]]x [seed_type] seed packet\s"] = seed_type
	var/choice = tgui_input_list(user, "Which seeds do you wish to take?", "Seed Extractor", choices)
	if(!choice)
		return
	var/target_type = choices[choice]
	for(var/obj/item/seeds/S in stored_seeds)
		if(S.seed_type == target_type)
			stored_seeds -= S
			if(!user.put_in_hands(S))
				S.forceMove(get_turf(src))
			to_chat(user, SPAN_NOTICE("You take \a [S] out of \the [src]."))
			break

/obj/machinery/seed_extractor/Destroy()
	QDEL_LIST(stored_seeds)
	return ..()
