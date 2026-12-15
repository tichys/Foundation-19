

/mob/living/carbon/human/scp073
	name = "cybernetic man"
	desc = "A man with dark skin, wearing a business suit. His arms, legs, and partial torso have been replaced with cybernetic prosthetics of unknown make. Where he walks, plants wither and die."
	icon = 'icons/SCP/scp-073.dmi'

	status_flags = NO_ANTAG
	usefov = FALSE

	//Config

	///Multiplier for reflected damage
	var/damage_reflection_ratio = 1.0
	///Minimum interval between reflections (anti-spam)
	var/reflection_interval = 1 SECOND
	///How long the memory confusion lasts on touch
	var/memory_wipe_duration = 60 SECONDS
	///Radius of the passive decay aura
	var/decay_radius = 3

	//Mechanical

	///Last reflection timestamp (anti-spam)
	var/reflection_cooldown_track = 0
	///Decay aura tick timer
	var/decay_cooldown_track = 0
	///Who last attacked us (LAssailant is the general mob var; we keep our own for reliability)
	var/mob/living/last_attacker
	///Is the reflect burst active?
	var/reflect_burst_active = FALSE

	//Ability cooldowns
	var/reflect_burst_cooldown = 0
	var/decay_touch_cooldown = 0
	var/memory_wipe_cooldown = 0
	var/decay_pulse_cooldown = 0

	var/datum/action/scp073_reflect_burst/reflect_burst_action
	var/datum/action/scp073_decay_touch/decay_touch_action
	var/datum/action/scp073_memory_wipe/memory_wipe_action
	var/datum/action/scp073_decay_pulse/decay_pulse_action

	//Lifetime counters
	var/reflections_count = 0
	var/memories_wiped = 0

/mob/living/carbon/human/scp073/Initialize(mapload, new_species = "SCP-073")
	. = ..()
	SCP = new /datum/scp(
		src,
		"cybernetic man",
		SCP_EUCLID,
		"073",
		SCP_PLAYABLE
	)
	SCP.min_playercount = 10
	SCP.min_time = 10 MINUTES
	SCP.regular_examine = TRUE
	SCP.custom_possession_announce = TRUE // own motion-sensor line in do_possession

	// He arrives dressed: pressed black suit and shoes, per his description.
	var/obj/item/clothing/under/uniform = new /obj/item/clothing/under/lawyer/black(src)
	equip_to_slot_if_possible(uniform, slot_w_uniform)
	var/obj/item/clothing/shoes/shoes = new /obj/item/clothing/shoes/black(src)
	equip_to_slot_if_possible(shoes, slot_shoes)

	reflect_burst_action = new /datum/action/scp073_reflect_burst(src)
	decay_touch_action = new /datum/action/scp073_decay_touch(src)
	memory_wipe_action = new /datum/action/scp073_memory_wipe(src)
	decay_pulse_action = new /datum/action/scp073_decay_pulse(src)
	reflect_burst_action.Grant(src)
	decay_touch_action.Grant(src)
	memory_wipe_action.Grant(src)
	decay_pulse_action.Grant(src)

/mob/living/carbon/human/scp073/Destroy()
	QDEL_NULL(reflect_burst_action)
	QDEL_NULL(decay_touch_action)
	QDEL_NULL(memory_wipe_action)
	QDEL_NULL(decay_pulse_action)
	last_attacker = null
	return ..()

// ---------------------------------------------------------------------------
// Life: decay aura + sanity proximity drain

/mob/living/carbon/human/scp073/do_possession(mob/observer/ghost/possessor)
	. = ..()
	if(!.)
		return
	priority_announcement.Announce("Motion sensors triggered in the containment chamber of SCP-073, on-site security personnel are to investigate the issue.", "Motion Sensors")

/mob/living/carbon/human/scp073/Life()
	. = ..()
	if(stat == DEAD)
		return
	process_decay_aura()

/mob/living/carbon/human/scp073/proc/process_decay_aura()
	if(world.time < decay_cooldown_track)
		return
	decay_cooldown_track = world.time + 5 SECONDS
	// Flora withers and dies around him.
	for(var/obj/structure/flora/F in range(decay_radius, src))
		if(prob(30))
			var/obj/effect/decal/cleanable/ash/A = new(get_turf(F))
			A.name = "decayed plant matter"
			qdel(F)
	// Organic items rot: food, grown produce, seeds.
	for(var/obj/item/reagent_containers/food/F in range(decay_radius, src))
		if(prob(40))
			var/obj/effect/decal/cleanable/ash/A = new(get_turf(F))
			A.name = "decayed food"
			qdel(F)
	for(var/obj/item/seeds/S in range(decay_radius, src))
		if(prob(40))
			qdel(S)
	// Organic hands rot their produce: hydroponics trays in range lose health.
	for(var/mob/living/carbon/human/H in range(1, src))
		if(H == src)
			continue
		// Passive psychological pressure on those lingering too close.
		if(H.sanity && prob(10))
			H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 1)

// ---------------------------------------------------------------------------
// Damage reflection

/mob/living/carbon/human/scp073/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, damage_flags = 0, obj/used_weapon = null, armor_pen, silent = FALSE, obj/item/organ/external/given_organ = null)
	// Reflect physical harm back on the attacker. Anomalous/scp-sourced
	// damage (flagged via used_weapon SCP or no attacker) is absorbed
	// straight -- his body simply doesn't register it.
	if(damage <= 0)
		return ..()
	if(damagetype == BRUTE || damagetype == BURN || damagetype == TOX)
		if(!silent)
			reflect_damage(damage, damagetype, used_weapon)
		return 0 // 073 takes nothing
	return ..()

/mob/living/carbon/human/scp073/proc/reflect_damage(amount, damagetype, obj/used_weapon)
	var/mob/living/attacker = last_attacker
	// Fallback: the weapon holder, if identifiable.
	if(!attacker && istype(used_weapon) && used_weapon.loc && ishuman(used_weapon.loc))
		attacker = used_weapon.loc
	if(!attacker || attacker == src || attacker.stat == DEAD)
		return
	if(world.time < reflection_cooldown_track)
		return
	reflection_cooldown_track = world.time + reflection_interval

	var/reflected = round(amount * damage_reflection_ratio, 1)
	if(reflected <= 0)
		return

	switch(damagetype)
		if(BRUTE)
			attacker.apply_damage(reflected, BRUTE, ran_zone())
		if(BURN)
			attacker.apply_damage(reflected, BURN, ran_zone())
		if(TOX)
			attacker.apply_damage(reflected, TOX)

	attacker.visible_message(
		SPAN_DANGER("[attacker]'s attack is reflected back upon [attacker.p_them()]!"),
		SPAN_USERDANGER("Your attack is reflected back! The pain is your own!")
	)
	playsound(src, 'sounds/weapons/punch1.ogg', 50, TRUE)
	reflections_count++
	hook_scp_interaction(attacker, "073", "damage reflection")

// Track our attacker: melee (unarmed/weapon), bullets, grabs.
/mob/living/carbon/human/scp073/attack_hand(mob/living/carbon/M as mob)
	if(istype(M) && M != src && M.a_intent == I_HURT)
		last_attacker = M
	return ..()

/mob/living/carbon/human/scp073/attackby(obj/item/O as obj, mob/user as mob)
	if(istype(user) && user != src)
		last_attacker = user
	return ..()

/mob/living/carbon/human/scp073/bullet_act(obj/item/projectile/P, def_zone)
	if(P?.firer && ismob(P.firer) && P.firer != src)
		var/mob/F = P.firer
		if(istype(F))
			last_attacker = F
	return ..()

/mob/living/carbon/human/scp073/hitby(atom/movable/AM, datum/thrownthing/TT)
	if(TT?.thrower && ismob(TT.thrower))
		var/mob/T = TT.thrower
		if(istype(T))
			last_attacker = T
	return ..()

/mob/living/carbon/human/scp073/attack_generic(mob/user, damage, attack_message)
	if(istype(user) && user != src)
		last_attacker = user
	return ..()

// ---------------------------------------------------------------------------
// Memory touch (unarmed attack on humans)

/mob/living/carbon/human/scp073/UnarmedAttack(atom/target)
	// Organic matter rots at his touch.
	if(istype(target, /obj/item/reagent_containers/food) || istype(target, /obj/item/seeds) || istype(target, /obj/item/reagent_containers/food/snacks/grown))
		target.visible_message(SPAN_DANGER("[target] rapidly decays at [src]'s touch!"))
		var/obj/effect/decal/cleanable/ash/rot = new(get_turf(target))
		rot.name = "decayed organic matter"
		qdel(target)
		return

	if(istype(target, /obj/structure/flora))
		var/obj/effect/decal/cleanable/ash/A = new(get_turf(target))
		A.name = "decayed plant matter"
		qdel(target)
		return

	if(istype(target, /mob/living/carbon/human) && target != src)
		var/mob/living/carbon/human/H = target
		if(world.time < memory_wipe_cooldown)
			to_chat(src, SPAN_WARNING("Your touch has scrambled someone's memory too recently."))
			return
		memory_wipe_cooldown = world.time + memory_wipe_duration
		H.visible_message(SPAN_NOTICE("[src] touches [H] gently."), SPAN_USERDANGER("Your mind goes blank -- you can't remember who you are or why you're here."))
		H.adjust_confusion(memory_wipe_duration)
		if(H.sanity)
			H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 5)
			H.sanity.hallucination_level = min(H.sanity.hallucination_level + 5, 100)
		memories_wiped++
		hook_scp_interaction(H, "073", "memory touch")
		return

	return ..()

// ---------------------------------------------------------------------------
// Examine

/mob/living/carbon/human/scp073/examine(mob/user)
	. = ..()
	if(user == src)
		return
	. += SPAN_WARNING("His arms, legs, and partial torso are cybernetic prosthetics of unknown make.")
	. += SPAN_WARNING("Any harm inflicted upon him is reflected back to the attacker. Plants wither in his presence.")

// ---------------------------------------------------------------------------
// Status panel

/mob/living/carbon/human/scp073/get_status_tab_items()
	. = ..()
	. += "Reflections: [reflections_count]"
	. += "Memories Wiped: [memories_wiped]"
	if(reflect_burst_active)
		. += "REFLECT BURST ACTIVE"

// ---------------------------------------------------------------------------
// Abilities

/datum/action/scp073_reflect_burst
	name = "Reflect Burst"
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "repulse"

/datum/action/scp073_reflect_burst/IsAvailable()
	var/mob/living/carbon/human/scp073/S = owner
	if(!istype(S) || S.stat == DEAD)
		return FALSE
	if(S.reflect_burst_active)
		return FALSE
	if(world.time < S.reflect_burst_cooldown)
		return FALSE
	return TRUE

/datum/action/scp073_reflect_burst/Activate()
	var/mob/living/carbon/human/scp073/S = owner
	S.reflect_burst_cooldown = world.time + 60 SECONDS
	S.reflect_burst_active = TRUE
	S.damage_reflection_ratio = 2.0
	S.visible_message(SPAN_DANGER("[S]'s cybernetic limbs hum with an ominous resonance!"))
	to_chat(S, SPAN_NOTICE("Your reflective field surges! Double reflection for 8 seconds."))
	playsound(S, 'sounds/weapons/punch1.ogg', 50, TRUE)
	addtimer(CALLBACK(S, TYPE_PROC_REF(/mob/living/carbon/human/scp073, end_reflect_burst)), 8 SECONDS)

/mob/living/carbon/human/scp073/proc/end_reflect_burst()
	reflect_burst_active = FALSE
	damage_reflection_ratio = 1.0
	if(stat != DEAD)
		to_chat(src, SPAN_NOTICE("Your reflective field returns to normal."))

/datum/action/scp073_decay_touch
	name = "Decay Touch"
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_jump"

/datum/action/scp073_decay_touch/IsAvailable()
	var/mob/living/carbon/human/scp073/S = owner
	if(!istype(S) || S.stat == DEAD)
		return FALSE
	if(world.time < S.decay_touch_cooldown)
		return FALSE
	return TRUE

/datum/action/scp073_decay_touch/Activate()
	var/mob/living/carbon/human/scp073/S = owner
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in range(1, S))
		if(H != S && H.stat != DEAD)
			candidates += H
	for(var/obj/item/reagent_containers/food/F in range(1, S))
		candidates += F
	for(var/obj/item/seeds/Sd in range(1, S))
		candidates += Sd
	for(var/obj/item/reagent_containers/food/snacks/grown/G in range(1, S))
		candidates += G
	for(var/obj/structure/flora/F2 in range(1, S))
		candidates += F2
	if(!length(candidates))
		to_chat(S, SPAN_WARNING("No valid targets nearby."))
		return
	S.decay_touch_cooldown = world.time + 15 SECONDS
	var/atom/chosen = input(S, "Choose a target to decay:", "Decay Touch") as null|anything in candidates
	if(!chosen || QDELETED(chosen))
		S.decay_touch_cooldown = 0
		return

	if(istype(chosen, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = chosen
		S.visible_message(SPAN_DANGER("[S] reaches out toward [H], and [H.p_their()] equipment crumbles!"))
		var/decayed = 0
		for(var/obj/item/I in H.contents)
			if(istype(I, /obj/item/clothing) || istype(I, /obj/item/reagent_containers/food))
				var/obj/effect/decal/cleanable/ash/A = new(get_turf(H))
				A.name = "decayed organic matter"
				qdel(I)
				decayed++
				if(decayed >= 3)
					break
		if(decayed > 0)
			to_chat(H, SPAN_USERDANGER("Your equipment crumbles at [S]'s touch!"))
		else
			to_chat(S, SPAN_WARNING("[H] has nothing organic to decay."))
	else
		chosen.visible_message(SPAN_DANGER("[chosen] rapidly decays at [S]'s touch!"))
		var/obj/effect/decal/cleanable/ash/rot = new(get_turf(chosen))
		rot.name = "decayed organic matter"
		qdel(chosen)

/datum/action/scp073_memory_wipe
	name = "Memory Wipe"
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "spell_mind"

/datum/action/scp073_memory_wipe/IsAvailable()
	var/mob/living/carbon/human/scp073/S = owner
	if(!istype(S) || S.stat == DEAD)
		return FALSE
	if(world.time < S.memory_wipe_cooldown)
		return FALSE
	return TRUE

/datum/action/scp073_memory_wipe/Activate()
	var/mob/living/carbon/human/scp073/S = owner
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in range(2, S))
		if(H != S && H.stat != DEAD)
			targets += H
	if(!length(targets))
		to_chat(S, SPAN_WARNING("No humans nearby to target."))
		return
	S.memory_wipe_cooldown = world.time + 30 SECONDS
	var/mob/living/carbon/human/target = input(S, "Choose a target:", "Memory Wipe") as null|anything in targets
	if(!target || QDELETED(target))
		S.memory_wipe_cooldown = 0
		return
	S.visible_message(SPAN_WARNING("[S] focuses on [target], and [target.p_their()] eyes go blank!"))
	to_chat(target, SPAN_USERDANGER("Your mind goes completely blank -- you can't remember who you are!"))
	target.adjust_confusion(45 SECONDS)
	if(target.sanity)
		target.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 10)
		target.sanity.hallucination_level = min(target.sanity.hallucination_level + 15, 100)
	S.memories_wiped++
	hook_scp_interaction(target, "073", "memory wipe")

/datum/action/scp073_decay_pulse
	name = "Decay Pulse"
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_hulk"

/datum/action/scp073_decay_pulse/IsAvailable()
	var/mob/living/carbon/human/scp073/S = owner
	if(!istype(S) || S.stat == DEAD)
		return FALSE
	if(world.time < S.decay_pulse_cooldown)
		return FALSE
	return TRUE

/datum/action/scp073_decay_pulse/Activate()
	var/mob/living/carbon/human/scp073/S = owner
	S.decay_pulse_cooldown = world.time + 45 SECONDS
	S.visible_message(SPAN_DANGER("[S] emits a wave of unnatural decay!"))
	playsound(S, 'sounds/effects/ghost.ogg', 40, TRUE)
	var/decayed_count = 0
	for(var/obj/structure/flora/F in range(S.decay_radius, S))
		var/obj/effect/decal/cleanable/ash/A = new(get_turf(F))
		A.name = "decayed plant matter"
		qdel(F)
		decayed_count++
	for(var/obj/item/reagent_containers/food/food in range(S.decay_radius, S))
		var/obj/effect/decal/cleanable/ash/A2 = new(get_turf(food))
		A2.name = "decayed food"
		qdel(food)
		decayed_count++
	for(var/mob/living/carbon/human/H in range(S.decay_radius, S))
		if(H == S || H.stat == DEAD)
			continue
		H.apply_damage(8, TOX)
		if(H.sanity)
			H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 3)
	if(decayed_count > 0)
		to_chat(S, SPAN_NOTICE("[decayed_count] organic object\s withered in your presence."))
	else
		to_chat(S, SPAN_NOTICE("No organic matter nearby to decay."))
