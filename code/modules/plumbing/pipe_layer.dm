/obj/item/reagent_pipe_layer
	name = "reagent pipe layer"
	desc = "A handheld dispenser that rapidly lays reagent plumbing. Use it in hand to cycle the machine type, then click an adjacent floor tile to place it."
	icon = 'icons/obj/pipe-item.dmi'
	anchored = FALSE

	var/selected_index = 1
	var/list/option_names = list(
		"pipe",
		"reagent pump",
		"reagent drain",
		"reaction chamber",
	)
	var/list/option_types = list(
		/obj/machinery/plumbing,
		/obj/machinery/plumbing/reagent_pump,
		/obj/machinery/plumbing/reagent_drain,
		/obj/machinery/plumbing/reaction_chamber,
	)

/obj/item/reagent_pipe_layer/attack_self(mob/user)
	. = ..()
	selected_index = (selected_index % length(option_types)) + 1
	to_chat(user, SPAN_NOTICE("Pipe layer selected: [option_names[selected_index]]."))

/obj/item/reagent_pipe_layer/afterattack(atom/A, mob/user, proximity)
	. = ..()
	if(!proximity)
		return
	var/turf/target_turf = get_turf(A)
	var/turf/user_turf = get_turf(user)
	if(!target_turf || !user_turf || get_dist(user_turf, target_turf) > 1)
		to_chat(user, SPAN_WARNING("You need to be standing next to the tile."))
		return
	if(locate(/obj/machinery/plumbing) in target_turf)
		to_chat(user, SPAN_WARNING("There is already plumbing on that tile."))
		return
	var/build_path = option_types[selected_index]
	new build_path(target_turf)
	playsound(target_turf, 'sounds/items/Deconstruct.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("You lay down a [option_names[selected_index]]."))
