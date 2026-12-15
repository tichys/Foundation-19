// Nurses, they create webs and eggs.
// They're fragile but their attacks can cause horrifying consequences.


/mob/living/simple_animal/hostile/giant_spider/nurse
	desc = "Furry and beige, it makes you shudder to look at it. This one has brilliant green eyes."

	icon_state = "beige"
	icon_living = "beige"
	icon_dead = "beige_dead"

	maxHealth = 40
	health = 40

	movement_cooldown = 3	// A bit faster so that they can inject the eggs easier.

	poison_per_bite = 5
	poison_type = /datum/reagent/vecuronium_bromide

	natural_weapon = /obj/item/natural_weapon/bite/spider/nurse

	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_hostile/nurse

	var/fed = 0 // Counter for how many egg laying 'charges' the spider has.
	var/laying_eggs = FALSE	// Only allow one set of eggs to be laid at once.
	var/egg_inject_chance = 25 // One in four chance to get eggs.
	var/egg_type = /obj/effect/spider/eggcluster
	var/web_type = /obj/effect/spider/stickyweb/dark
	var/obj/effect/spider/spiderling/spiderling_target
	var/left_to_feed = 2 //number of spiderlings we can make giant

	var/mob/living/simple_animal/hostile/giant_spider/guard/paired_guard

/obj/item/natural_weapon/bite/spider/nurse
	force = 10

/mob/living/simple_animal/hostile/giant_spider/nurse/Initialize(mapload, atom/parent)
	. = ..()
	if (prob(20))
		fed = 1

/mob/living/simple_animal/hostile/giant_spider/nurse/inject_poison(mob/living/L, target_zone)
	..() // Inject the stoxin here.
	if(ishuman(L) && prob(egg_inject_chance))
		var/mob/living/carbon/human/H = L
		var/obj/item/organ/external/O = H.get_organ(target_zone)
		if(O)
			var/eggcount = 0
			for(var/obj/effect/spider/eggcluster/E in O.implants)
				eggcount++
			if(!eggcount)
				var/eggs = new egg_type(O, src)
				O.implants += eggs
				to_chat(H, SPAN_CLASS("critical","\The [src] injects something into your [O.name]!")) // Oh god its laying eggs in me!

// Webs target in a web if able to.
/mob/living/simple_animal/hostile/giant_spider/nurse/attack_target(atom/A)
	set waitfor = FALSE
	if(isturf(A))
		if(fed)
			if(!laying_eggs)
				return lay_eggs(A)
		return web_tile(A)

	if(isliving(A))
		var/mob/living/L = A
		if(!L.stat)
			return ..()

	if(!istype(A, /atom/movable))
		return
	var/atom/movable/AM = A

	if(AM.anchored)
		return ..()

	if (istype(A, /obj/effect/spider/spiderling))
		if (left_to_feed)
			feed_spiderling(A)
			handle_attack_delay(A, melee_attack_delay)
		return

	return spin_cocoon(AM)

/mob/living/simple_animal/hostile/giant_spider/nurse/proc/spin_cocoon(atom/movable/AM)
	if(!istype(AM) || istype(AM, /obj/item))
		return FALSE // We can't cocoon walls sadly.

	if (AM in contents)
		return

	visible_message(SPAN_NOTICE("\The [src] begins to secrete a sticky substance around \the [AM].") )

	// Get our AI to stay still.
	set_AI_busy(TRUE)

	if(!do_after(src, 6 SECONDS, AM, bonus_percentage = 25))
		set_AI_busy(FALSE)
		return FALSE

	set_AI_busy(FALSE)

	if(!AM || !isturf(AM.loc) || !Adjacent(AM))
		return FALSE

	// Finally done with the checks.
	var/obj/effect/spider/cocoon/C = new(AM.loc)
	var/large_cocoon = FALSE
	for(var/mob/living/L in C.loc)
		if(istype(L, /mob/living/simple_animal/hostile/giant_spider)) // Cannibalism is bad.
			continue
		fed++
		visible_message(SPAN_WARNING("\The [src] sticks a proboscis into \the [L], and sucks a viscous substance out."))
		L.forceMove(C)
		large_cocoon = TRUE
		break

	// This part's pretty stupid.
	for(var/obj/O in C.loc)
		if(!O.anchored)
			O.forceMove(C)

	if(large_cocoon)
		C.icon_state = pick("cocoon_large1","cocoon_large2","cocoon_large3")

	ai_holder.target = null

	return TRUE

/mob/living/simple_animal/hostile/giant_spider/nurse/proc/feed_spiderling(obj/effect/spider/spiderling/S)
	visible_message(SPAN_WARNING("\The [src] secretes a strange green substance over \the [S], causing it to grow rapidly!."))
	S.amount_grown += 2
	spiderling_target = null
	left_to_feed--

/mob/living/simple_animal/hostile/giant_spider/nurse/handle_special()
	set waitfor = FALSE
	var/idle = FALSE
	if(ai_controller)
		idle = !ai_controller.paused && !ai_controller.get_blackboard_value(AI_BB_TARGET) && !ai_controller.get_blackboard_value(AI_BB_OBJECT_TARGET)
	else if(get_AI_stance() == STANCE_IDLE)
		idle = !is_AI_busy()
	if(idle && isturf(loc))
		if(fed)
			lay_eggs(loc)
		else
			web_tile(loc)

/mob/living/simple_animal/hostile/giant_spider/nurse/proc/web_tile(turf/T)
	if(!istype(T))
		return FALSE

	var/obj/effect/spider/stickyweb/W = locate() in T
	if(W)
		return FALSE // Already got webs here.

	visible_message(SPAN_NOTICE("\The [src] begins to secrete a sticky substance."))
	// Get our AI to stay still.
	set_AI_busy(TRUE)

	if(!do_after(src, 6 SECONDS, T, bonus_percentage = 25))
		set_AI_busy(FALSE)
		return FALSE

	W = locate() in T
	if(W)
		return FALSE // Spamclick protection.

	set_AI_busy(FALSE)
	new web_type(T)
	return TRUE


/mob/living/simple_animal/hostile/giant_spider/nurse/proc/lay_eggs(turf/T)
	if(!istype(T))
		return FALSE

	if(!fed)
		return FALSE

	var/obj/effect/spider/eggcluster/E = locate() in T
	if(E)
		return FALSE // Already got eggs here.

	visible_message(SPAN_NOTICE("\The [src] begins to lay a cluster of eggs."))
	// Get our AI to stay still.
	set_AI_busy(TRUE)
	// Stop players from spamming eggs.
	laying_eggs = TRUE

	if(!do_after(src, 6 SECONDS, T, bonus_percentage = 25))
		set_AI_busy(FALSE)
		return FALSE

	E = locate() in T
	if(E)
		return FALSE // Spamclick protection.

	set_AI_busy(FALSE)
	new egg_type(T)
	fed--
	laying_eggs = FALSE
	return TRUE

/mob/living/simple_animal/hostile/giant_spider/nurse/proc/divorce()
	if(paired_guard)
		if(paired_guard.paired_nurse)
			paired_guard.paired_nurse = null
	paired_guard = null

// Variant that 'blocks' light (by being a negative light source).
// This is done to make webbed rooms scary and allow for spiders on the other side of webs to see prey.
/obj/effect/spider/stickyweb/dark
	name = "dense web"
	desc = "It's sticky, and blocks a lot of light."

/obj/effect/spider/stickyweb/dark/Initialize()
	. = ..()
	set_light(-1, 0.5, 1, 1, l_color = "#ffffff")

// Object-targeting for the nurse controller. Mobs (including downed ones) are handled by the
// normal hostile sequence; this picks up un-anchored structures, spiderlings, and corpses to web/cocoon/feed.
/mob/living/simple_animal/hostile/giant_spider/nurse/proc/can_web_object(atom/A)
	if(istype(A.loc, /obj/effect/spider/cocoon))
		return FALSE
	if(istype(A, /mob/living))
		var/mob/living/L = A
		if(L.faction == faction)
			return FALSE
		return L.stat == DEAD
	if(istype(A, /obj/effect/spider/spiderling))
		return left_to_feed > 0
	if(istype(A, /obj/structure))
		var/obj/O = A
		return !O.anchored
	return FALSE

/datum/bt_node/action/nurse_acquire_object
	var/key = AI_BB_OBJECT_TARGET
	var/scan_range = 7

/datum/bt_node/action/nurse_acquire_object/tick(datum/ai_controller/controller)
	var/mob/living/pawn = controller.get_pawn()
	if(!istype(pawn, /mob/living/simple_animal/hostile/giant_spider/nurse))
		return BT_FAILURE
	var/mob/living/simple_animal/hostile/giant_spider/nurse/nurse = pawn
	var/atom/existing = controller.get_blackboard_value(key)
	if(existing && !QDELETED(existing) && get_dist(pawn, existing) <= scan_range && nurse.can_web_object(existing))
		return BT_SUCCESS
	var/atom/best
	var/best_dist = scan_range + 1
	for(var/atom/A in view(scan_range, pawn))
		if(A == pawn || !nurse.can_web_object(A))
			continue
		var/distance = get_dist(pawn, A)
		if(distance < best_dist)
			best_dist = distance
			best = A
	if(best)
		controller.set_blackboard_key(key, best)
		return BT_SUCCESS
	controller.clear_blackboard_key(key)
	return BT_FAILURE

/datum/bt_node/action/nurse_interact
	var/key = AI_BB_OBJECT_TARGET

/datum/bt_node/action/nurse_interact/tick(datum/ai_controller/controller)
	var/atom/target = controller.get_blackboard_value(key)
	if(!target || QDELETED(target))
		return BT_FAILURE
	var/mob/living/pawn = controller.get_pawn()
	if(!istype(pawn, /mob/living/simple_animal/hostile/giant_spider/nurse) || get_dist(pawn, target) > 1)
		return BT_FAILURE
	var/mob/living/simple_animal/hostile/giant_spider/nurse/nurse = pawn
	nurse.attack_target(target)
	return BT_SUCCESS
