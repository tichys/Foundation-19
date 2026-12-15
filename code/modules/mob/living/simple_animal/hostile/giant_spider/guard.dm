/mob/living/simple_animal/hostile/giant_spider/guard
	desc = "A monstrously huge brown spider with shimmering eyes."
	icon_state = "brown"
	icon_living = "brown"
	icon_dead = "brown_dead"
	meat_amount = 4
	maxHealth = 200
	health = 200
	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile/guard
	natural_weapon = /obj/item/natural_weapon/bite/spider/strong
	poison_per_bite = 5
	movement_cooldown = 5
	break_stuff_probability = 15
	pry_time = 6 SECONDS

	var/vengance
	var/berserking
	var/mob/living/simple_animal/hostile/giant_spider/nurse/paired_nurse

/obj/item/natural_weapon/bite/spider/strong

/mob/living/simple_animal/hostile/giant_spider/guard/Life()
	. = ..()
	if(!.)
		return FALSE
	if(berserking)
		return FALSE
	if(!paired_nurse)
		find_nurse()

/mob/living/simple_animal/hostile/giant_spider/guard/death()
	. = ..()
	divorce()

/mob/living/simple_animal/hostile/giant_spider/guard/Destroy()
	. = ..()
	divorce()

/mob/living/simple_animal/hostile/giant_spider/guard/proc/divorce()
	if(ai_controller && ai_controller.get_blackboard_value(AI_BB_LEADER) == paired_nurse)
		ai_controller.clear_blackboard_key(AI_BB_LEADER)
	if(paired_nurse)
		if(paired_nurse.paired_guard)
			paired_nurse.paired_guard = null
		paired_nurse = null

/mob/living/simple_animal/hostile/giant_spider/guard/proc/find_nurse()
	for(var/mob/living/simple_animal/hostile/giant_spider/nurse/N in hearers(src, 10))
		if(N.stat || N.paired_guard)
			continue
		paired_nurse = N
		paired_nurse.paired_guard = src
		if(ai_controller)
			ai_controller.set_blackboard_key(AI_BB_LEADER, paired_nurse)
		return 1

/mob/living/simple_animal/hostile/giant_spider/guard/proc/go_berserk()
	audible_message(SPAN_DANGER("\The [src] chitters wildly!"))
	var/obj/item/W = get_natural_weapon()
	if(W)
		W.force = initial(W.force) + 5
	movement_cooldown--
	break_stuff_probability = 45
	addtimer(CALLBACK(src, PROC_REF(calm_down)), 3 MINUTES)

/mob/living/simple_animal/hostile/giant_spider/guard/proc/calm_down()
	berserking = FALSE
	visible_message(SPAN_NOTICE("\The [src] calms down and surveys the area."))
	var/obj/item/W = get_natural_weapon()
	if(W)
		W.force = initial(W.force)
	movement_cooldown++
	break_stuff_probability = 10
