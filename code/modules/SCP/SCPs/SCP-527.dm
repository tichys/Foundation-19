/mob/living/carbon/human/scp527
	name = "Mr.Fish"
	desc = "A strange fish like man"

	status_flags = NO_ANTAG

	var/spawn_area
	var/comfort = 100
	var/comfort_decay_rate = 0.03
	var/swim_time = 0
	var/conversations_held = 0
	var/underwater_mode = FALSE
	var/water_healing_rate = 1
	var/fish_communication_range = 10

/mob/living/carbon/human/scp527/Initialize(mapload, new_species = "SCP-527")
	. = ..()
	SCP = new /datum/scp(
		src,
		"Mr.Fish",
		SCP_SAFE,
		"527",
		SCP_PLAYABLE|SCP_ROLEPLAY
	)

	SCP.min_time = 15 MINUTES
	SCP.min_playercount = 5

	init_skills()

	var/decl/hierarchy/outfit/scp527/outfit = outfit_by_type(/decl/hierarchy/outfit/scp527)
	outfit.equip(src)
	spawn_area = get_area(src)
	add_verb(src, list(
		/mob/living/carbon/human/scp527/proc/dive,
		/mob/living/carbon/human/scp527/proc/breathe_underwater,
		/mob/living/carbon/human/scp527/proc/communicate_with_fish,
	))

/mob/living/carbon/human/scp527/Life()
	. = ..()
	comfort = max(0, comfort - comfort_decay_rate)
	if(spawn_area)
		var/area/current = get_area(src)
		if(current != spawn_area && SCP && SCP.research && SCP.research.containment_status != SCP_BREACHED)
			SCP.research.set_containment_status(SCP_BREACHED)
		else if(current == spawn_area && SCP && SCP.research && SCP.research.containment_status == SCP_BREACHED)
			SCP.research.set_containment_status(SCP_CONTAINED)
	if(stat == DEAD)
		return
	var/turf/T = get_turf(src)
	if(scp527_is_water_turf(T))
		underwater_mode = TRUE
		swim_time++
		if(health < maxHealth)
			adjustBruteLoss(-water_healing_rate)
		add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/scp527_swim, TRUE, -0.5)
	else
		underwater_mode = FALSE
		remove_movespeed_modifier(/datum/movespeed_modifier/scp527_swim)

/mob/living/carbon/human/scp527/hear_say(message, verb = "says", datum/language/language = null, alt_name = "", italics = 0, mob/speaker = null)
	. = ..()
	if(speaker && speaker != src)
		comfort = min(100, comfort + 1)
		conversations_held++
		hook_scp_interaction(speaker, "527", "communication")

/mob/living/carbon/human/scp527/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("A fish-headed humanoid from Dr. Wondertainment's 'Mr.' series."))
	to_chat(user, SPAN_NOTICE("He seems comfortable in and out of water."))

/mob/living/carbon/human/scp527/get_status_tab_items()
	. = ..()
	. += "Comfort: [round(comfort)]"
	. += "Underwater mode: [underwater_mode ? "ON" : "OFF"]"
	. += "Swim time: [swim_time]"

/mob/living/carbon/human/scp527/proc/dive()
	set name = "Dive Into Water"
	set category = "SCP-527"
	var/turf/water = scp527_find_water_turf(src, 3)
	if(!water)
		to_chat(src, SPAN_WARNING("No water nearby to dive into!"))
		return
	visible_message(SPAN_NOTICE("[src] dives into the water!"), SPAN_NOTICE("You dive into the water."))
	forceMove(water)
	underwater_mode = TRUE
	swim_time++
	hook_scp_interaction(src, "527", "exploration")

/mob/living/carbon/human/scp527/proc/breathe_underwater()
	set name = "Toggle Underwater Mode"
	set category = "SCP-527"
	underwater_mode = !underwater_mode
	to_chat(src, SPAN_NOTICE("You [underwater_mode ? "begin" : "stop"] breathing underwater."))

/mob/living/carbon/human/scp527/proc/communicate_with_fish()
	set name = "Communicate With Fish"
	set category = "SCP-527"
	var/list/fish = list()
	for(var/mob/living/simple_animal/A in range(fish_communication_range, src))
		if(findtext(lowertext(A.name), "fish"))
			fish += A
	if(length(fish))
		to_chat(src, SPAN_NOTICE("You sense [length(fish)] fish nearby."))
		return fish
	to_chat(src, SPAN_NOTICE("You sense no fish nearby."))
	return null

/mob/living/carbon/human/scp527/proc/init_skills()
	skillset.skill_list = list()
	for(var/decl/hierarchy/skill/S in GLOB.skills)
		skillset.skill_list[S.type] = SKILL_UNTRAINED
	skillset.skill_list[SKILL_FINANCE] = SKILL_TRAINED
	skillset.skill_list[SKILL_COMPUTER] = SKILL_TRAINED
	skillset.skill_list[SKILL_HAULING] = SKILL_TRAINED
	skillset.skill_list[SKILL_COOKING] = SKILL_TRAINED
	skillset.on_levels_change()

/mob/living/carbon/human/scp527/Login()
	. = ..()
	if(client)
		add_language(LANGUAGE_ENGLISH)
		add_language(LANGUAGE_HUMAN_FRENCH)

/proc/scp527_is_water_turf(turf/T)
	if(!istype(T))
		return FALSE
	return istype(T, /turf/simulated/floor/beach/water) || istype(T, /turf/simulated/floor/exoplanet/water) || istype(T, /turf/unsimulated/beach/water)

/proc/scp527_find_water_turf(atom/center, radius)
	if(!center)
		return null
	for(var/turf/T in range(radius, center))
		if(scp527_is_water_turf(T))
			return T
	return null

/datum/movespeed_modifier/scp527_swim
	variable = TRUE
