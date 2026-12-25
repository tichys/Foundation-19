/mob/living/scp/scp682
	dextrous = FALSE
	ai_enabled = TRUE
	name = "SCP-682"
	desc = "A massive, hostile reptilian creature with extreme regenerative abilities and adaptive evolution."
	icon = 'icons/SCP/scp-682.dmi'
	icon_state = "scp-682"
	real_name = "SCP-682"
	persistence_id = "SCP-682"
	ai_controller_type = /datum/ai_controller/scp682
	say_list_type = /datum/say_list/scp682

	var/datum/scp682_evolution_system/evolution_system
	var/datum/scp682_threat_system/threat_system
	var/datum/scp682_combat_system/combat_system

	var/evolution_stage = 1
	var/attack_damage = SCP682_BASE_ATTACK_DAMAGE
	var/attack_speed = SCP682_BASE_ATTACK_SPEED
	var/movement_speed = SCP682_BASE_MOVEMENT_SPEED
	var/area_attack_range = SCP682_BASE_AREA_ATTACK_RANGE
	var/damage_modifier = 1.0
	var/mob/living/last_attacker

	var/breach_phase = "contained"
	var/breach_cooldown = 0
	var/last_containment_check = 0

	var/regeneration_rate = SCP682_BASE_REGENERATION_RATE
	var/regeneration_cooldown = 0
	var/regen_suppressed_until = 0
	var/damage_scaling = 0
	var/list/recent_damage = list()
	var/last_damage_time = 0

	var/last_research_update = 0

	var/datum/action/innate/scp682_rampage/rampage_action
	var/datum/action/innate/scp682_berserk/berserk_action
	var/rampage_cooldown = 0
	var/berserk_cooldown = 0

/mob/living/scp/scp682/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "SCP-682", SCP_KETER, "682")
	SCP.min_playercount = 25
	SCP.min_time = 45 MINUTES
	max_scp_health = SCP682_MAX_HEALTH
	scp_health = max_scp_health
	evolution_system = new /datum/scp682_evolution_system(src)
	threat_system = new /datum/scp682_threat_system(src)
	combat_system = new /datum/scp682_combat_system(src)
	rampage_action = new /datum/action/innate/scp682_rampage(src)
	rampage_action.Grant(src)
	berserk_action = new /datum/action/innate/scp682_berserk(src)
	berserk_action.Grant(src)

/mob/living/scp/scp682/Destroy()
	QDEL_NULL(rampage_action)
	QDEL_NULL(berserk_action)
	QDEL_NULL(evolution_system)
	QDEL_NULL(threat_system)
	QDEL_NULL(combat_system)
	recent_damage = null
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/scp682/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	evolution_system?.process_evolution()
	ProcessRegeneration()
	ProcessContainment()
	combat_system?.process_combat()
	ProcessResearch()
	process_scp682_effects()

/mob/living/scp/scp682/proc/process_scp682_effects()
	for(var/mob/living/carbon/human/H in range(5, src))
		if(H == src || H.stat == DEAD)
			continue
		if(H.sanity)
			H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 5)
	if(breach_phase != "contained")
		containment_status = SCP_STATUS_BREACHED
	else
		containment_status = SCP_STATUS_CONTAINED
	if(prob(3) && containment_status != SCP_STATUS_CONTAINED)
		playsound(src, 'sounds/effects/Explosion1.ogg', 40, TRUE)

/mob/living/scp/scp682/proc/ProcessRegeneration()
	if(world.time < regen_suppressed_until)
		return
	if(world.time < regeneration_cooldown)
		return
	regeneration_cooldown = world.time + 1 SECONDS
	CleanDamageMemory()
	var/total_rate = regeneration_rate + damage_scaling
	if(evolution_system)
		total_rate += length(evolution_system.active_adaptations) * 5
		total_rate += evolution_system.evolution_stage * 10
	if(scp_health < (max_scp_health * 0.2))
		total_rate += SCP682_CRITICAL_REGENERATION_BONUS
	if(total_rate > 0 && scp_health < max_scp_health)
		adjust_scp_health(total_rate)

/mob/living/scp/scp682/proc/CleanDamageMemory()
	var/current_time = world.time
	for(var/damage_record in recent_damage.Copy())
		if(current_time - damage_record["time"] > 30 SECONDS)
			recent_damage -= damage_record

/mob/living/scp/scp682/proc/RecordDamage(amount, damage_type)
	last_damage_time = world.time
	recent_damage += list(list("amount" = amount, "type" = damage_type, "time" = world.time))
	var/total_recent_damage = 0
	for(var/damage_record in recent_damage)
		total_recent_damage += damage_record["amount"]
	damage_scaling = total_recent_damage / 100

/mob/living/scp/scp682/proc/ProcessContainment()
	if(world.time >= last_containment_check + SCP682_CONTAINMENT_CHECK_INTERVAL)
		last_containment_check = world.time
		if(containment_status == SCP_STATUS_CONTAINED)
			if(prob(2))
				ReduceContainmentIntegrity(5)

/mob/living/scp/scp682/proc/ReduceContainmentIntegrity(amount)
	containment_integrity = max(0, containment_integrity - amount)
	if(containment_integrity <= 0)
		EscalateBreach()

/mob/living/scp/scp682/proc/EscalateBreach()
	if(world.time < breach_cooldown)
		return
	breach_cooldown = world.time + 30 SECONDS
	switch(breach_phase)
		if("contained")
			SetBreachPhase("agitated")
		if("agitated")
			SetBreachPhase("escalating")
		if("escalating")
			SetBreachPhase("full_breach")
		if("full_breach")
			SetBreachPhase("rampage")

/mob/living/scp/scp682/proc/SetBreachPhase(new_phase)
	breach_phase = new_phase
	if(breach_phase != "contained")
		containment_status = SCP_STATUS_BREACHED
	else
		containment_status = SCP_STATUS_CONTAINED
	if(new_phase == "contained")
		remove_movespeed_modifier(/datum/movespeed_modifier/scp682_agitated)
		remove_movespeed_modifier(/datum/movespeed_modifier/scp682_full_breach)
		remove_movespeed_modifier(/datum/movespeed_modifier/scp682_rage)
		hook_scp_recontainment("682", list("method" = "standard", "integrity" = containment_integrity))
		return
	switch(breach_phase)
		if("agitated")
			add_movespeed_modifier(/datum/movespeed_modifier/scp682_agitated)
			to_chat(src, SPAN_WARNING("You feel agitated and more aggressive."))
		if("escalating")
			if(!has_movespeed_modifier(/datum/movespeed_modifier/scp682_agitated))
				add_movespeed_modifier(/datum/movespeed_modifier/scp682_agitated)
			to_chat(src, SPAN_DANGER("Your aggression is escalating!"))
		if("full_breach")
			if(!has_movespeed_modifier(/datum/movespeed_modifier/scp682_full_breach))
				add_movespeed_modifier(/datum/movespeed_modifier/scp682_full_breach)
			to_chat(src, SPAN_DANGER("You have fully breached containment!"))
			playsound(src, 'sounds/effects/Explosion1.ogg', 80, FALSE)
		if("rampage")
			if(!has_movespeed_modifier(/datum/movespeed_modifier/scp682_rage))
				add_movespeed_modifier(/datum/movespeed_modifier/scp682_rage)
			to_chat(src, SPAN_DANGER("You are in a state of complete rampage!"))
			playsound(src, 'sounds/effects/Explosion1.ogg', 100, FALSE)
			animate_shockwave(src)

/mob/living/scp/scp682/proc/ProcessResearch()
	if(world.time >= last_research_update + 120 SECONDS)
		last_research_update = world.time
		scp_award_research("682", 5, "data")

/mob/living/scp/scp682/modify_incoming_damage(damage, damagetype, forced)
	if(damage <= 0 || forced)
		return damage
	var/modified = damage
	switch(damagetype)
		if(BRUTE)
			if(evolution_system && ("damage_resistance_brute" in evolution_system.active_adaptations))
				modified *= 0.5
			modified *= SCP682_INITIAL_BRUTE_MOD
			handle_damage_adaptation(modified, "brute")
		if(BURN)
			if(evolution_system && ("damage_resistance_burn" in evolution_system.active_adaptations))
				modified *= 0.5
			modified *= SCP682_INITIAL_BURN_MOD
			handle_damage_adaptation(modified, "burn")
		if(TOX)
			if(evolution_system && ("damage_resistance_toxin" in evolution_system.active_adaptations))
				modified *= 0.5
			modified *= SCP682_INITIAL_TOX_MOD
			handle_damage_adaptation(modified, "toxin")
	return modified

/mob/living/scp/scp682/proc/handle_damage_adaptation(amount, damage_type)
	RecordDamage(amount, damage_type)
	if(evolution_system)
		evolution_system.adapt_to_damage(damage_type, amount)
	var/mob/living/attacker = get_attacker()
	if(attacker && istype(attacker))
		if(threat_system)
			threat_system.remember_threat(attacker, damage_type, amount)

/mob/living/scp/scp682/proc/get_attacker()
	return last_attacker

/mob/living/scp/scp682/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/scp_regeneration_inhibitor))
		var/obj/item/scp_regeneration_inhibitor/inhibitor = I
		if(inhibitor.uses_left <= 0)
			to_chat(user, SPAN_WARNING("\The [inhibitor] is spent."))
			return TRUE
		inhibitor.uses_left--
		inhibitor.suppress_duration = 45 SECONDS
		regen_suppressed_until = max(regen_suppressed_until, world.time + inhibitor.suppress_duration)
		user.visible_message(SPAN_DANGER("[user] jabs \the [inhibitor] into [src] - its regeneration visibly slows!"))
		playsound(get_turf(src), 'sounds/effects/meatsizzle.ogg', 40, TRUE)
		if(inhibitor.uses_left <= 0)
			qdel(inhibitor)
		return TRUE
	if(user && isliving(user))
		last_attacker = user
	return ..()

/mob/living/scp/scp682/UnarmedAttack(atom/A)
	if(isliving(A))
		var/mob/living/L = A
		if(ishuman(L))
			var/mob/living/carbon/human/H = L
			var/damage = attack_damage
			var/obj/item/organ/external/E = H.get_organ(pick(BP_L_ARM, BP_R_ARM, BP_L_LEG, BP_R_LEG, BP_HEAD, BP_CHEST))
			if(E)
				H.apply_damage(damage, BRUTE, E.organ_tag, damage_flags = DAM_SHARP|DAM_EDGE, used_weapon = src)
			else
				apply_damage_type(H, damage, DAMAGE_ABSTRACT_ANOMALOUS)
			visible_message(SPAN_DANGER("[src] [pick("rips into", "tears at", "mauls")] [H] with devastating force!"))
			playsound(src, 'sounds/weapons/punch1.ogg', 50, TRUE)
			if(threat_system)
				threat_system.remember_threat(H, "brute", damage)
			if(H.stat == DEAD)
				to_chat(src, SPAN_NOTICE("You have eliminated [H]!"))
				ReduceContainmentIntegrity(SCP682_KILL_CONTAINMENT_REDUCTION)
			if(H.sanity)
				H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 50)
			return
	return ..()

/mob/living/scp/scp682/get_status_tab_items()
	. = ..()
	. += "Evolution Stage: [evolution_stage]/10"
	. += "Containment Status: [containment_status]"
	. += "Attack Damage: [attack_damage]"
	. += "Area Attack Range: [area_attack_range]"
	if(evolution_system)
		. += "Active Adaptations: [length(evolution_system.active_adaptations)]"
	if(threat_system)
		. += "Threats in Memory: [length(threat_system.threat_memory)]"
	var/total_regen = regeneration_rate + damage_scaling
	if(evolution_system)
		total_regen += length(evolution_system.active_adaptations) * 5
		total_regen += evolution_system.evolution_stage * 10
	if(scp_health < (max_scp_health * 0.2))
		total_regen += SCP682_CRITICAL_REGENERATION_BONUS
	. += "Regeneration Rate: [total_regen] HP/sec"

/datum/action/innate/scp682_rampage
	name = "Rampage"
	desc = "Lash out at everything around you."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "gib"

/datum/action/innate/scp682_rampage/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/scp/scp682))
		return FALSE
	var/mob/living/scp/scp682/S = owner
	return S.stat != DEAD && world.time >= S.rampage_cooldown

/datum/action/innate/scp682_rampage/Activate()
	var/mob/living/scp/scp682/S = owner
	if(world.time < S.rampage_cooldown)
		to_chat(S, SPAN_WARNING("You are not ready to rampage again yet."))
		return
	S.rampage_cooldown = world.time + 30 SECONDS
	S.visible_message(SPAN_DANGER("[S] goes on a rampage, lashing out at everything!"))
	playsound(S, 'sounds/weapons/punch1.ogg', 80, TRUE)
	for(var/mob/living/L in range(2, S))
		if(L != S)
			if(ishuman(L))
				var/mob/living/carbon/human/HH = L
				var/obj/item/organ/external/EA = HH.get_organ(pick(BP_L_ARM, BP_R_ARM, BP_L_LEG, BP_R_LEG, BP_HEAD, BP_CHEST))
				if(EA)
					HH.apply_damage(40, BRUTE, EA.organ_tag, damage_flags = DAM_SHARP|DAM_EDGE, used_weapon = S)
				else
					apply_damage_type(L, 40, DAMAGE_ABSTRACT_ANOMALOUS)
			else
				apply_damage_type(L, 40, DAMAGE_ABSTRACT_ANOMALOUS)
			apply_damage_type(L, 20, DAMAGE_ABSTRACT_BURN)
			L.visible_message(SPAN_DANGER("[S] savages [L]!"), SPAN_USERDANGER("[S] tears into you!"))
	for(var/obj/machinery/door/D in range(2, S))
		if(D.density)
			D.open()
	if(S.combat_system)
		S.combat_system.perform_area_attack()

/datum/action/innate/scp682_berserk
	name = "Berserk Frenzy"
	desc = "Enter a berserk frenzy, increasing speed and damage."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_hulk"

/datum/action/innate/scp682_berserk/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/scp/scp682))
		return FALSE
	var/mob/living/scp/scp682/S = owner
	return S.stat != DEAD && world.time >= S.berserk_cooldown

/datum/action/innate/scp682_berserk/Activate()
	var/mob/living/scp/scp682/S = owner
	if(world.time < S.berserk_cooldown)
		to_chat(S, SPAN_WARNING("You are already recovering from your last frenzy."))
		return
	S.berserk_cooldown = world.time + 60 SECONDS
	S.add_movespeed_modifier(/datum/movespeed_modifier/scp682_berserk)
	S.damage_modifier = 0.5
	S.visible_message(SPAN_DANGER("[S] enters a berserk frenzy!"), SPAN_NOTICE("RAGE CONSUMES YOU. DESTROY. KILL."))
	addtimer(CALLBACK(S, TYPE_PROC_REF(/mob/living/scp/scp682, scp682_end_berserk)), 20 SECONDS)

/mob/living/scp/scp682/proc/scp682_end_berserk()
	remove_movespeed_modifier(/datum/movespeed_modifier/scp682_berserk)
	damage_modifier = 1.0
	to_chat(src, SPAN_NOTICE("Your berserk frenzy subsides."))

/datum/movespeed_modifier/scp682_berserk
	id = "scp682_berserk"
	priority = 100
	multiplicative_slowdown = -1.5

/datum/movespeed_modifier/scp682_agitated
	id = "scp682_agitated"
	priority = 80
	multiplicative_slowdown = -0.3

/datum/movespeed_modifier/scp682_full_breach
	id = "scp682_full_breach"
	priority = 90
	multiplicative_slowdown = -0.8

/datum/movespeed_modifier/scp682_rage
	id = "scp682_rage"
	priority = 95
	multiplicative_slowdown = -1.2

/mob/living/scp/scp682/examine(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.SCP)
			to_chat(user, SPAN_WARNING("This is SCP-682, the Hard-to-Destroy Reptile. Current evolution stage: [evolution_stage]"))
		else
			to_chat(user, SPAN_DANGER("A massive reptilian creature that radiates pure hatred and malice. You feel an overwhelming sense of dread."))
			if(H.sanity)
				H.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 20)

/mob/living/scp/scp682/proc/get_persistence_data()
	var/list/data = list()
	data["evolution_stage"] = evolution_stage
	data["containment_status"] = containment_status
	data["attack_damage"] = attack_damage
	data["movement_speed"] = movement_speed
	data["area_attack_range"] = area_attack_range
	data["containment_integrity"] = containment_integrity
	data["breach_phase"] = breach_phase
	if(evolution_system)
		data["evolution_system"] = list("active_adaptations" = evolution_system.active_adaptations)
	if(threat_system)
		data["threat_system"] = list("threat_memory" = threat_system.threat_memory, "threat_priorities" = threat_system.threat_priorities)
	return data

/mob/living/scp/scp682/proc/load_persistence_data(list/data)
	if(!data)
		return
	evolution_stage = data["evolution_stage"] || 1
	containment_status = data["containment_status"] || SCP_STATUS_CONTAINED
	attack_damage = data["attack_damage"] || 50
	movement_speed = data["movement_speed"] || 1.5
	area_attack_range = data["area_attack_range"] || 3
	containment_integrity = data["containment_integrity"] || 100
	breach_phase = data["breach_phase"] || "contained"
	if(data["evolution_system"] && evolution_system)
		var/evo_data = data["evolution_system"]
		evolution_system.active_adaptations = evo_data["active_adaptations"] || list()
	if(data["threat_system"] && threat_system)
		var/threat_data = data["threat_system"]
		threat_system.threat_memory = threat_data["threat_memory"] || list()
		threat_system.threat_priorities = threat_data["threat_priorities"] || list()

/mob/living/scp/scp682/proc/on_evolution(new_stage)
	evolution_stage = new_stage
	if(threat_system)
		for(var/mob/living/carbon/human/H in threat_system.threat_memory)
			if(QDELETED(H))
				continue
			hook_scp_combat(H, "682", 0, 0)

/mob/living/scp/scp682/proc/on_adaptation(damage_type, amount)
	hook_scp_damage("682", (scp_health / max_scp_health) * 100)

/mob/living/scp/scp682/proc/on_breach()
	containment_status = SCP_STATUS_BREACHED
	hook_scp_breach("682", src)

/mob/living/scp/scp682/proc/on_combat_kill(mob/living/carbon/human/victim)
	if(!victim)
		return
	hook_scp_combat(victim, "682", 100, 0)
	ReduceContainmentIntegrity(5)

/mob/living/scp/scp682/proc/ai_escalated()
	return breach_phase != "contained"

/mob/living/scp/scp682/proc/ai_aggressive()
	return breach_phase == "full_breach" || breach_phase == "rampage"

/datum/say_list/scp682
	emote_hear = list("lets out a bone-rattling roar", "snarls", "hisses with pure hate", "bellows", "growls deep in its chest")
	emote_see = list("swings its massive head", "lashes its tail", "claws at the ground", "bares rows of teeth", "coils and tenses")

/datum/bt_node/action/scp682_acquire
	var/scan_interval = 3
	var/next_scan = 0

/datum/bt_node/action/scp682_acquire/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp682/beast = controller.get_pawn()
	if(!istype(beast))
		return BT_FAILURE
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(target && (QDELETED(target) || !ishuman(target) || target.stat == DEAD))
		target = null
	if(world.time >= next_scan)
		next_scan = world.time + scan_interval
		var/mob/living/previous_target = controller.get_blackboard_value(AI_BB_TARGET)
		target = null
		if(beast.threat_system)
			beast.threat_system.process_threats()
			target = beast.threat_system.get_primary_target()
		var/scan = beast.ai_aggressive() ? 12 : (beast.ai_escalated() ? 9 : (beast.area_attack_range + 3))
		if(!target)
			var/best_dist = scan + 1
			for(var/mob/living/carbon/human/H in view(scan, beast))
				if(H == beast || H.stat == DEAD || H.SCP)
					continue
				var/d = get_dist(beast, H)
				if(d < best_dist)
					best_dist = d
					target = H
		if(!target)
			target = controller.find_heard_target(scan)
		controller.set_blackboard_key(AI_BB_TARGET, target)
		if(target && target != previous_target)
			controller.alert_allies(target)
	return target ? BT_SUCCESS : BT_FAILURE

/datum/bt_node/action/scp682_melee/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp682/beast = controller.get_pawn()
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(beast) || !target || QDELETED(target) || !ishuman(target))
		return BT_FAILURE
	if(get_dist(beast, target) > 1)
		return BT_FAILURE
	var/datum/scp682_combat_system/combat = beast.combat_system
	if(!combat || world.time < combat.attack_cooldown)
		return BT_FAILURE
	var/mob/living/carbon/human/victim = target
	combat.perform_melee_attack(victim)
	return BT_SUCCESS

/datum/bt_node/action/scp682_area/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp682/beast = controller.get_pawn()
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(beast) || !target || QDELETED(target))
		return BT_FAILURE
	var/limit = beast.area_attack_range + max(0, beast.evolution_stage - 1)
	if(beast.ai_escalated())
		limit += beast.ai_aggressive() ? 4 : 2
	if(get_dist(beast, target) > limit)
		return BT_FAILURE
	var/datum/scp682_combat_system/combat = beast.combat_system
	if(!combat || world.time < combat.area_attack_cooldown)
		return BT_FAILURE
	combat.perform_area_attack()
	return BT_SUCCESS

/datum/bt_node/action/scp682_charge/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp682/beast = controller.get_pawn()
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(beast) || !target || QDELETED(target) || !ishuman(target))
		return BT_FAILURE
	var/limit = beast.ai_aggressive() ? 10 : (beast.ai_escalated() ? 7 : 5)
	if(get_dist(beast, target) > limit)
		return BT_FAILURE
	var/datum/scp682_combat_system/combat = beast.combat_system
	if(!combat || world.time < combat.charge_cooldown)
		return BT_FAILURE
	var/mob/living/carbon/human/victim = target
	combat.perform_charge_attack(victim)
	return BT_SUCCESS

/datum/bt_node/action/scp682_chase/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp682/beast = controller.get_pawn()
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(beast) || !target || QDELETED(target))
		return BT_FAILURE
	if(!beast.ai_escalated() && get_dist(beast, target) > beast.area_attack_range + 3)
		return BT_FAILURE
	if(controller.follow_path(target))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	if(controller.last_blocked_turf && controller.clear_obstacle(beast, controller.last_blocked_turf))
		return BT_RUNNING
	var/turf/next = get_step_towards(beast, target)
	if(next)
		var/move_result = controller.move_to_turf(next)
		if(move_result == MOVEMENT_FAILED)
			controller.clear_obstacle(beast, next)
	return BT_RUNNING

/datum/ai_controller/scp682/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/hunt = new
	hunt.add_child(new /datum/bt_node/action/scp682_acquire)
	var/datum/bt_node/selector/act = new
	act.add_child(new /datum/bt_node/action/scp682_melee)
	act.add_child(new /datum/bt_node/action/scp682_area)
	act.add_child(new /datum/bt_node/action/scp682_charge)
	act.add_child(new /datum/bt_node/action/scp682_chase)
	hunt.add_child(act)
	root.add_child(hunt)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/idle_look)
	root.add_child(idle)
	behavior = root
