SUBSYSTEM_DEF(ai_controllers)
	name = "AI Controllers"
	wait = 1 SECONDS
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
	var/process_interval = 10
	var/next_process = 0
	var/use_pathfinding = TRUE
	var/path_max_distance = 30
	var/list/current_path
	var/atom/path_target
	var/path_pending = FALSE
	var/next_path_attempt = 0
	var/path_retry_delay = 2 SECONDS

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

/datum/ai_controller/proc/request_path(atom/target)
	if(!use_pathfinding || !pawn || !target || QDELETED(target))
		return
	if(path_pending || world.time < next_path_attempt)
		return
	path_pending = TRUE
	next_path_attempt = world.time + path_retry_delay
	path_target = target
	INVOKE_ASYNC(src, TYPE_PROC_REF(/datum/ai_controller, build_path), target)

/datum/ai_controller/proc/build_path(atom/target)
	var/list/new_path = get_path_to(pawn, target, path_max_distance)
	path_pending = FALSE
	if(QDELETED(src) || QDELETED(pawn))
		return
	current_path = new_path

/datum/ai_controller/proc/follow_path(atom/target)
	if(!use_pathfinding || !pawn)
		return FALSE
	if(path_target != target)
		current_path = null
		path_target = target
		request_path(target)
		return FALSE
	if(path_pending)
		return TRUE
	if(!length(current_path))
		request_path(target)
		return FALSE
	var/turf/next = current_path[1]
	if(!next || QDELETED(next) || next.density)
		current_path = null
		request_path(target)
		return FALSE
	var/turf/here = get_turf(pawn)
	if(here == next)
		current_path.Cut(1, 2)
		return TRUE
	if(get_dist(here, next) > 1)
		current_path = null
		request_path(target)
		return FALSE
	if(step_towards(pawn, next))
		if(get_turf(pawn) == next)
			current_path.Cut(1, 2)
		return TRUE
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
	set_blackboard_key(AI_BB_TARGET, hostile)
	set_blackboard_key(AI_BB_TARGET_FORGET, world.time + 10 SECONDS)

/datum/ai_controller/proc/process()
	if(!pawn || QDELETED(pawn) || pawn.stat == DEAD)
		paused = TRUE
		SSai_controllers.active -= src
		return
	if(pawn.client && !autopilot)
		return
	if(world.time < next_process)
		return
	next_process = world.time + process_interval
	if(!behavior)
		return
	ai_status = behavior.tick(src)

/datum/ai_controller/proc/set_blackboard_key(key, value)
	blackboard[key] = value
	on_blackboard_key_updated(key, value)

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
