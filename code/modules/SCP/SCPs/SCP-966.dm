/mob/living/scp/scp966
	dextrous = FALSE
	ai_enabled = TRUE
	ai_controller_type = /datum/ai_controller/scp966
	name = "SCP-966"
	desc = "An invisible creature that causes sleep deprivation. You can barely make out its shimmering outline."
	icon = 'icons/SCP/scp-966.dmi'
	icon_state = "scp-966"
	real_name = "SCP-966"
	status_flags = 0
	persistence_id = "SCP-966"

	var/sleep_intensity = 1
	var/max_sleep_intensity = 5
	var/sleep_drain_interval = 10 SECONDS
	var/next_sleep_drain = 0
	var/sleep_effect_radius = 5

	var/stealth_active = TRUE
	var/next_stealth_toggle = 0
	var/stealth_toggle_interval = 20 SECONDS

	var/list/stalked_targets = list()
	var/next_stalk_scan = 0
	var/stalk_scan_interval = 15 SECONDS

	var/next_nightmare = 0
	var/nightmare_interval = 30 SECONDS

	var/next_research = 0
	var/research_interval = 40 SECONDS
	var/next_ai_attack = 0
	var/next_wander = 0

	var/victims_sleep_deprived = 0
	var/nightmares_caused = 0

/mob/living/scp/scp966/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "Sleep Killer", SCP_EUCLID, "966", SCP_PLAYABLE)
	SCP.min_playercount = 25
	SCP.min_time = 10 MINUTES

/mob/living/scp/scp966/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	ProcessSleepDrain()
	ProcessNightmares()
	ProcessResearch()
	ProcessStealth()
	ProcessStalking()

/mob/living/scp/scp966/proc/ProcessSleepDrain()
	if(world.time < next_sleep_drain)
		return
	next_sleep_drain = world.time + sleep_drain_interval
	for(var/mob/living/carbon/human/H in range(sleep_effect_radius, src))
		if(H == src || H.stat == DEAD)
			continue
		H.adjust_drowsiness(sleep_intensity * 2 SECONDS)
		if(prob(30))
			to_chat(H, SPAN_WARNING("An oppressive exhaustion presses upon you. Your eyelids feel heavy."))
		if(H.has_status_effect(/datum/status_effect/drowsiness) && prob(15))
			H.Sleeping(10)
			to_chat(H, SPAN_WARNING("You can't keep your eyes open any longer..."))
			victims_sleep_deprived++

/mob/living/scp/scp966/proc/ProcessStealth()
	if(world.time > next_stealth_toggle && prob(10))
		next_stealth_toggle = world.time + stealth_toggle_interval
		stealth_active = !stealth_active
		if(!stealth_active && prob(30))
			visible_message(SPAN_NOTICE("A shimmer reveals something in the air, then fades."))

/mob/living/scp/scp966/proc/ProcessStalking()
	if(world.time < next_stalk_scan)
		return
	next_stalk_scan = world.time + stalk_scan_interval
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in view(6, src))
		if(H != src && H.stat != DEAD)
			candidates += H
	if(length(candidates))
		var/mob/living/carbon/human/choice = pick(candidates)
		if(!(choice in stalked_targets))
			stalked_targets += choice
			to_chat(choice, SPAN_DANGER("You feel an unseen gaze upon you..."))

/mob/living/scp/scp966/proc/ProcessNightmares()
	if(world.time < next_nightmare)
		return
	next_nightmare = world.time + nightmare_interval
	if(prob(15))
		var/list/victims = list()
		for(var/mob/living/carbon/human/H in view(4, src))
			if(H != src && H.stat != DEAD)
				victims += H
		if(length(victims))
			var/mob/living/carbon/human/v = pick(victims)
			to_chat(v, SPAN_DANGER("A waking nightmare grips you with dread."))
			v.adjust_drowsiness(8 SECONDS)
			v.adjustBrainLoss(2)
			nightmares_caused++

/mob/living/scp/scp966/proc/ProcessResearch()
	if(world.time < next_research)
		return
	next_research = world.time + research_interval
	scp_award_research("966", 8, "sleep_deprivation")

/mob/living/scp/scp966/UnarmedAttack(atom/A)
	if(!ishuman(A))
		return ..()
	var/mob/living/carbon/human/H = A
	if(H.stat == DEAD)
		return ..()
	if(H.has_status_effect(/datum/status_effect/drowsiness))
		H.apply_damage(sleep_intensity * 3, BRUTE)
		H.visible_message(SPAN_DANGER("Something invisible slashes at [H]!"), SPAN_DANGER("You feel claws tear into you!"))
		hook_scp_combat(H, "966", sleep_intensity * 3, 10)
		return
	to_chat(src, SPAN_WARNING("[H] is too alert to attack effectively. Weaken them first with sleep deprivation."))

/mob/living/scp/scp966/proc/ai_find_drowsy_target()
	for(var/mob/living/carbon/human/H in view(5, src))
		if(H == src || H.stat == DEAD || H.SCP)
			continue
		if(!H.has_status_effect(/datum/status_effect/drowsiness))
			continue
		return H
	return null

/mob/living/scp/scp966/proc/ai_attack_drowsy(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD)
		return
	if(get_dist(src, target) > 1)
		if(ai_controller)
			if(ai_controller.follow_path(target))
				return
			if(ai_controller.path_pending)
				return
			var/turf/next = get_step_towards(src, target)
			if(next)
				ai_controller.move_to_turf(next)
		else
			step_to(src, target)
		if(stealth_active && prob(30))
			stealth_active = FALSE
			addtimer(CALLBACK(src, PROC_REF(restore_stealth)), 3 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)
		return
	if(world.time < next_ai_attack)
		return
	next_ai_attack = world.time + 10
	UnarmedAttack(target)
	playsound(target, 'sounds/weapons/slash.ogg', 40, TRUE)
	if(prob(20))
		stealth_active = FALSE
		addtimer(CALLBACK(src, PROC_REF(restore_stealth)), 2 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/mob/living/scp/scp966/proc/restore_stealth()
	stealth_active = TRUE

/mob/living/scp/scp966/proc/ai_find_stalk_target()
	var/mob/living/carbon/human/best = null
	var/best_dist = INFINITY
	for(var/mob/living/carbon/human/H in view(8, src))
		if(H == src || H.stat == DEAD || H.SCP)
			continue
		var/d = get_dist(src, H)
		if(d < best_dist)
			best_dist = d
			best = H
	return best

/mob/living/scp/scp966/proc/ai_stalk_target(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD)
		return
	var/distance = get_dist(src, target)
	if(distance <= 2)
		if(!(target in stalked_targets))
			stalked_targets += target
			to_chat(target, SPAN_DANGER("You feel an unseen gaze upon you..."))
			hook_scp_interaction(target, "966", "observation")
		return
	var/ideal_dist = 3
	if(distance > ideal_dist + 2)
		if(ai_controller)
			if(ai_controller.follow_path(target) || ai_controller.path_pending)
				return
			var/turf/next = get_step_towards(src, target)
			if(next)
				ai_controller.move_to_turf(next)
		else
			step_to(src, target)
	else if(distance < ideal_dist)
		if(ai_controller)
			ai_controller.move_away(target)
		else
			var/atom/flee_dir = get_step_away(src, target)
			if(flee_dir)
				Move(get_turf(flee_dir))
	else if(prob(3))
		var/turf/flank = get_step(target, pick(GLOB.alldirs))
		if(flank && !flank.density && ai_controller)
			ai_controller.move_to_turf(flank)

/mob/living/scp/scp966/proc/ai_stealth_wander()
	if(world.time < next_wander)
		return
	next_wander = world.time + 20
	if(prob(15))
		stealth_active = !stealth_active
	if(ai_home_turf && get_dist(src, ai_home_turf) > ai_wander_range * 2)
		if(ai_controller && !ai_controller.follow_path(ai_home_turf))
			var/turf/home_step = get_step_towards(src, ai_home_turf)
			if(home_step)
				ai_controller.move_to_turf(home_step)
		return
	var/turf/random_step = get_step(src, pick(GLOB.cardinal))
	if(random_step && ai_controller)
		ai_controller.move_to_turf(random_step)
	if(prob(10))
		visible_message(SPAN_NOTICE("A shimmer reveals something in the air, then fades."))

/datum/ai_controller/scp966
	process_interval = 1
	idle_process_interval = 3
	var/mob/living/carbon/human/drowsy_target
	var/mob/living/carbon/human/stalk_target
	var/next_scan = 0

/datum/ai_controller/scp966/setup_behavior()
	behavior = new /datum/bt_node/action/scp966_think

/datum/bt_node/action/scp966_think/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp966/insomnia = controller.get_pawn()
	var/datum/ai_controller/scp966/AI = controller
	if(!istype(insomnia) || !istype(AI))
		return BT_FAILURE
	if(world.time >= AI.next_scan)
		AI.next_scan = world.time + 4
		AI.drowsy_target = insomnia.ai_find_drowsy_target()
		AI.stalk_target = insomnia.ai_find_stalk_target()
		if(!AI.drowsy_target && !AI.stalk_target)
			var/mob/living/heard = controller.find_heard_target(12)
			if(ishuman(heard))
				AI.stalk_target = heard
	if(AI.drowsy_target && (!QDELETED(AI.drowsy_target) && AI.drowsy_target.stat != DEAD))
		controller.set_blackboard_key(AI_BB_TARGET, AI.drowsy_target)
		insomnia.ai_attack_drowsy(AI.drowsy_target)
		return BT_RUNNING
	controller.clear_blackboard_key(AI_BB_TARGET)
	if(AI.stalk_target && (!QDELETED(AI.stalk_target) && AI.stalk_target.stat != DEAD))
		insomnia.ai_stalk_target(AI.stalk_target)
	else
		insomnia.ai_stealth_wander()
	return BT_RUNNING

/mob/living/scp/scp966/examine(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.SCP)
			to_chat(H, SPAN_WARNING("SCP-966: A sleep-inducing predator. Victims suffer extreme sleep deprivation before being attacked."))
		else
			to_chat(H, SPAN_WARNING("You can barely see something shimmering in the air..."))

/mob/living/scp/scp966/get_status_tab_items()
	. = ..()
	. += "Victims Deprived: [victims_sleep_deprived]"
	. += "Stalked Targets: [length(stalked_targets)]"
	. += "Nightmares Caused: [nightmares_caused]"
	. += "Sleep Intensity: [sleep_intensity]/[max_sleep_intensity]"
	. += "Invisible: [stealth_active ? "Yes" : "No"]"

/mob/living/scp/scp966/Destroy()
	QDEL_NULL(SCP)
	stalked_targets = null
	return ..()
