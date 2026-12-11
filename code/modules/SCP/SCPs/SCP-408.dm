#define SCP408_STATE_DORMANT "dormant"
#define SCP408_STATE_AWARE "aware"
#define SCP408_STATE_ACTIVE "active"
#define SCP408_STATE_SWARM "swarm"

/mob/living/scp/scp408
	dextrous = FALSE
	ai_enabled = TRUE
	name = "SCP-408"
	desc = "A swarm of iridescent butterflies that can become invisible and disrupt visual perception."
	icon = 'icons/obj/crafting_icons.dmi'
	icon_state = "butterfly"
	real_name = "SCP-408"
	persistence_id = "SCP-408"

	var/swarm_state = SCP408_STATE_DORMANT
	var/invisibility_active = FALSE
	var/invisibility_cooldown = 0
	var/disruption_range = 5
	var/disruption_cooldown = 0
	var/swarm_size = 100
	var/max_swarm_size = 500
	var/healing_aura_active = FALSE
	var/list/affected_mobs = list()

/mob/living/scp/scp408/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "SCP-408", SCP_EUCLID, "408")
	max_scp_health = 200
	scp_health = max_scp_health
	alpha = 200

/mob/living/scp/scp408/Destroy()
	deactivate_invisibility()
	deactivate_disruption()
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/scp408/Life()
	. = ..()
	if(stat == DEAD)
		return
	update_swarm_state()
	process_swarm_effects()
	affect_perception_sanity()
	if(prob(3) && !invisibility_active)
		flick("butterfly", src)

/mob/living/scp/scp408/proc/update_swarm_state()
	if(swarm_size < 50)
		swarm_state = SCP408_STATE_DORMANT
	else if(swarm_size < 150)
		swarm_state = SCP408_STATE_AWARE
	else if(swarm_size < 350)
		swarm_state = SCP408_STATE_ACTIVE
	else
		swarm_state = SCP408_STATE_SWARM

/mob/living/scp/scp408/proc/process_swarm_effects()
	switch(swarm_state)
		if(SCP408_STATE_DORMANT)
			return
		if(SCP408_STATE_AWARE)
			if(prob(5))
				for(var/mob/living/carbon/human/H in range(3, src))
					if(H.sanity)
						H.sanity.hallucination_level = min(H.sanity.hallucination_level + 1, 100)
		if(SCP408_STATE_ACTIVE)
			if(!invisibility_active && prob(10))
				activate_invisibility()
			if(prob(8))
				for(var/mob/living/carbon/human/H in range(disruption_range, src))
					if(H.sanity)
						H.sanity.hallucination_level = min(H.sanity.hallucination_level + 3, 100)
						if(prob(20))
							H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 2)
		if(SCP408_STATE_SWARM)
			if(!invisibility_active && prob(15))
				activate_invisibility()
			if(prob(10))
				activate_disruption()
			if(prob(5))
				healing_aura()

/mob/living/scp/scp408/proc/activate_invisibility()
	if(invisibility_active || world.time < invisibility_cooldown)
		return
	invisibility_active = TRUE
	invisibility = INVISIBILITY_OBSERVER
	alpha = 0
	visible_message(SPAN_NOTICE("The swarm of butterflies fades from view!"))
	playsound(src, 'sounds/effects/bamf.ogg', 20, TRUE)

/mob/living/scp/scp408/proc/deactivate_invisibility()
	if(!invisibility_active)
		return
	invisibility_active = FALSE
	invisibility = 0
	alpha = 200
	invisibility_cooldown = world.time + 200
	visible_message(SPAN_NOTICE("A swarm of iridescent butterflies materializes!"))

/mob/living/scp/scp408/proc/activate_disruption()
	if(world.time < disruption_cooldown)
		return
	disruption_cooldown = world.time + 300
	for(var/mob/living/carbon/human/H in range(disruption_range, src))
		if(H == src || H.stat == DEAD)
			continue
		H.overlay_fullscreen("scp408_disrupt", /atom/movable/screen/fullscreen/flash)
		addtimer(CALLBACK(H, /mob/proc/clear_fullscreen, "scp408_disrupt", 10), rand(20, 60))
		if(H.sanity)
			H.sanity.hallucination_level = min(H.sanity.hallucination_level + 10, 100)
		to_chat(H, SPAN_WARNING("Your vision blurs and distorts as colors shift around you!"))
		hook_scp_combat(H, "408", 0, 10)
	visible_message(SPAN_NOTICE("The butterflies pulse with iridescent light!"))

/mob/living/scp/scp408/proc/deactivate_disruption()
	for(var/mob/living/carbon/human/H in affected_mobs)
		if(H)
			H.clear_fullscreen("scp408_disrupt")
	affected_mobs.Cut()

/mob/living/scp/scp408/proc/healing_aura()
	healing_aura_active = TRUE
	for(var/mob/living/carbon/human/H in range(2, src))
		if(H.stat == DEAD)
			continue
		H.adjustBruteLoss(-5)
		H.adjustFireLoss(-5)
		if(H.sanity)
			H.sanity.adjust_sanity(3)
		hook_scp_care(H, "408", "healing_aura")
	addtimer(CALLBACK(src, PROC_REF(end_healing_aura)), 100)

/mob/living/scp/scp408/proc/end_healing_aura()
	healing_aura_active = FALSE

/mob/living/scp/scp408/proc/affect_perception_sanity()
	return

/mob/living/scp/scp408/UnarmedAttack(atom/A)
	if(ishuman(A))
		var/mob/living/carbon/human/H = A
		if(healing_aura_active)
			H.adjustBruteLoss(-10)
			H.adjustFireLoss(-10)
			if(H.sanity)
				H.sanity.adjust_sanity(5)
			to_chat(H, SPAN_NOTICE("The butterflies settle on you briefly, and you feel refreshed."))
		else
			if(H.sanity)
				H.sanity.hallucination_level = min(H.sanity.hallucination_level + 5, 100)
			to_chat(H, SPAN_WARNING("The butterflies flutter around you, making it hard to focus!"))
		return
	return ..()

/mob/living/scp/scp408/examine(mob/user)
	. = ..()
	if(invisibility_active && !istype(user, /mob/observer))
		return
	if(ishuman(user))
		to_chat(user, SPAN_NOTICE("This is SCP-408, a swarm of illusory butterflies. They can become invisible and disrupt visual perception."))
		hook_scp_interaction(user, "408", "observation")

/mob/living/scp/scp408/get_status_tab_items()
	. = ..()
	. += "Swarm State: [swarm_state]"
	. += "Swarm Size: [swarm_size]/[max_swarm_size]"
	. += "Invisible: [invisibility_active ? "Yes" : "No"]"
