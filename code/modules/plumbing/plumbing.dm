SUBSYSTEM_DEF(plumbing)
	name = "Plumbing"
	wait = 2 SECONDS
	flags = SS_BACKGROUND

	var/list/obj/machinery/plumbing/machines = list()
	var/list/datum/plumbing_network/all_networks = list()
	var/dirty = FALSE

/datum/controller/subsystem/plumbing/Initialize()
	. = ..()
	dirty = TRUE

/datum/controller/subsystem/plumbing/proc/register(obj/machinery/plumbing/machine)
	machines |= machine
	dirty = TRUE

/datum/controller/subsystem/plumbing/proc/unregister(obj/machinery/plumbing/machine)
	machines -= machine
	dirty = TRUE

/datum/controller/subsystem/plumbing/fire()
	if(dirty)
		rebuild_networks()
	for(var/datum/plumbing_network/network in all_networks)
		if(network && length(network.members))
			network.process()

/datum/controller/subsystem/plumbing/proc/rebuild_networks()
	dirty = FALSE
	var/list/old_members = list()
	for(var/obj/machinery/plumbing/machine in machines)
		if(!machine)
			continue
		var/datum/plumbing_network/old = machine.network
		if(old)
			LAZYADD(old_members[old], machine)
		machine.network = null
	for(var/datum/plumbing_network/old in old_members)
		old.members = list()

	var/list/visited = list()
	var/list/final_networks = list()
	for(var/obj/machinery/plumbing/start in machines)
		if(!start || (start in visited) || !isturf(start.loc))
			continue
		var/list/component = list()
		var/list/queue = list(start)
		visited |= start
		while(length(queue))
			var/obj/machinery/plumbing/current = queue[1]
			queue.Cut(1, 2)
			component |= current
			for(var/obj/machinery/plumbing/other in machines)
				if(!other || (other in visited) || !isturf(other.loc))
					continue
				if(current.z != other.z)
					continue
				if(get_dist(current, other) > 1)
					continue
				visited |= other
				queue |= other
		var/datum/plumbing_network/chosen
		var/best_overlap = 0
		for(var/datum/plumbing_network/candidate in old_members)
			var/overlap = 0
			for(var/obj/machinery/plumbing/member in component)
				if(member in old_members[candidate])
					overlap++
			if(overlap > best_overlap)
				best_overlap = overlap
				chosen = candidate
		if(!chosen)
			chosen = new /datum/plumbing_network()
		for(var/obj/machinery/plumbing/member in component)
			chosen.add_member(member)
		final_networks |= chosen

	for(var/datum/plumbing_network/old in old_members)
		if(!(old in final_networks))
			qdel(old)

	all_networks = list()
	for(var/datum/plumbing_network/network in final_networks)
		if(length(network.members))
			all_networks |= network
		else
			qdel(network)

/datum/plumbing_network
	var/list/obj/machinery/plumbing/members = list()
	var/obj/effect/plumbing_buffer/buffer_holder
	var/datum/reagents/buffer

/datum/plumbing_network/New()
	. = ..()
	buffer_holder = new(null)
	buffer = buffer_holder.create_reagents(3000)

/datum/plumbing_network/Destroy()
	QDEL_NULL(buffer_holder)
	buffer = null
	members = null
	return ..()

/datum/plumbing_network/proc/add_member(obj/machinery/plumbing/machine)
	if(!machine)
		return
	LAZYADD(members, machine)
	machine.network = src

/datum/plumbing_network/proc/process()
	if(!buffer || !length(members))
		return
	var/obj/machinery/plumbing/hub = members[1]
	if(hub && isturf(hub.loc) && buffer_holder.loc != hub.loc)
		buffer_holder.forceMove(hub.loc)
	var/has_reactor = FALSE
	for(var/obj/machinery/plumbing/machine in members)
		if(machine.reactor)
			has_reactor = TRUE
		machine.plumbing_process(src)
	if(has_reactor && buffer.my_atom && buffer.my_atom.loc)
		HANDLE_REACTIONS(buffer)
	else
		UNQUEUE_REACTIONS(buffer)

/obj/effect/plumbing_buffer
	name = "reagent pipeline"
	invisibility = 101
	anchored = TRUE
	density = FALSE

/obj/machinery/plumbing
	name = "reagent pipe"
	desc = "A length of insulated pipe for carrying liquid reagents. Connect pumps, drains, and reaction chambers to form a pipeline."
	icon = 'icons/obj/pipes.dmi'
	icon_state = ""
	anchored = TRUE
	density = FALSE
	layer = 2.4

	var/datum/plumbing_network/network
	var/reactor = FALSE

/obj/machinery/plumbing/Initialize()
	. = ..()
	if(SSplumbing)
		SSplumbing.register(src)

/obj/machinery/plumbing/Destroy()
	if(SSplumbing)
		SSplumbing.unregister(src)
	network = null
	return ..()

/obj/machinery/plumbing/proc/plumbing_process(datum/plumbing_network/network)
	return

/obj/machinery/plumbing/examine(mob/user)
	. = ..()
	if(network && network.buffer)
		. += SPAN_NOTICE("The pipeline contains: [network.buffer.get_reagents()].")

/obj/machinery/plumbing/reagent_pump
	name = "reagent pump"
	desc = "Pressurises reagents from its reservoir into the connected pipeline. Pour reagents in with a container."
	icon_state = ""
	color = "#5cff8a"
	density = TRUE
	var/transfer_rate = 20

/obj/machinery/plumbing/reagent_pump/Initialize()
	. = ..()
	create_reagents(300)

/obj/machinery/plumbing/reagent_pump/plumbing_process(datum/plumbing_network/network)
	if(!network.buffer || !reagents || reagents.total_volume <= 0)
		return
	var/amount = min(transfer_rate, reagents.total_volume, network.buffer.get_free_space())
	if(amount > 0)
		reagents.trans_to_holder(network.buffer, amount, 1, 0, 1)

/obj/machinery/plumbing/reagent_pump/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/reagent_containers) && I.reagents)
		var/poured = I.reagents.trans_to_holder(reagents, I.reagents.total_volume, 1, 0, 1)
		if(poured)
			to_chat(user, SPAN_NOTICE("You pour [poured] unit(s) into [src]."))
			return TRUE
	return ..()

/obj/machinery/plumbing/reagent_pump/examine(mob/user)
	. = ..()
	if(reagents)
		. += SPAN_NOTICE("Its reservoir holds: [reagents.get_reagents()].")

/obj/machinery/plumbing/reagent_drain
	name = "reagent drain"
	desc = "Draws reagents out of the connected pipeline into its own reservoir. Fill a container by using it on this."
	icon_state = ""
	color = "#ff6b6b"
	density = TRUE
	var/transfer_rate = 20

/obj/machinery/plumbing/reagent_drain/Initialize()
	. = ..()
	create_reagents(300)

/obj/machinery/plumbing/reagent_drain/plumbing_process(datum/plumbing_network/network)
	if(!network.buffer || !reagents || network.buffer.total_volume <= 0)
		return
	var/amount = min(transfer_rate, network.buffer.total_volume, reagents.get_free_space())
	if(amount > 0)
		network.buffer.trans_to_holder(reagents, amount, 1, 0, 1)

/obj/machinery/plumbing/reagent_drain/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/reagent_containers) && I.reagents)
		var/filled = reagents.trans_to_holder(I.reagents, reagents.total_volume, 1, 0, 0)
		if(filled)
			to_chat(user, SPAN_NOTICE("You fill [I] with [filled] unit(s) from [src]."))
			return TRUE
	return ..()

/obj/machinery/plumbing/reagent_drain/examine(mob/user)
	. = ..()
	if(reagents)
		. += SPAN_NOTICE("Its reservoir holds: [reagents.get_reagents()].")

/obj/machinery/plumbing/reaction_chamber
	name = "reaction chamber"
	desc = "Forces reagents flowing through the pipeline to react as they pass. Any pipeline containing one continuously reacts its contents."
	icon_state = ""
	color = "#ffd24d"
	density = TRUE
	reactor = TRUE
