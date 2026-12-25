/mob/living/scp/scp3199
	dextrous = FALSE
	name = "SCP-3199"
	desc = "A hairless, 2.9-meter tall entity stained with albumen-like excretion. Its neck can twist 340 degrees in either direction."
	icon = 'icons/SCP/scp-3199.dmi'
	icon_state = "scp-3199-grown"
	status_flags = 0
	max_scp_health = 100
	scp_health = 100
	persistence_id = "SCP-3199"
	ai_enabled = FALSE
	ai_controller_type = /datum/ai_controller/scp3199

	var/egg_cooldown = 0
	var/egg_time = 3000
	var/next_ambient_note = 0
	var/ambient_note_interval = 12 SECONDS
	var/next_containment_check = 0
	var/containment_breached = FALSE
	var/next_research = 0
	var/research_interval = 30 SECONDS
	var/eggs_produced = 0
	var/is_adult = TRUE
	var/acid_cooldown = 0
	var/next_protect_heal = 0
	var/datum/action/innate/scp3199_acid/acid_action

/mob/living/scp/scp3199/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "sapient biological entity", SCP_KETER, "3199", SCP_PLAYABLE)
	acid_action = new /datum/action/innate/scp3199_acid(src)
	acid_action.Grant(src)

/mob/living/scp/scp3199/Destroy()
	QDEL_NULL(acid_action)
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/scp3199/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	ProcessReproduction()
	ProcessContainment()
	ProcessAmbient()
	ProcessResearch()

/mob/living/scp/scp3199/proc/ProcessReproduction()
	if(egg_cooldown > 0)
		egg_cooldown--
		return
	if(prob(2))
		egg_cooldown = egg_time
		visible_message(SPAN_DANGER("[src] convulses violently, producing a screech!"))
		playsound(src, 'sounds/effects/Explosion1.ogg', 100, TRUE, 10)
		var/turf/T = get_turf(src)
		if(T)
			var/obj/item/scp3199_egg/egg = new /obj/item/scp3199_egg(T)
			egg.parent_entity = src
			eggs_produced++
			hook_scp_interaction("3199", src, "egg_production")
			scp_award_research("3199", 75, "reproduction")
			on_egg_laid(egg)

/mob/living/scp/scp3199/proc/ProcessContainment()
	if(world.time < next_containment_check)
		return
	next_containment_check = world.time + 600
	var/area/A = get_area(src)
	if(!A || istype(A, /area/space))
		if(!containment_breached)
			containment_breached = TRUE
			hook_scp_interaction("3199", src, "containment_breach")
			scp_award_research("3199", 100, "containment")
	else
		if(containment_breached)
			containment_breached = FALSE
			hook_scp_interaction("3199", src, "containment_restored")

/mob/living/scp/scp3199/proc/ProcessAmbient()
	if(world.time < next_ambient_note)
		return
	next_ambient_note = world.time + ambient_note_interval
	if(prob(8))
		visible_message(SPAN_NOTICE("An acrid, albumen-like odor lingers in the air."))

/mob/living/scp/scp3199/proc/ProcessResearch()
	if(world.time < next_research)
		return
	next_research = world.time + research_interval
	scp_award_research("3199", 10, "scp3199_behavior")

/mob/living/scp/scp3199/UnarmedAttack(atom/A)
	. = ..()
	if(is_adult && can_acid(A))
		if(world.time >= acid_cooldown)
			acid_cooldown = world.time + 5 SECONDS
			to_chat(src, SPAN_NOTICE("You secrete a corrosive substance onto \the [A]."))
			playsound(src, 'sounds/effects/slosh.ogg', 50, TRUE)
			if(A.acid_melt())
				hook_scp_interaction("3199", src, "barrier_melted")
		return
	if(isliving(A))
		var/mob/living/L = A
		if(L.stat == DEAD)
			return
		apply_damage_type(L, 25, DAMAGE_ABSTRACT_ANOMALOUS)
		apply_damage_type(L, 15, DAMAGE_ABSTRACT_TOXIC)
		visible_message(SPAN_DANGER("[src] liquefies [L]'s internal structure!"))
		hook_scp_interaction("3199", L, "liquefaction_attack")
		scp_award_research("3199", 25, "combat")
		if(ishuman(L))
			on_liquefaction_attack(L)

/mob/living/scp/scp3199/proc/can_acid(atom/A)
	return istype(A, /obj/machinery/door) || istype(A, /obj/structure/window) || istype(A, /obj/structure/grille) || istype(A, /obj/structure/wall_frame)

/mob/living/scp/scp3199/proc/ai_find_prey()
	return find_ai_target()

/mob/living/scp/scp3199/proc/ai_protect_hatchlings_check(datum/ai_controller/controller)
	var/mob/living/scp/scp3199/hurt_hatchling = null
	for(var/mob/living/scp/scp3199/H in range(7, src))
		if(H != src && H.scp_health < H.max_scp_health * 0.5)
			hurt_hatchling = H
			break
	if(!hurt_hatchling)
		return FALSE
	if(get_dist(src, hurt_hatchling) > 1)
		if(controller)
			if(controller.follow_path(hurt_hatchling) || controller.path_pending)
				return TRUE
			var/turf/next = get_step_towards(src, hurt_hatchling)
			if(next)
				controller.move_to_turf(next)
		else
			step_to(src, hurt_hatchling)
		return TRUE
	if(world.time < next_protect_heal)
		return TRUE
	next_protect_heal = world.time + 5 SECONDS
	hurt_hatchling.adjust_scp_health(10)
	visible_message(SPAN_DANGER("[src] lets out a protective screech, defending its young!"))
	playsound(src, 'sounds/effects/Explosion1.ogg', 80, TRUE, 5)
	return TRUE

/datum/bt_node/action/scp3199_protect/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp3199/entity = controller.get_pawn()
	if(!istype(entity))
		return BT_FAILURE
	if(entity.ai_protect_hatchlings_check(controller))
		return BT_RUNNING
	return BT_FAILURE

/datum/ai_controller/scp3199
	process_interval = 1
	idle_process_interval = 3

/datum/ai_controller/scp3199/setup_behavior()
	var/datum/bt_node/selector/root = new
	root.add_child(new /datum/bt_node/action/scp3199_protect)
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = 7
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/mob/living/scp/scp3199/proc/lay_egg_at(turf/T)
	if(!T || egg_cooldown > 0)
		return
	egg_cooldown = egg_time
	visible_message(SPAN_DANGER("[src] convulses violently, producing a screech!"))
	playsound(src, 'sounds/effects/Explosion1.ogg', 100, TRUE, 10)
	var/obj/item/scp3199_egg/egg = new /obj/item/scp3199_egg(T)
	egg.parent_entity = src
	eggs_produced++
	hook_scp_interaction("3199", src, "egg_production")
	scp_award_research("3199", 75, "reproduction")
	on_egg_laid(egg)

/mob/living/scp/scp3199/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("This entity appears to be a sapient biological organism with unusual reproductive capabilities.")

/mob/living/scp/scp3199/get_status_tab_items()
	. = ..()
	. += "Eggs Produced: [eggs_produced]"
	. += "Egg Cooldown: [egg_cooldown > 0 ? "[round(egg_cooldown / 600, 1)]m" : "Ready"]"
	. += "Containment: [containment_breached ? "BREACHED" : "Intact"]"

/mob/living/scp/scp3199/proc/on_egg_laid(obj/item/scp3199_egg/egg)
	return

/mob/living/scp/scp3199/proc/on_hatch(mob/living/scp/scp3199/hatchling)
	return

/mob/living/scp/scp3199/proc/on_liquefaction_attack(mob/living/carbon/human/victim)
	if(!victim)
		return
	hook_scp_combat(victim, "3199", 25, 0)

/mob/living/scp/scp3199/scp_death(gibbed)
	. = ..()
	var/turf/T = get_turf(src)
	if(T)
		var/obj/item/scp3199_egg/egg = new(T)
		egg.hatching_time = 600
		egg.hatching_cooldown = egg.hatching_time
		eggs_produced++
		on_egg_laid(egg)
		visible_message(SPAN_WARNING("[src] collapses, but a fresh egg bursts from its remains!"))

/obj/item/scp3199_egg
	name = "SCP-3199 egg"
	desc = "A large off-white egg with a rubbery appearance. Extremely resilient to damage."
	icon = 'icons/SCP/scp-3199.dmi'
	icon_state = "3199_egg"
	w_class = 4
	var/mob/living/scp/scp3199/parent_entity
	var/hatching_cooldown = 0
	var/hatching_time = 1200
	var/heat_sensitivity = TRUE

/obj/item/scp3199_egg/Initialize()
	. = ..()
	hatching_cooldown = hatching_time
	START_PROCESSING(SSprocessing, src)

/obj/item/scp3199_egg/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/item/scp3199_egg/Process()
	var/turf/T = get_turf(src)
	var/datum/gas_mixture/air = T?.return_air()
	if(air && air.temperature > 350)
		accelerated_hatching()
	if(hatching_cooldown > 0)
		hatching_cooldown--
		if(hatching_cooldown <= 0)
			hatch()

/obj/item/scp3199_egg/proc/accelerated_hatching()
	if(hatching_cooldown > 0)
		hatching_cooldown = max(0, hatching_cooldown - 600)
		icon_state = "3199_egg_cluster"
		desc = "A large off-white egg with a rubbery appearance. It's getting hot!"

/obj/item/scp3199_egg/proc/hatch()
	var/turf/egg_turf = get_turf(src)
	var/mob/living/scp/scp3199/hatchling = new /mob/living/scp/scp3199(egg_turf)
	hatchling.name = "SCP-3199 hatchling"
	hatchling.desc = "A juvenile instance of SCP-3199."
	hatchling.icon_state = "scp-3199-hatchling"
	hatchling.max_scp_health = 50
	hatchling.scp_health = 50
	hatchling.is_adult = FALSE
	hatchling.updatehealth()
	if(parent_entity)
		hook_scp_interaction("3199", hatchling, "egg_hatching")
		scp_award_research("3199", 50, "reproduction")
	playsound(egg_turf, 'sounds/effects/Explosion1.ogg', 75, TRUE, 5)
	visible_message(SPAN_DANGER("The SCP-3199 egg ruptures violently, producing a hatchling!"))
	qdel(src)

/obj/item/scp3199_egg/attackby(obj/item/I, mob/user)
	if(I.force > 0)
		to_chat(user, SPAN_NOTICE("The egg is extremely resilient and resists damage."))
		return
	return ..()

/obj/item/scp3199_egg/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("This egg appears to be extremely resilient to damage.")
	if(hatching_cooldown > 0)
		var/time_remaining = round(hatching_cooldown / 600, 1)
		. += SPAN_WARNING("The egg will hatch in approximately [time_remaining] minutes.")
	if(icon_state == "3199_egg_cluster")
		. += SPAN_DANGER("The egg is being affected by heat exposure!")

/datum/action/innate/scp3199_acid
	name = "Acid Barrier"
	desc = "Secrete corrosive acid onto an adjacent door, blast door, shutter, window, grille, or low wall, melting through it over time."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "gib"

/datum/action/innate/scp3199_acid/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/scp/scp3199))
		return FALSE
	var/mob/living/scp/scp3199/S = owner
	if(!S.is_adult || S.stat == DEAD)
		return FALSE
	return TRUE

/datum/action/innate/scp3199_acid/Activate()
	var/mob/living/scp/scp3199/S = owner
	var/atom/target = null
	for(var/atom/A in range(1, S))
		if(S.can_acid(A))
			target = A
			break
	if(!target)
		to_chat(S, SPAN_WARNING("There is no barrier adjacent to you to dissolve."))
		return
	if(world.time < S.acid_cooldown)
		to_chat(S, SPAN_WARNING("Your acid glands are still recovering."))
		return
	S.acid_cooldown = world.time + 5 SECONDS
	to_chat(S, SPAN_NOTICE("You secrete a corrosive substance onto \the [target]."))
	playsound(S, 'sounds/effects/slosh.ogg', 50, TRUE)
	if(target.acid_melt())
		hook_scp_interaction("3199", S, "barrier_melted")
