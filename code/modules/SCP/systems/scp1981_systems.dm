/datum/scp1981_video_system
	var/obj/item/scp1981/owner
	var/video_manipulation = 0
	var/max_video_manipulation = 100
	var/video_evolution = 1
	var/max_video_evolution = 5
	var/video_cooldown = 0
	var/video_cooldown_time = 30 SECONDS
	var/video_events = 0

/datum/scp1981_video_system/New(obj/item/scp1981/new_owner)
	owner = new_owner

/datum/scp1981_video_system/proc/process_video()
	if(!owner)
		return
	var/list/viewers = list()
	for(var/mob/living/carbon/human/H in range(5, owner))
		if(H.stat != DEAD)
			viewers += H
	if(length(viewers) > 0 && prob(2))
		increase_video_manipulation()
	if(video_manipulation > 10 && length(viewers) > 0)
		apply_video_effects(viewers)
	if(video_manipulation >= max_video_manipulation && video_evolution < max_video_evolution && prob(1))
		evolve_video_stage()

/datum/scp1981_video_system/proc/increase_video_manipulation()
	video_manipulation = min(max_video_manipulation, video_manipulation + 5)
	video_events++

/datum/scp1981_video_system/proc/apply_video_effects(list/viewers)
	for(var/mob/living/carbon/human/H in viewers)
		var/video_intensity = video_manipulation / max_video_manipulation
		if(prob(8 * video_intensity))
			to_chat(H, SPAN_DANGER("You see disturbing video imagery that seems to distort reality..."))
			apply_damage_type(H, 2, DAMAGE_ABSTRACT_COGNITOHAZARD)
		if(prob(5 * video_intensity))
			to_chat(H, SPAN_DANGER("The video recording shows impossible scenes that shouldn't exist..."))
			H.adjustHalLoss(10)

/datum/scp1981_video_system/proc/evolve_video_stage()
	video_evolution = min(max_video_evolution, video_evolution + 1)
	var/evolution_message = ""
	switch(video_evolution)
		if(2)
			evolution_message = "SCP-1981 evolves enhanced video manipulation!"
		if(3)
			evolution_message = "SCP-1981 evolves reality distortion abilities!"
		if(4)
			evolution_message = "SCP-1981 evolves temporal manipulation powers!"
		if(5)
			evolution_message = "SCP-1981 achieves ultimate video evolution!"
	owner.visible_message(SPAN_DANGER("[evolution_message]"))

/datum/scp1981_reality_system
	var/obj/item/scp1981/owner
	var/reality_distortion = 0
	var/max_reality_distortion = 100
	var/distortion_potency = 1
	var/max_distortion_potency = 10
	var/reality_cooldown = 0
	var/reality_cooldown_time = 20 SECONDS
	var/reality_events = 0

/datum/scp1981_reality_system/New(obj/item/scp1981/new_owner)
	owner = new_owner

/datum/scp1981_reality_system/proc/process_reality()
	if(!owner)
		return
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in range(4, owner))
		if(H.stat != DEAD)
			targets += H
	if(length(targets) > 0 && prob(1))
		increase_reality_distortion()
	if(reality_distortion > 15 && length(targets) > 0)
		apply_reality_effects(targets)
	if(reality_distortion > 50 && distortion_potency < max_distortion_potency && prob(1))
		increase_distortion_potency()

/datum/scp1981_reality_system/proc/increase_reality_distortion()
	reality_distortion = min(max_reality_distortion, reality_distortion + 3)
	reality_events++

/datum/scp1981_reality_system/proc/apply_reality_effects(list/targets)
	for(var/mob/living/carbon/human/H in targets)
		var/distortion_factor = reality_distortion / max_reality_distortion
		if(prob(6 * distortion_factor))
			to_chat(H, SPAN_DANGER("Reality seems to distort and warp around you..."))
			apply_damage_type(H, 3, DAMAGE_ABSTRACT_COGNITOHAZARD)
		if(prob(4 * distortion_factor))
			to_chat(H, SPAN_DANGER("The laws of physics seem to bend and break..."))
			H.adjustHalLoss(15)

/datum/scp1981_reality_system/proc/increase_distortion_potency()
	distortion_potency = min(max_distortion_potency, distortion_potency + 1)
	for(var/mob/living/carbon/human/H in range(6, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("The reality distortion becomes more potent and dangerous..."))

/datum/scp1981_temporal_system
	var/obj/item/scp1981/owner
	var/temporal_effects = 0
	var/max_temporal_effects = 100
	var/temporal_mastery = 0
	var/max_temporal_mastery = 100
	var/temporal_cooldown = 0
	var/temporal_cooldown_time = 45 SECONDS
	var/temporal_events = 0

/datum/scp1981_temporal_system/New(obj/item/scp1981/new_owner)
	owner = new_owner

/datum/scp1981_temporal_system/proc/process_temporal()
	if(!owner)
		return
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in range(6, owner))
		if(H.stat != DEAD)
			targets += H
	if(length(targets) > 0 && prob(1))
		increase_temporal_effects()
	if(temporal_effects > 20 && length(targets) > 0)
		apply_temporal_effects(targets)
	if(temporal_effects > 60 && temporal_mastery < max_temporal_mastery && prob(1))
		increase_temporal_mastery()

/datum/scp1981_temporal_system/proc/increase_temporal_effects()
	temporal_effects = min(max_temporal_effects, temporal_effects + 4)
	temporal_events++

/datum/scp1981_temporal_system/proc/apply_temporal_effects(list/targets)
	for(var/mob/living/carbon/human/H in targets)
		var/temporal_factor = temporal_effects / max_temporal_effects
		if(prob(5 * temporal_factor))
			to_chat(H, SPAN_DANGER("Time seems to behave strangely around you..."))
			apply_damage_type(H, 2, DAMAGE_ABSTRACT_COGNITOHAZARD)
		if(prob(3 * temporal_factor))
			to_chat(H, SPAN_DANGER("You feel moments of temporal displacement..."))
			H.adjustHalLoss(12)

/datum/scp1981_temporal_system/proc/increase_temporal_mastery()
	temporal_mastery = min(max_temporal_mastery, temporal_mastery + 5)
	for(var/mob/living/carbon/human/H in range(8, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("The temporal manipulation becomes more sophisticated..."))

/datum/scp1981_synthesis_system
	var/obj/item/scp1981/owner
	var/synthesis_cooldown = 0
	var/synthesis_cooldown_time = 60 SECONDS
	var/synthesis_events = 0

/datum/scp1981_synthesis_system/New(obj/item/scp1981/new_owner)
	owner = new_owner

/datum/scp1981_synthesis_system/proc/process_synthesis()
	if(!owner)
		return
	if(owner.video_system && owner.reality_system && owner.temporal_system)
		var/video_ready = owner.video_system.video_manipulation > 70
		var/reality_ready = owner.reality_system.reality_distortion > 70
		var/temporal_ready = owner.temporal_system.temporal_effects > 70
		if(video_ready && reality_ready && temporal_ready && world.time >= synthesis_cooldown)
			trigger_synthesis()

/datum/scp1981_synthesis_system/proc/trigger_synthesis()
	synthesis_cooldown = world.time + synthesis_cooldown_time
	synthesis_events++
	for(var/mob/living/carbon/human/H in range(8, owner))
		if(H.stat != DEAD)
			to_chat(H, SPAN_DANGER("You experience overwhelming video distortion and reality warping!"))
			apply_damage_type(H, 15, DAMAGE_ABSTRACT_COGNITOHAZARD)
			H.adjustHalLoss(25)
	owner.visible_message(SPAN_DANGER("SCP-1981 synthesizes all its effects in a powerful burst!"))

/datum/scp1981_research_system
	var/obj/item/scp1981/owner
	var/list/research_data = list()

/datum/scp1981_research_system/New(obj/item/scp1981/new_owner)
	owner = new_owner

/datum/scp1981_research_system/proc/process_research()
	if(!owner)
		return
	var/list/current_data = list(
		"video_manipulation" = owner.video_system ? owner.video_system.video_manipulation : 0,
		"video_evolution" = owner.video_system ? owner.video_system.video_evolution : 1,
		"reality_distortion" = owner.reality_system ? owner.reality_system.reality_distortion : 0,
		"distortion_potency" = owner.reality_system ? owner.reality_system.distortion_potency : 1,
		"temporal_effects" = owner.temporal_system ? owner.temporal_system.temporal_effects : 0,
		"temporal_mastery" = owner.temporal_system ? owner.temporal_system.temporal_mastery : 0,
		"video_events" = owner.video_system ? owner.video_system.video_events : 0,
		"reality_events" = owner.reality_system ? owner.reality_system.reality_events : 0,
		"temporal_events" = owner.temporal_system ? owner.temporal_system.temporal_events : 0,
		"synthesis_events" = owner.synthesis_system ? owner.synthesis_system.synthesis_events : 0
	)
	research_data = current_data

/datum/scp1981_research_system/proc/contribute_research_data()
	if(!owner || !owner.SCP)
		return
