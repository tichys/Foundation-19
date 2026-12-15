// SCP-610 - The Hideous Without (Overhaul)
// Port of DS13-2.0 Marker/Corruption/Biomass systems adapted for SCP-610
// Core object acts as hive mind, ghost players control via camera mobs,
// corruption spreads as flesh creep, biomass economy drives growth

// ============================================================================
// TURF VAR
// ============================================================================

/turf
	var/scp610_corrupted = FALSE

/turf/proc/is_scp610_corrupted()
	return scp610_corrupted

// ============================================================================
// ITEM VAR
// ============================================================================

/obj/item
	var/biomass_value = 0

/obj/item/food/biomass_value = 5
/obj/item/food/meat/biomass_value = 10
/obj/item/food/grown/biomass_value = 3
/obj/item/organ/biomass_value = 15
/obj/item/bodypart/biomass_value = 12

/proc/item_is_hot(obj/item/I)
	if(!I)
		return 0
	if(istype(I, /obj/item/weldingtool))
		var/obj/item/weldingtool/W = I
		return W.welding ? 1 : 0
	if(istype(I, /obj/item/flame/lighter))
		var/obj/item/flame/lighter/L = I
		return L.lit ? 1 : 0
	if(istype(I, /obj/item/flame/match))
		var/obj/item/flame/match/M = I
		return M.burnt ? 0 : (M.lit ? 1 : 0)
	return 0

// ============================================================================
// SIGNALS
// ============================================================================

#define COMSIG_TURF_SCP610_CORRUPTED "comsig_turf_scp610_corrupted"
#define COMSIG_TURF_SCP610_UNCORRUPTED "comsig_turf_scp610_uncorrupted"

// ============================================================================
// DEFINES
// ============================================================================

#define SCP610_CREEP_GROW    1
#define SCP610_CREEP_SPREAD  2
#define SCP610_CREEP_DECAY   3
#define SCP610_CREEP_IDLE    4

#define SCP610_CORE_INACTIVE   0
#define SCP610_CORE_DORMANT    1
#define SCP610_CORE_ACTIVE     2
#define SCP610_CORE_EXPANDED   3
#define SCP610_CORE_CRITICAL   4

#define SCP610_CREEP_INTEGRITY_PER_SECOND 3
#define SCP610_CREEP_MAX_INTEGRITY 20
#define SCP610_CREEP_MIN_ALPHA 20
#define SCP610_CREEP_MAX_ALPHA 185
#define SCP610_CREEP_SPREAD_INTERVAL 2 SECONDS

#define SCP610_BIOMASS_BASELINE_INCOME 0.3
#define SCP610_BIOMASS_START_CORE 250
#define SCP610_BIOMASS_START_GHOST 50
#define SCP610_BIOMASS_SIGNAL_PERCENT 0.1

#define SCP610_HIVE_WILL_MAX 900
#define SCP610_HIVE_WILL_MAX_MASTER 4500
#define SCP610_HIVE_WILL_REGEN 1.5
#define SCP610_HIVE_WILL_REGEN_MASTER 3

#define SCP610_GHOST_JOIN_RANGE 7

// ============================================================================
// SUBSYSTEM
// ============================================================================

SUBSYSTEM_DEF(scp610)
	name = "SCP-610 Processing"
	wait = 2 SECONDS
	priority = 50
	flags = SS_NO_INIT

	var/list/cores = list()
	var/list/creep_to_process = list()
	var/list/structures_to_process = list()

/datum/controller/subsystem/scp610/stat_entry(msg)
	msg = "C:[length(cores)] Cr:[length(creep_to_process)] St:[length(structures_to_process)]"
	return ..()

/datum/controller/subsystem/scp610/fire(resumed = FALSE)
	var/current_tick = world.time

	for(var/obj/structure/scp610_core/core in cores)
		if(QDELETED(core))
			cores -= core
			continue
		core.process_biomass()

	// These lists persist; entries stay registered for their whole lifetime
	// and remove themselves on Destroy.
	var/list/current_creep = creep_to_process.Copy()
	for(var/obj/structure/scp610_creep/creep in current_creep)
		if(QDELETED(creep))
			creep_to_process -= creep
			continue
		creep.process_spread(current_tick)

	var/list/current_structures = structures_to_process.Copy()
	for(var/obj/structure/scp610_flesh_structure/structure in current_structures)
		if(QDELETED(structure))
			structures_to_process -= structure
			continue
		structure.process_growth()

// ============================================================================
// BIOMASS SOURCE DATUM
// ============================================================================

/datum/scp610_biomass_source
	var/remaining_mass = -1
	var/mass_per_tick = 1
	var/datum/source_datum = null
	var/obj/structure/scp610_core/master

/datum/scp610_biomass_source/New(obj/structure/scp610_core/core)
	master = core

/datum/scp610_biomass_source/proc/absorb_biomass(delta_time)
	var/amount = mass_per_tick * delta_time
	if(remaining_mass >= 0)
		amount = min(amount, remaining_mass)
		remaining_mass -= amount
		if(remaining_mass <= 0 && remaining_mass > -1)
			on_biomass_depletion()
	return amount

/datum/scp610_biomass_source/proc/on_biomass_depletion()
	if(master)
		master.remove_biomass_source(src)
	qdel(src)

/datum/scp610_biomass_source/Destroy()
	if(master)
		master.remove_biomass_source(src)
	master = null
	source_datum = null
	return ..()

/datum/scp610_biomass_source/baseline
	mass_per_tick = SCP610_BIOMASS_BASELINE_INCOME
	remaining_mass = -1

/datum/scp610_biomass_source/harvester
	mass_per_tick = 0
	remaining_mass = -1
	var/range = 7
	var/activated = FALSE
	var/activation_delay = 60 SECONDS
	var/activation_time = 0

/datum/scp610_biomass_source/harvester/New(obj/structure/scp610_core/core)
	..()
	activation_time = world.time + activation_delay

/datum/scp610_biomass_source/harvester/absorb_biomass(delta_time)
	if(!activated)
		if(world.time >= activation_time)
			activated = TRUE
		else
			return 0
	mass_per_tick = 0
	if(master && !QDELETED(master))
		var/turf/T = get_turf(master)
		if(T)
			for(var/obj/item/I in range(range, T))
				if(I.biomass_value > 0)
					mass_per_tick += I.biomass_value * 0.1
	return ..()

/datum/scp610_biomass_source/maw
	mass_per_tick = 0
	remaining_mass = -1
	var/accumulated_biomass = 0
	var/consumption_rate = 0.05

/datum/scp610_biomass_source/maw/absorb_biomass(delta_time)
	if(accumulated_biomass <= 0)
		return 0
	var/amount = min(accumulated_biomass * consumption_rate * delta_time, accumulated_biomass)
	accumulated_biomass -= amount
	return amount

/datum/scp610_biomass_source/maw/proc/add_biomass(amount)
	accumulated_biomass += amount

// ============================================================================
// FLESH NODE DATUM
// ============================================================================

/datum/scp610_flesh_node
	var/remaining_weed_amount = 25
	var/control_range = 5
	var/atom/parent = null
	var/obj/structure/scp610_core/core = null
	var/list/controlled_creep = list()

/datum/scp610_flesh_node/New(atom/parent_atom, obj/structure/scp610_core/marker)
	parent = parent_atom
	core = marker
	if(core)
		core.register_node(src)
	var/turf/T = get_turf(parent)
	if(T)
		core?.place_creep(T, src)

/datum/scp610_flesh_node/Destroy()
	if(core)
		core.unregister_node(src)
	for(var/obj/structure/scp610_creep/creep in controlled_creep)
		creep.on_master_delete()
	controlled_creep.Cut()
	parent = null
	core = null
	return ..()

/datum/scp610_flesh_node/proc/can_support_new_creep()
	return remaining_weed_amount > 0

/datum/scp610_flesh_node/proc/on_creep_created(obj/structure/scp610_creep/creep)
	remaining_weed_amount--
	controlled_creep += creep

/datum/scp610_flesh_node/proc/on_creep_destroyed(obj/structure/scp610_creep/creep)
	remaining_weed_amount++
	controlled_creep -= creep

/datum/scp610_flesh_node/proc/is_in_range(turf/T)
	if(!parent || !T)
		return FALSE
	return get_dist(get_turf(parent), T) <= control_range

/datum/scp610_flesh_node/atom_node
	remaining_weed_amount = 49
	control_range = 7

/datum/scp610_flesh_node/atom_node/core
	remaining_weed_amount = 49
	control_range = 7

// ============================================================================
// SCP-610 CORE (The Heart of the Flesh)
// ============================================================================

/obj/structure/scp610_core
	name = "SCP-610 Mass"
	desc = "A pulsating mass of flesh and bone. It radiates an aura of malice and disease. The heart of the infection."
	icon = 'icons/SCP/newscp610/scp_610_structure_128x128.dmi'
	icon_state = "static"
	pixel_x = -48
	pixel_y = -48
	density = TRUE
	anchored = TRUE
	plane = OBJ_PLANE
	layer = ABOVE_OBJ_LAYER
	health_max = 500

	var/core_state = SCP610_CORE_INACTIVE
	var/obj/item/reagent_containers/glass/bottle/scp610/source_bottle = null

	var/core_biomass = 0
	var/ghost_biomass = 0
	var/biomass_invested = 0
	var/signal_biomass_percent = SCP610_BIOMASS_SIGNAL_PERCENT
	var/last_biomass_income = 0
	var/list/datum/scp610_biomass_source/biomass_sources = list()

	var/list/ghosts = list()
	var/list/flesh_mobs = list()
	var/list/datum/scp610_flesh_node/nodes = list()
	var/list/spawn_atoms = list()
	var/list/flesh_structures = list()

	var/datum/scp610_flesh_node/core_node = null
	var/last_process_time = 0
	var/spread_timer = 0

	var/hive_will = 0
	var/hive_will_max = SCP610_HIVE_WILL_MAX
	var/hive_will_regen = SCP610_HIVE_WILL_REGEN

	var/list/infected_mobs = list()
	var/total_infections = 0
	var/session_start_time = 0
	var/signal_biomass = 0
	var/cognitohazard_cost = 2
	var/cognitohazard_range = 10

/obj/structure/scp610_core/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "SCP-610", SCP_KETER, "610")
	session_start_time = world.time
	SSscp610.cores += src
	update_icon()

/obj/structure/scp610_core/Destroy()
	SSscp610.cores -= src
	if(!length(SSscp610.cores))
		for(var/mob/dead/observer/O in GLOB.player_list)
			remove_verb(O, /mob/dead/observer/proc/join_scp610_hive)
	for(var/datum/scp610_flesh_node/node as anything in nodes)
		qdel(node)
	nodes.Cut()
	for(var/datum/scp610_biomass_source/source as anything in biomass_sources)
		qdel(source)
	biomass_sources.Cut()
	for(var/mob/camera/scp610_ghost/ghost as anything in ghosts)
		ghost.on_core_destroyed()
	ghosts.Cut()
	QDEL_NULL(core_node)
	QDEL_NULL(SCP)
	source_bottle = null
	return ..()

/obj/structure/scp610_core/on_update_icon()
	. = ..()
	switch(core_state)
		if(SCP610_CORE_INACTIVE)
			icon_state = "static"
			set_light(0)
		if(SCP610_CORE_DORMANT)
			icon_state = "static"
			set_light(0.5, 1, 2, 2, COLOR_RED)
		if(SCP610_CORE_ACTIVE)
			icon_state = "pulsing"
			set_light(0.7, 2, 4, 2, COLOR_RED)
		if(SCP610_CORE_EXPANDED)
			icon_state = "bursting"
			set_light(0.85, 2, 6, 2, COLOR_RED)
		if(SCP610_CORE_CRITICAL)
			icon_state = "burst"
			set_light(1, 3, 8, 2, COLOR_RED)

/obj/structure/scp610_core/proc/activate()
	if(core_state != SCP610_CORE_INACTIVE && core_state != SCP610_CORE_DORMANT)
		return
	core_state = SCP610_CORE_ACTIVE
	core_biomass = SCP610_BIOMASS_START_CORE
	ghost_biomass = SCP610_BIOMASS_START_GHOST
	add_biomass_source(/datum/scp610_biomass_source/baseline)
	add_biomass_source(/datum/scp610_biomass_source/harvester)
	core_node = new /datum/scp610_flesh_node/atom_node/core(src, src)
	spawn_atoms += src
	log_game("SCP-610 breached: core activated.")
	update_icon()
	log_game("SCP-610 core activated; ghosts notified.")

/obj/structure/scp610_core/proc/place_structure(structure_type, turf/T, mob/camera/scp610_ghost/placer)
	if(!istype(T))
		return FALSE
	var/obj/structure/scp610_creep/creep = locate() in T
	if(!creep)
		return FALSE
	var/static/list/structure_costs = list(
		/obj/structure/scp610_flesh_structure/nest = 120,
		/obj/structure/scp610_flesh_structure/growth_node = 80,
		/obj/structure/scp610_flesh_structure/eye = 60,
		/obj/structure/scp610_flesh_structure/cyst = 40,
		/obj/structure/scp610_flesh_structure/maw = 100,
		/obj/structure/scp610_flesh_structure/snare = 30,
		/obj/structure/scp610_flesh_structure/cluster = 50,
	)
	var/cost = structure_costs[structure_type] || 0
	if(placer?.is_master)
		if(core_biomass < cost)
			return FALSE
		core_biomass -= cost
	else
		if(ghost_biomass < cost)
			return FALSE
		ghost_biomass -= cost
	var/obj/structure/scp610_flesh_structure/structure = new structure_type(T)
	structure.core = src
	structure.post_place()
	flesh_structures += structure
	SSscp610.structures_to_process += structure
	return TRUE

/obj/structure/scp610_core/proc/tick_cognitohazard()
	if(core_state < SCP610_CORE_ACTIVE)
		return
	if(signal_biomass < cognitohazard_cost)
		return
	var/strength_multiplier = clamp(core_biomass / 50, 0.1, 1.0)
	for(var/mob/living/carbon/human/H in range(cognitohazard_range, src))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.has_status_effect(/datum/status_effect/scp610_infection))
			continue
		var/distance = get_dist(src, get_turf(H))
		if(distance > cognitohazard_range || distance < 1)
			continue
		var/distance_ratio = distance / cognitohazard_range
		var/effective_chance = (1 - distance_ratio) * 15 * strength_multiplier
		if(!prob(effective_chance))
			continue
		if(signal_biomass < cognitohazard_cost)
			break
		var/accumulation_amount = 0
		if(distance <= 3)
			accumulation_amount = 8 * strength_multiplier
		else if(distance <= 7)
			accumulation_amount = 4 * strength_multiplier
		else
			accumulation_amount = 2 * strength_multiplier
		if(accumulation_amount > 0)
			H.apply_status_effect(/datum/status_effect/cognitohazard_exposure, "scp610", accumulation_amount)
			signal_biomass -= cognitohazard_cost

/obj/structure/scp610_core/proc/use_hive_will(amount)
	if(hive_will < amount)
		return FALSE
	hive_will -= amount
	return TRUE

/obj/structure/scp610_core/proc/ability_flesh_mend()
	var/cost = 200
	if(!use_hive_will(cost))
		return FALSE
	visible_message(SPAN_DANGER("[src] pulses with regenerative energy!"))
	for(var/mob/living/simple_animal/hostile/scp610_fleshman/F in range(10, src))
		if(F.stat != DEAD)
			F.adjustBruteLoss(-50)
	for(var/mob/living/simple_animal/hostile/scp610_flesh_walker/W in range(10, src))
		if(W.stat != DEAD)
			W.adjustBruteLoss(-50)
	for(var/obj/structure/scp610_flesh_structure/S in range(10, src))
		if(S != src)
			S.restore_health(50, BRUTE)
	hive_mind_message("Hive Will", "Flesh Mend invoked. The flesh is restored.")
	return TRUE

/obj/structure/scp610_core/proc/ability_devouring_wave()
	var/cost = 300
	if(!use_hive_will(cost))
		return FALSE
	visible_message(SPAN_DANGER("[src] unleashes a wave of grasping tendrils!"))
	for(var/mob/living/L in range(5, src))
		if(L.stat == DEAD || L.faction == "scp610")
			continue
		L.adjustToxLoss(15)
		L.Weaken(3)
		L.visible_message(SPAN_DANGER("[L] is grasped by tendrils from [src]!"), SPAN_USERDANGER("Fleshy tendrils grip and tear at you!"))
	hive_mind_message("Hive Will", "Devouring Wave invoked. The flesh consumes.")
	return TRUE

/obj/structure/scp610_core/proc/ability_infest_burst()
	var/cost = 150
	if(!use_hive_will(cost))
		return FALSE
	visible_message(SPAN_DANGER("[src] bursts with infectious spores!"))
	var/spread_count = 0
	for(var/turf/T in RANGE_TURFS(src, 4))
		if(T.density)
			continue
		var/obj/structure/scp610_creep/existing = locate() in T
		if(!existing)
			if(place_creep(T))
				spread_count++
			if(spread_count >= 12)
				break
	hive_mind_message("Hive Will", "Infest Burst invoked. The corruption spreads.")
	return TRUE

/obj/structure/scp610_core/proc/change_core_biomass(amount)
	core_biomass = max(0, core_biomass + amount)

/obj/structure/scp610_core/proc/change_ghost_biomass(amount)
	ghost_biomass = max(0, ghost_biomass + amount)

/obj/structure/scp610_core/proc/add_biomass_source(source_type, datum/source)
	var/datum/scp610_biomass_source/source_datum = new source_type(src)
	if(source)
		source_datum.source_datum = source
	biomass_sources += source_datum
	return source_datum

/obj/structure/scp610_core/proc/remove_biomass_source(datum/scp610_biomass_source/source)
	biomass_sources -= source

/obj/structure/scp610_core/proc/register_node(datum/scp610_flesh_node/node)
	nodes += node

/obj/structure/scp610_core/proc/unregister_node(datum/scp610_flesh_node/node)
	nodes -= node

/obj/structure/scp610_core/proc/find_node_for_turf(turf/T)
	var/datum/scp610_flesh_node/best_node = null
	var/best_dist = 999
	for(var/datum/scp610_flesh_node/node as anything in nodes)
		if(QDELETED(node) || !node.can_support_new_creep())
			continue
		if(node.is_in_range(T))
			var/d = get_dist(get_turf(node.parent), T)
			if(d < best_dist)
				best_dist = d
				best_node = node
	return best_node

/obj/structure/scp610_core/proc/place_creep(turf/T, datum/scp610_flesh_node/node)
	if(!istype(T) || T.density)
		return FALSE
	if(isspaceturf(T))
		return FALSE
	// No blast-door exclusion here: closed doors are dense and already
	// rejected, and creep must be able to sit on an OPEN shutter tile to
	// spread across it.
	var/obj/structure/scp610_creep/existing = locate() in T
	if(existing)
		// Structures must be placed on creep, so a node's own turf is always
		// occupied. When a node explicitly claims this tile, it takes the
		// creep over instead of failing; that creep becomes its spread origin.
		if(node && existing.master_node != node)
			existing.assign_master(node)
			SSscp610.creep_to_process += existing
		return FALSE
	if(!node)
		node = find_node_for_turf(T)
	if(!node || !node.can_support_new_creep())
		return FALSE
	var/obj/structure/scp610_creep/creep = new /obj/structure/scp610_creep(T)
	// assign_master already credits the creep against the node.
	creep.assign_master(node)
	SSscp610.creep_to_process += creep
	return TRUE

/obj/structure/scp610_core/proc/process_biomass()
	if(core_state < SCP610_CORE_ACTIVE)
		return
	last_biomass_income = 0
	for(var/datum/scp610_biomass_source/source as anything in biomass_sources)
		if(QDELETED(source))
			biomass_sources -= source
			continue
		var/income = source.absorb_biomass(2) // SS wait is 2s
		last_biomass_income += income
		var/ghost_share = income * signal_biomass_percent
		var/core_share = income - ghost_share
		change_core_biomass(core_share)
		change_ghost_biomass(ghost_share)
		signal_biomass += ghost_share
		biomass_invested += income
	check_core_evolution()
	heal_nearby_flesh()
	regen_hive_will()
	tick_cognitohazard()

/obj/structure/scp610_core/proc/check_core_evolution()
	var/flesh_count = length(flesh_mobs) + length(flesh_structures)
	switch(core_state)
		if(SCP610_CORE_ACTIVE)
			if(biomass_invested >= 500 || flesh_count >= 5)
				core_state = SCP610_CORE_EXPANDED
				update_icon()
		if(SCP610_CORE_EXPANDED)
			if(biomass_invested >= 1500 || flesh_count >= 15)
				core_state = SCP610_CORE_CRITICAL
				update_icon()

/obj/structure/scp610_core/proc/regen_hive_will()
	if(core_state < SCP610_CORE_ACTIVE)
		return
	var/regen = hive_will_regen
	if(length(ghosts) > 0)
		for(var/mob/camera/scp610_ghost/ghost as anything in ghosts)
			if(ghost.is_master)
				regen += SCP610_HIVE_WILL_REGEN_MASTER
				break
	hive_will = min(hive_will + regen, hive_will_max)
	if(core_state >= SCP610_CORE_EXPANDED)
		hive_will_max = SCP610_HIVE_WILL_MAX_MASTER

/obj/structure/scp610_core/proc/heal_nearby_flesh()
	for(var/mob/living/simple_animal/hostile/scp610_fleshman/F in range(7, src))
		if(F.stat != DEAD)
			F.adjustBruteLoss(-5)
	for(var/mob/living/simple_animal/hostile/scp610_flesh_walker/W in range(7, src))
		if(W.stat != DEAD)
			W.adjustBruteLoss(-5)

/obj/structure/scp610_core/proc/register_flesh_mob(mob/living/M)
	flesh_mobs += M

/obj/structure/scp610_core/proc/unregister_flesh_mob(mob/living/M)
	flesh_mobs -= M

/obj/structure/scp610_core/proc/register_ghost(mob/camera/scp610_ghost/ghost)
	ghosts += ghost

/obj/structure/scp610_core/proc/unregister_ghost(mob/camera/scp610_ghost/ghost)
	ghosts -= ghost

/obj/structure/scp610_core/proc/hive_mind_message(sender, message)
	var/formatted = SPAN_DEADSAY("<b>\[SCP-610 Hive\] [sender]:</b> [message]")
	for(var/mob/camera/scp610_ghost/ghost as anything in ghosts)
		to_chat(ghost, formatted)
	for(var/mob/living/M as anything in flesh_mobs)
		if(M.client)
			to_chat(M, formatted)
	for(var/mob/dead/observer/O in GLOB.player_list)
		to_chat(O, formatted)

/obj/structure/scp610_core/attackby(obj/item/I, mob/living/user, params)
	if(item_is_hot(I) > 0)
		damage_health(30, BURN)
		to_chat(user, SPAN_DANGER("You burn [src]! The flesh recoils!"))
		return
	if(istype(I, /obj/item/reagent_containers))
		var/obj/item/reagent_containers/RC = I
		if(RC.reagents?.has_reagent(/datum/reagent/water/holywater, 10))
			damage_health(50, BURN)
			to_chat(user, SPAN_DANGER("You splash holy water on [src]! It burns intensely!"))
			return
	return ..()

/obj/structure/scp610_core/proc/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	if(damage_type == BURN)
		playsound(src, 'sounds/items/Welder.ogg', 50, TRUE)
	else
		playsound(src, 'sounds/effects/splat.ogg', 50, TRUE)

// Killing the core triggers recontainment: structures decay, ghosts freed.
/obj/structure/scp610_core/handle_death_change(new_death_state)
	..()
	if(new_death_state)
		on_death()

/obj/structure/scp610_core/proc/on_death()
	core_state = SCP610_CORE_INACTIVE
	log_game("SCP-610 recontained: core destroyed.")
	visible_message(SPAN_DANGER("[src] collapses into a pile of inert, decaying flesh!"))
	for(var/datum/scp610_flesh_node/node as anything in nodes)
		qdel(node)
	nodes.Cut()
	for(var/obj/structure/scp610_flesh_structure/structure as anything in flesh_structures)
		structure.enter_decay()
	for(var/mob/camera/scp610_ghost/ghost as anything in ghosts)
		to_chat(ghost, SPAN_DEADSAY("The core has been destroyed! You are released."))
		ghost.on_core_destroyed()
	ghosts.Cut()
	if(source_bottle)
		source_bottle.containment_status = SCP_CONTAINED
	qdel(src)

/obj/structure/scp610_core/examine(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	. += SPAN_NOTICE("Current state: ")
	switch(core_state)
		if(SCP610_CORE_INACTIVE)
			. += SPAN_NOTICE("Dormant. No active spread detected.")
		if(SCP610_CORE_DORMANT)
			. += SPAN_WARNING("Stirring. The flesh is beginning to awaken.")
		if(SCP610_CORE_ACTIVE)
			. += SPAN_DANGER("ACTIVE. The flesh is spreading!")
		if(SCP610_CORE_EXPANDED)
			. += SPAN_USERDANGER("EXPANDED. Biomass is growing rapidly!")
		if(SCP610_CORE_CRITICAL)
			. += SPAN_USERDANGER("CRITICAL MASS. Full breach protocols required!")
	. += SPAN_NOTICE("Core biomass: [round(core_biomass)] | Ghost biomass: [round(ghost_biomass)]")
	. += SPAN_NOTICE("Flesh creatures: [length(flesh_mobs)] | Structures: [length(flesh_structures)]")

// ============================================================================
// FLESH CREEP (Spreading Corruption)
// ============================================================================

/obj/structure/scp610_creep
	name = "flesh creep"
	desc = "A creeping mass of flesh and sinew. It pulses with unnatural life."
	icon = 'icons/SCP/newscp610/flesh_tile.dmi'
	icon_state = "flesh_tile-0"
	layer = TURF_LAYER
	plane = OBJ_PLANE
	density = FALSE
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = SCP610_CREEP_MIN_ALPHA
	health_max = SCP610_CREEP_MAX_INTEGRITY
	health_resistances = list(BRUTE = 0.25, BURN = 1.5)

	var/datum/scp610_flesh_node/master_node = null
	var/state = SCP610_CREEP_GROW
	var/dirs_to_spread = 0
	var/last_spread_time = 0
	var/turf/my_turf = null

/obj/structure/scp610_creep/Initialize()
	. = ..()
	my_turf = get_turf(src)
	if(my_turf)
		my_turf.scp610_corrupted = TRUE
		SEND_SIGNAL(my_turf, COMSIG_TURF_SCP610_CORRUPTED)
	update_dirs_to_spread()
	update_icon()

/obj/structure/scp610_creep/Destroy()
	if(master_node)
		master_node.on_creep_destroyed(src)
		master_node = null
	SSscp610.creep_to_process -= src
	if(my_turf)
		var/obj/structure/scp610_creep/other = locate() in my_turf
		if(!other || other == src)
			my_turf.scp610_corrupted = FALSE
			SEND_SIGNAL(my_turf, COMSIG_TURF_SCP610_UNCORRUPTED)
	my_turf = null
	return ..()

/obj/structure/scp610_creep/proc/assign_master(datum/scp610_flesh_node/new_node)
	if(master_node == new_node)
		return
	if(master_node)
		master_node.on_creep_destroyed(src)
	master_node = new_node
	if(master_node)
		master_node.on_creep_created(src)
		if(state == SCP610_CREEP_DECAY)
			state = SCP610_CREEP_GROW
	else
		state = SCP610_CREEP_DECAY

/obj/structure/scp610_creep/proc/on_master_delete()
	master_node = null
	if(!find_new_master())
		state = SCP610_CREEP_DECAY

/obj/structure/scp610_creep/proc/find_new_master()
	if(!my_turf)
		return FALSE
	var/obj/structure/scp610_core/core = locate() in range(20, src)
	if(!core)
		return FALSE
	var/datum/scp610_flesh_node/node = core.find_node_for_turf(my_turf)
	if(node)
		assign_master(node)
		state = SCP610_CREEP_GROW
		return TRUE
	return FALSE

/obj/structure/scp610_creep/proc/update_dirs_to_spread()
	dirs_to_spread = 0
	if(!my_turf)
		return
	// Cardinal spread only: diagonal spread crosses wall/door corners.
	// Closed doors are dense and block spread; open doorways are passable,
	// so creep flows through them (and the door tile itself).
	for(var/dir in list(NORTH, SOUTH, EAST, WEST))
		var/turf/neighbor = get_step(my_turf, dir)
		if(!neighbor || !istype(neighbor) || neighbor.density)
			continue
		if(isspaceturf(neighbor))
			continue
		if(locate(/obj/structure/scp610_creep) in neighbor)
			continue
		dirs_to_spread |= dir

/obj/structure/scp610_creep/proc/process_spread(current_tick)
	switch(state)
		if(SCP610_CREEP_GROW)
			var/integrity_percent = health_current / health_max
			alpha = SCP610_CREEP_MIN_ALPHA + (SCP610_CREEP_MAX_ALPHA - SCP610_CREEP_MIN_ALPHA) * integrity_percent
			queue_icon_update()
			restore_health(SCP610_CREEP_INTEGRITY_PER_SECOND * 2, BRUTE)
			if(health_current >= health_max)
				state = SCP610_CREEP_SPREAD
				update_dirs_to_spread()
		if(SCP610_CREEP_SPREAD)
			if(!master_node || !master_node.core)
				state = SCP610_CREEP_DECAY
				return
			if(current_tick < last_spread_time + SCP610_CREEP_SPREAD_INTERVAL)
				return
			if(!dirs_to_spread)
				state = SCP610_CREEP_IDLE
				return
			if(!master_node.can_support_new_creep())
				return
			var/list/possible_dirs = list()
			for(var/dir in GLOB.alldirs)
				if(dirs_to_spread & dir)
					possible_dirs += dir
			if(!length(possible_dirs))
				state = SCP610_CREEP_IDLE
				return
			var/spread_dir = pick(possible_dirs)
			var/turf/target = get_step(my_turf, spread_dir)
			if(target && master_node.is_in_range(target))
				master_node.core.place_creep(target, master_node)
			last_spread_time = current_tick
			update_dirs_to_spread()
			queue_icon_update()
		if(SCP610_CREEP_DECAY)
			damage_health(SCP610_CREEP_INTEGRITY_PER_SECOND * 2, BURN)
			if(QDELETED(src)) // handle_death_change already removed us
				return
			if(health_current <= 0)
				qdel(src)
				return
			var/integrity_percent = health_current / health_max
			alpha = SCP610_CREEP_MIN_ALPHA * integrity_percent
			queue_icon_update()
		if(SCP610_CREEP_IDLE)
			update_dirs_to_spread()
			if(dirs_to_spread)
				state = SCP610_CREEP_SPREAD

/obj/structure/scp610_creep/on_update_icon()
	. = ..()
	if(!my_turf)
		return
	// flesh_tile.dmi autotiles use BYOND dir values for cardinals
	// (N=1, S=2, E=4, W=8) plus diagonal bits (NE=16, SE=32, SW=64, NW=128).
	var/connections = 0
	for(var/dir in list(NORTH, SOUTH, EAST, WEST))
		var/turf/neighbor = get_step(my_turf, dir)
		if(neighbor && (locate(/obj/structure/scp610_creep) in neighbor))
			connections |= dir
	var/diagonals = 0
	for(var/dirdir in list(NORTHEAST, SOUTHEAST, SOUTHWEST, NORTHWEST))
		var/turf/neighbor = get_step(my_turf, dirdir)
		if(neighbor && (locate(/obj/structure/scp610_creep) in neighbor))
			diagonals |= dirdir
	if(diagonals)
		// No initializer on a static that reads src vars: DM evaluates static
		// initializers at world startup where src is null, and the runtime
		// aborts the whole global init chain (using_map never initializes).
		var/static/list/valid_states
		if(!valid_states)
			valid_states = icon_states(icon)
		var/state_with_diagonals = "flesh_tile-[connections | diagonals]"
		if(state_with_diagonals in valid_states)
			icon_state = state_with_diagonals
			return
	icon_state = "flesh_tile-[connections]"

/obj/structure/scp610_creep/Crossed(atom/movable/AM)
	. = ..()
	if(!isliving(AM))
		return
	var/mob/living/L = AM
	if(L.stat == DEAD)
		return
	if(L.faction == "scp610")
		return
	if(istype(L, /mob/living/simple_animal/hostile/scp610_fleshman) || istype(L, /mob/living/simple_animal/hostile/scp610_flesh_walker))
		return
	if(prob(5))
		scp610_infect(L, 5)

/obj/structure/scp610_creep/attackby(obj/item/I, mob/living/user, params)
	if(item_is_hot(I) > 0)
		damage_health(50, BURN)
		to_chat(user, SPAN_DANGER("You burn the flesh away!"))
		return TRUE
	return ..()

// Burned-through creep sloughs off the turf.
/obj/structure/scp610_creep/handle_death_change(new_death_state)
	..()
	if(new_death_state)
		qdel(src)

/obj/structure/scp610_creep/bullet_act(obj/item/projectile/P, def_zone)
	if(P.damage_type == BURN)
		damage_health(P.damage * 2, BURN)
	else
		damage_health(P.damage * 0.25, P.damage_type)
	return 0

// ============================================================================
// FLESH STRUCTURES (Base + Subtypes)
// ============================================================================

/obj/structure/scp610_flesh_structure
	name = "flesh structure"
	desc = "An organic structure grown from SCP-610 biomass."
	icon = 'icons/SCP/newscp610/structure.dmi'
	density = FALSE
	anchored = TRUE
	health_max = 100

	var/obj/structure/scp610_core/core = null
	var/state = SCP610_CREEP_GROW
	var/cost = 0
	var/marker_only = FALSE
	var/can_place_in_sight = FALSE
	var/require_wall = FALSE
	var/same_distance = 0

/obj/structure/scp610_flesh_structure/Initialize()
	. = ..()
	var/turf/T = get_turf(src)
	var/obj/structure/scp610_creep/creep = locate() in T
	if(creep)
		state = SCP610_CREEP_GROW
	else
		state = SCP610_CREEP_DECAY

/obj/structure/scp610_flesh_structure/Destroy()
	if(core)
		core.flesh_structures -= src
	SSscp610.structures_to_process -= src
	core = null
	return ..()

/obj/structure/scp610_creep/proc/enter_decay()
	state = SCP610_CREEP_DECAY

/obj/structure/scp610_flesh_structure/proc/enter_decay()
	state = SCP610_CREEP_DECAY

/obj/structure/scp610_flesh_structure/proc/post_place()
	// Called by place_structure() after core is assigned; Initialize() runs
	// before the placer sets core, so core-dependent setup happens here.
	return

/obj/structure/scp610_flesh_structure/proc/process_growth()
	switch(state)
		if(SCP610_CREEP_GROW)
			restore_health(3, BRUTE)
		if(SCP610_CREEP_DECAY)
			damage_health(3, BURN)
			if(QDELETED(src)) // handle_death_change already removed us
				return
			if(health_current <= 0)
				qdel(src)

/obj/structure/scp610_flesh_structure/attackby(obj/item/I, mob/living/user, params)
	if(item_is_hot(I) > 0)
		damage_health(40, BURN)
		to_chat(user, SPAN_DANGER("You burn the flesh structure!"))
		return TRUE
	return ..()

// F19 health system leaves atoms at 0 HP instead of deleting them;
// flesh collapses when killed.
/obj/structure/scp610_flesh_structure/handle_death_change(new_death_state)
	..()
	if(new_death_state)
		visible_message(SPAN_DANGER("\The [src] collapses into a pile of decaying flesh!"))
		qdel(src)

// --- Flesh Nest (Spawner) ---
/obj/structure/scp610_flesh_structure/nest
	name = "flesh nest"
	desc = "A pulsating organic mass that seems to birth flesh creatures."
	icon_state = "nest"
	density = TRUE
	health_max = 200
	cost = 110
	marker_only = TRUE
	var/spawn_timer = null
	var/spawn_cooldown = 300 SECONDS
	var/max_spawned = 2
	var/list/spawned_mobs = list()

/obj/structure/scp610_flesh_structure/nest/Initialize()
	. = ..()
	start_spawning()

/obj/structure/scp610_flesh_structure/nest/Destroy()
	deltimer(spawn_timer)
	for(var/mob/M as anything in spawned_mobs)
		if(!QDELETED(M))
			unregister_spawned(M)
	return ..()

/obj/structure/scp610_flesh_structure/nest/proc/start_spawning()
	// First spawn attempt comes quickly so a fresh nest is visibly working;
	// repeat attempts stay on the slow loop.
	addtimer(CALLBACK(src, PROC_REF(try_spawn)), 60 SECONDS, TIMER_UNIQUE)
	spawn_timer = addtimer(CALLBACK(src, PROC_REF(try_spawn)), spawn_cooldown, TIMER_LOOP | TIMER_UNIQUE)

/obj/structure/scp610_flesh_structure/nest/proc/try_spawn()
	if(state == SCP610_CREEP_DECAY || !core || QDELETED(core))
		return
	clean_spawned_list()
	if(length(spawned_mobs) >= max_spawned)
		return
	var/turf/T = get_turf(src)
	var/mob/living/spawned
	if(prob(60))
		spawned = new /mob/living/simple_animal/hostile/scp610_fleshman(T)
	else
		spawned = new /mob/living/simple_animal/hostile/scp610_flesh_walker(T)
	if(spawned && core)
		core.register_flesh_mob(spawned)
		spawned_mobs += spawned
		RegisterSignal(spawned, COMSIG_PARENT_QDELETING, PROC_REF(on_spawned_deleted))
		visible_message(SPAN_DANGER("\The [src] shudders and births \a [spawned]!"))

/obj/structure/scp610_flesh_structure/nest/proc/clean_spawned_list()
	for(var/mob/M as anything in spawned_mobs)
		if(QDELETED(M))
			spawned_mobs -= M

/obj/structure/scp610_flesh_structure/nest/proc/on_spawned_deleted(mob/source)
	SIGNAL_HANDLER
	unregister_spawned(source)

/obj/structure/scp610_flesh_structure/nest/proc/unregister_spawned(mob/M)
	spawned_mobs -= M
	if(core)
		core.unregister_flesh_mob(M)
	UnregisterSignal(M, COMSIG_PARENT_QDELETING)

// --- Flesh Maw (Body Consumer) ---
/obj/structure/scp610_flesh_structure/maw
	name = "flesh maw"
	desc = "A gaping maw in the floor, lined with teeth. It hungers."
	icon_state = "maw"
	density = FALSE
	health_max = 150
	cost = 40
	marker_only = TRUE
	same_distance = 1
	var/consume_delay = 3 SECONDS
	var/biomass_per_body = 50
	var/datum/scp610_biomass_source/maw/biomass_source = null

/obj/structure/scp610_flesh_structure/maw/post_place()
	if(!biomass_source && core)
		biomass_source = core.add_biomass_source(/datum/scp610_biomass_source/maw)

/obj/structure/scp610_flesh_structure/maw/Crossed(atom/movable/AM)
	. = ..()
	if(istype(AM, /obj/item))
		var/obj/item/I = AM
		if(I.biomass_value > 0)
			if(biomass_source)
				biomass_source.add_biomass(I.biomass_value)
			qdel(I)
			return
	if(!isliving(AM))
		return
	var/mob/living/L = AM
	if(L.faction == "scp610")
		return
	if(L.stat == DEAD)
		consume_body(L)
		return
	if(!L.buckled)
		L.buckled = src
		L.visible_message(SPAN_DANGER("[L] is grabbed by [src]!"), SPAN_USERDANGER("[src] grabs you!"))
		addtimer(CALLBACK(src, PROC_REF(consume_victim), L), consume_delay)

/obj/structure/scp610_flesh_structure/maw/proc/consume_victim(mob/living/victim)
	if(QDELETED(victim) || QDELETED(src))
		return
	if(!victim.buckled || victim.buckled != src)
		return
	victim.adjustToxLoss(20)
	if(victim.stat == DEAD || victim.health <= 0)
		consume_body(victim)
	else
		addtimer(CALLBACK(src, PROC_REF(consume_victim), victim), consume_delay)

/obj/structure/scp610_flesh_structure/maw/proc/consume_body(mob/living/body)
	if(QDELETED(body))
		return
	if(biomass_source)
		biomass_source.add_biomass(biomass_per_body)
	if(core)
		core.total_infections++
	body.visible_message(SPAN_DANGER("[src] consumes [body]!"))
	qdel(body)

// --- Flesh Growth Node (Extends Spread) ---
/obj/structure/scp610_flesh_structure/growth_node
	name = "flesh node"
	desc = "A thick mass of flesh that pulses with energy. The corruption spreads from here."
	icon = 'icons/SCP/newscp610/scp_610_structure.dmi'
	icon_state = "flesh_pillar"
	density = TRUE
	health_max = 150
	cost = 40
	var/datum/scp610_flesh_node/node = null

/obj/structure/scp610_flesh_structure/growth_node/post_place()
	if(!node && core)
		node = new /datum/scp610_flesh_node/atom_node(src, core)

/obj/structure/scp610_flesh_structure/growth_node/Destroy()
	QDEL_NULL(node)
	return ..()

/obj/structure/scp610_flesh_structure/growth_node/process_growth()
	..()
	if(state == SCP610_CREEP_GROW)
		icon_state = "flesh_pillar_idle"
	else if(state == SCP610_CREEP_DECAY)
		icon_state = "flesh_pillar_attack"

// --- Flesh Eye (Surveillance) ---
/obj/structure/scp610_flesh_structure/eye
	name = "flesh eye"
	desc = "A fleshy stalk with a single unblinking eye. It watches."
	icon = 'icons/SCP/newscp610/scp_610_32x32.dmi'
	icon_state = "eyeball"
	density = FALSE
	health_max = 50
	cost = 15
	can_place_in_sight = TRUE
	var/detection_range = 4
	var/alert_cooldown = 60 SECONDS
	var/last_alert = 0

/obj/structure/scp610_flesh_structure/eye/process_growth()
	..()
	if(state != SCP610_CREEP_GROW)
		return
	if(world.time < last_alert + alert_cooldown)
		return
	for(var/mob/living/carbon/human/H in range(detection_range, src))
		if(H.stat == DEAD || H.faction == "scp610")
			continue
		if(core)
			core.hive_mind_message("Flesh Eye", "Intruder detected near [get_area_name(src)]!")
		last_alert = world.time
		icon_state = "eyeball_blink"
		addtimer(CALLBACK(src, PROC_REF(refresh_icon)), 1 SECONDS)
		break

/obj/structure/scp610_flesh_structure/eye/proc/refresh_icon()
	icon_state = "eyeball"

// --- Flesh Cyst (Trap) ---
/obj/structure/scp610_flesh_structure/cyst
	name = "flesh cyst"
	desc = "A swollen cyst on the wall. It looks ready to burst."
	icon = 'icons/SCP/newscp610/scp_610_32x32.dmi'
	icon_state = "spikes_idle"
	density = FALSE
	health_max = 60
	cost = 15
	require_wall = TRUE
	same_distance = 2
	var/fire_cooldown = 8 SECONDS
	var/last_fire = 0
	var/damage = 25

/obj/structure/scp610_flesh_structure/cyst/process_growth()
	..()
	if(state != SCP610_CREEP_GROW)
		return
	if(world.time < last_fire + fire_cooldown)
		return
	var/list/targets = list()
	for(var/mob/living/L in range(5, src))
		if(L.stat == DEAD || L.faction == "scp610")
			continue
		targets += L
	if(length(targets))
		var/mob/living/target = pick(targets)
		target.adjustFireLoss(damage)
		target.visible_message(SPAN_DANGER("[src] fires a glob of acid at [target]!"), SPAN_USERDANGER("You're hit by acid!"))
		last_fire = world.time
		icon_state = "spikes_stabbing"
		addtimer(CALLBACK(src, PROC_REF(refresh_icon)), 2 SECONDS)

/obj/structure/scp610_flesh_structure/cyst/proc/refresh_icon()
	icon_state = "spikes_idle"

// --- Flesh Snare (Slowing Trap) ---
/obj/structure/scp610_flesh_structure/snare
	name = "flesh snare"
	desc = "A patch of viscous flesh on the ground. It clings to anything that steps on it."
	icon = 'icons/SCP/newscp610/structure.dmi'
	icon_state = "corruption-1"
	density = FALSE
	health_max = 40
	cost = 20
	can_place_in_sight = TRUE

/obj/structure/scp610_flesh_structure/snare/Crossed(atom/movable/AM)
	. = ..()
	if(!isliving(AM))
		return
	var/mob/living/L = AM
	if(L.faction == "scp610")
		return
	L.Weaken(5 SECONDS)
	L.visible_message(SPAN_DANGER("[L] gets stuck in [src]!"), SPAN_USERDANGER("The flesh wraps around your legs!"))
	scp610_infect(L, 10)

// --- Flesh Cluster (Defensive Barrier) ---
/obj/structure/scp610_flesh_structure/cluster
	name = "flesh cluster"
	desc = "A dense mass of hardened flesh and bone. It blocks passage and lashes out at intruders."
	icon = 'icons/SCP/newscp610/scp_610_structures48x48.dmi'
	icon_state = "flesh_cluster"
	density = TRUE
	health_max = 300
	cost = 60
	marker_only = TRUE
	var/attack_damage = 12
	var/attack_cooldown = 3 SECONDS
	var/last_attack = 0

/obj/structure/scp610_flesh_structure/cluster/process_growth()
	..()
	if(state != SCP610_CREEP_GROW)
		icon_state = "flesh_cluster"
		return
	if(world.time < last_attack + attack_cooldown)
		return
	for(var/mob/living/L in range(1, src))
		if(L.stat == DEAD || L.faction == "scp610")
			continue
		L.adjustBruteLoss(attack_damage)
		L.visible_message(SPAN_DANGER("[src] lashes out at [L]!"), SPAN_USERDANGER("[src] strikes you with bony protrusions!"))
		last_attack = world.time
		icon_state = "flesh_cluster_idle"
		addtimer(CALLBACK(src, PROC_REF(refresh_icon)), 1 SECONDS)
		break

/obj/structure/scp610_flesh_structure/cluster/proc/refresh_icon()
	icon_state = "flesh_cluster"

// ============================================================================
// SCP-610 GHOST CONTROLLER (Phase 2)
// ============================================================================

/mob/camera/scp610_ghost
	name = "SCP-610 Hive Ghost"
	desc = "A ghostly presence within the SCP-610 hive mind."
	icon = 'icons/mob/screen_gen.dmi'
	icon_state = "marker"
	invisibility = INVISIBILITY_OBSERVER
	sight = SEE_TURFS
	density = FALSE
	hud_type = /datum/hud
	see_invisible = SEE_INVISIBLE_LIVING
	layer = FLY_LAYER
	faction = "scp610"
	mouse_opacity = MOUSE_OPACITY_ICON

	var/is_master = FALSE
	var/obj/structure/scp610_core/my_core = null
	var/datum/action/scp610/scp610_hive_comm/comm_action
	var/datum/action/scp610/scp610_place_nest/place_nest_action
	var/datum/action/scp610/scp610_place_growth_node/place_growth_action
	var/datum/action/scp610/scp610_place_eye/place_eye_action
	var/datum/action/scp610/scp610_place_cyst/place_cyst_action
	var/datum/action/scp610/scp610_place_maw/place_maw_action
	var/datum/action/scp610/scp610_place_snare/place_snare_action
	var/datum/action/scp610/scp610_place_cluster/place_cluster_action
	var/datum/action/scp610/scp610_hive_flesh_mend/flesh_mend_action
	var/datum/action/scp610/scp610_hive_devouring_wave/devouring_wave_action
	var/datum/action/scp610/scp610_hive_infest_burst/infest_burst_action
	var/datum/action/scp610/scp610_jump_core/jump_core_action
	var/datum/action/scp610/scp610_release/release_action

// 610 hive buttons composite two icons: the standard F19 button chrome
// (bg_default in actions.dmi) plus the ability art from the 610 DMI.
/atom/movable/screen/movable/action_button/scp610
	var/datum/action/scp610/scp_action

/atom/movable/screen/movable/action_button/scp610/UpdateIcon()
	if(!owner)
		return
	scp_action = owner
	icon = 'icons/hud/actions.dmi'
	icon_state = owner.background_icon_state
	cut_overlays()
	if(scp_action.ability_icon && scp_action.ability_icon_state)
		var/image/img = image(scp_action.ability_icon, src, scp_action.ability_icon_state)
		img.pixel_x = 0
		img.pixel_y = 0
		add_overlay(img)
	if(!owner.IsAvailable())
		color = rgb(128,0,0,128)
	else
		color = rgb(255,255,255,255)

/mob/camera/scp610_ghost/Initialize()
	. = ..()
	comm_action = new(src)
	comm_action.Grant(src)
	jump_core_action = new(src)
	jump_core_action.Grant(src)
	release_action = new(src)
	release_action.Grant(src)
	if(is_master)
		grant_structure_actions()
	update_action_buttons()

/mob/camera/scp610_ghost/proc/grant_structure_actions()
	place_nest_action = new(src)
	place_nest_action.Grant(src)
	place_growth_action = new(src)
	place_growth_action.Grant(src)
	place_eye_action = new(src)
	place_eye_action.Grant(src)
	place_cyst_action = new(src)
	place_cyst_action.Grant(src)
	place_maw_action = new(src)
	place_maw_action.Grant(src)
	place_snare_action = new(src)
	place_snare_action.Grant(src)
	place_cluster_action = new(src)
	place_cluster_action.Grant(src)
	flesh_mend_action = new(src)
	flesh_mend_action.Grant(src)
	devouring_wave_action = new(src)
	devouring_wave_action.Grant(src)
	infest_burst_action = new(src)
	infest_burst_action.Grant(src)
	update_action_buttons()

/mob/camera/scp610_ghost/proc/revoke_structure_actions()
	QDEL_NULL(place_nest_action)
	QDEL_NULL(place_growth_action)
	QDEL_NULL(place_eye_action)
	QDEL_NULL(place_cyst_action)
	QDEL_NULL(place_maw_action)
	QDEL_NULL(place_snare_action)
	QDEL_NULL(place_cluster_action)
	QDEL_NULL(flesh_mend_action)
	QDEL_NULL(devouring_wave_action)
	QDEL_NULL(infest_burst_action)

/mob/camera/scp610_ghost/Destroy()
	if(my_core)
		my_core.unregister_ghost(src)
		my_core = null
	QDEL_NULL(comm_action)
	QDEL_NULL(jump_core_action)
	QDEL_NULL(release_action)
	revoke_structure_actions()
	return ..()

/mob/camera/scp610_ghost/Login()
	. = ..()
	if(!. || !client)
		return FALSE
	to_chat(src, SPAN_WARNING("<b>You are an SCP-610 Hive Ghost!</b>"))
	to_chat(src, SPAN_NOTICE("You serve the flesh. Spread the corruption, place structures on creep, and protect the core."))
	to_chat(src, SPAN_NOTICE("Use your action buttons to place flesh structures and communicate with the hive mind."))
	to_chat(src, SPAN_NOTICE("You can only move across corrupted tiles. Stay close to the flesh."))
	update_perception()

/mob/camera/scp610_ghost/update_action_buttons()
	if(!hud_used || !client)
		return
	if(hud_used.hud_shown != 1)
		return
	
	client.screen -= hud_used.hide_actions_toggle
	for(var/datum/action/A in actions)
		if(A.button)
			client.screen -= A.button
	
	if(hud_used.action_buttons_hidden)
		if(!hud_used.hide_actions_toggle)
			hud_used.hide_actions_toggle = new(hud_used)
			hud_used.hide_actions_toggle.UpdateIcon()
		if(!hud_used.hide_actions_toggle.moved)
			hud_used.hide_actions_toggle.screen_loc = hud_used.ButtonNumberToScreenCoords(1)
		client.screen += hud_used.hide_actions_toggle
		return
	
	var/button_number = 0
	for(var/datum/action/A in actions)
		button_number++
		if(!A.button)
			var/atom/movable/screen/movable/action_button/N
			if(istype(A, /datum/action/scp610))
				N = new /atom/movable/screen/movable/action_button/scp610(hud_used)
			else
				N = new(hud_used)
			N.owner = A
			A.button = N
		var/atom/movable/screen/movable/action_button/B = A.button
		B.UpdateIcon()
		B.SetName(A.UpdateName())
		client.screen += B
		if(!B.moved)
			B.screen_loc = hud_used.ButtonNumberToScreenCoords(button_number)
			hud_used.SetButtonCoords(B, button_number)

/mob/camera/scp610_ghost/proc/update_perception()
	var/turf/T = get_turf(src)
	var/obj/structure/scp610_creep/creep = locate() in T
	if(creep || is_master)
		sight = SEE_TURFS | SEE_MOBS | SEE_OBJS
	else
		sight = SEE_TURFS
	if(client)
		client.color = null

/mob/camera/scp610_ghost/Move(NewLoc, Dir = 0)
	if(!my_core)
		return FALSE
	if(!isturf(NewLoc))
		return FALSE
	var/obj/structure/scp610_creep/creep = locate() in NewLoc
	if(!creep && !is_master)
		var/dist = get_dist(NewLoc, get_turf(my_core))
		if(dist > 20)
			return FALSE
	forceMove(NewLoc)
	update_perception()
	return TRUE

/mob/camera/scp610_ghost/proc/on_core_destroyed()
	my_core = null
	if(client)
		to_chat(src, SPAN_DEADSAY("The core has been destroyed. You are released from the hive."))
		ghostize()
	qdel(src)

/mob/camera/scp610_ghost/Logout()
	..()
	if(my_core)
		my_core.unregister_ghost(src)
	qdel(src)

/mob/camera/scp610_ghost/get_status_tab_items()
	. = ..()
	if(my_core)
		. += "Core Biomass: [my_core.core_biomass]"
		. += "Ghost Biomass: [my_core.ghost_biomass]"
		. += "Hive Will: [round(my_core.hive_will)]/[my_core.hive_will_max]"
		. += "Core State: [my_core.core_state]"
		. += "Flesh Mobs: [length(my_core.flesh_mobs)]"
		. += "Structures: [length(my_core.flesh_structures)]"
	. += "Master: [is_master ? "Yes" : "No"]"

/mob/camera/scp610_ghost/proc/try_place_structure(structure_type)
	if(!my_core)
		to_chat(src, SPAN_WARNING("You have no core!"))
		return FALSE
	var/turf/T = get_turf(src)
	if(!T)
		to_chat(src, SPAN_WARNING("You are nowhere!"))
		return FALSE
	if(!my_core.place_structure(structure_type, T, src))
		to_chat(src, SPAN_WARNING("Cannot place that structure here. Ensure you are on creep and have enough biomass."))
		return FALSE
	var/static/list/structure_names = list(
		/obj/structure/scp610_flesh_structure/nest = "Flesh Nest",
		/obj/structure/scp610_flesh_structure/growth_node = "Growth Node",
		/obj/structure/scp610_flesh_structure/eye = "Flesh Eye",
		/obj/structure/scp610_flesh_structure/cyst = "Acid Cyst",
		/obj/structure/scp610_flesh_structure/maw = "Flesh Maw",
		/obj/structure/scp610_flesh_structure/snare = "Flesh Snare",
		/obj/structure/scp610_flesh_structure/cluster = "Flesh Cluster",
	)
	var/name = structure_names[structure_type] || "structure"
	my_core.hive_mind_message(src, "placed a [name] at [get_area_name(T, TRUE)]")
	return TRUE

// --- Ghost join verb for dead players ---

/mob/dead/observer/proc/join_scp610_hive()
	set name = "Join SCP-610 Hive"
	set category = "SCP-610"
	var/found_core = FALSE
	var/obj/structure/scp610_core/best_core
	for(var/obj/structure/scp610_core/core in SSscp610.cores)
		if(core.core_state >= SCP610_CORE_ACTIVE)
			found_core = TRUE
			best_core = core
			break
	if(!found_core)
		to_chat(usr, SPAN_WARNING("No active SCP-610 cores exist."))
		return
	if(alert(usr, "Join the SCP-610 hive mind as a ghost controller?", "SCP-610", "Yes", "No") != "Yes")
		return
	var/mob/camera/scp610_ghost/ghost = new(get_turf(best_core))
	ghost.my_core = best_core
	best_core.register_ghost(ghost)
	if(length(best_core.ghosts) == 1)
		ghost.is_master = TRUE
	ghost.key = usr.key
	ghost.forceMove(get_turf(best_core))
	if(ghost.is_master)
		ghost.grant_structure_actions()
		to_chat(ghost, SPAN_WARNING("<b>You are the Master Ghost of the SCP-610 hive mind!</b>"))
		to_chat(ghost, SPAN_NOTICE("You can place structures using core biomass. You are the primary architect of the flesh."))
	else
		to_chat(ghost, SPAN_NOTICE("You are a drone ghost. You can spread creep and observe. The master ghost places structures."))

// --- Action: Hive Mind Communication ---

// Shared base for all SCP-610 hive actions: F19 renders button chrome from
// icons/hud/actions.dmi (bg_default) and overlays the ability art.
/datum/action/scp610
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	background_icon_state = "bg_default"
	var/ability_icon = 'icons/SCP/newscp610/FleshThatHatesButtons.dmi'
	var/ability_icon_state = ""

/datum/action/scp610/scp610_hive_comm
	ability_icon_state = "flesh_hivemind"
	action_type = AB_INNATE
	name = "Hive Mind Communication"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_hive_comm/Activate()
	var/message = input(owner, "Speak to the hive mind:", "Hive Mind") as text|null
	if(!message || !owner)
		return
	var/mob/camera/scp610_ghost/G = owner
	if(G.my_core)
		G.my_core.hive_mind_message(owner, message)

// --- Action: Place Flesh Nest ---

/datum/action/scp610/scp610_place_nest
	ability_icon_state = "flesh_construct"
	action_type = AB_INNATE
	name = "Place Flesh Nest (110 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_nest/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/nest)

// --- Action: Place Growth Node ---

/datum/action/scp610/scp610_place_growth_node
	ability_icon_state = "flesh_infest"
	action_type = AB_INNATE
	name = "Place Growth Node (40 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_growth_node/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/growth_node)

// --- Action: Place Flesh Eye ---

/datum/action/scp610/scp610_place_eye
	ability_icon_state = "flesh_regurgitate"
	action_type = AB_INNATE
	name = "Place Flesh Eye (15 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_eye/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/eye)

// --- Action: Place Acid Cyst ---

/datum/action/scp610/scp610_place_cyst
	ability_icon_state = "flesh_infest"
	action_type = AB_INNATE
	name = "Place Acid Cyst (15 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_cyst/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/cyst)

// --- Action: Place Flesh Maw ---

/datum/action/scp610/scp610_place_maw
	ability_icon_state = "devour"
	action_type = AB_INNATE
	name = "Place Flesh Maw (40 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_maw/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/maw)

// --- Action: Place Flesh Snare ---

/datum/action/scp610/scp610_place_snare
	ability_icon_state = "flesh_whip"
	action_type = AB_INNATE
	name = "Place Flesh Snare (20 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_snare/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/snare)

// --- Action: Place Flesh Cluster ---

/datum/action/scp610/scp610_place_cluster
	ability_icon_state = "flesh_construct"
	action_type = AB_INNATE
	name = "Place Flesh Cluster (60 biomass)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_place_cluster/Activate()
	var/mob/camera/scp610_ghost/G = owner
	G.try_place_structure(/obj/structure/scp610_flesh_structure/cluster)

// --- Action: Jump to Core ---

/datum/action/scp610/scp610_jump_core
	ability_icon_state = "flesh_hivemind"
	action_type = AB_INNATE
	name = "Jump to Core"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_jump_core/Activate()
	var/mob/camera/scp610_ghost/G = owner
	if(!G.my_core || QDELETED(G.my_core))
		to_chat(owner, SPAN_WARNING("No core to jump to!"))
		return
	G.forceMove(get_turf(G.my_core))
	to_chat(owner, SPAN_NOTICE("You shift your perspective to the core."))

// --- Action: Release from Hive ---

/datum/action/scp610/scp610_release
	ability_icon_state = "flesh_transfer"
	action_type = AB_INNATE
	name = "Release from Hive"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_release/Activate()
	if(alert(owner, "Leave the SCP-610 hive mind? You will become a ghost again.", "Release", "Stay", "Leave") != "Leave")
		return
	var/mob/camera/scp610_ghost/G = owner
	if(G.my_core)
		G.my_core.unregister_ghost(G)
	// Free the bottle/menu slot for another claimant if the hive still lives.
	if(G.my_core?.SCP)
		G.my_core.SCP.possessed = FALSE
	G.ghostize()

// --- Hive Will Ability: Flesh Mend ---

/datum/action/scp610/scp610_hive_flesh_mend
	ability_icon_state = "flesh_mend"
	action_type = AB_INNATE
	name = "Flesh Mend (200 Will)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_hive_flesh_mend/Activate()
	var/mob/camera/scp610_ghost/G = owner
	if(!G.my_core)
		to_chat(owner, SPAN_WARNING("No core connected!"))
		return
	if(!G.my_core.ability_flesh_mend())
		to_chat(owner, SPAN_WARNING("Not enough Hive Will! Need 200."))

// --- Hive Will Ability: Devouring Wave ---

/datum/action/scp610/scp610_hive_devouring_wave
	ability_icon_state = "devour"
	action_type = AB_INNATE
	name = "Devouring Wave (300 Will)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_hive_devouring_wave/Activate()
	var/mob/camera/scp610_ghost/G = owner
	if(!G.my_core)
		to_chat(owner, SPAN_WARNING("No core connected!"))
		return
	if(!G.my_core.ability_devouring_wave())
		to_chat(owner, SPAN_WARNING("Not enough Hive Will! Need 300."))

// --- Hive Will Ability: Infest Burst ---

/datum/action/scp610/scp610_hive_infest_burst
	ability_icon_state = "flesh_infest"
	action_type = AB_INNATE
	name = "Infest Burst (150 Will)"
	background_icon_state = "bg_default"

/datum/action/scp610/scp610_hive_infest_burst/Activate()
	var/mob/camera/scp610_ghost/G = owner
	if(!G.my_core)
		to_chat(owner, SPAN_WARNING("No core connected!"))
		return
	if(!G.my_core.ability_infest_burst())
		to_chat(owner, SPAN_WARNING("Not enough Hive Will! Need 150."))

// ============================================================================
// SCP-610 STERILIZATION ARRAY

/obj/machinery/scp_recontainment/sterilizer
	name = "SCP-610 Sterilization Array"
	desc = "A high-heat sterilization field that burns SCP-610 creep and flesh in a radius and starves the core of biomass."
	icon_state = "atmos_equipment"
	target_designation = "610"
	activate_duration = 30 SECONDS
	var/purge_radius = 7

/obj/machinery/scp_recontainment/sterilizer/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpSterilizer", "SCP-610 STERILIZATION ARRAY")
		ui.open()

/obj/machinery/scp_recontainment/sterilizer/tgui_data(mob/user)
	var/list/data = list()
	data["active"] = active
	data["time_left"] = active ? max(0, round((active_until - world.time) / 10)) : 0
	var/corrected = 0
	for(var/obj/structure/scp610_core/core in range(purge_radius, src))
		corrected++
	data["cores_in_range"] = corrected
	return data

/obj/machinery/scp_recontainment/sterilizer/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "activate")
		start_activation(usr)
		return TRUE

/obj/machinery/scp_recontainment/sterilizer/on_activation(mob/user)
	visible_message(SPAN_WARNING("\The [src] roars to life, a wave of sterilizing heat washing outward!"))
	priority_announcement.Announce("SCP-610 sterilization array engaged. Purge field active.", "Containment Protocol")
	purge_area()

/obj/machinery/scp_recontainment/sterilizer/proc/purge_area()
	for(var/obj/structure/scp610_creep/creep in range(purge_radius, src))
		qdel(creep)
	for(var/obj/structure/scp610_flesh_structure/structure in range(purge_radius, src))
		qdel(structure)
	for(var/mob/living/simple_animal/hostile/flesh in range(purge_radius, src))
		if(istype(flesh, /mob/living/simple_animal/hostile/scp610_fleshman) || istype(flesh, /mob/living/simple_animal/hostile/scp610_flesh_walker) || istype(flesh, /mob/living/simple_animal/hostile/scp610_half_infested))
			qdel(flesh)
	for(var/obj/structure/scp610_core/core in range(purge_radius, src))
		core.change_core_biomass(-100)
		core.core_state = SCP610_CORE_DORMANT
		core.update_icon()

/obj/machinery/scp_recontainment/sterilizer/on_completion()
	var/recontained = FALSE
	for(var/obj/structure/scp610_core/core in range(purge_radius, src))
		core.core_state = SCP610_CORE_DORMANT
		core.core_biomass = 0
		core.update_icon()
		var/obj/item/reagent_containers/glass/bottle/scp610/bottle = core.source_bottle
		if(bottle && !QDELETED(bottle))
			bottle.containment_breached = FALSE
			if(bottle.spread_system)
				bottle.spread_system.spread_active = FALSE
		recontained = TRUE
	if(!recontained)
		visible_message(SPAN_NOTICE("\The [src] completes its cycle. No active SCP-610 mass remained in range."))
		return
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research("610") : null
	if(research)
		research.set_containment_status(SCP_CONTAINED)
	hook_scp_recontained("610", src)
	visible_message(SPAN_NOTICE("\The [src] completes its cycle. SCP-610 has been sterilized and returned to containment."))

