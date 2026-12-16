/datum/bt_node/action/zombie_acquire
	var/range = 15

/datum/bt_node/action/zombie_acquire/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	var/datum/ai_controller/humanoid_hunter/zc = controller
	var/turf/anchor = zc.get_order_anchor()
	var/anchor_range = 0
	if(anchor)
		anchor_range = (zc.order == "follow") ? 8 : zc.order_radius
	var/mob/living/existing = controller.get_blackboard_value(AI_BB_TARGET)
	if(existing && !QDELETED(existing) && get_dist(pawn, existing) <= range && (!anchor || get_dist(anchor, existing) <= anchor_range))
		return BT_SUCCESS
	var/mob/living/best_living
	var/best_living_dist = range + 1
	var/mob/living/best_down
	var/best_down_dist = range + 1
	for(var/mob/living/M in view(range, pawn))
		if(M == pawn || !ishuman(M))
			continue
		if(isspecies(M, zc.allied_species) || isspecies(M, SPECIES_DIONA))
			continue
		if(zc.ignore_doctor && isscp049(M))
			continue
		var/distance = get_dist(pawn, M)
		if(anchor && get_dist(anchor, M) > anchor_range)
			continue
		if(M.stat == DEAD || M.lying)
			if(distance < best_down_dist)
				best_down_dist = distance
				best_down = M
		else
			if(distance < best_living_dist)
				best_living_dist = distance
				best_living = M
	var/mob/living/chosen = best_living || best_down
	controller.set_blackboard_key(AI_BB_TARGET, chosen)
	return chosen ? BT_SUCCESS : BT_FAILURE

/datum/bt_node/action/zombie_move
	var/stuck_steps = 0
	var/atom/last_target

/datum/bt_node/action/zombie_move/tick(datum/ai_controller/controller)
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!target || QDELETED(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(target != last_target)
		last_target = target
		stuck_steps = 0
	var/down = (target.stat == DEAD || target.lying)
	var/datum/ai_controller/humanoid_hunter/zc = controller
	if(zc.consume_corpses && down)
		if(pawn.loc == target.loc)
			return BT_SUCCESS
	else if(get_dist(pawn, target) <= 1)
		return BT_SUCCESS
	if(controller.follow_path(target))
		stuck_steps = 0
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	var/turf/next = get_step_towards(pawn, target)
	if(next)
		for(var/atom/movable/obstacle in next)
			if(obstacle.density && !isliving(obstacle))
				pawn.face_atom(obstacle)
				obstacle.attack_generic(pawn, 10, "smashes")
				break
	if(step_towards(pawn, target))
		stuck_steps = 0
		return BT_RUNNING
	stuck_steps++
	if(stuck_steps >= 4)
		stuck_steps = 0
		return BT_FAILURE
	return BT_RUNNING

/datum/bt_node/action/zombie_attack
	var/cooldown = 20

/datum/bt_node/action/zombie_attack/tick(datum/ai_controller/controller)
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!target || QDELETED(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!ishuman(pawn))
		return BT_FAILURE
	var/mob/living/carbon/human/zombie = pawn
	var/datum/ai_controller/humanoid_hunter/zc = controller
	if(zc.consume_corpses && (target.stat == DEAD || target.lying))
		if(zombie.loc != target.loc)
			return BT_FAILURE
		if(zombie.last_special && world.time < zombie.last_special)
			return BT_RUNNING
		controller.set_blackboard_key(AI_BB_LAST_ATTACK, world.time)
		INVOKE_ASYNC(zombie, TYPE_PROC_REF(/mob/living/carbon, consume))
		return BT_SUCCESS
	if(get_dist(zombie, target) > 1)
		return BT_FAILURE
	if(world.time < controller.get_blackboard_value(AI_BB_LAST_ATTACK, 0) + cooldown)
		return BT_RUNNING
	if(!ishuman(target))
		return BT_FAILURE
	var/mob/living/carbon/human/victim = target
	if(!zombie.zone_sel)
		zombie.zone_sel = new /atom/movable/screen/zone_sel(null)
	zombie.zone_sel.selecting = BP_CHEST
	zombie.face_atom(victim)
	victim.attack_hand(zombie)
	controller.set_blackboard_key(AI_BB_LAST_ATTACK, world.time)
	return BT_SUCCESS

/datum/bt_node/action/zombie_speak
	var/cooldown = 8 SECONDS
	var/last_speak = 0

/datum/bt_node/action/zombie_speak/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	if(world.time < last_speak + cooldown)
		return BT_FAILURE
	if(!prob(20))
		return BT_FAILURE
	var/alone = TRUE
	for(var/mob/M in viewers(pawn))
		if(M.client)
			alone = FALSE
			break
	if(alone)
		return BT_FAILURE
	last_speak = world.time
	pawn.custom_emote(pick("wails!", "groans!", "snaps its teeth at the air!", "lets out a hungry, rattling moan!"))
	return BT_SUCCESS

/datum/ai_controller/humanoid_hunter
	var/allied_species = SPECIES_ZOMBIE
	var/consume_corpses = TRUE
	var/ignore_doctor = FALSE
	var/mob/master
	var/order = "attack"
	var/turf/order_point
	var/order_radius = 6

/datum/ai_controller/humanoid_hunter/scp049_1
	allied_species = SPECIES_SCP049_1
	consume_corpses = FALSE
	ignore_doctor = TRUE

/datum/ai_controller/humanoid_hunter/proc/get_order_anchor()
	if(order == "follow" && master && !QDELETED(master))
		return get_turf(master)
	if(order == "guard" && order_point)
		return order_point
	return null

/datum/bt_node/action/scp049_tether
/datum/bt_node/action/scp049_tether/tick(datum/ai_controller/controller)
	var/datum/ai_controller/humanoid_hunter/zc = controller
	if(!zc || (zc.order != "follow" && zc.order != "guard"))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!pawn)
		return BT_FAILURE
	var/turf/anchor = zc.get_order_anchor()
	if(!anchor)
		return BT_FAILURE
	var/leash = zc.order == "follow" ? 2 : 3
	if(get_dist(pawn, anchor) <= leash)
		return BT_FAILURE
	if(controller.follow_path(anchor))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	if(step_towards(pawn, anchor))
		return BT_RUNNING
	return BT_FAILURE

/datum/ai_controller/humanoid_hunter/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/hunt = new
	hunt.add_child(new /datum/bt_node/action/zombie_acquire)
	hunt.add_child(new /datum/bt_node/action/zombie_move)
	hunt.add_child(new /datum/bt_node/action/zombie_attack)
	root.add_child(hunt)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/zombie_speak)
	idle.add_child(new /datum/bt_node/action/scp049_tether)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root
