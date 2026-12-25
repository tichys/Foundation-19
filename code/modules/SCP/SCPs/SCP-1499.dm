/obj/item/clothing/mask/gas/scp1499
	name = "strange gas mask"
	desc = "A Soviet GP-5 gas mask with unusual modifications. Looking through the lenses reveals a strange landscape."
	w_class = ITEM_SIZE_NORMAL

	var/dimension_active = FALSE
	var/trip_duration = 0
	var/entities_encountered = 0

	var/datum/scp1499_dimension_system/dimension_system
	var/datum/scp1499_entity_system/entity_system
	var/datum/scp1499_research_system/research_system

	var/trips_taken = 0
	var/safe_returns = 0
	var/original_location

/obj/item/clothing/mask/gas/scp1499/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "gas mask", SCP_EUCLID, "1499")
	dimension_system = new /datum/scp1499_dimension_system(src)
	entity_system = new /datum/scp1499_entity_system(src)
	research_system = new /datum/scp1499_research_system(src)

/obj/item/clothing/mask/gas/scp1499/Destroy()
	QDEL_NULL(dimension_system)
	QDEL_NULL(entity_system)
	QDEL_NULL(research_system)
	STOP_PROCESSING(SSprocessing, src)
	QDEL_NULL(SCP)
	return ..()

/obj/item/clothing/mask/gas/scp1499/equipped(mob/living/carbon/human/user, slot)
	..()
	if(slot == slot_wear_mask)
		enter_dimension(user)

/obj/item/clothing/mask/gas/scp1499/dropped(mob/user)
	if(dimension_active)
		exit_dimension(user)
	..()

/obj/item/clothing/mask/gas/scp1499/proc/enter_dimension(mob/living/carbon/human/wearer)
	if(!wearer || dimension_active)
		return
	dimension_active = TRUE
	original_location = get_turf(wearer)
	trips_taken++
	trip_duration = 0
	hook_scp_interaction("1499", wearer, "exploration")
	if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
		var/atom/larry = find_scp_atom("106")
		if(larry)
			SSscp_cross_interactions.trigger_cross_interaction("106_1499", larry, src)
	if(dimension_system)
		dimension_system.transport_to_dimension(wearer)
	to_chat(wearer, SPAN_WARNING("Reality shifts around you. You find yourself in an alien landscape!"))
	START_PROCESSING(SSprocessing, src)

/obj/item/clothing/mask/gas/scp1499/proc/exit_dimension(mob/living/carbon/human/wearer)
	dimension_active = FALSE
	trip_duration = 0
	if(dimension_system)
		dimension_system.return_from_dimension(wearer, original_location)
	if(wearer)
		to_chat(wearer, SPAN_NOTICE("The alien landscape fades as reality returns to normal."))
		hook_scp_interaction("1499", wearer, "survival")
	safe_returns++
	STOP_PROCESSING(SSprocessing, src)

/obj/item/clothing/mask/gas/scp1499/Process()
	var/mob/living/carbon/human/wearer = loc
	if(!istype(wearer) || wearer.wear_mask != src)
		if(dimension_active)
			exit_dimension(wearer)
		return
	trip_duration++
	if(dimension_system)
		dimension_system.process_dimension(wearer, trip_duration)
	if(entity_system)
		entity_system.process_entities(wearer, trip_duration)
	if(trip_duration > 600 && prob(5))
		to_chat(wearer, SPAN_WARNING("You feel like you should remove the mask soon..."))

/obj/item/clothing/mask/gas/scp1499/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("A gas mask that transports the wearer to an alien dimension."))

/datum/scp1499_dimension_system
	var/obj/item/parent
	var/list/dimension_turfs = list()
	var/dimension_size = 50
	var/dimension_generated = FALSE
	var/dimension_z = 0

/datum/scp1499_dimension_system/New(obj/item/P)
	parent = P

/datum/scp1499_dimension_system/proc/ensure_dimension()
	if(dimension_generated)
		return TRUE
	dimension_z = GLOB.using_map.get_empty_zlevel()
	if(!dimension_z)
		return FALSE
	generate_alien_terrain()
	dimension_generated = TRUE
	return TRUE

/datum/scp1499_dimension_system/proc/generate_alien_terrain()
	var/center_x = 128
	var/center_y = 128
	var/radius = dimension_size / 2
	for(var/x = center_x - radius, x <= center_x + radius, x++)
		for(var/y = center_y - radius, y <= center_y + radius, y++)
			var/turf/T = locate(x, y, dimension_z)
			if(!T)
				continue
			var/dist = sqrt((x - center_x) ** 2 + (y - center_y) ** 2)
			if(dist > radius)
				continue
			T = T.ChangeTurf(/turf/simulated/floor/scp1499_alien)
			dimension_turfs += T
			if(prob(3))
				new /obj/structure/scp1499_pillar(T)
			else if(prob(2))
				new /obj/structure/scp1499_flesh_growth(T)
			else if(prob(1))
				new /obj/effect/scp1499_ambient_drip(T)
	for(var/i = 1 to 8)
		var/angle = (i / 8) * 360
		var/struct_x = center_x + cos(angle) * (radius * 0.6)
		var/struct_y = center_y + sin(angle) * (radius * 0.6)
		var/turf/T = locate(round(struct_x), round(struct_y), dimension_z)
		if(T)
			new /obj/structure/scp1499_tower(T)
	var/turf/center_turf = locate(center_x, center_y, dimension_z)
	if(center_turf)
		new /obj/structure/scp1499_altar(center_turf)
	var/turf/entry_turf = locate(center_x, center_y + 5, dimension_z)
	if(entry_turf)
		new /obj/effect/landmark/scp1499_entry(entry_turf)

/datum/scp1499_dimension_system/proc/transport_to_dimension(mob/living/carbon/human/wearer)
	if(!wearer)
		return
	if(!ensure_dimension())
		to_chat(wearer, SPAN_WARNING("The dimension refuses to open."))
		return
	var/turf/target = locate(128, 133, dimension_z)
	if(!target)
		target = pick(dimension_turfs)
	wearer.forceMove(target)
	if(wearer.sanity)
		wearer.sanity.adjust_sanity(-10, "scp1499_dimension")

/datum/scp1499_dimension_system/proc/return_from_dimension(mob/living/carbon/human/wearer, turf/original_turf)
	if(wearer && original_turf)
		wearer.forceMove(original_turf)
	var/obj/item/clothing/mask/gas/scp1499/mask_item = parent
	if(mask_item && mask_item.entity_system)
		for(var/obj/effect/scp1499_entity/E in mask_item.entity_system.spawned_entities)
			qdel(E)
		mask_item.entity_system.spawned_entities.Cut()
		mask_item.entity_system.wearer_attacked_entity = FALSE

/datum/scp1499_dimension_system/proc/process_dimension(mob/living/carbon/human/wearer, duration)
	if(!wearer)
		return
	if(prob(5))
		wearer.visible_message(SPAN_NOTICE("[wearer] stares blankly into nothing."))
	if(duration > 1800)
		wearer.Sleeping(10)
		hook_scp_combat(wearer, "1499", 0, 1)
	if(wearer.sanity && prob(3))
		wearer.sanity.adjust_sanity(-2, "scp1499_dimension")

/turf/simulated/floor/scp1499_alien
	name = "alien surface"
	desc = "A strange, fleshy surface that seems to pulse faintly."

/obj/structure/scp1499_pillar
	name = "alien pillar"
	desc = "A tall, organic-looking pillar that seems to be growing from the ground."
	density = TRUE
	anchored = TRUE
	opacity = TRUE

/obj/structure/scp1499_flesh_growth
	name = "fleshy growth"
	desc = "A pulsating mass of flesh and sinew. It seems alive."
	density = FALSE
	anchored = TRUE

/obj/structure/scp1499_flesh_growth/attack_hand(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	to_chat(H, SPAN_WARNING("The growth pulses beneath your touch. It's warm."))
	if(H.sanity)
		H.sanity.adjust_sanity(-5, "scp1499_flesh_touch")

/obj/structure/scp1499_tower
	name = "alien tower"
	desc = "A massive, twisting structure of alien origin. Strange sounds emanate from within."
	density = TRUE
	anchored = TRUE
	opacity = TRUE

/obj/structure/scp1499_altar
	name = "alien altar"
	desc = "A low, flat structure covered in indecipherable symbols. It radiates unease."
	density = TRUE
	anchored = TRUE

/obj/structure/scp1499_altar/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	to_chat(H, SPAN_DANGER("Strange visions flood your mind as you touch the altar!"))
	if(H.sanity)
		H.sanity.adjust_sanity(-25, "scp1499_altar")
		H.sanity.hallucination_level = min(H.sanity.hallucination_level + 30, 100)
	hook_scp_interaction("1499", H, "exploration")

/obj/effect/scp1499_ambient_drip
	name = "strange liquid"
	desc = "A pool of dark, viscous liquid that seems to move on its own."
	anchored = TRUE

/obj/effect/landmark/scp1499_entry
	name = "SCP-1499 Dimension Entry Point"

/datum/scp1499_entity_system
	var/obj/item/parent
	var/list/spawned_entities = list()
	var/max_entities = 5
	var/wearer_attacked_entity = FALSE

/datum/scp1499_entity_system/New(obj/item/P)
	parent = P

/datum/scp1499_entity_system/proc/process_entities(mob/living/carbon/human/wearer, duration)
	if(!wearer)
		return
	if(length(spawned_entities) < max_entities && prob(5))
		spawn_entity(wearer)
	for(var/obj/effect/scp1499_entity/E in spawned_entities)
		if(get_dist(E, wearer) > 7)
			step_to(E, wearer, 2)
		else if(prob(3))
			step(E, pick(NORTH, SOUTH, EAST, WEST))
		if(wearer_attacked_entity && get_dist(E, wearer) <= 3 && prob(10))
			attack_wearer(wearer, E)

/datum/scp1499_entity_system/proc/spawn_entity(mob/living/carbon/human/wearer)
	var/turf/spawn_turf = get_step(wearer, pick(NORTH, SOUTH, EAST, WEST))
	if(!spawn_turf)
		return
	var/obj/effect/scp1499_entity/E = new(spawn_turf)
	E.target = wearer
	spawned_entities += E
	wearer.visible_message(SPAN_DANGER("A strange entity manifests nearby!"), SPAN_NOTICE("One of the dimension's inhabitants appears, paying you little attention."))

/datum/scp1499_entity_system/proc/attack_wearer(mob/living/carbon/human/wearer, obj/effect/scp1499_entity/entity)
	if(!wearer || !entity)
		return
	var/damage = rand(5, 15)
	apply_damage_type(wearer, damage, DAMAGE_ABSTRACT_ANOMALOUS)
	to_chat(wearer, SPAN_DANGER("[entity] attacks you!"))
	hook_scp_combat(wearer, "1499", 0, damage)

/obj/effect/scp1499_entity
	name = "alien entity"
	desc = "A tall, thin humanoid with no visible facial features. Its skin is pale and leathery. It doesn't seem hostile."
	density = TRUE
	anchored = FALSE

	var/mob/living/carbon/human/target
	var/health = 50

/obj/effect/scp1499_entity/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/clothing/mask/gas/scp1499/mask = H.wear_mask
	if(istype(mask) && mask.entity_system)
		mask.entity_system.wearer_attacked_entity = TRUE
		to_chat(H, SPAN_WARNING("The entity turns hostile! The other entities seem agitated as well!"))
	scp_take_damage(10)
	if(health <= 0)
		die()

/obj/effect/scp1499_entity/attackby(obj/item/I, mob/user, params)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/clothing/mask/gas/scp1499/mask = H.wear_mask
	if(istype(mask) && mask.entity_system)
		mask.entity_system.wearer_attacked_entity = TRUE
		to_chat(H, SPAN_WARNING("The entity turns hostile! The other entities seem agitated as well!"))
	health -= I.force
	if(health <= 0)
		die()

/obj/effect/scp1499_entity/proc/scp_take_damage(amount)
	health -= amount

/obj/effect/scp1499_entity/proc/die()
	qdel(src)

/datum/scp1499_research_system
	var/obj/item/parent
	var/list/trip_log = list()
	var/total_trip_time = 0

/datum/scp1499_research_system/New(obj/item/P)
	parent = P

/datum/scp1499_research_system/proc/log_trip(mob/wearer, duration, entities_seen)
	total_trip_time += duration
	trip_log["[world.time]"] = list("wearer" = wearer ? wearer.ckey : null, "duration" = duration, "entities" = entities_seen)
