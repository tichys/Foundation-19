/mob/living/simple_animal/hostile/scp247
	name = "cute kitty"
	desc = "A cute cat."
	icon = 'icons/SCP/scp-247.dmi'

	icon_state = "scp-247"
	icon_living = "scp-247"
	icon_dead = "dead"

	maxHealth = 300
	health = 300

	response_help = "pets the"
	response_disarm = "gently pushes aside the"
	response_harm = "hits the"

	harm_intent_damage = 5

	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/scp247
	say_list_type = /datum/say_list/cat

	natural_weapon = /obj/item/natural_weapon/bite/strong

	//config

	///minimium distance we have to be away in order to be able to fire on scp 247
	var/min_fire_distance = 7
	var/spawn_area

/mob/living/simple_animal/hostile/scp247/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"cute kitty",
		SCP_EUCLID,
		"247",
	)
	spawn_area = get_area(src)

/mob/living/simple_animal/hostile/scp247/Life()
	. = ..()
	if(!.)
		return FALSE
	if(spawn_area && SCP && SCP.research)
		var/area/current = get_area(src)
		if(current != spawn_area && SCP.research.containment_status != SCP_BREACHED)
			SCP.research.set_containment_status(SCP_BREACHED)
			for(var/mob/living/silicon/ai/AI in GLOB.living_mob_list_)
				to_chat(AI, SPAN_WARNING("<b>AI ALERT:</b> Unauthorized biological entity detected in [current ? current.name : "corridor"]. SCP-247 is outside its enclosure."))
		else if(current == spawn_area && SCP.research.containment_status == SCP_BREACHED)
			SCP.research.set_containment_status(SCP_CONTAINED)
	return TRUE

// Overrides

/mob/living/simple_animal/hostile/scp247/bullet_act(obj/item/projectile/Proj) //This is a little bad but its the best way to keep this localized within 247
	if(Proj.damage && !Proj.nodamage && ishuman(Proj.firer) && (get_dist(Proj.firer, src) <= min_fire_distance))
		to_chat(Proj.firer, SPAN_WARNING(SPAN_BOLD("You cannot bear to fire at [src], and you miss intentionally!")))
		return PROJECTILE_FORCE_MISS
	else
		return ..()

/mob/living/simple_animal/hostile/scp247/attackby(obj/item/O, mob/user)
	if(O && O.force > 0 && !(O.item_flags & ITEM_FLAG_NO_BLUDGEON) && ishuman(user) && get_dist(user, src) <= min_fire_distance)
		to_chat(user, SPAN_WARNING(SPAN_BOLD("You cannot bring yourself to strike [src].")))
		return TRUE
	return ..()

/mob/living/simple_animal/hostile/scp247/hit_with_weapon(obj/item/O, mob/living/user, effective_force, hit_zone)
	if(effective_force > 0 && ishuman(user) && get_dist(user, src) <= min_fire_distance)
		to_chat(user, SPAN_WARNING(SPAN_BOLD("You cannot bring yourself to harm [src].")))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/scp247/attack_hand(mob/living/carbon/human/M)
	if(M.a_intent == I_HURT)
		to_chat(M, SPAN_WARNING(SPAN_BOLD("Why would you want to attack such a cute kitty?")))
		return
	. = ..()
	if(M.a_intent == I_HELP && stat != DEAD && istype(ai_controller, /datum/ai_controller/scp247))
		var/datum/ai_controller/scp247/kitty_ai = ai_controller
		kitty_ai.on_petted(M)

/datum/bt_node/action/scp247_lure/tick(datum/ai_controller/controller)
	var/mob/living/simple_animal/hostile/scp247/kitty = controller.get_pawn()
	var/datum/ai_controller/scp247/kitty_ai = controller
	if(!istype(kitty) || !istype(kitty_ai))
		return BT_FAILURE
	var/mob/living/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!target || QDELETED(target) || target.stat == DEAD)
		kitty_ai.reset_lure()
		return BT_FAILURE
	if(kitty_ai.luring_target != target)
		kitty_ai.begin_lure(target)
	if(kitty_ai.mauling)
		return BT_SUCCESS
	if(get_dist(kitty, target) > 1)
		if(controller.follow_path(target) || controller.path_pending)
			return BT_RUNNING
		if(controller.last_blocked_turf && controller.clear_obstacle(kitty, controller.last_blocked_turf))
			return BT_RUNNING
		var/turf/next = get_step_towards(kitty, target)
		if(next)
			var/move_result = controller.move_to_turf(next)
			if(move_result == MOVEMENT_SUCCESSFUL || move_result == MOVEMENT_ON_COOLDOWN)
				return BT_RUNNING
			if(controller.clear_obstacle(kitty, next))
				return BT_RUNNING
		return BT_FAILURE
	kitty_ai.emit_lure_sound(kitty)
	if(world.time >= kitty_ai.lure_until)
		kitty_ai.start_maul()
		kitty.visible_message(SPAN_DANGER("[kitty] stops playing cute and bunches its muscles to pounce!"))
	return BT_RUNNING

/datum/ai_controller/scp247
	var/target_range = 7
	var/lure_duration = 10 SECONDS
	var/luring_target = null
	var/lure_until = 0
	var/mauling = FALSE
	var/pet_count = 0
	var/next_lure_sound = 0

/datum/ai_controller/scp247/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/lure_sequence = new
	var/datum/bt_node/action/acquire_target/find_target = new
	find_target.range = target_range
	lure_sequence.add_child(find_target)
	lure_sequence.add_child(new /datum/bt_node/action/move_to_key)
	lure_sequence.add_child(new /datum/bt_node/action/scp247_lure)
	lure_sequence.add_child(new /datum/bt_node/action/attack_key)
	root.add_child(lure_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/speak)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root

/datum/ai_controller/scp247/proc/begin_lure(mob/living/target)
	luring_target = target
	lure_until = world.time + lure_duration
	mauling = FALSE
	pet_count = 0

/datum/ai_controller/scp247/proc/reset_lure()
	luring_target = null
	lure_until = 0
	mauling = FALSE
	pet_count = 0

/datum/ai_controller/scp247/proc/start_maul()
	mauling = TRUE

/datum/ai_controller/scp247/proc/emit_lure_sound(mob/living/simple_animal/hostile/scp247/kitty)
	if(world.time < next_lure_sound)
		return
	next_lure_sound = world.time + 4 SECONDS
	kitty.audible_emote(pick("purrs softly", "mews adorably", "rolls onto its back, showing its belly"))

/datum/ai_controller/scp247/proc/on_petted(mob/living/petter)
	var/mob/living/simple_animal/hostile/scp247/kitty = pawn
	if(!istype(kitty) || !istype(petter) || petter.stat == DEAD)
		return
	if(luring_target != petter || mauling)
		return
	pet_count++
	lure_until = max(lure_until, world.time + 5 SECONDS)
	if(prob(50))
		kitty.audible_emote("purrs")
	if(pet_count >= 4)
		kitty.visible_message(SPAN_DANGER("[kitty]'s purring deepens into a throaty growl..."))
		mauling = TRUE

/datum/ai_controller/scp247/on_attacked(atom/movable/attacker)
	. = ..()
	if(istype(attacker, /mob/living))
		luring_target = attacker
		mauling = TRUE

/datum/ai_controller/scp247/on_blackboard_key_updated(key, value)
	if(key == AI_BB_TARGET && luring_target && value != luring_target)
		reset_lure()
