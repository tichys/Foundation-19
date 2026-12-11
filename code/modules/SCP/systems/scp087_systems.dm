/datum/scp087_descent_system
	var/obj/structure/scp087/owner
	var/descent_level = 0
	var/max_descent_level = 100
	var/descent_intensity = 0
	var/max_descent_intensity = 50
	var/descent_cooldown = 0
	var/descent_cooldown_time = 30 SECONDS
	var/descents_performed = 0

/datum/scp087_descent_system/New(obj/structure/scp087/new_owner)
	owner = new_owner

/datum/scp087_descent_system/proc/process_descent()
	if(!owner)
		return
	var/list/nearby_targets = list()
	for(var/mob/living/carbon/human/H in range(5, owner))
		if(H.stat != DEAD)
			nearby_targets += H
	if(length(nearby_targets) > 0 && prob(3))
		progress_descent()
	if(length(nearby_targets) > 2 && world.time >= descent_cooldown)
		increase_descent_intensity()

/datum/scp087_descent_system/proc/progress_descent()
	descent_level = min(max_descent_level, descent_level + 1)
	descents_performed++
	for(var/mob/living/carbon/human/H in range(5, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("The stairwell seems to descend deeper into endless darkness..."))

/datum/scp087_descent_system/proc/increase_descent_intensity()
	descent_cooldown = world.time + descent_cooldown_time
	descent_intensity = min(max_descent_intensity, descent_intensity + 5)
	for(var/mob/living/carbon/human/H in range(4, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("The darkness below grows more oppressive and infinite..."))
			if(descent_intensity > 30)
				apply_damage_type(H, 2, DAMAGE_ABSTRACT_ANOMALOUS)

/datum/scp087_horror_system
	var/obj/structure/scp087/owner
	var/psychological_horror = 0
	var/max_psychological_horror = 50
	var/horror_intensity = 0
	var/max_horror_intensity = 50
	var/horror_cooldown = 0
	var/horror_cooldown_time = 20 SECONDS
	var/horror_events = 0

/datum/scp087_horror_system/New(obj/structure/scp087/new_owner)
	owner = new_owner

/datum/scp087_horror_system/proc/process_horror()
	if(!owner)
		return
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in range(5, owner))
		if(H.stat != DEAD)
			targets += H
	if(length(targets) > 0 && prob(2))
		increase_psychological_horror()
	if(psychological_horror > 10 && length(targets) > 0)
		apply_horror_effects(targets)

/datum/scp087_horror_system/proc/increase_psychological_horror()
	psychological_horror = min(max_psychological_horror, psychological_horror + 3)
	horror_events++

/datum/scp087_horror_system/proc/apply_horror_effects(list/targets)
	for(var/mob/living/carbon/human/H in targets)
		var/horror_intensity_factor = psychological_horror / max_psychological_horror
		if(prob(10 * horror_intensity_factor))
			to_chat(H, SPAN_DANGER("You feel an overwhelming sense of dread and despair..."))
			apply_damage_type(H, 3, DAMAGE_ABSTRACT_ANOMALOUS)
		if(prob(5 * horror_intensity_factor))
			to_chat(H, SPAN_DANGER("The darkness seems to whisper unspeakable things..."))
			H.adjustHalLoss(10)

/datum/scp087_horror_system/proc/intensify_horror()
	if(world.time < horror_cooldown)
		return
	horror_cooldown = world.time + horror_cooldown_time
	horror_intensity = min(max_horror_intensity, horror_intensity + 10)
	for(var/mob/living/carbon/human/H in range(6, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("The psychological pressure becomes almost unbearable..."))
			if(horror_intensity > 30)
				apply_damage_type(H, 5, DAMAGE_ABSTRACT_ANOMALOUS)
				H.adjustHalLoss(15)

/datum/scp087_entity_system
	var/obj/structure/scp087/owner
	var/entity_encounters = 0
	var/max_entity_encounters = 25
	var/entity_presence = 0
	var/max_entity_presence = 25
	var/entity_cooldown = 0
	var/entity_cooldown_time = 45 SECONDS
	var/entity_events = 0

/datum/scp087_entity_system/New(obj/structure/scp087/new_owner)
	owner = new_owner

/datum/scp087_entity_system/proc/process_entity()
	if(!owner)
		return
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in range(4, owner))
		if(H.stat != DEAD)
			targets += H
	if(length(targets) > 0 && prob(1))
		manifest_entity_presence()
	if(length(targets) > 1 && world.time >= entity_cooldown && prob(3))
		create_entity_encounter(targets)

/datum/scp087_entity_system/proc/manifest_entity_presence()
	entity_presence = min(max_entity_presence, entity_presence + 2)
	entity_events++
	for(var/mob/living/carbon/human/H in range(4, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("You sense something watching you from the depths below..."))

/datum/scp087_entity_system/proc/create_entity_encounter(list/targets)
	entity_cooldown = world.time + entity_cooldown_time
	entity_encounters = min(max_entity_encounters, entity_encounters + 1)
	entity_events++
	var/encounter_type = pick("sounds", "movement", "presence", "terror")
	switch(encounter_type)
		if("sounds")
			for(var/mob/living/carbon/human/H in targets)
				to_chat(H, SPAN_DANGER("You hear something moving in the darkness below..."))
				playsound(owner, 'sounds/effects/ghost.ogg', 30, 0)
		if("movement")
			for(var/mob/living/carbon/human/H in targets)
				to_chat(H, SPAN_DANGER("Something shifts in the shadows far below..."))
				apply_damage_type(H, 2, DAMAGE_ABSTRACT_ANOMALOUS)
		if("presence")
			for(var/mob/living/carbon/human/H in targets)
				to_chat(H, SPAN_DANGER("You feel the unmistakable presence of something malevolent..."))
				H.adjustHalLoss(20)
		if("terror")
			for(var/mob/living/carbon/human/H in targets)
				to_chat(H, SPAN_DANGER("A wave of pure terror washes over you!"))
				apply_damage_type(H, 5, DAMAGE_ABSTRACT_ANOMALOUS)
				H.adjustHalLoss(15)

/datum/scp087_environmental_system
	var/obj/structure/scp087/owner
	var/darkness_level = 1
	var/max_darkness_level = 5
	var/atmospheric_pressure = 1.0
	var/temperature_drop = 0
	var/darkness_events = 0

/datum/scp087_environmental_system/New(obj/structure/scp087/new_owner)
	owner = new_owner

/datum/scp087_environmental_system/proc/process_environment()
	if(!owner)
		return
	var/list/nearby_people = list()
	for(var/mob/living/carbon/human/H in range(6, owner))
		if(H.stat != DEAD)
			nearby_people += H
	if(length(nearby_people) > 0 && prob(1))
		increase_darkness()
	if(darkness_level > 2)
		apply_environmental_effects(nearby_people)

/datum/scp087_environmental_system/proc/increase_darkness()
	if(darkness_level < max_darkness_level)
		darkness_level++
		darkness_events++
		for(var/mob/living/carbon/human/H in range(6, owner))
			if(H.stat != DEAD)
				to_chat(H, SPAN_DANGER("The darkness grows deeper and more oppressive..."))

/datum/scp087_environmental_system/proc/apply_environmental_effects(list/targets)
	for(var/mob/living/carbon/human/H in targets)
		var/darkness_factor = darkness_level / max_darkness_level
		if(prob(5 * darkness_factor))
			to_chat(H, SPAN_DANGER("The oppressive darkness makes it hard to breathe..."))
			H.adjustHalLoss(8)
		if(prob(3 * darkness_factor))
			to_chat(H, SPAN_DANGER("The supernatural cold chills you to the bone..."))
			apply_damage_type(H, 1, DAMAGE_ABSTRACT_ANOMALOUS)

/datum/scp087_research_system
	var/obj/structure/scp087/owner
	var/list/research_data = list()

/datum/scp087_research_system/New(obj/structure/scp087/new_owner)
	owner = new_owner

/datum/scp087_research_system/proc/process_research()
	if(!owner)
		return
	var/list/current_data = list(
		"descent_level" = owner.descent_system ? owner.descent_system.descent_level : 0,
		"descent_intensity" = owner.descent_system ? owner.descent_system.descent_intensity : 0,
		"psychological_horror" = owner.horror_system ? owner.horror_system.psychological_horror : 0,
		"horror_intensity" = owner.horror_system ? owner.horror_system.horror_intensity : 0,
		"entity_encounters" = owner.entity_system ? owner.entity_system.entity_encounters : 0,
		"entity_presence" = owner.entity_system ? owner.entity_system.entity_presence : 0,
		"darkness_level" = owner.environmental_system ? owner.environmental_system.darkness_level : 1,
		"descents_performed" = owner.descent_system ? owner.descent_system.descents_performed : 0,
		"horror_events" = owner.horror_system ? owner.horror_system.horror_events : 0,
		"entity_events" = owner.entity_system ? owner.entity_system.entity_events : 0,
		"darkness_events" = owner.environmental_system ? owner.environmental_system.darkness_events : 0
	)
	research_data = current_data

/datum/scp087_research_system/proc/contribute_research_data()
	if(!owner || !owner.SCP)
		return
