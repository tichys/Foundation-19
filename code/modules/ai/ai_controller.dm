SUBSYSTEM_DEF(ai_controllers)
	name = "AI Controllers"
	wait = 1
	flags = SS_BACKGROUND
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	#ifdef UNIT_TEST
	flags = SS_NO_FIRE
	#endif
	var/list/datum/ai_controller/active = list()
	var/list/datum/ai_controller/currentrun = list()

/datum/controller/subsystem/ai_controllers/stat_entry(msg)
	. = ..("[msg] P:[active.len]")

/datum/controller/subsystem/ai_controllers/fire(resumed = 0)
	if(!resumed)
		currentrun = active.Copy()
	var/list/running = currentrun
	while(running.len)
		var/datum/ai_controller/controller = running[running.len]
		--running.len
		if(QDELETED(controller) || controller.paused)
			continue
		controller.process()
		if(MC_TICK_CHECK)
			return

/mob/living
	var/datum/ai_controller/ai_controller = null
	var/ai_controller_type = null
	var/ai_controller_autopilot = FALSE

/datum/ai_controller
	var/mob/living/pawn
	var/list/blackboard = list()
	var/datum/bt_node/behavior
	var/ai_status = BT_FAILURE
	var/paused = FALSE
	var/autopilot = FALSE
	var/process_interval = 1
	var/idle_process_interval = 3
	var/move_interval = 0
	var/next_process = 0
	var/use_pathfinding = TRUE
	var/path_max_distance = 30
	var/list/current_path
	var/atom/path_target
	var/turf/path_target_turf
	var/path_generation = 0
	var/path_pending = FALSE
	var/next_path_attempt = 0
	var/path_retry_delay = 3
	var/turf/last_blocked_turf
	var/mob/living/last_attacker
	var/last_attacked_at = 0
	var/next_ally_alert = 0

/datum/ai_controller/New(mob/living/new_pawn)
	pawn = new_pawn
	setup_behavior()
	SSai_controllers.active += src

/datum/ai_controller/Destroy()
	SSai_controllers.active -= src
	behavior = null
	pawn = null
	LAZYCLEARLIST(blackboard)
	return ..()

/datum/ai_controller/proc/setup_behavior()
	return

/datum/ai_controller/proc/get_pawn()
	return pawn

/datum/ai_controller/proc/get_process_interval()
	if(get_blackboard_value(AI_BB_TARGET))
		return process_interval
	return idle_process_interval

/datum/ai_controller/proc/wake()
	next_process = 0

/datum/ai_controller/proc/request_path(atom/target)
	if(!use_pathfinding || !pawn || !target || QDELETED(target))
		return
	if(path_pending || world.time < next_path_attempt)
		return
	path_pending = TRUE
	next_path_attempt = world.time + path_retry_delay
	path_target = target
	path_target_turf = get_turf(target)
	path_generation++
	var/generation = path_generation
	INVOKE_ASYNC(src, TYPE_PROC_REF(/datum/ai_controller, build_path), target, generation)

/datum/ai_controller/proc/build_path(atom/target, generation)
	var/list/new_path = get_path_to(pawn, target, path_max_distance)
	if(QDELETED(src) || QDELETED(pawn) || generation != path_generation)
		return
	path_pending = FALSE
	current_path = new_path
	path_target = target
	path_target_turf = get_turf(target)

/datum/ai_controller/proc/move_to_turf(turf/newloc, safety = TRUE)
	var/mob/living/pawn = get_pawn()
	if(!pawn || !newloc || newloc.density)
		return MOVEMENT_FAILED
	if(pawn.stat == DEAD || pawn.incapacitated())
		return MOVEMENT_FAILED
	var/result = pawn.IMove(newloc, safety)
	if(result == MOVEMENT_SUCCESSFUL && get_turf(pawn) != newloc)
		result = MOVEMENT_FAILED
	if(result == MOVEMENT_SUCCESSFUL)
		last_blocked_turf = null
		if(move_interval > 0)
			pawn.SetMoveCooldown(move_interval)
			pawn.glide_size = ADJUSTED_GLIDE_SIZE(move_interval)
	else if(result == MOVEMENT_FAILED)
		last_blocked_turf = newloc
	return result

/datum/ai_controller/proc/move_away(atom/target, safety = TRUE)
	var/mob/living/pawn = get_pawn()
	if(!pawn || !target)
		return MOVEMENT_FAILED
	var/turf/next = get_step_away(pawn, target)
	if(next)
		var/result = move_to_turf(next, safety)
		if(result != MOVEMENT_FAILED)
			return result
	for(var/d in GLOB.alldirs)
		var/turf/candidate = get_step(pawn, d)
		if(!candidate || candidate.density)
			continue
		if(get_dist(candidate, target) <= get_dist(pawn, target))
			continue
		var/result = move_to_turf(candidate, safety)
		if(result != MOVEMENT_FAILED)
			return result
	return MOVEMENT_FAILED

/datum/ai_controller/proc/attack_obstacle(mob/living/pawn, atom/A)
	if(!pawn || !A)
		return
	if(istype(pawn, /mob/living/simple_animal))
		var/mob/living/simple_animal/animal = pawn
		animal.attack_target(A)
		return
	pawn.UnarmedAttack(A)
	if(!QDELETED(A) && A.density)
		A.attack_generic(pawn, 25, "strikes")

/datum/ai_controller/proc/clear_obstacle(mob/living/pawn, turf/next)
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

/datum/ai_controller/proc/follow_path(atom/target)
	if(!use_pathfinding || !pawn || !target)
		return FALSE
	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return FALSE
	if(path_target != target || path_target_turf != target_turf)
		current_path = null
		path_pending = FALSE
		path_target = target
		path_target_turf = target_turf
		request_path(target)
	if(path_pending)
		return TRUE
	if(!length(current_path))
		request_path(target)
		return path_pending ? TRUE : FALSE
	var/turf/next = current_path[1]
	if(!next || QDELETED(next))
		current_path = null
		return FALSE
	if(next.density)
		current_path = null
		last_blocked_turf = next
		return FALSE
	var/turf/here = get_turf(pawn)
	if(here == next)
		current_path.Cut(1, 2)
		return TRUE
	if(get_dist(here, next) > 1)
		current_path = null
		request_path(target)
		return path_pending ? TRUE : FALSE
	var/move_result = move_to_turf(next)
	if(move_result == MOVEMENT_SUCCESSFUL)
		if(get_turf(pawn) == next)
			current_path.Cut(1, 2)
		return TRUE
	if(move_result == MOVEMENT_ON_COOLDOWN)
		return TRUE
	last_blocked_turf = next
	return FALSE

/mob/living/proc/ai_react_to_attack(atom/movable/attacker)
	if(ai_holder)
		ai_holder.react_to_attack(attacker)
	else if(ai_controller)
		ai_controller.on_attacked(attacker)

/datum/ai_controller/proc/on_attacked(atom/movable/attacker)
	var/mob/living/hostile = attacker
	if(!istype(hostile) || QDELETED(hostile) || hostile == pawn)
		return
	if(!pawn || QDELETED(pawn))
		return
	if(hostile.faction == pawn.faction)
		return
	last_attacker = hostile
	last_attacked_at = world.time
	set_blackboard_key(AI_BB_TARGET, hostile)
	set_blackboard_key(AI_BB_TARGET_FORGET, world.time + 10 SECONDS)
	set_blackboard_key(AI_BB_LAST_SEEN, get_turf(hostile))
	if(pawn.Adjacent(hostile) || pawn.can_see(hostile))
		pawn.face_atom(hostile)
	alert_allies(hostile)
	wake()

/datum/ai_controller/proc/alert_allies(mob/living/target)
	if(!pawn || QDELETED(pawn) || !target || QDELETED(target))
		return
	if(world.time < next_ally_alert)
		return
	next_ally_alert = world.time + 5 SECONDS
	var/datum/scp/own_scp = pawn.SCP
	for(var/mob/living/ally in range(9, pawn))
		if(ally == pawn || QDELETED(ally) || ally.stat == DEAD)
			continue
		var/datum/ai_controller/ally_ai = ally.ai_controller
		if(!ally_ai || QDELETED(ally_ai) || ally_ai.get_blackboard_value(AI_BB_TARGET))
			continue
		if(own_scp)
			if(!ally.SCP || !ally.SCP.designation || ally.SCP.designation != own_scp.designation)
				continue
		else
			if(ally.SCP || !istype(ally, /mob/living/simple_animal/hostile) || ally.faction != pawn.faction)
				continue
		ally_ai.set_blackboard_key(AI_BB_TARGET, target)
		ally_ai.set_blackboard_key(AI_BB_TARGET_FORGET, world.time + 10 SECONDS)
		ally_ai.set_blackboard_key(AI_BB_LAST_SEEN, get_turf(target))
		ally_ai.wake()

/datum/ai_controller/proc/find_heard_target(max_range = 14)
	if(!pawn || QDELETED(pawn))
		return null
	var/turf/pawn_turf = get_turf(pawn)
	if(!pawn_turf)
		return null
	var/mob/living/best
	var/best_score = -INFINITY
	for(var/mob/living/potential in range(max_range, pawn))
		if(potential == pawn || QDELETED(potential) || potential.stat == DEAD || potential.SCP)
			continue
		if(potential.faction == pawn.faction || potential.noise_level <= 0)
			continue
		if(!potential.is_heard_from(pawn_turf))
			continue
		if(!pawn.is_valid_ai_target(potential))
			continue
		var/distance = get_dist(pawn, potential)
		var/score = potential.noise_level * 3 - distance
		if(potential == last_attacker && (world.time - last_attacked_at) <= 15 SECONDS)
			score += 20
		if(score > best_score)
			best_score = score
			best = potential
	return best

/datum/ai_controller/proc/process()
	if(!pawn || QDELETED(pawn) || pawn.stat == DEAD)
		paused = TRUE
		SSai_controllers.active -= src
		return
	if(pawn.client && !autopilot)
		return
	if(pawn.SCP && !scp_can_run_autonomous_ai(pawn))
		return
	if(world.time < next_process)
		return
	if(pawn.incapacitated())
		return
	next_process = world.time + get_process_interval()
	if(!behavior)
		return
	ai_status = behavior.tick(src)

/datum/ai_controller/proc/set_blackboard_key(key, value)
	var/old_value = blackboard[key]
	blackboard[key] = value
	on_blackboard_key_updated(key, value)
	if(old_value != value && value && (key == AI_BB_TARGET || key == AI_BB_LEADER))
		wake()

/datum/ai_controller/proc/get_blackboard_value(key, default_value)
	if(key in blackboard)
		return blackboard[key]
	return default_value

/datum/ai_controller/proc/clear_blackboard_key(key)
	blackboard -= key

/datum/ai_controller/proc/on_blackboard_key_updated(key, value)
	return

/datum/ai_controller/proc/pause()
	paused = TRUE
	SSai_controllers.active -= src

/datum/ai_controller/proc/resume()
	if(!pawn || QDELETED(pawn))
		return
	paused = FALSE
	if(!(src in SSai_controllers.active))
		SSai_controllers.active += src

/datum/ai_controller/wanderer/setup_behavior()
	behavior = new /datum/bt_node/action/wander

/datum/ai_controller/basic_hostile
	var/target_range = 7
	var/evasive = FALSE

/datum/ai_controller/basic_hostile/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	var/datum/bt_node/action/attack_key/attack = new
	attack.evasive = evasive
	attack_sequence.add_child(attack)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_hostile/evasive
	evasive = TRUE

/datum/ai_controller/basic_hostile/scp1507
	target_range = 4

/datum/ai_controller/basic_hostile/scp1507/on_blackboard_key_updated(key, value)
	..()
	if(key != AI_BB_TARGET || !value)
		return
	var/mob/living/simple_animal/hostile/retaliate/scp1507/flock = pawn
	if(!istype(flock) || flock.is_in_rain())
		return
	if(world.time < flock.next_flock_call)
		return
	flock.next_flock_call = world.time + 5 SECONDS
	flock.FlockCall()

/datum/ai_controller/basic_hostile/dark
/datum/ai_controller/basic_hostile/dark/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	find_target.require_dark_target = TRUE
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_hostile/hunter
/datum/ai_controller/basic_hostile/hunter/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	var/datum/bt_node/selector/attack_type = new
	attack_type.add_child(new /datum/bt_node/action/special_attack)
	var/datum/bt_node/sequence/melee = new
	melee.add_child(new /datum/bt_node/action/move_to_key)
	melee.add_child(new /datum/bt_node/action/attack_key)
	attack_type.add_child(melee)
	attack_sequence.add_child(attack_type)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_hostile/lurker
/datum/ai_controller/basic_hostile/lurker/setup_behavior()
	var/datum/bt_node/selector/root = new
	root.add_child(new /datum/bt_node/action/flee_unless_cloaked)
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_hostile/guard
/datum/ai_controller/basic_hostile/guard/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	root.add_child(new /datum/bt_node/action/follow_leader)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_hostile/nurse
/datum/ai_controller/basic_hostile/nurse/setup_behavior()
	set_blackboard_key(AI_BB_HOME, get_turf(pawn))
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/mob_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	mob_sequence.add_child(find_target)
	mob_sequence.add_child(new /datum/bt_node/action/move_to_key)
	mob_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(mob_sequence)
	var/datum/bt_node/sequence/object_sequence = new
	object_sequence.add_child(new /datum/bt_node/action/nurse_acquire_object)
	var/datum/bt_node/action/move_to_key/move_object = new
	move_object.key = AI_BB_OBJECT_TARGET
	object_sequence.add_child(move_object)
	object_sequence.add_child(new /datum/bt_node/action/nurse_interact)
	root.add_child(object_sequence)
	var/datum/bt_node/action/return_home/home = new
	home.leash = 8
	root.add_child(home)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_ranged_hostile
	var/target_range = 7
	var/datum/bt_node/action/move_to_key/move_node

/datum/ai_controller/basic_ranged_hostile/proc/get_stop_distance()
	var/stop = 1
	if(istype(pawn, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/animal = pawn
		if(animal.ranged_range > 1)
			stop = animal.ranged_range - 1
	return stop

/datum/ai_controller/basic_ranged_hostile/process()
	if(move_node)
		move_node.stop_distance = get_stop_distance()
	return ..()

/datum/ai_controller/basic_ranged_hostile/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	move_node = new /datum/bt_node/action/move_to_key
	move_node.stop_distance = get_stop_distance()
	attack_sequence.add_child(move_node)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_ranged_hostile/spitter
/datum/ai_controller/basic_ranged_hostile/spitter/get_stop_distance()
	if(istype(pawn, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/animal = pawn
		if(animal.projectiletype && animal.ranged_range > 1)
			return animal.ranged_range - 1
	return 1

/datum/ai_controller/basic_skittish
	var/threat_range = 5

/datum/ai_controller/basic_skittish/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/flee_sequence = new
	var/datum/bt_node/action/acquire_target/spot_threat = new
	spot_threat.range = threat_range
	spot_threat.require_los = TRUE
	spot_threat.hearing_range = 0
	spot_threat.can_alert_allies = FALSE
	flee_sequence.add_child(spot_threat)
	flee_sequence.add_child(new /datum/bt_node/action/move_away_from_key)
	root.add_child(flee_sequence)
	root.add_child(new /datum/bt_node/action/idle_look)
	behavior = root

/datum/ai_controller/basic_coward
	var/target_range = 7

/datum/ai_controller/basic_coward/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/flee_sequence = new
	flee_sequence.add_child(new /datum/bt_node/action/check_hurt)
	var/datum/bt_node/action/acquire_target/flee_target = new
	flee_target.range = target_range
	flee_sequence.add_child(flee_target)
	flee_sequence.add_child(new /datum/bt_node/action/move_away_from_key)
	root.add_child(flee_sequence)
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_guard
	var/target_range = 7
	var/leash = 8

/datum/ai_controller/basic_guard/setup_behavior()
	set_blackboard_key(AI_BB_HOME, get_turf(pawn))
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/action/return_home/home = new
	home.leash = leash
	root.add_child(home)
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/idle_look)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_follower/skittish
/datum/ai_controller/basic_follower/skittish/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/action/flee_from_scp/flee = new
	flee.range = 7
	flee.defer_to_leader = TRUE
	root.add_child(flee)
	root.add_child(new /datum/bt_node/action/follow_leader)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/scp280
	var/target_range = 7

/datum/ai_controller/scp280/setup_behavior()
	var/datum/bt_node/selector/root = new
	root.add_child(new /datum/bt_node/action/flee_to_darkness)
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	find_target.require_dark_target = TRUE
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	attack_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_retaliate
	var/evasive = FALSE
	var/can_flee = TRUE

/datum/ai_controller/basic_retaliate/setup_behavior()
	var/datum/bt_node/selector/root = new
	if(can_flee)
		var/datum/bt_node/sequence/flee_sequence = new
		flee_sequence.add_child(new /datum/bt_node/action/check_hurt)
		flee_sequence.add_child(new /datum/bt_node/action/move_away_from_key)
		root.add_child(flee_sequence)
	var/datum/bt_node/sequence/attack_sequence = new
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	var/datum/bt_node/action/attack_key/attack = new
	attack.evasive = evasive
	attack_sequence.add_child(attack)
	var/datum/bt_node/decorator/condition/has_target = new
	has_target.key = AI_BB_TARGET
	has_target.child = attack_sequence
	root.add_child(has_target)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_retaliate/evasive
	evasive = TRUE

/datum/ai_controller/basic_sentry
	var/target_range = 7
	var/leash = 8
	var/evasive = FALSE

/datum/ai_controller/basic_sentry/setup_behavior()
	set_blackboard_key(AI_BB_HOME, get_turf(pawn))
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/action/return_home/home = new
	home.leash = leash
	root.add_child(home)
	var/datum/bt_node/sequence/attack_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	attack_sequence.add_child(find_target)
	attack_sequence.add_child(new /datum/bt_node/action/move_to_key)
	var/datum/bt_node/action/attack_key/attack = new
	attack.evasive = evasive
	attack_sequence.add_child(attack)
	root.add_child(attack_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/basic_sentry/evasive
	evasive = TRUE

/datum/ai_controller/basic_follower
/datum/ai_controller/basic_follower/setup_behavior()
	var/datum/bt_node/selector/root = new
	root.add_child(new /datum/bt_node/action/follow_leader)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/idle_look)
	root.add_child(idle)
	behavior = root
