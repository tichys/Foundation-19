#define BT_SUCCESS 1
#define BT_FAILURE 2
#define BT_RUNNING 3

#define AI_BB_TARGET "target"
#define AI_BB_TARGET_FORGET "target_forget"
#define AI_BB_LAST_SEEN "last_seen"
#define AI_BB_LAST_ATTACK "last_attack"
#define AI_BB_HOME "home"
#define AI_BB_LEADER "leader"
#define AI_BB_OBJECT_TARGET "object_target"

/datum/bt_node
	var/name = "node"
	var/list/datum/bt_node/children = list()

/datum/bt_node/proc/tick(datum/ai_controller/controller)
	return BT_FAILURE

/datum/bt_node/proc/add_child(datum/bt_node/child)
	if(!child)
		return null
	children += child
	return child

/datum/bt_node/sequence
	var/index = 1

/datum/bt_node/sequence/tick(datum/ai_controller/controller)
	if(!children.len)
		return BT_SUCCESS
	while(index <= children.len)
		var/datum/bt_node/child = children[index]
		var/status = child.tick(controller)
		if(status == BT_RUNNING)
			return BT_RUNNING
		if(status == BT_FAILURE)
			index = 1
			return BT_FAILURE
		index++
	index = 1
	return BT_SUCCESS

/datum/bt_node/selector
	var/index = 1

/datum/bt_node/selector/tick(datum/ai_controller/controller)
	if(!children.len)
		return BT_FAILURE
	while(index <= children.len)
		var/datum/bt_node/child = children[index]
		var/status = child.tick(controller)
		if(status == BT_RUNNING)
			return BT_RUNNING
		if(status == BT_SUCCESS)
			index = 1
			return BT_SUCCESS
		index++
	index = 1
	return BT_FAILURE

/datum/bt_node/parallel
	var/require_all = TRUE

/datum/bt_node/parallel/tick(datum/ai_controller/controller)
	var/running = FALSE
	var/failed = FALSE
	for(var/datum/bt_node/child in children)
		var/status = child.tick(controller)
		if(status == BT_RUNNING)
			running = TRUE
		else if(status == BT_FAILURE)
			failed = TRUE
	if(failed && require_all)
		return BT_FAILURE
	if(running)
		return BT_RUNNING
	if(failed)
		return BT_FAILURE
	return BT_SUCCESS

/datum/bt_node/inverter
	var/datum/bt_node/child

/datum/bt_node/inverter/tick(datum/ai_controller/controller)
	if(!child)
		return BT_FAILURE
	var/status = child.tick(controller)
	if(status == BT_SUCCESS)
		return BT_FAILURE
	if(status == BT_FAILURE)
		return BT_SUCCESS
	return BT_RUNNING

/datum/bt_node/action

/datum/bt_node/action/wander
	var/step_delay = 20
	var/next_step = 0
	var/static/list/wander_dirs = list(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST)

/datum/bt_node/action/wander/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn || pawn.stat == DEAD)
		return BT_FAILURE
	if(world.time < next_step)
		return BT_RUNNING
	next_step = world.time + step_delay
	if(prob(25))
		return BT_SUCCESS
	var/turf/next = get_step(pawn, pick(wander_dirs))
	if(next)
		controller.move_to_turf(next)
	return BT_SUCCESS

/datum/bt_node/action/acquire_target
	var/range = 7
	var/key = AI_BB_TARGET
	var/forget_key = AI_BB_TARGET_FORGET
	var/last_seen_key = AI_BB_LAST_SEEN
	var/retention = 4 SECONDS
	var/require_los = FALSE
	var/require_dark_target = FALSE
	var/hearing_range = 12
	var/can_alert_allies = TRUE
	var/scan_interval = 2
	var/next_scan = 0

/datum/bt_node/action/acquire_target/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	var/mob/living/existing = controller.get_blackboard_value(key)
	var/turf/last_seen = controller.get_blackboard_value(last_seen_key)
	var/forget_at = controller.get_blackboard_value(forget_key, 0)
	if(existing && !QDELETED(existing) && existing.stat != DEAD && pawn.is_valid_ai_target(existing))
		var/existing_turf = get_turf(existing)
		var/visible = existing_turf && (!require_los || pawn.can_see(existing))
		var/in_dark = !require_dark_target || is_dark(existing_turf)
		if(visible && in_dark && get_dist(pawn, existing) <= range)
			controller.set_blackboard_key(forget_key, world.time + retention)
			controller.set_blackboard_key(last_seen_key, existing_turf)
			return BT_SUCCESS
		if(last_seen && !QDELETED(last_seen) && world.time <= forget_at)
			if(!require_dark_target || is_dark(last_seen))
				return BT_SUCCESS
	if(world.time < next_scan)
		return BT_FAILURE
	next_scan = world.time + scan_interval
	var/list/friends = list()
	if(istype(pawn, /mob/living/simple_animal))
		var/mob/living/simple_animal/animal = pawn
		friends = animal.friends
	var/attack_same = FALSE
	if(istype(pawn, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/hostile_pawn = pawn
		attack_same = hostile_pawn.attack_same
	var/mob/living/best
	var/best_score = -INFINITY
	for(var/mob/living/potential in view(range, pawn))
		if(potential == pawn || potential.stat == DEAD)
			continue
		if(!attack_same && potential.faction == pawn.faction)
			continue
		if(length(friends) && (potential in friends))
			continue
		if(require_los && !pawn.can_see(potential))
			continue
		if(require_dark_target && !is_dark(get_turf(potential)))
			continue
		if(!pawn.is_valid_ai_target(potential))
			continue
		var/distance = get_dist(pawn, potential)
		var/score = max(0, range - distance) * 4
		if(pawn.can_see(potential))
			score += 15
		if(controller.last_attacker == potential && (world.time - controller.last_attacked_at) <= 15 SECONDS)
			score += 35
		if(ishuman(potential))
			var/mob/living/carbon/human/potential_human = potential
			if(potential_human.get_active_hand())
				score += 8
			if(potential_human.health && potential_human.maxHealth && potential_human.health <= potential_human.maxHealth * 0.5)
				score += 6
		if(score > best_score)
			best_score = score
			best = potential
	if(!best && hearing_range > 0)
		best = controller.find_heard_target(hearing_range)
	if(best)
		controller.set_blackboard_key(key, best)
		controller.set_blackboard_key(forget_key, world.time + retention)
		controller.set_blackboard_key(last_seen_key, get_turf(best))
		if(best != existing)
			if(can_alert_allies)
				controller.alert_allies(best)
			if(pawn.say_list && length(pawn.say_list.say_got_target))
				pawn.ISay(pick(pawn.say_list.say_got_target))
		return BT_SUCCESS
	if(existing && pawn.say_list && length(pawn.say_list.say_stand_down))
		pawn.ISay(pick(pawn.say_list.say_stand_down))
	controller.clear_blackboard_key(key)
	controller.clear_blackboard_key(forget_key)
	controller.clear_blackboard_key(last_seen_key)
	return BT_FAILURE

/datum/bt_node/action/move_to_key
	var/key = AI_BB_TARGET
	var/stuck_steps = 0
	var/atom/last_target
	var/stop_distance = 1

/datum/bt_node/action/move_to_key/proc/attack_obstacle(mob/living/pawn, atom/A)
	if(!pawn || !A)
		return
	if(istype(pawn, /mob/living/simple_animal))
		var/mob/living/simple_animal/animal = pawn
		animal.attack_target(A)
		return
	pawn.UnarmedAttack(A)
	if(!QDELETED(A) && A.density)
		A.attack_generic(pawn, 25, "strikes")

/datum/bt_node/action/move_to_key/proc/clear_obstacle(mob/living/pawn, turf/next)
	if(!next || !istype(pawn, /mob/living))
		return FALSE
	for(var/obj/machinery/door/D in next)
		if(!D.density)
			continue
		if(D.allowed(pawn) && D.operable())
			D.Bumped(pawn)
		else
			attack_obstacle(pawn, D)
		return TRUE
	for(var/obj/structure/window/W in next)
		if(!W.density)
			continue
		attack_obstacle(pawn, W)
		return TRUE
	return FALSE

/datum/bt_node/action/move_to_key/tick(datum/ai_controller/controller)
	var/atom/target = controller.get_blackboard_value(key)
	if(!target || QDELETED(target))
		stuck_steps = 0
		last_target = null
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(target != last_target)
		last_target = target
		stuck_steps = 0
		controller.last_blocked_turf = null
	var/atom/movable/destination = target
	var/turf/last_seen = controller.get_blackboard_value(AI_BB_LAST_SEEN)
	if(last_seen && isliving(target) && !pawn.can_see(target))
		if(get_dist(pawn, last_seen) <= 1)
			controller.clear_blackboard_key(key)
			controller.clear_blackboard_key(AI_BB_TARGET_FORGET)
			controller.clear_blackboard_key(AI_BB_LAST_SEEN)
			return BT_FAILURE
		destination = last_seen
	if(pawn.loc == destination.loc || get_dist(pawn, destination) <= stop_distance)
		return BT_SUCCESS
	if(controller.follow_path(destination))
		stuck_steps = 0
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	if(controller.last_blocked_turf && controller.clear_obstacle(pawn, controller.last_blocked_turf))
		stuck_steps = 0
		return BT_RUNNING
	var/turf/direct = get_step_towards(pawn, destination)
	if(direct)
		var/move_result = controller.move_to_turf(direct)
		if(move_result == MOVEMENT_SUCCESSFUL)
			stuck_steps = 0
			return BT_RUNNING
		if(move_result == MOVEMENT_ON_COOLDOWN)
			return BT_RUNNING
		if(controller.clear_obstacle(pawn, direct))
			stuck_steps = 0
			return BT_RUNNING
	stuck_steps++
	if(stuck_steps >= 2)
		var/direction = get_dir(pawn, destination)
		var/turf/side = get_step(pawn, pick(turn(direction, 90), turn(direction, -90)))
		if(side)
			controller.move_to_turf(side)
	if(stuck_steps >= 6)
		stuck_steps = 0
		return BT_FAILURE
	return BT_RUNNING

/datum/bt_node/action/attack_key
	var/key = AI_BB_TARGET
	var/cooldown_key = AI_BB_LAST_ATTACK
	var/cooldown = 10
	var/evasive = FALSE

/datum/bt_node/action/attack_key/tick(datum/ai_controller/controller)
	var/atom/target = controller.get_blackboard_value(key)
	if(!target || QDELETED(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn || pawn.incapacitated())
		return BT_FAILURE
	if(!isliving(target))
		return BT_FAILURE
	var/distance = get_dist(pawn, target)
	if(distance <= 1)
		pawn.face_atom(target)
	if(world.time < controller.get_blackboard_value(cooldown_key, 0) + cooldown)
		return BT_RUNNING
	if(istype(pawn, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/animal = pawn
		if(animal.projectiletype && distance > 1 && distance <= animal.ranged_range)
			animal.shoot_target(target)
			controller.set_blackboard_key(cooldown_key, world.time)
			return BT_SUCCESS
		if(distance > 1)
			return BT_FAILURE
		animal.attack_target(target)
		if(evasive)
			step(pawn, pick(GLOB.alldirs))
			pawn.face_atom(target)
		controller.set_blackboard_key(cooldown_key, world.time)
		return BT_SUCCESS
	if(istype(pawn, /mob/living/simple_animal))
		var/mob/living/simple_animal/animal = pawn
		if(distance > 1)
			return BT_FAILURE
		animal.attack_target(target)
		if(evasive)
			step(pawn, pick(GLOB.alldirs))
			pawn.face_atom(target)
		controller.set_blackboard_key(cooldown_key, world.time)
		return BT_SUCCESS
	if(distance > 1)
		return BT_FAILURE
	pawn.UnarmedAttack(target)
	controller.set_blackboard_key(cooldown_key, world.time)
	return BT_SUCCESS

/datum/bt_node/action/special_attack
	var/key = AI_BB_TARGET

/datum/bt_node/action/special_attack/tick(datum/ai_controller/controller)
	var/atom/target = controller.get_blackboard_value(key)
	if(!target || QDELETED(target) || !isliving(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn || !istype(pawn, /mob/living/simple_animal))
		return BT_FAILURE
	var/mob/living/simple_animal/animal = pawn
	if(!animal.can_special_attack(target) || !animal.should_special_attack(target))
		return BT_FAILURE
	animal.special_attack_target(target)
	return BT_SUCCESS

/datum/bt_node/action/check_hurt
	var/threshold = 0.35

/datum/bt_node/action/check_hurt/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn || !pawn.maxHealth)
		return BT_FAILURE
	if(pawn.health / pawn.maxHealth <= threshold)
		return BT_SUCCESS
	return BT_FAILURE

/datum/bt_node/action/wait
	var/duration = 10
	var/end_time = 0

/datum/bt_node/action/wait/tick(datum/ai_controller/controller)
	if(!end_time)
		end_time = world.time + duration
		return BT_RUNNING
	if(world.time < end_time)
		return BT_RUNNING
	end_time = 0
	return BT_SUCCESS

/datum/bt_node/action/idle_look
	var/idle_time = 30
	var/end_time = 0
	var/next_look = 0

/datum/bt_node/action/idle_look/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(!end_time)
		end_time = world.time + idle_time
	if(world.time >= end_time)
		end_time = 0
		return BT_SUCCESS
	if(world.time >= next_look)
		next_look = world.time + 10
		pawn.dir = pick(NORTH, SOUTH, EAST, WEST)
	return BT_RUNNING

/datum/bt_node/action/speak
	var/chance = 12
	var/cooldown = 8 SECONDS
	var/last_speak = 0

/datum/bt_node/action/speak/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn || !pawn.say_list)
		return BT_FAILURE
	if(world.time < last_speak + cooldown)
		return BT_FAILURE
	var/datum/say_list/lines = pawn.say_list
	var/list/types = list()
	if(length(lines.speak))
		types += 1
	if(length(lines.emote_hear))
		types += 2
	if(length(lines.emote_see))
		types += 3
	if(!length(types))
		return BT_FAILURE
	var/alone = TRUE
	for(var/mob/M in viewers(pawn))
		if(M.client)
			alone = FALSE
			break
	if(alone)
		return BT_FAILURE
	if(!prob(chance))
		return BT_FAILURE
	last_speak = world.time
	switch(pick(types))
		if(1)
			pawn.ISay(pick(lines.speak))
		if(2)
			if(istype(pawn, /mob/living/simple_animal))
				var/mob/living/simple_animal/hear_animal = pawn
				hear_animal.audible_emote(pick(lines.emote_hear))
			else
				pawn.custom_emote(pick(lines.emote_hear))
		if(3)
			if(istype(pawn, /mob/living/simple_animal))
				var/mob/living/simple_animal/see_animal = pawn
				see_animal.visible_emote(pick(lines.emote_see))
			else
				pawn.custom_emote(pick(lines.emote_see))
	return BT_SUCCESS

/datum/bt_node/action/return_home
	var/leash = 8

/datum/bt_node/action/return_home/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	var/turf/home = controller.get_blackboard_value(AI_BB_HOME)
	if(!home || QDELETED(home))
		return BT_FAILURE
	if(get_dist(pawn, home) <= leash)
		return BT_FAILURE
	if(controller.follow_path(home))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	var/turf/direct = get_step_towards(pawn, home)
	if(direct)
		controller.move_to_turf(direct)
	return BT_RUNNING

/datum/bt_node/action/move_away_from_key
	var/key = AI_BB_TARGET
	var/safe_distance = 7

/datum/bt_node/action/move_away_from_key/tick(datum/ai_controller/controller)
	var/atom/target = controller.get_blackboard_value(key)
	if(!target || QDELETED(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(get_dist(pawn, target) >= safe_distance)
		return BT_SUCCESS
	controller.move_away(target)
	return BT_RUNNING

/datum/bt_node/action/follow_leader
	var/key = AI_BB_LEADER
	var/follow_distance = 1

/datum/bt_node/action/follow_leader/tick(datum/ai_controller/controller)
	var/atom/leader = controller.get_blackboard_value(key)
	if(!leader || QDELETED(leader))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(get_dist(pawn, leader) <= follow_distance)
		return BT_FAILURE
	if(controller.follow_path(leader))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	var/turf/direct = get_step_towards(pawn, leader)
	if(direct)
		controller.move_to_turf(direct)
	return BT_RUNNING

/datum/bt_node/action/flee_from_scp
	var/range = 7
	var/defer_to_leader = FALSE

/datum/bt_node/action/flee_from_scp/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(defer_to_leader)
		var/atom/leader = controller.get_blackboard_value(AI_BB_LEADER)
		if(leader && !QDELETED(leader) && pawn.can_see(leader))
			return BT_FAILURE
	var/atom/threat
	for(var/atom/scp_in_view in GLOB.SCP_list)
		if(scp_in_view == pawn || !scp_in_view.SCP)
			continue
		if(scp_in_view.SCP.classification == SCP_SAFE)
			continue
		if(get_dist(pawn, scp_in_view) > range)
			continue
		if(!pawn.can_see(scp_in_view))
			continue
		threat = scp_in_view
		break
	if(!threat)
		return BT_FAILURE
	controller.move_away(threat)
	if(prob(15))
		pawn.visible_message(SPAN_WARNING("[pawn] babbles rapidly in a panicked tone!"))
	return BT_RUNNING

/datum/bt_node/action/flee_to_darkness
	var/range = 14
	var/turf/destination

/datum/bt_node/action/flee_to_darkness/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	var/turf/our_turf = get_turf(pawn)
	if(!our_turf || is_dark(our_turf))
		destination = null
		return BT_FAILURE
	if(!destination || QDELETED(destination) || !is_dark(destination) || get_dist(pawn, destination) <= 1)
		destination = null
		for(var/d in GLOB.alldirs)
			var/turf/adjacent = get_step(our_turf, d)
			if(adjacent && !adjacent.density && is_dark(adjacent))
				destination = adjacent
				break
		if(!destination)
			destination = pick_turf_in_range(our_turf, range, list(GLOBAL_PROC_REF(is_dark)))
	if(!destination)
		return BT_FAILURE
	if(controller.follow_path(destination))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	var/turf/direct = get_step_towards(pawn, destination)
	if(direct)
		var/move_result = controller.move_to_turf(direct)
		if(move_result == MOVEMENT_FAILED)
			destination = null
	return BT_RUNNING

/datum/bt_node/action/flee_unless_cloaked
	var/key = AI_BB_TARGET

/datum/bt_node/action/flee_unless_cloaked/tick(datum/ai_controller/controller)
	var/atom/target = controller.get_blackboard_value(key)
	if(!target || QDELETED(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(pawn.is_cloaked())
		return BT_FAILURE
	if(isliving(target))
		var/mob/living/living_target = target
		if(living_target.incapacitated(INCAPACITATION_DISABLED))
			return BT_FAILURE
	controller.move_away(target)
	return BT_RUNNING

/datum/bt_node/decorator
	var/datum/bt_node/child

/datum/bt_node/decorator/condition
	var/key
	var/invert = FALSE

/datum/bt_node/decorator/condition/tick(datum/ai_controller/controller)
	var/value = controller.get_blackboard_value(key)
	if(invert)
		value = !value
	if(!value)
		return BT_FAILURE
	if(!child)
		return BT_SUCCESS
	return child.tick(controller)

/datum/bt_node/decorator/succeeder/tick(datum/ai_controller/controller)
	if(child)
		child.tick(controller)
	return BT_SUCCESS

/datum/bt_node/decorator/repeater
	var/repeats = 3
	var/times = 0

/datum/bt_node/decorator/repeater/tick(datum/ai_controller/controller)
	if(!child)
		return BT_FAILURE
	var/status = child.tick(controller)
	if(status == BT_RUNNING)
		return BT_RUNNING
	if(status == BT_FAILURE)
		times = 0
		return BT_FAILURE
	times++
	if(times >= repeats)
		times = 0
		return BT_SUCCESS
	return BT_RUNNING

