GLOBAL_LIST_EMPTY(scp3008_entrances)

/area/scp3008_ikea
	name = "SCP-3008 Interior"
	requires_power = FALSE
	has_gravity = TRUE
	dynamic_lighting = TRUE
	area_flags = AREA_FLAG_NO_MODIFY

/obj/structure/scp3008
	name = "SCP-3008 (The Infinite IKEA)"
	desc = "A weathered flatpack crate marked with an endless-aisle logo. The air around it smells faintly of particleboard and cheap meatballs."
	icon = 'icons/obj/crates_new.dmi'
	icon_state = "crate"
	density = TRUE
	anchored = TRUE

	var/datum/allocated_region/region
	var/turf/entry_turf
	var/list/occupants = list()
	var/list/staff = list()
	var/list/loot = list()
	var/obj/structure/scp3008_exit/exit_marker
	var/built = FALSE
	var/max_staff = 6

/obj/structure/scp3008/Initialize()
	. = ..()
	GLOB.scp3008_entrances += src
	SCP = new /datum/scp(src, "The Infinite IKEA", SCP_EUCLID, "3008")

/obj/structure/scp3008/Destroy()
	GLOB.scp3008_entrances -= src
	eject_occupants()
	QDEL_LIST(staff)
	QDEL_LIST(loot)
	QDEL_NULL(exit_marker)
	if(region)
		qdel(region)
		region = null
	QDEL_NULL(SCP)
	return ..()

/obj/structure/scp3008/attack_hand(mob/living/carbon/human/user)
	if(!ishuman(user) || user.stat == DEAD)
		return ..()
	if(alert(user, "Enter SCP-3008 - The Infinite IKEA? You may become lost inside.", "Enter IKEA", "Yes", "No") != "Yes")
		return
	enter_ikea(user)

/obj/structure/scp3008/proc/build_interior()
	if(built)
		return TRUE
	region = GLOB.region_allocator.allocate(23, 23, "SCP-3008 IKEA interior")
	if(!region)
		return FALSE
	if(!region.generate_rooms(/turf/simulated/floor/wood, /turf/simulated/wall/wood, /area/scp3008_ikea, 5))
		qdel(region)
		region = null
		return FALSE
	LAZYADD(GLOB.allocated_pocket_regions, region)
	entry_turf = find_open_turf()
	if(!entry_turf)
		qdel(region)
		region = null
		return FALSE
	exit_marker = new /obj/structure/scp3008_exit(entry_turf)
	exit_marker.entrance = src
	spawn_staff()
	spawn_loot()
	built = TRUE
	return TRUE

/obj/structure/scp3008/proc/find_open_turf()
	var/turf/center = region.get_center()
	if(center && istype(center, /turf/simulated/floor/wood))
		return center
	for(var/turf/T in region.region_turfs())
		if(istype(T, /turf/simulated/floor/wood) && !T.density)
			return T
	return null

/obj/structure/scp3008/proc/entry_destination()
	for(var/d in GLOB.alldirs)
		var/turf/N = get_step(entry_turf, d)
		if(N && istype(N, /turf/simulated/floor/wood) && !N.density)
			return N
	return entry_turf

/obj/structure/scp3008/proc/enter_ikea(mob/living/carbon/human/user)
	if(!build_interior())
		to_chat(user, SPAN_WARNING("The entrance to the infinite IKEA refuses to open right now."))
		return
	user.forceMove(entry_destination())
	if(!occupants.Find(user))
		occupants += user
	to_chat(user, SPAN_DANGER("You step through the entrance and into the infinite IKEA. The aisles stretch away in every direction."))
	to_chat(user, SPAN_WARNING("Somewhere far off, you hear the measured footsteps of the store's staff. They are not friendly."))
	hook_scp_exploration(user, "3008", 0, 0)
	hook_scp_interaction(user, "3008", "exploration")
	scp_award_research("3008", 5, "exploration")

/obj/structure/scp3008/proc/leave_ikea(mob/living/carbon/human/user)
	if(!user)
		return
	occupants -= user
	user.forceMove(get_turf(src))
	to_chat(user, SPAN_NOTICE("You squeeze back out of the entrance and into the facility. The IKEA releases you."))

/obj/structure/scp3008/proc/eject_occupants()
	for(var/mob/living/carbon/human/H in occupants.Copy())
		if(H && !QDELETED(H))
			H.forceMove(get_turf(src))
			to_chat(H, SPAN_NOTICE("You are forcibly ejected from the collapsing IKEA."))
	occupants.Cut()

/obj/structure/scp3008/proc/spawn_staff()
	var/list/floors = open_floors()
	if(!length(floors))
		return
	for(var/i in 1 to max_staff)
		var/turf/T = pick(floors)
		var/mob/living/scp/scp3008_staff/S
		if(i == 1)
			S = new /mob/living/scp/scp3008_staff/scp3008_manager(T)
		else if(prob(35))
			S = new /mob/living/scp/scp3008_staff/scp3008_security(T)
		else
			S = new /mob/living/scp/scp3008_staff(T)
		staff += S

/obj/structure/scp3008/proc/spawn_loot()
	var/list/floors = open_floors()
	if(!length(floors))
		return
	var/static/list/loot_types = list(
		/obj/item/reagent_containers/food/snacks/donut,
		/obj/item/reagent_containers/food/drinks/cans/waterbottle,
		/obj/item/stack/medical/bruise_pack,
		/obj/item/stack/medical/ointment,
		/obj/item/device/flashlight,
		/obj/item/crowbar,
		/obj/item/wrench,
		/obj/item/screwdriver,
		/obj/item/wirecutters,
	)
	for(var/i in 1 to 8)
		var/turf/T = pick(floors)
		var/loot_path = pick(loot_types)
		var/obj/item/I = new loot_path(T)
		loot += I

/obj/structure/scp3008/proc/open_floors()
	var/list/floors = list()
	if(!region)
		return floors
	for(var/turf/T in region.region_turfs())
		if(istype(T, /turf/simulated/floor/wood) && !T.density)
			floors += T
	return floors

/obj/structure/scp3008_exit
	name = "Emergency Exit"
	desc = "A lit exit sign mounted by a doorway back to the facility. It is the only way out that stays put."
	icon = 'icons/obj/structures.dmi'
	icon_state = "neon_sign"
	anchored = TRUE
	var/obj/structure/scp3008/entrance

/obj/structure/scp3008_exit/attack_hand(mob/living/carbon/human/user)
	if(!ishuman(user) || user.stat == DEAD || !entrance)
		return ..()
	if(get_dist(user, src) > 1)
		to_chat(user, SPAN_WARNING("You need to be standing next to the exit."))
		return
	entrance.leave_ikea(user)

/mob/living/scp/scp3008_staff
	name = "IKEA Staff"
	desc = "A gaunt figure in a yellow-and-blue uniform. It moves with the grim purpose of someone who has not been allowed to leave."
	icon = 'icons/SCP/IKEA.dmi'
	icon_state = "staff"
	real_name = "IKEA Staff"
	status_flags = 0
	dextrous = FALSE
	ai_enabled = TRUE
	ai_controller_type = /datum/ai_controller/scp3008_staff
	scp_designation = "3008"
	scp_class = SCP_EUCLID
	persistence_id = "scp3008_staff"
	containment_status = SCP_STATUS_BREACHED
	max_scp_health = 100
	var/melee_low = 10
	var/melee_high = 18

/mob/living/scp/scp3008_staff/Initialize()
	. = ..()
	if(!ai_home_turf)
		ai_home_turf = get_turf(src)

/mob/living/scp/scp3008_staff/Life()
	return ..()

/mob/living/scp/scp3008_staff/proc/acquire_target()
	var/mob/living/carbon/human/best
	var/best_dist = 8
	for(var/mob/living/carbon/human/H in view(7, src))
		if(H.stat == DEAD || H.SCP)
			continue
		var/d = get_dist(src, H)
		if(d < best_dist)
			best_dist = d
			best = H
	return best

/datum/ai_controller/scp3008_staff
	process_interval = 1
	idle_process_interval = 3
	var/next_scan = 0
	var/next_attack = 0
	var/next_wander = 0
	var/mob/living/carbon/human/target

/datum/ai_controller/scp3008_staff/setup_behavior()
	behavior = new /datum/bt_node/action/scp3008_think

/datum/bt_node/action/scp3008_think/tick(datum/ai_controller/controller)
	var/mob/living/scp/scp3008_staff/staff = controller.get_pawn()
	var/datum/ai_controller/scp3008_staff/AI = controller
	if(!istype(staff) || !istype(AI))
		return BT_FAILURE
	if(world.time >= AI.next_scan)
		AI.next_scan = world.time + 5
		AI.target = staff.acquire_target()
	var/mob/living/carbon/human/target = AI.target
	if(!target || QDELETED(target) || target.stat == DEAD || get_dist(staff, target) > 10)
		AI.target = null
		controller.clear_blackboard_key(AI_BB_TARGET)
		if(world.time >= AI.next_wander)
			AI.next_wander = world.time + 20
			var/turf/next = get_step(staff, pick(GLOB.cardinal))
			if(next)
				controller.move_to_turf(next)
		return BT_RUNNING
	controller.set_blackboard_key(AI_BB_TARGET, target)
	if(get_dist(staff, target) <= 1)
		if(world.time >= AI.next_attack)
			AI.next_attack = world.time + 10
			staff.face_atom(target)
			staff.strike(target)
		return BT_RUNNING
	if(controller.follow_path(target))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	var/turf/next = get_step_towards(staff, target)
	if(next)
		controller.move_to_turf(next)
	return BT_RUNNING

/mob/living/scp/scp3008_staff/proc/strike(mob/living/carbon/human/H)
	if(!H || H.stat == DEAD)
		return
	var/dmg = rand(melee_low, melee_high)
	H.apply_damage(dmg, BRUTE)
	H.visible_message(SPAN_DANGER("[src] lashes out at [H]!"), SPAN_DANGER("[src] lashes out at you!"))
	hook_scp_combat(H, "3008", dmg, 0)
	playsound(loc, 'sounds/weapons/slash.ogg', 40, TRUE)

/mob/living/scp/scp3008_staff/scp3008_security
	name = "IKEA Security"
	desc = "A broad-shouldered guard in a high-visibility vest. It carries itself like it has broken up a great many disputes."
	icon_state = "staff_heavy"
	persistence_id = "scp3008_security"
	max_scp_health = 150
	melee_low = 15
	melee_high = 25

/mob/living/scp/scp3008_staff/scp3008_manager
	name = "IKEA Manager"
	desc = "A towering figure with a name badge that reads only MANAGER. It regards you as an outstandingly overdue problem."
	icon_state = "staff_heavy"
	persistence_id = "scp3008_manager"
	max_scp_health = 200
	melee_low = 20
	melee_high = 32
