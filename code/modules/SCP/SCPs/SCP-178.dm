/obj/item/clothing/glasses/scp178
	name = "3D glasses"
	desc = "A pair of cardboard 3D glasses with red and cyan lenses. They seem ordinary enough."
	icon_state = "glasses"
	w_class = ITEM_SIZE_SMALL

	var/scp_active = FALSE
	var/dimension_phase = 0
	var/entities_seen = 0
	var/sanity_drain = 0.5

	var/datum/scp178_perception_system/perception_system
	var/datum/scp178_entity_system/entity_system
	var/datum/scp178_research_system/research_system

	var/activation_count = 0
	var/entities_killed = 0

	var/mob/living/carbon/human/last_wearer
	var/fading = FALSE
	var/fade_start_time = 0
	var/fade_duration = 0

/obj/item/clothing/glasses/scp178/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "3D glasses", SCP_EUCLID, "178")
	perception_system = new /datum/scp178_perception_system(src)
	entity_system = new /datum/scp178_entity_system(src)
	research_system = new /datum/scp178_research_system(src)

/obj/item/clothing/glasses/scp178/Destroy()
	QDEL_NULL(perception_system)
	if(entity_system)
		for(var/obj/effect/dimension_entity/E in entity_system.visible_entities)
			if(!E.manifested)
				QDEL_NULL(E)
	QDEL_NULL(entity_system)
	QDEL_NULL(research_system)
	QDEL_NULL(SCP)
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/item/clothing/glasses/scp178/equipped(mob/living/carbon/human/user, slot)
	..()
	if(slot == slot_glasses)
		scp_active = TRUE
		last_wearer = user
		fading = FALSE
		activation_count++
		hook_scp_interaction(user, "178", "observation")
		to_chat(user, SPAN_WARNING("The world shifts as you put on the glasses..."))
		START_PROCESSING(SSprocessing, src)

/obj/item/clothing/glasses/scp178/dropped(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	if(!scp_active || !entity_system)
		return
	var/mob/living/carbon/human/H = user
	scp_active = FALSE
	last_wearer = H
	fade_duration = rand(300, 600)
	fade_start_time = world.time
	fading = TRUE
	if(length(entity_system.visible_entities) > 0)
		to_chat(H, SPAN_USERDANGER("You tear off the glasses, but the entities are still here! They've followed you into reality!"))
		for(var/obj/effect/dimension_entity/E in entity_system.visible_entities)
			E.manifest_in_reality(H)

/obj/item/clothing/glasses/scp178/Process()
	if(!scp_active && !fading)
		return
	if(fading)
		var/elapsed = world.time - fade_start_time
		var/mob/living/carbon/human/target = last_wearer
		if(elapsed >= fade_duration || !target || target.stat == DEAD)
			fading = FALSE
			if(entity_system)
				for(var/obj/effect/dimension_entity/E in entity_system.visible_entities)
					qdel(E)
				entity_system.visible_entities.Cut()
				entity_system.entity_aggression = 0
			perception_system.perception_level = 1
			STOP_PROCESSING(SSprocessing, src)
			return
		var/fade_ratio = elapsed / fade_duration
		if(entity_system)
			for(var/obj/effect/dimension_entity/E in entity_system.visible_entities)
				E.alpha = max(10, E.base_alpha * (1 - fade_ratio))
			if(target && prob(entity_system.entity_aggression / 8))
				var/obj/effect/dimension_entity/E = pick(entity_system.visible_entities)
				if(E && get_dist(E, target) <= 3)
					apply_damage_type(target, 8, DAMAGE_ABSTRACT_ANOMALOUS)
					target.visible_message(SPAN_DANGER("A fading entity slashes at [target]!"), SPAN_USERDANGER("An entity tears into you! It's still real!"))
					hook_scp_combat(target, "178", 0, 8)
		return
	var/mob/living/carbon/human/wearer = loc
	if(!istype(wearer) || wearer.glasses != src)
		return
	last_wearer = wearer
	dimension_phase++
	if(perception_system)
		perception_system.process_perception(wearer)
	if(entity_system)
		entity_system.process_entities(wearer)
	if(dimension_phase % 50 == 0)
		if(prob(15))
			wearer.adjustBrainLoss(sanity_drain)
			to_chat(wearer, SPAN_DANGER("You glimpse something... wrong."))
			hook_scp_combat(wearer, "178", 0, 5)

/obj/item/clothing/glasses/scp178/examine(mob/user)
	. = ..()
	if(ishuman(user))
		to_chat(user, SPAN_NOTICE("A pair of 3D glasses. Looking through them might reveal hidden things."))

/datum/scp178_perception_system
	var/obj/item/parent
	var/perception_level = 1
	var/max_perception = 10

/datum/scp178_perception_system/New(obj/item/P)
	parent = P

/datum/scp178_perception_system/proc/process_perception(mob/living/carbon/human/viewer)
	if(!viewer)
		return
	if(perception_level < max_perception && prob(5))
		perception_level++

/datum/scp178_entity_system
	var/obj/item/parent
	var/list/visible_entities = list()
	var/entity_aggression = 0
	var/max_aggression = 100

/datum/scp178_entity_system/New(obj/item/P)
	parent = P

/datum/scp178_entity_system/proc/process_entities(mob/living/carbon/human/viewer)
	if(!viewer)
		return
	if(prob(10))
		var/obj/effect/dimension_entity/entity = new(get_turf(viewer))
		visible_entities += entity
		viewer.visible_message(SPAN_WARNING("[viewer] stares at something you can't see."), SPAN_DANGER("A shadowy figure manifests nearby!"))
	if(length(visible_entities) > 0 && prob(entity_aggression / 10))
		var/obj/effect/dimension_entity/E = pick(visible_entities)
		if(E && get_dist(E, viewer) <= 2)
			apply_damage_type(viewer, 5, DAMAGE_ABSTRACT_ANOMALOUS)
			to_chat(viewer, SPAN_DANGER("One of the entities claws at you!"))
			hook_scp_combat(viewer, "178", 0, 5)
	entity_aggression = min(max_aggression, entity_aggression + 0.1)

/obj/effect/dimension_entity
	name = "interdimensional entity"
	desc = "A shadowy, vaguely humanoid figure visible only through SCP-178."
	density = FALSE
	anchored = TRUE
	alpha = 100
	var/manifested = FALSE
	var/mob/living/carbon/human/primary_target
	var/base_alpha = 100

/obj/effect/dimension_entity/New(loc)
	..()
	QDEL_IN(src, 600)

/obj/effect/dimension_entity/proc/manifest_in_reality(mob/living/carbon/human/target)
	manifested = TRUE
	primary_target = target
	name = "manifested interdimensional entity"
	desc = "A horrifying, partially-corporeal entity that has torn its way into our reality. It seems fixated on someone."
	base_alpha = 200
	alpha = 200
	anchored = FALSE
	walk_to(src, target, 1, 3)

/datum/scp178_research_system
	var/obj/item/parent
	var/list/research_data = list()
	var/observation_events = 0

/datum/scp178_research_system/New(obj/item/P)
	parent = P

/datum/scp178_research_system/proc/record_observation(mob/living/carbon/human/observer, event_type)
	observation_events++
	research_data["[world.time]"] = list("observer" = observer.ckey, "event" = event_type)
