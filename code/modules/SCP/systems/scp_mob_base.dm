#define SCP_STATUS_CONTAINED  "contained"
#define SCP_STATUS_BREACHED   "breached"
#define SCP_STATUS_TERMINATED "terminated"

/mob/living/scp
	var/scp_designation = ""
	var/scp_class = ""
	var/scp_name = ""

	var/scp_health = 100
	var/max_scp_health = 100
	var/scp_armor = 0
	var/max_scp_armor = 50

	var/containment_status = SCP_STATUS_CONTAINED
	var/datum/containment_stress/stress_tracker
	var/containment_integrity = 100
	var/containment_resistance = 0
	var/max_containment_resistance = 100
	var/breached = FALSE
	var/breach_count = 0
	var/last_breach_time = 0
	var/list/containment_requirements = list()

	var/list/scp_abilities = list()
	var/list/active_effects = list()
	var/list/passive_effects = list()
	var/list/scp_traits = list()
	var/list/interaction_history = list()
	var/list/affected_targets = list()

	var/persistence_id = ""
	var/list/persistence_data = list()
	var/last_persistence_save = 0
	var/persistence_save_interval = 300

	var/dextrous = TRUE
	var/obj_damage = 50
	var/melee_damage_type = BRUTE
	var/armor_penetration = 10
	var/sharpness = 0

	var/ai_enabled = FALSE
	var/ai_active = FALSE
	var/atom/ai_target
	var/ai_state = "idle"
	var/ai_wander_range = 10
	var/ai_tick_interval = 20
	var/scp_next_ai = 0
	var/turf/ai_home_turf

	var/list/skill_cooldowns = list()
	var/list/skill_levels = list()
	var/list/skill_requirements = list()
	var/list/skill_experience = list()
	var/skill_use_cooldown = 5 SECONDS
	var/max_skill_level = 100

/mob/living/scp/New()
	..()
	scp_health = max_scp_health
	scp_armor = 0
	if(!persistence_id && scp_designation)
		persistence_id = scp_designation

/mob/living/scp/Destroy()
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/proc/setup_scp(designation, classification, display_name)
	if(!isnull(designation))
		scp_designation = "[designation]"
	if(!isnull(classification))
		scp_class = classification
	if(!isnull(display_name))
		scp_name = display_name
	persistence_id = scp_designation

/mob/living/scp/proc/adjust_scp_health(amount)
	scp_health = clamp(scp_health + amount, 0, max_scp_health)
	if(scp_health <= 0 && stat != DEAD)
		scp_death()

/mob/living/scp/proc/adjust_scp_armor(amount)
	scp_armor = clamp(scp_armor + amount, 0, max_scp_armor)

/mob/living/scp/proc/scp_death()
	if(stat == DEAD)
		return
	containment_status = SCP_STATUS_TERMINATED
	breached = FALSE
	if(scp_designation)
		hook_scp_terminated(scp_designation, src)
	health = 0
	death()

/mob/living/scp/death(gibbed, deathmessage = "seizes up and falls limp...", show_dead_message = "You have died.")
	. = ..()
	if(!gibbed && !QDELETED(src))
		apply_death_pose()

/// Most SCP mobs have no dedicated death sprite in their DMI, so lay the
/// living sprite on its side and desaturate it to read as a corpse.
/mob/living/scp/proc/apply_death_pose()
	if(!get_turf(src))
		return
	transform = matrix().Turn(90)
	color = "#7a7a7a"

/mob/living/scp/proc/modify_incoming_damage(damage, damagetype, forced = FALSE)
	if(!damage || damage <= 0)
		return 0
	if(forced)
		return damage
	return max(0, damage * (1 - (scp_armor / 100)))

/mob/living/scp/adjustBruteLoss(amount)
	if(amount > 0)
		amount = modify_incoming_damage(amount, BRUTE)
	adjust_scp_health(-amount)

/mob/living/scp/adjustFireLoss(amount)
	if(amount > 0)
		amount = modify_incoming_damage(amount, BURN)
	adjust_scp_health(-amount)

/mob/living/scp/adjustToxLoss(amount)
	if(amount > 0)
		amount = modify_incoming_damage(amount, TOX)
	adjust_scp_health(-amount)

/mob/living/scp/adjustHalLoss(amount)
	return

/mob/living/scp/proc/calculate_breach_chance()
	var/chance = 10
	chance += (100 - containment_integrity) * 0.3
	chance -= containment_resistance * 0.2
	if(SScontainment_upgrades && scp_designation)
		chance -= SScontainment_upgrades.get_breach_reduction(scp_designation)
	chance *= scp_alert_breach_chance_mult()
	if(chance <= 0)
		return 0
	return clamp(chance, 1, 90)

/mob/living/scp/proc/attempt_containment_breach(forced = FALSE)
	if(breached)
		return FALSE
	if(!forced && !scp_can_autonomously_breach(src, forced))
		return FALSE
	if(prob(calculate_breach_chance()))
		breach_containment(forced)
		return TRUE
	return FALSE

/mob/living/scp/proc/breach_containment(forced = FALSE)
	if(breached)
		return
	if((SCP && SCP.classification == SCP_SAFE) || scp_class == SCP_SAFE)
		return
	if(!forced && !scp_can_autonomously_breach(src, forced))
		return FALSE
	breached = TRUE
	containment_status = SCP_STATUS_BREACHED
	breach_count++
	last_breach_time = world.time
	if(scp_designation)
		hook_scp_breach(scp_designation, src)
	if(SCP && SCP.research && SCP.research.containment_status != SCP_BREACHED)
		SCP.research.set_containment_status(SCP_BREACHED)
	scp_set_agitated(2 MINUTES)

/mob/living/scp/proc/return_to_containment()
	if(!breached)
		return
	breached = FALSE
	containment_status = SCP_STATUS_CONTAINED
	containment_integrity = max(containment_integrity, 50)
	if(scp_designation)
		hook_scp_recontained(scp_designation, src)
	scp_clear_agitation()
	if(ai_holder)
		ai_holder.go_home()

/mob/living/scp/proc/check_containment()
	if(breached && containment_integrity >= 100)
		return_to_containment()

/mob/living/scp/proc/reduce_containment_integrity(amount = 10)
	containment_integrity = clamp(containment_integrity - amount, 0, 100)

/mob/living/scp/proc/restore_containment_integrity(amount = 10)
	containment_integrity = clamp(containment_integrity + amount, 0, 100)

/mob/living/scp/proc/enhance_containment_resistance(amount = 10)
	containment_resistance = clamp(containment_resistance + amount, 0, max_containment_resistance)

/mob/living/scp/proc/add_interaction_record(target, interaction_type)
	interaction_history += list(list("target" = target, "type" = interaction_type, "time" = world.time))
	if(length(interaction_history) > 50)
		interaction_history.Cut(1, 2)
	if(scp_designation && ismob(target))
		hook_scp_interaction(scp_designation, target, interaction_type)

/mob/living/scp/proc/add_ability(ability_name, ability_proc)
	scp_abilities[ability_name] = ability_proc

/mob/living/scp/proc/remove_ability(ability_name)
	scp_abilities -= ability_name

/mob/living/scp/proc/add_active_effect(effect_name)
	if(!(effect_name in active_effects))
		active_effects += effect_name

/mob/living/scp/proc/remove_active_effect(effect_name)
	active_effects -= effect_name

/mob/living/scp/proc/add_passive_effect(effect_name)
	if(!(effect_name in passive_effects))
		passive_effects += effect_name

/mob/living/scp/proc/remove_passive_effect(effect_name)
	passive_effects -= effect_name

/mob/living/scp/proc/update_persistence()
	if(!scp_designation)
		return
	last_persistence_save = world.time
	persistence_data = list(
		"designation" = scp_designation,
		"health" = scp_health,
		"armor" = scp_armor,
		"containment_status" = containment_status,
		"breach_count" = breach_count,
	)

/mob/living/scp/proc/initialize_skill(skill_name, base_cooldown = 30 SECONDS, base_requirements = list())
	skill_cooldowns[skill_name] = 0
	skill_levels[skill_name] = 0
	skill_experience[skill_name] = 0
	skill_requirements[skill_name] = list("cooldown" = base_cooldown, "requirements" = base_requirements)

/mob/living/scp/proc/can_use_skill(skill_name)
	if(!(skill_name in skill_cooldowns))
		return FALSE
	return world.time >= skill_cooldowns[skill_name]

/mob/living/scp/proc/use_skill(skill_name, experience_gain = 1, cooldown_multiplier = 1.0)
	if(!can_use_skill(skill_name))
		return FALSE
	var/cooldown = 30 SECONDS
	var/list/info = skill_requirements[skill_name]
	if(islist(info) && info["cooldown"])
		cooldown = info["cooldown"]
	skill_cooldowns[skill_name] = world.time + (cooldown * cooldown_multiplier)
	gain_skill_experience(skill_name, experience_gain)
	return TRUE

/mob/living/scp/proc/gain_skill_experience(skill_name, amount)
	if(!(skill_name in skill_experience))
		return
	skill_experience[skill_name] += amount
	check_skill_level_up(skill_name)

/mob/living/scp/proc/check_skill_level_up(skill_name)
	var/level = skill_levels[skill_name] || 0
	if(level >= max_skill_level)
		return
	var/required = 10 * (level + 1)
	if(skill_experience[skill_name] >= required)
		skill_experience[skill_name] -= required
		skill_levels[skill_name] = level + 1

/mob/living/scp/proc/get_skill_info(skill_name)
	return list(
		"level" = skill_levels[skill_name] || 0,
		"experience" = skill_experience[skill_name] || 0,
		"cooldown_until" = skill_cooldowns[skill_name] || 0,
	)

/mob/living/scp/proc/process_ai()
	if(!ai_enabled || stat == DEAD)
		return
	if(world.time < scp_next_ai)
		return
	scp_next_ai = world.time + ai_tick_interval
	if(ai_target)
		ai_pursue()
	else
		ai_idle()

/mob/living/scp/proc/ai_idle()
	ai_state = "idle"

/mob/living/scp/proc/find_ai_target()
	return null

/mob/living/scp/proc/ai_pursue()
	ai_state = "pursue"
	if(ai_holder && ai_target)
		ai_holder.give_destination(get_turf(ai_target))

/mob/living/scp/proc/ai_wander()
	ai_state = "wander"
	if(ai_holder && ai_home_turf)
		ai_holder.give_destination(ai_home_turf)

/mob/living/scp/put_in_active_hand(obj/item/W)
	return (hand ? put_in_l_hand(W) : put_in_r_hand(W))

/mob/living/scp/put_in_inactive_hand(obj/item/W)
	return (hand ? put_in_r_hand(W) : put_in_l_hand(W))

/mob/living/scp/put_in_hands(obj/item/W)
	if(!W)
		return 0
	if(put_in_active_hand(W) || put_in_inactive_hand(W))
		W.update_held_icon()
		return 1
	return ..()

/mob/living/scp/put_in_l_hand(obj/item/W)
	if(!dextrous || lying || !istype(W) || l_hand)
		return 0
	W.forceMove(src)
	l_hand = W
	W.equipped(src, slot_l_hand)
	update_inv_l_hand(1)
	return 1

/mob/living/scp/put_in_r_hand(obj/item/W)
	if(!dextrous || lying || !istype(W) || r_hand)
		return 0
	W.forceMove(src)
	r_hand = W
	W.equipped(src, slot_r_hand)
	update_inv_r_hand(1)
	return 1
