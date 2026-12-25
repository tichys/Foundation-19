// SCP-610 - The Hideous Without
// A highly contagious dermal infection that transforms organic matter into fleshy biomass
// Classified Keter; spreads via contact, creates hostile flesh creatures and structures

// ============================================================================
// SCP-610 CONTAINMENT BOTTLE
// ============================================================================

/obj/item/reagent_containers/glass/bottle/scp610
	name = "SCP-610"
	desc = "A sealed biocontainment vessel holding a sample of SCP-610. The flesh inside pulses with malign intent."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "bottle4"
	var/containment_breached = FALSE
	var/list/infected_targets = list()
	var/session_start_time = 0
	var/containment_status = SCP_CONTAINED
	/// Set while a ghost hive-controller exists; frees the menu slot on release.
	var/possessed = FALSE
	var/total_infections = 0
	var/spread_radius = 0

	var/datum/scp610_infection_system/infection_system
	var/datum/scp610_spread_system/spread_system

/obj/item/reagent_containers/glass/bottle/scp610/Initialize()
	. = ..()

	SCP = new /datum/scp(
		src,
		"SCP-610",
		SCP_KETER,
		"610",
		SCP_PLAYABLE | SCP_ROLEPLAY
	)
	SCP.min_time = 15 MINUTES
	SCP.min_playercount = 15

	infection_system = new /datum/scp610_infection_system(src)
	spread_system = new /datum/scp610_spread_system(src)
	session_start_time = world.time
	addtimer(CALLBACK(src, PROC_REF(tick_infection_loop)), 2 SECONDS, TIMER_LOOP)

/obj/item/reagent_containers/glass/bottle/scp610/Destroy()
	QDEL_NULL(infection_system)
	QDEL_NULL(spread_system)
	QDEL_NULL(SCP)
	return ..()

/obj/item/reagent_containers/glass/bottle/scp610/proc/tick_infection_loop()
	if(QDELETED(src))
		return
	infection_system?.tick_infections()
	infected_targets.Cut()

/obj/item/reagent_containers/glass/bottle/scp610/attack_self(mob/user)
	if(containment_breached)
		to_chat(user, SPAN_WARNING("The containment vessel is already open!"))
		return

	if(!isliving(user))
		return

	var/mob/living/L = user
	var/obj/item/I = L.get_active_hand()
	if(I != src)
		return

	containment_breached = TRUE
	visible_message(SPAN_DANGER("[user] breaks the seal on [src]! A horrible organic stench fills the air."))

	var/turf/T = get_turf(src)
	spread_system.begin_spread(T)

	var/obj/structure/scp610_core/core = new(T)
	core.source_bottle = src
	core.activate()
	SSscp610.cores += core

// Ghost "Take" from the SCP select menu: the ghost's consciousness is the
// spark that wakes the flesh. Breaks the seal (if intact), spawns and
// activates the core, and transfers the ghost into the hive as its master
// controller. SCP-610's player is the hive intelligence, not a creature.
/obj/item/reagent_containers/glass/bottle/scp610/do_possession(mob/observer/ghost/possessor)
	if(!istype(possessor))
		return FALSE
	if(possessed)
		return FALSE

	// Break the seal first if still intact -- this spawns the core.
	if(!containment_breached)
		containment_breached = TRUE
		visible_message(SPAN_DANGER("The seal on [src] shatters of its own accord! A horrible organic stench fills the air."))
		var/turf/T = get_turf(src)
		spread_system.begin_spread(T)
		var/obj/structure/scp610_core/core = new(T)
		core.source_bottle = src
		core.activate()
		SSscp610.cores += core

	// Find the activated core (the one we just spawned, or a pre-existing one).
	var/obj/structure/scp610_core/active_core = null
	for(var/obj/structure/scp610_core/core in SSscp610.cores)
		if(core.core_state >= 2) // SCP610_CORE_ACTIVE
			active_core = core
			break
	if(!active_core)
		to_chat(possessor, SPAN_WARNING("The flesh is dormant. The hive cannot wake here."))
		return FALSE

	// Become the hive's master controller.
	var/mob/camera/scp610_ghost/ghost = new(get_turf(active_core))
	ghost.my_core = active_core
	active_core.register_ghost(ghost)
	if(!length(active_core.ghosts) || active_core.ghosts[1] == ghost)
		ghost.is_master = TRUE
	ghost.key = possessor.key
	ghost.forceMove(get_turf(active_core))
	if(ghost.is_master)
		ghost.grant_structure_actions()
		to_chat(ghost, SPAN_WARNING("<b>You are the Master Ghost of the SCP-610 hive mind!</b>"))
		to_chat(ghost, SPAN_NOTICE("Place flesh structures on the creep using biomass. Spread the corruption. Protect the core."))
	else
		to_chat(ghost, SPAN_NOTICE("You are a drone ghost of the hive. Observe and spread. The master ghost places structures."))

	possessed = TRUE
	if(SCP)
		SCP.possessed = TRUE
		SCP.announce_possession()
		if(SCP.research && SCP.research.containment_status != SCP_BREACHED)
			SCP.research.set_containment_status(SCP_BREACHED)
	log_game("[key_name(possessor)] became the SCP-610 hive mind via ghost menu.")
	message_staff("[key_name_admin(possessor)] has become the SCP-610 hive mind.", 1)

	// The bottle's job is done; the hive lives without it.
	qdel(src)
	return TRUE

/obj/item/reagent_containers/glass/bottle/scp610/attack(mob/living/target, mob/living/user)
	if(!containment_breached)
		to_chat(user, SPAN_WARNING("The containment vessel is sealed. You must break the seal first."))
		return ..()

	if(!isliving(target) || target.stat == DEAD)
		return ..()

	infection_system?.attempt_infection(target, 80)
	visible_message(SPAN_DANGER("[user] splashes the contents of [src] onto [target]!"))
	to_chat(target, SPAN_USERDANGER("You feel a burning sensation as the flesh touches your skin!"))
	return ..()

/obj/item/reagent_containers/glass/bottle/scp610/examine(mob/user, distance)
	. = ..()
	if(containment_breached)
		to_chat(user, SPAN_DANGER("The seal has been broken. The sample is exposed."))
	else
		to_chat(user, SPAN_NOTICE("The biocontainment seal is intact."))

// ============================================================================
// SCP-610 INFECTION SYSTEM
// ============================================================================

/datum/scp610_infection_system
	var/obj/item/reagent_containers/glass/bottle/scp610/owner
	var/list/infected_mobs = list()
	var/infection_stages = list(
		"stage_1" = 60 SECONDS,
		"stage_2" = 90 SECONDS,
		"stage_3" = 120 SECONDS
	)

/datum/scp610_infection_system/New(obj/item/reagent_containers/glass/bottle/scp610/source)
	owner = source

/datum/scp610_infection_system/Destroy()
	owner = null
	infected_mobs.Cut()
	return ..()

/datum/scp610_infection_system/proc/attempt_infection(mob/living/carbon/human/target, probability = 40)
	if(!istype(target) || target.stat == DEAD)
		return FALSE

	if(target in infected_mobs)
		return FALSE

	if(prob(probability))
		infect_target(target)
		return TRUE

	to_chat(target, SPAN_WARNING("Your skin tingles where the substance touched, but the sensation fades."))
	return FALSE

/datum/scp610_infection_system/proc/infect_target(mob/living/carbon/human/target)
	if(!target || target.stat == DEAD)
		return

	infected_mobs += target
	owner?.total_infections++

	to_chat(target, SPAN_USERDANGER("Your skin begins to itch and burn terribly! Something is growing inside you..."))
	target.visible_message(SPAN_WARNING("[target] scratches at their skin frantically!"))

	target.adjustToxLoss(5)

	var/obj/item/organ/external/chest = target.get_organ(BP_CHEST)
	if(chest)
		target.infest_with_parasite(/obj/item/organ/internal/parasite/malignant_tumour, chest, 60)

	addtimer(CALLBACK(src, PROC_REF(progress_infection), target, "stage_1"), infection_stages["stage_1"])

/datum/scp610_infection_system/proc/progress_infection(mob/living/carbon/human/target, stage)
	if(!target || target.stat == DEAD || !(target in infected_mobs))
		return

	switch(stage)
		if("stage_1")
			to_chat(target, SPAN_USERDANGER("Your flesh is swelling and shifting! Horrible lumps are forming under your skin!"))
			target.adjustToxLoss(10)
			target.adjustToxLoss(15)
			target.visible_message(SPAN_DANGER("[target]'s skin is covered in hideous boils and lumps!"))

			addtimer(CALLBACK(src, PROC_REF(progress_infection), target, "stage_2"), infection_stages["stage_2"])

		if("stage_2")
			to_chat(target, SPAN_USERDANGER("The flesh is consuming you! Your body is no longer your own!"))
			target.adjustToxLoss(20)
			target.adjustToxLoss(25)

			var/mob/living/simple_animal/hostile/scp610_half_infested/half = new(get_turf(target))
			half.name = "[target.name] (Half-Infested)"

			target.visible_message(SPAN_DANGER("[target]'s body is being consumed by pulsating flesh!"))

			addtimer(CALLBACK(src, PROC_REF(progress_infection), target, "stage_3"), infection_stages["stage_3"])

		if("stage_3")
			transform_target(target)

/datum/scp610_infection_system/proc/transform_target(mob/living/carbon/human/target)
	if(!target || target.stat == DEAD)
		if(target in infected_mobs)
			infected_mobs -= target
		return

	var/turf/T = get_turf(target)
	if(!T)
		return

	var/roll = rand(1, 100)
	var/mob/living/simple_animal/hostile/flesh_mob

	if(roll <= 50)
		flesh_mob = new /mob/living/simple_animal/hostile/scp610_fleshman(T)
	else
		flesh_mob = new /mob/living/simple_animal/hostile/scp610_flesh_walker(T)

	if(flesh_mob)
		flesh_mob.name = "[target.name] (Flesh)"
		flesh_mob.desc = "What was once [target.name], now consumed by SCP-610."
		var/obj/structure/scp610_core/core = locate() in range(7, T)
		if(core)
			core.register_flesh_mob(flesh_mob)

	owner?.spread_system?.spread_flesh_turf(T)

	target.visible_message(SPAN_DANGER("[target] is consumed entirely by the flesh, transforming into a hideous creature!"))
	to_chat(target, SPAN_USERDANGER("Your mind dissolves into the flesh..."))

	target.ghostize()
	qdel(target)

	infected_mobs -= target

/datum/scp610_infection_system/proc/tick_infections()
	var/list/to_remove = list()
	for(var/mob/living/carbon/human/H in infected_mobs)
		if(H.stat == DEAD)
			to_remove += H
			continue
		if(prob(5))
			H.adjustToxLoss(2)
			H.adjustToxLoss(2)
	for(var/mob/M in to_remove)
		infected_mobs -= M

// ============================================================================
// SCP-610 SPREAD SYSTEM
// ============================================================================

/datum/scp610_spread_system
	var/obj/item/reagent_containers/glass/bottle/scp610/owner
	var/list/flesh_turfs = list()
	var/list/flesh_structures = list()
	var/spread_active = FALSE
	var/spread_cooldown = 0
	var/spread_cooldown_time = 45 SECONDS
	var/max_spread_radius = 7
	var/current_spread_radius = 0
	var/flesh_node_interval = 3

/datum/scp610_spread_system/New(obj/item/reagent_containers/glass/bottle/scp610/source)
	owner = source

/datum/scp610_spread_system/Destroy()
	owner = null
	flesh_turfs.Cut()
	flesh_structures.Cut()
	return ..()

/datum/scp610_spread_system/proc/begin_spread(turf/T)
	if(!T || spread_active)
		return

	spread_active = TRUE
	flesh_turfs += T

/datum/scp610_spread_system/proc/spread_flesh_turf(turf/T)
	if(!T)
		return

	var/obj/structure/scp610_core/core = locate() in range(7, T)
	if(core)
		core.place_creep(T)

/datum/scp610_spread_system/proc/place_flesh_structure(turf/T, structure_type)
	if(!T)
		return

	var/obj/structure/S = new structure_type(T)
	flesh_structures += S

/datum/scp610_spread_system/proc/get_center_turf()
	if(!owner)
		return null
	var/obj/structure/scp610_core/core = locate() in range(20, owner)
	if(core)
		return get_turf(core)
	if(length(flesh_turfs))
		return get_turf(flesh_turfs[1])
	return null

// ============================================================================
// SCP-610 FLESH MOB - FLESHMAN
// ============================================================================

/mob/living/simple_animal/hostile/scp610_fleshman
	name = "SCP-610 Fleshman"
	desc = "A shambling mass of mutated flesh. It was once human."
	icon = 'icons/SCP/newscp610/slasher.dmi'
	icon_state = "slasher"
	icon_living = "slasher"
	icon_dead = "slasher"
	icon_gib = "slasher"


	natural_weapon = /obj/item/natural_weapon/claws
	// TG melee 18-28 converted: averaged force 23 on claws

	faction = "scp610"



	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/scp610
	var/infection_chance = 30
	var/infection_cooldown = 0
	var/infection_cooldown_time = 20 SECONDS

/mob/living/simple_animal/hostile/scp610_fleshman/Initialize()
	. = ..()

/mob/living/simple_animal/hostile/scp610_fleshman/Destroy()
	return ..()

/mob/living/simple_animal/hostile/scp610_fleshman/death(gibbed)
	. = ..()
	qdel(src)

/mob/living/simple_animal/hostile/scp610_fleshman/proc/attempt_nearby_infection()
	for(var/mob/living/carbon/human/H in range(1, src))
		if(H.stat == DEAD)
			continue
		if(H.SCP)
			continue
		if(prob(infection_chance))
			visible_message(SPAN_DANGER("[src] grabs [H] with its fleshy appendages!"))
			scp610_infect(H, 60)
			break

/mob/living/simple_animal/hostile/scp610_fleshman/UnarmedAttack(atom/A)
	. = ..()
	if(. && ishuman(A) && prob(infection_chance))
		var/mob/living/carbon/human/H = A
		scp610_infect(H, 40)

/mob/living/simple_animal/hostile/scp610_fleshman/apply_melee_effects(atom/A)
	if(ishuman(A) && prob(infection_chance))
		var/mob/living/carbon/human/H = A
		if(H.stat != DEAD && !H.SCP)
			scp610_infect(H, 40)

/mob/living/simple_animal/hostile/scp610_fleshman/examine(mob/user)
	. = ..()
	if(iscarbon(user) && get_dist(user, src) <= 2)
		. += SPAN_WARNING("The flesh on this creature writhes and pulses with unnatural life. Do not touch it.")

// ============================================================================
// SCP-610 FLESH MOB - FLESHWALKER
// ============================================================================

/mob/living/simple_animal/hostile/scp610_flesh_walker
	name = "SCP-610 Fleshwalker"
	desc = "A horrifying abomination of flesh and bone, moving on spiky protrusions with terrifying speed."
	icon = 'icons/SCP/newscp610/leaper.dmi'
	icon_state = "body"
	icon_living = "body"
	icon_dead = "body_lying"
	icon_gib = "body"


	natural_weapon = /obj/item/natural_weapon/claws
	// TG melee 25-40 converted: averaged force 32 on claws

	faction = "scp610"



	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/scp610
	var/infection_chance = 45
	var/infection_cooldown = 0
	var/infection_cooldown_time = 15 SECONDS

/mob/living/simple_animal/hostile/scp610_flesh_walker/Initialize()
	. = ..()

/mob/living/simple_animal/hostile/scp610_flesh_walker/Destroy()
	return ..()

/mob/living/simple_animal/hostile/scp610_flesh_walker/death(gibbed)
	. = ..()
	qdel(src)

/mob/living/simple_animal/hostile/scp610_flesh_walker/proc/attempt_nearby_infection()
	for(var/mob/living/carbon/human/H in range(1, src))
		if(H.stat == DEAD)
			continue
		if(H.SCP)
			continue
		if(prob(infection_chance))
			visible_message(SPAN_DANGER("[src] impales [H] with a spiky protrusion!"))
			scp610_infect(H, 70)
			break

/mob/living/simple_animal/hostile/scp610_flesh_walker/UnarmedAttack(atom/A)
	. = ..()
	if(. && ishuman(A) && prob(infection_chance))
		var/mob/living/carbon/human/H = A
		scp610_infect(H, 50)

/mob/living/simple_animal/hostile/scp610_flesh_walker/apply_melee_effects(atom/A)
	if(ishuman(A) && prob(infection_chance))
		var/mob/living/carbon/human/H = A
		if(H.stat != DEAD && !H.SCP)
			scp610_infect(H, 50)

/mob/living/simple_animal/hostile/scp610_flesh_walker/examine(mob/user)
	. = ..()
	if(iscarbon(user) && get_dist(user, src) <= 2)
		. += SPAN_DANGER("Its spiky legs twitch with predatory anticipation. Getting closer would be fatal.")

// ============================================================================
// SCP-610 FLESH MOB - HALF-INFESTED
// ============================================================================

/mob/living/simple_animal/hostile/scp610_half_infested
	name = "SCP-610 Half-Infested"
	desc = "A human being consumed by SCP-610. Flesh bubbles and writhes across half their body."
	icon = 'icons/SCP/newscp610/puker.dmi'
	icon_state = "puker"
	icon_living = "puker"
	icon_dead = "puker"


	natural_weapon = /obj/item/natural_weapon/claws
	// TG melee 10-18 converted: averaged force 14 on claws

	faction = "scp610"



	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile
	say_list_type = /datum/say_list/scp610
	var/transform_timer = 120 SECONDS
	var/infection_chance = 20

/mob/living/simple_animal/hostile/scp610_half_infested/Initialize()
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(complete_transformation)), transform_timer)

/mob/living/simple_animal/hostile/scp610_half_infested/Destroy()
	return ..()

/mob/living/simple_animal/hostile/scp610_half_infested/proc/complete_transformation()
	if(stat == DEAD)
		return

	var/turf/T = get_turf(src)
	if(!T)
		return

	var/roll = rand(1, 100)
	var/mob/living/simple_animal/hostile/flesh_mob

	if(roll <= 60)
		flesh_mob = new /mob/living/simple_animal/hostile/scp610_fleshman(T)
	else
		flesh_mob = new /mob/living/simple_animal/hostile/scp610_flesh_walker(T)

	if(flesh_mob)
		flesh_mob.name = "[name] (Fully Infested)"
		var/obj/structure/scp610_core/core = locate() in range(7, T)
		if(core)
			core.register_flesh_mob(flesh_mob)

	visible_message(SPAN_DANGER("[src] is fully consumed by the flesh, transforming into [flesh_mob]!"))
	qdel(src)

/mob/living/simple_animal/hostile/scp610_half_infested/UnarmedAttack(atom/A)
	. = ..()
	if(. && ishuman(A) && prob(infection_chance))
		var/mob/living/carbon/human/H = A
		scp610_infect(H, 30)

/mob/living/simple_animal/hostile/scp610_half_infested/apply_melee_effects(atom/A)
	if(ishuman(A) && prob(infection_chance))
		var/mob/living/carbon/human/H = A
		if(H.stat != DEAD && !H.SCP)
			scp610_infect(H, 30)

/datum/say_list/scp610
	emote_hear = list("gurgles wetly", "lets out a wet, rattling moan", "squelches horribly", "wails from a dozen ruined throats", "chitters with loose, bony teeth")
	emote_see = list("twitches violently", "writhes and splits its flesh", "swings its head around blindly", "seizes up as new growths erupt", "drags itself upright again")

// ============================================================================
// SCP-610 INFECTION HELPER PROC
// ============================================================================

/proc/scp610_infect(mob/living/carbon/human/target, probability = 40)
	if(!istype(target) || target.stat == DEAD)
		return FALSE

	if(target.SCP)
		return FALSE

	if(!prob(probability))
		to_chat(target, SPAN_WARNING("Your skin tingles where the flesh touched you, but the sensation fades."))
		return FALSE

	to_chat(target, SPAN_USERDANGER("SCP-610 is infecting you! Your skin burns and crawls!"))
	target.visible_message(SPAN_WARNING("[target] begins scratching at their skin frantically!"))

	var/datum/status_effect/scp610_infection/effect = target.apply_status_effect(/datum/status_effect/scp610_infection)
	if(effect)
		effect.infection_strength = probability
		return TRUE

	return FALSE

// ============================================================================
// SCP-610 INFECTION STATUS EFFECT
// ============================================================================

/datum/status_effect/scp610_infection
	id = "scp610_infection"
	duration = -1
	tick_interval = 10 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/scp610_infection
	var/infection_strength = 40
	var/infection_progress = 0
	var/max_progress = 100
	var/stage = 1

/datum/status_effect/scp610_infection/on_apply()
	. = ..()
	to_chat(owner, SPAN_USERDANGER("SCP-610 has infected you! Seek medical attention immediately!"))
	if(owner)
		log_game("[key_name(owner)] has been infected with SCP-610")

/datum/status_effect/scp610_infection/on_remove()
	. = ..()
	if(owner)
		log_game("[key_name(owner)] has been cured of SCP-610 infection")

/datum/status_effect/scp610_infection/tick()
	if(!owner || owner.stat == DEAD)
		qdel(src)
		return

	var/mob/living/carbon/human/H = owner
	if(!istype(H))
		qdel(src)
		return

	infection_progress += rand(2, 5)

	switch(infection_progress)
		if(0 to 24)
			if(stage < 1)
				stage = 1
			if(prob(10))
				to_chat(H, SPAN_WARNING("Your skin itches intolerably..."))
				H.adjustToxLoss(1)

		if(25 to 49)
			if(stage < 2)
				stage = 2
				to_chat(H, SPAN_USERDANGER("Your flesh is swelling and shifting!"))
				H.visible_message(SPAN_WARNING("[H]'s skin begins to bubble and distort!"))
			if(prob(15))
				H.adjustToxLoss(3)
				H.adjustToxLoss(3)

		if(50 to 74)
			if(stage < 3)
				stage = 3
				to_chat(H, SPAN_USERDANGER("The flesh is taking over your body!"))
				H.visible_message(SPAN_DANGER("[H] is being consumed by pulsating flesh!"))
			if(prob(20))
				H.adjustToxLoss(5)
				H.adjustToxLoss(5)
				H.adjust_stamina(-50)

		if(75 to 100)
			if(stage < 4)
				stage = 4
				to_chat(H, SPAN_USERDANGER("You can feel the flesh consuming your mind!"))
			H.adjustToxLoss(5)
			H.adjustToxLoss(5)

	if(infection_progress >= max_progress)
		complete_transformation(H)

/datum/status_effect/scp610_infection/proc/complete_transformation(mob/living/carbon/human/H)
	if(!H || H.stat == DEAD)
		qdel(src)
		return

	var/turf/T = get_turf(H)
	if(!T)
		qdel(src)
		return

	var/roll = rand(1, 100)
	var/mob/living/simple_animal/hostile/flesh_mob

	if(roll <= 50)
		flesh_mob = new /mob/living/simple_animal/hostile/scp610_fleshman(T)
	else
		flesh_mob = new /mob/living/simple_animal/hostile/scp610_flesh_walker(T)

	if(flesh_mob)
		flesh_mob.name = "[H.name] (Flesh)"
		flesh_mob.desc = "What was once [H.name], now consumed by SCP-610."

	var/obj/structure/scp610_core/core = locate() in range(7, T)
	if(core)
		core.place_creep(T)
		if(flesh_mob)
			core.register_flesh_mob(flesh_mob)

	H.visible_message(SPAN_DANGER("[H] is consumed entirely by the flesh, transforming into a hideous creature!"))
	to_chat(H, SPAN_USERDANGER("Your mind dissolves into the flesh..."))

	H.ghostize()
	qdel(H)
	qdel(src)

/atom/movable/screen/alert/status_effect/scp610_infection
	name = "SCP-610 Infection"
	desc = "Flesh is growing across your body. Seek immediate medical attention."
	icon_state = "button_fleshhate"

// ============================================================================
// SCP-610 FLESH TURFS (legacy -- for manual map placement; auto-bridges to new creep system)
// ============================================================================

/turf/open/flesh
	name = "flesh creep"
	desc = "The ground is covered in a thin layer of pulsating flesh. It's warm to the touch."
	icon = 'icons/SCP/newscp610/flesh_tile.dmi'
	icon_state = "flesh_tile-0"

	var/infection_chance = 5
	var/last_infection_check = 0
	var/infection_check_interval = 30 SECONDS

/turf/open/flesh/Initialize()
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/turf/open/flesh/LateInitialize()
	addtimer(CALLBACK(src, PROC_REF(tick_infections)), 2 SECONDS, TIMER_LOOP)

/turf/open/flesh/Destroy()
	return ..()

/turf/open/flesh/proc/tick_infections()
	if(world.time < last_infection_check + infection_check_interval)
		return

	last_infection_check = world.time

	for(var/mob/living/carbon/human/H in contents)
		if(H.stat == DEAD || H.SCP)
			continue
		if(prob(infection_chance))
			scp610_infect(H, 10)

/turf/open/flesh/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(!isliving(arrived))
		return

	var/mob/living/L = arrived
	if(iscarbon(L) && !L.SCP && prob(infection_chance * 2))
		scp610_infect(L, 8)

/turf/open/flesh/attackby(obj/item/I, mob/user, params)
	user.visible_message(SPAN_NOTICE("[user] scorches [src] with [I]!"))
	ChangeTurf(/turf/simulated/floor/tiled)
	return

/turf/open/flesh/node
	name = "flesh node"
	desc = "A thick knot of flesh and sinew. It seems to be the source of the creeping growth."
	icon_state = "flesh_tile-0"
	infection_chance = 15

/turf/open/flesh/node/tick_infections()
	if(world.time < last_infection_check + infection_check_interval)
		return

	for(var/turf/T in RANGE_TURFS(src, 1))
		if(T.scp610_corrupted)
			continue
		if(T.density)
			continue
		if(prob(8))
			var/obj/structure/scp610_core/core = locate() in range(7, src)
			if(core)
				core.place_creep(T)

// ============================================================================
// SCP-610 CROSS-SCP INTERACTIONS
// ============================================================================

/mob/living/simple_animal/hostile/scp610_fleshman/proc/check_scp_interactions()
	if(stat == DEAD)
		return

	for(var/mob/living/carbon/human/scp049/doctor in range(8, src))
		if(doctor.stat != DEAD && prob(5))
			if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
				SSscp_cross_interactions.trigger_cross_interaction("049_sense_610_flesh", doctor, src)
			else
				hook_scp_cross_interaction("SCP-610", "SCP-049", "049_sense_610_flesh")

/mob/living/simple_animal/hostile/scp610_flesh_walker/proc/check_scp_interactions()
	if(stat == DEAD)
		return

	for(var/mob/living/carbon/human/scp049/doctor in range(8, src))
		if(doctor.stat != DEAD && prob(5))
			if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
				SSscp_cross_interactions.trigger_cross_interaction("049_sense_610_flesh", doctor, src)
			else
				hook_scp_cross_interaction("SCP-610", "SCP-049", "049_sense_610_flesh")

/mob/living/simple_animal/hostile/scp610_fleshman/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(prob(2))
		check_scp_interactions()

/mob/living/simple_animal/hostile/scp610_flesh_walker/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(prob(2))
		check_scp_interactions()

// ============================================================================
// SCP-610 RESEARCH INTEGRATION
// ============================================================================

/obj/item/reagent_containers/glass/bottle/scp610/proc/on_research_interaction(mob/user, interaction_type)
	if(!SCP)
		return

	switch(interaction_type)
		if("sample_analysis")
			SCP.research.add_research_points(15, "610_biology")
			to_chat(user, SPAN_NOTICE("You carefully extract a microscopic sample from [src]."))

		if("containment_protocol")
			SCP.research.add_research_points(10, "610_containment")
			to_chat(user, SPAN_NOTICE("You document the containment requirements for SCP-610."))

		if("infection_study")
			if(containment_breached)
				SCP.research.add_research_points(25, "610_biology")
				to_chat(user, SPAN_NOTICE("You study the active infection patterns of SCP-610."))
			else
				to_chat(user, SPAN_WARNING("You need a breach to study active infection patterns."))

/obj/item/reagent_containers/glass/bottle/scp610/proc/on_containment_breach()
	hook_scp_breach("610", src)

/obj/item/reagent_containers/glass/bottle/scp610/proc/on_recontainment()
	containment_breached = FALSE
	spread_system?.spread_active = FALSE
	for(var/obj/structure/scp610_core/core in range(7, src))
		if(core.source_bottle == src)
			qdel(core)
			break
	hook_scp_recontained("610", src)

// ============================================================================
// SCP-610 AMNESTIC CURE
// ============================================================================

/obj/item/reagent_containers/glass/bottle/scp610/proc/cure_infected(mob/living/carbon/human/target)
	if(!istype(target))
		return FALSE

	var/datum/status_effect/scp610_infection/infection = target.has_status_effect(/datum/status_effect/scp610_infection)
	if(!infection)
		return FALSE

	if(infection.infection_progress < 50)
		target.remove_status_effect(/datum/status_effect/scp610_infection)
		to_chat(target, SPAN_NOTICE("The burning in your flesh subsides. The infection has been purged!"))
		visible_message(SPAN_NOTICE("[target]'s flesh stops writhing as the treatment takes effect."))
		return TRUE
	else
		to_chat(target, SPAN_WARNING("The infection has progressed too far for standard treatment!"))
		return FALSE

/mob/living/simple_animal/hostile/scp610_fleshman/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, damage_flags = 0, used_weapon = null)
	if(damage > 0 && damagetype == BRUTE && prob(30 + damage * 2))
		blood_splatter(get_turf(src), src, 1)
	return FALSE

/mob/living/simple_animal/hostile/scp610_flesh_walker/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, damage_flags = 0, used_weapon = null)
	if(damage > 0 && damagetype == BRUTE && prob(40 + damage * 3))
		blood_splatter(get_turf(src), src, 1)
	return FALSE
