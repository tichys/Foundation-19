//Simple borg hand.
//Limited use.
/obj/item/gripper
	name = "magnetic gripper"
	desc = "A simple grasping tool specialized in construction and engineering work."
	icon = 'icons/obj/device.dmi'
	icon_state = "gripper"

	item_flags = ITEM_FLAG_NO_BLUDGEON

	//Has a list of items that it can hold.
	var/list/can_hold = list(
		/obj/item/cell,
		/obj/item/firealarm_electronics,
		/obj/item/airalarm_electronics,
		/obj/item/airlock_electronics,
		/obj/item/tracker_electronics,
		/obj/item/power_control_module,
		/obj/item/stock_parts,
		/obj/item/frame,
		/obj/item/camera_assembly,
		/obj/item/tank,
		/obj/item/stock_parts/circuitboard,
		/obj/item/stock_parts/smes_coil,
		/obj/item/stock_parts/computer,
		/obj/item/fuel_assembly,
		/obj/item/stack/material/deuterium,
		/obj/item/stack/material/tritium,
		/obj/item/stack/tile
		)

	var/obj/item/wrapped = null // Item currently being held.

// VEEEEERY limited version for mining borgs. Basically only for swapping cells and upgrading the drills.
/obj/item/gripper/miner
	name = "drill maintenance gripper"
	desc = "A simple grasping tool for the maintenance of heavy drilling machines."

	icon_state = "gripper-mining"

	can_hold = list(
	/obj/item/cell,
	/obj/item/stock_parts,
	/obj/item/stock_parts/circuitboard/miningdrill
	)

/obj/item/gripper/clerical
	name = "clerical gripper"
	desc = "A simple grasping tool for clerical work."

	can_hold = list(
		/obj/item/material/clipboard,
		/obj/item/paper,
		/obj/item/paper_bundle,
		/obj/item/card/id,
		/obj/item/book,
		/obj/item/newspaper,
		/obj/item/smallDelivery
		)

/obj/item/gripper/chemistry
	name = "chemistry gripper"
	desc = "A simple grasping tool for chemical work."

	can_hold = list(
		/obj/item/reagent_containers/glass,
		/obj/item/reagent_containers/pill,
		/obj/item/reagent_containers/ivbag,
		/obj/item/stack/material/phoron,
		/obj/item/storage/pill_bottle,
		)

/obj/item/gripper/research //A general usage gripper, used for toxins/robotics/xenobio/etc
	name = "scientific gripper"
	icon_state = "gripper-sci"
	desc = "A simple grasping tool suited to assist in a wide array of research applications."

	can_hold = list(
		/obj/item/cell,
		/obj/item/stock_parts,
		/obj/item/device/mmi,
		/obj/item/robot_parts,
		/obj/item/borg/upgrade,
		/obj/item/device/flash,
		/obj/item/organ/internal/brain,
		/obj/item/organ/internal/posibrain,
		/obj/item/stack/cable_coil,
		/obj/item/stock_parts/circuitboard,
		/obj/item/slime_extract,
		/obj/item/reagent_containers/glass,
		/obj/item/reagent_containers/food/snacks/monkeycube,
		/obj/item/stock_parts/computer,
		/obj/item/device/transfer_valve,
		/obj/item/device/assembly/signaller,
		/obj/item/device/assembly/timer,
		/obj/item/device/assembly/igniter,
		/obj/item/device/assembly/infra,
		/obj/item/tank
		)

/obj/item/gripper/cultivator
	name = "cultivator gripper"
	icon_state = "gripper"
	desc = "A simple grasping tool used to perform tasks in the xenobiology division, such as handling plant samples and disks."
	can_hold = list(
		/obj/item/reagent_containers/glass,
		/obj/item/seeds,
		/obj/item/slime_extract,
		/obj/item/disk/botany
	)

/obj/item/gripper/service //Used to handle food, drinks, and seeds.
	name = "service gripper"
	icon_state = "gripper"
	desc = "A simple grasping tool used to perform tasks in the service sector, such as handling food, drinks, and seeds."
	can_hold = list(
		/obj/item/reagent_containers/glass,
		/obj/item/reagent_containers/food,
		/obj/item/seeds,
		/obj/item/glass_extra
	)

/obj/item/gripper/organ //Used to handle organs.
	name = "organ gripper"
	icon_state = "gripper"
	desc = "A simple grasping tool for holding and manipulating organic and mechanical organs, both internal and external."

	can_hold = list(
		/obj/item/organ,
		/obj/item/robot_parts,
		/obj/item/reagent_containers/ivbag
	)

/obj/item/gripper/forensics// Used to handle forensics equipment.
	name = "forensics gripper"
	icon_state = "gripper"
	desc = "A simple grasping tool for holding forensics evidence and paper."

	can_hold = list(
		/obj/item/sample,
		/obj/item/evidencebag,
		/obj/item/forensics,
		/obj/item/photo,
		/obj/item/paper,
		/obj/item/paper_bundle
	)

/obj/item/gripper/no_use //Used when you want to hold and put items in other things, but not able to 'use' the item

/obj/item/gripper/no_use/attack_self(mob/user as mob)
	return

/obj/item/gripper/no_use/loader //This is used to disallow building with metal.
	name = "sheet loader"
	desc = "A specialized loading device, designed to pick up and insert sheets of materials inside machines."
	icon_state = "gripper-sheet"

	can_hold = list(
		/obj/item/stack/material
		)

/obj/item/gripper/examine(mob/user)
	. = ..()
	if(wrapped)
		to_chat(user, "It is holding \a [wrapped].")

/obj/item/gripper/attack_self(mob/user as mob)
	if(wrapped)
		return wrapped.attack_self(user)
	return ..()

/obj/item/gripper/verb/drop_gripped_item()

	set name = "Drop Gripped Item"
	set desc = "Release an item from your magnetic gripper."
	set category = "Silicon Commands"
	if(!wrapped)
		// Ensure fumbled items are accessible.
		for(var/obj/item/thing in src.contents)
			thing.dropInto(loc)
		return

	if(wrapped.loc != src)
		wrapped = null
		return

	to_chat(src.loc, SPAN_WARNING("You drop \the [wrapped]."))
	wrapped.dropInto(loc)
	wrapped = null
	//on_update_icon()

/obj/item/gripper/attack(mob/living/carbon/M as mob, mob/living/carbon/user as mob)
	// Don't fall through and smack people with gripper, instead just no-op
	return 0

/obj/item/gripper/resolve_attackby(atom/target, mob/living/user, params)

	// Ensure fumbled items are accessible.
	if(!wrapped)
		for(var/obj/item/thing in src.contents)
			wrapped = thing
			break

	if(wrapped) //Already have an item.
		//Temporary put wrapped into user so target's attackby() checks pass.
		wrapped.forceMove(user)

		//The force of the wrapped obj gets set to zero during the attack() and afterattack().
		var/force_holder = wrapped.force
		wrapped.force = 0.0

		//Pass the attack on to the target. This might delete/relocate wrapped.
		var/resolved = wrapped.resolve_attackby(target,user,params)

		//If resolve_attackby forces waiting before taking wrapped, we need to let it finish before doing the rest.
		addtimer(CALLBACK(src, PROC_REF(finish_using), target, user, params, force_holder, resolved), 0)

	else if(istype(target,/obj/item)) //Check that we're not pocketing a mob.
		var/obj/item/I = target

		//Check if the item is blacklisted.
		var/grab = 0
		for(var/typepath in can_hold)
			if(istype(I,typepath))
				grab = 1
				break

		//We can grab the item, finally. (prevent grabbing if the target's loc is in a robot frame)
		if(grab && !istype(target.loc,/obj/item/robot_module))
			if(I == user.s_active)
				var/obj/item/storage/storage = I
				storage.close(user) //Closes the ui.
			if(istype(I.loc, /obj/item/storage))
				var/obj/item/storage/storage = I.loc
				if(!storage.remove_from_storage(I, src))
					return
			else
				I.forceMove(src)
			to_chat(user, SPAN_NOTICE("You collect \the [I]."))
			wrapped = I
			return
		else
			to_chat(user, SPAN_DANGER("Your gripper cannot hold \the [target]."))

	else if(istype(target,/obj/machinery/apc))
		var/obj/machinery/apc/A = target
		if(A.components_are_accessible(/obj/item/stock_parts/power/battery))
			var/obj/item/stock_parts/power/battery/bat = A.get_component_of_type(/obj/item/stock_parts/power/battery)
			var/obj/item/cell/cell = bat.extract_cell(user)
			if(cell)
				wrapped = cell
				cell.forceMove(src)

	else if(istype(target,/mob/living/silicon/robot))
		var/mob/living/silicon/robot/A = target
		if(A.opened)
			if(A.cell)
				wrapped = A.cell
				A.cell.add_fingerprint(user)
				A.cell.update_icon()
				A.update_icon()
				A.cell.forceMove(src)
				A.cell = null
				user.visible_message(SPAN_DANGER("[user] removes the power cell from [A]!"), "You remove the power cell.")
				A.power_down()

/obj/item/gripper/proc/finish_using(atom/target, mob/living/user, params, force_holder, resolved)

	if(QDELETED(wrapped))
		if (wrapped)
			wrapped.forceMove(null)
		wrapped = null
		return

	if(!resolved && wrapped && target)
		wrapped.afterattack(target, user, 1, params)

	if(wrapped)
		wrapped.force = force_holder

	//If wrapped was neither deleted nor put into target, put it back into the gripper.
	if(wrapped && user && !QDELETED(wrapped) && wrapped.loc == user)
		wrapped.forceMove(src)
	else
		wrapped = null

//TODO: Matter decompiler.
/obj/item/matter_decompiler

	name = "matter decompiler"
	desc = "Eating trash, bits of glass, or other debris will replenish your stores."
	icon = 'icons/obj/device.dmi'
	icon_state = "decompiler"

	//Metal, glass, wood, plastic.
	var/datum/matter_synth/metal = null
	var/datum/matter_synth/glass = null
	var/datum/matter_synth/wood = null
	var/datum/matter_synth/plastic = null

/obj/item/matter_decompiler/attack(mob/living/carbon/M as mob, mob/living/carbon/user as mob)
	return

/obj/item/matter_decompiler/afterattack(atom/target as mob|obj|turf|area, mob/living/user as mob|obj, proximity, params)

	if(!proximity) return //Not adjacent.

	//We only want to deal with using this on turfs. Specific items aren't important.
	var/turf/T = get_turf(target)
	if(!istype(T))
		return

	//Used to give the right message.
	var/grabbed_something = 0

	for(var/mob/M in T)
		if(istype(M,/mob/living/simple_animal/friendly/lizard) || istype(M,/mob/living/simple_animal/friendly/mouse))
			src.loc.visible_message(SPAN_DANGER("[src.loc] sucks [M] into its decompiler. There's a horrible crunching noise."),SPAN_DANGER("It's a bit of a struggle, but you manage to suck [M] into your decompiler. It makes a series of visceral crunching noises."))
			new/obj/effect/decal/cleanable/blood/splatter(get_turf(src))
			qdel(M)
			if(wood)
				wood.add_charge(2000)
			if(plastic)
				plastic.add_charge(2000)
			return

		else if(istype(M,/mob/living/silicon/robot/drone) && !M.client)

			var/mob/living/silicon/robot/D = src.loc

			if(!istype(D))
				return

			to_chat(D, SPAN_DANGER("You begin decompiling [M]."))

			if(!do_after(D, 6 SECONDS, M, bonus_percentage = 25))
				return

			if(!M || !D) return

			to_chat(D, SPAN_DANGER("You carefully and thoroughly decompile [M], storing as much of its resources as you can within yourself."))
			qdel(M)
			new/obj/effect/decal/cleanable/blood/oil(get_turf(src))

			if(metal)
				metal.add_charge(15000)
			if(glass)
				glass.add_charge(15000)
			if(wood)
				wood.add_charge(2000)
			if(plastic)
				plastic.add_charge(1000)
			return
		else
			continue

	for(var/obj/W in T)
		//Different classes of items give different commodities.
		if(istype(W,/obj/item/trash/cigbutt))
			if(plastic)
				plastic.add_charge(500)
		else if(istype(W,/obj/effect/spider/spiderling))
			if(wood)
				wood.add_charge(2000)
			if(plastic)
				plastic.add_charge(2000)
		else if(istype(W,/obj/item/light))
			var/obj/item/light/L = W
			if(L.status >= 2)
				if(metal)
					metal.add_charge(250)
				if(glass)
					glass.add_charge(250)
			else
				continue
		else if(istype(W,/obj/item/remains/robot))
			if(metal)
				metal.add_charge(2000)
			if(plastic)
				plastic.add_charge(2000)
			if(glass)
				glass.add_charge(1000)
		else if(istype(W,/obj/item/trash))
			if(metal)
				metal.add_charge(1000)
			if(plastic)
				plastic.add_charge(3000)
		else if(istype(W,/obj/effect/decal/cleanable/blood/gibs/robot))
			if(metal)
				metal.add_charge(2000)
			if(glass)
				glass.add_charge(2000)
		else if(istype(W,/obj/item/ammo_casing))
			if(metal)
				metal.add_charge(1000)
		else if(istype(W,/obj/item/material/shard/shrapnel))
			if(metal)
				metal.add_charge(1000)
		else if(istype(W,/obj/item/stack/material/rods))
			var/obj/item/stack/material/rods/R = W
			var/amt = R.get_amount()
			if(amt > 3)
				to_chat(user, SPAN_NOTICE("The amount of rods is too high to fit into your decompiler."))
				continue
			if(metal)
				metal.add_charge(500*amt)
		else if(istype(W,/obj/item/material/shard))
			if(glass)
				glass.add_charge(1000)
		else if(istype(W,/obj/item/reagent_containers/food/snacks/grown))
			if(wood)
				wood.add_charge(4000)
		else if(istype(W,/obj/item/pipe))
			// This allows drones and engiborgs to clear pipe assemblies from floors.
		else
			continue

		qdel(W)
		grabbed_something = 1

	if(grabbed_something)
		to_chat(user, SPAN_NOTICE("You deploy your decompiler and clear out the contents of \the [T]."))
	else
		to_chat(user, SPAN_DANGER("Nothing on \the [T] is useful to you."))
	return

//PRETTIER TOOL LIST.
/mob/living/silicon/robot/drone/installed_modules()

	if(!module)
		module = new /obj/item/robot_module/drone(src)

	var/window = {"
	<b>Activated Modules</b><br>
	Module 1: [module_state_1 ? "<a href=byond://?src=\ref[src];mod=\ref[module_state_1]>[module_state_1]<a>" : "No Module"]<br>
	Module 2: [module_state_2 ? "<a href=byond://?src=\ref[src];mod=\ref[module_state_2]>[module_state_2]<a>" : "No Module"]<br>
	Module 3: [module_state_3 ? "<a href=byond://?src=\ref[src];mod=\ref[module_state_3]>[module_state_3]<a>" : "No Module"]<br>
	<br><b>Available Modules</b><br>"}
	for (var/O in module.equipment)
		if (!O)
			window += "<br><b>Depleted Resource</b>"
		else
			window += "<br>[O]: [activated(O) ? "<b>Activated</b>" : "<a href='byond://?src=\ref[src];act=\ref[O]'>Activate</a>"]"
	if (emagged)
		if (!module.emag)
			window += "<br><b>Depleted Resource</b>"
		else
			window += "<br>[module.emag]: [activated(module.emag) ? "<b>Activated</b>" : "<a href='byond://?src=\ref[src];act=\ref[module.emag]'>Activate</a>"]"
	window = strip_improper("<head><title>Drone modules</title></head><tt>[JOINTEXT(window)]</tt>")
	show_browser(src, window, "window=robotmod")

/obj/item/matter_decompiler/swarm
	name = "matter assimilator"
	desc = "Used to eat some forms of simple machinery; and large, wall-shaped blocks of metal with energetic fields."
	var/field_cooldown = 1 MINUTE
	var/last_field = 0

/obj/item/matter_decompiler/swarm/afterattack(atom/target, mob/living/user, proximity, params)
	if(!proximity)
		return
	var/turf/T = get_turf(target)
	if(!istype(T))
		return
	var/grabbed_something = FALSE
	for(var/mob/M in T)
		if(istype(M, /mob/living/simple_animal))
			visible_message(SPAN_DANGER("[src.loc] sucks [M] into its decompiler. There's a horrible crunching noise."), SPAN_DANGER("It's a bit of a struggle, but you manage to suck [M] into your decompiler. It makes a series of visceral crunching noises."))
			new /obj/effect/decal/cleanable/blood/splatter(get_turf(src))
			qdel(M)
			if(wood)
				wood.add_charge(2000)
			if(plastic)
				plastic.add_charge(2000)
			return
		else if(istype(M, /mob/living/silicon/robot/drone) && !M.client)
			var/mob/living/silicon/robot/D = src.loc
			if(!istype(D))
				return
			to_chat(D, SPAN_DANGER("You begin decompiling [M]."))
			if(!do_after(D, 5 SECONDS))
				to_chat(D, SPAN_DANGER("You need to remain still while decompiling such a large object."))
				return
			if(!M || !D)
				return
			to_chat(D, SPAN_DANGER("You carefully and thoroughly decompile [M], storing as much of its resources as you can within yourself."))
			qdel(M)
			new /obj/effect/decal/cleanable/blood/oil(get_turf(src))
			if(metal)
				metal.add_charge(15000)
			if(glass)
				glass.add_charge(15000)
			if(wood)
				wood.add_charge(2000)
			if(plastic)
				plastic.add_charge(1000)
			return
	for(var/obj/W in T)
		if(istype(W, /obj/structure/girder))
			if(metal)
				metal.add_charge(500)
		else if(istype(W, /obj/machinery/power/emitter))
			if(metal)
				metal.add_charge(3000)
			if(plastic)
				plastic.add_charge(1000)
		else if(istype(W, /obj/machinery/space_heater))
			if(metal)
				metal.add_charge(1500)
			if(plastic)
				plastic.add_charge(750)
		else if(istype(W, /obj/structure/closet))
			var/obj/structure/closet/C = W
			if(!C.opened)
				continue
			if(metal)
				metal.add_charge(1000)
		else
			continue
		qdel(W)
		grabbed_something = TRUE

	if(istype(T, /turf/simulated/wall) && (last_field + field_cooldown <= world.time))
		if(!(locate(/obj/effect/temporary_effect/pulse/disintegrate)))
			last_field = world.time
			to_chat(user, SPAN_NOTICE("You deploy an energetic field through \the [T], beginning its deconstruction."))
			to_chat(user, SPAN_WARNING("You should stand back."))
			new /obj/effect/temporary_effect/pulse/disintegrate(T)
		else
			to_chat(user, SPAN_NOTICE("There is already a disintegration field affecting \the [T]."))

	if(grabbed_something)
		to_chat(user, SPAN_NOTICE("You deploy your decompiler and clear out the contents of \the [T]."))
	else
		to_chat(user, SPAN_DANGER("Nothing on \the [T] is useful to you."))
	return

/obj/item/gun/energy/xray/swarm
	name = "spectral projector"
	desc = "A high-power laser gun capable of expelling concentrated gamma blasts, which are able to penetrate matter easier than standard xray beams, resulting in an effective anti-everything energy weapon."
	icon = 'icons/obj/guns/xray.dmi'
	icon_state = "xray"
	item_state = "xray"
	origin_tech = list(TECH_COMBAT = 5, TECH_MATERIAL = 3, TECH_MAGNET = 2)
	projectile_type = /obj/item/projectile/beam/stun/shock
	charge_cost = 175
	self_recharge = TRUE
	use_external_power = TRUE
	firemodes = list(
		list(mode_name = "kill", projectile_type = /obj/item/projectile/beam/xray/midlaser, charge_cost = 300),
		list(mode_name = "deter", projectile_type = /obj/item/projectile/beam/stun/shock, charge_cost = 175)
	)

/obj/effect/forcefield/swarm
	name = "Null-Field"
	desc = "A pocket of strange energy."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shield-old"
	invisibility = 0

/obj/effect/temporary_effect/pulse
	name = "pulse effect"
	icon = 'icons/mob/swarmbot.dmi'
	icon_state = "disintegrate_pulse"
	light_color = "#00B4D9"
	var/pulses_remaining = 5
	var/pulse_delay = 2 SECONDS
	var/next_pulse = 0

/obj/effect/temporary_effect/pulse/Initialize()
	. = ..()
	next_pulse = world.time + pulse_delay
	START_PROCESSING(SSobj, src)

/obj/effect/temporary_effect/pulse/Process()
	if(world.time < next_pulse)
		return
	next_pulse = world.time + pulse_delay
	pulses_remaining--
	on_pulse()
	if(pulses_remaining <= 0 && !QDELETED(src))
		qdel(src)

/obj/effect/temporary_effect/pulse/proc/on_pulse()
	return

/obj/effect/temporary_effect/pulse/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/effect/temporary_effect/pulse/disintegrate
	name = "molecular debonding field"
	desc = "This is something you do not want to near."
	icon = 'icons/mob/swarmbot.dmi'
	icon_state = "disintegrate_pulse"
	light_max_bright = 0.8
	light_inner_range = 1
	light_outer_range = 4
	light_color = "#00B4D9"
	pulses_remaining = 5
	pulse_delay = 2 SECONDS

/obj/effect/temporary_effect/pulse/disintegrate/emp_act(severity)
	visible_message(SPAN_WARNING("\The [src] flickers, before dispersing energetically."))
	qdel(src)

/obj/effect/temporary_effect/pulse/disintegrate/on_pulse()
	var/turf/T = get_turf(src)
	if(istype(T, /turf/simulated/wall))
		T.damage_health(rand(20, 50), BRUTE)
	else
		qdel(src)

/obj/effect/temporary_effect/pulse/disintegrate/Destroy()
	if(istype(get_turf(src), /turf/simulated/wall))
		explosion(get_turf(src), -1, 1, 2, 5)
	return ..()

/obj/structure/cult/pylon/swarm
	name = "Swarm Construct"
	desc = "A small pod."
	icon = 'icons/mob/swarmbot.dmi'
	icon_state = "pod"
	light_color = "#00B2B2"
	light_max_bright = 0.5
	light_inner_range = 1
	light_outer_range = 5
	health_max = 80
	health_min_damage = 4
	var/list/active_beams = list()

/obj/structure/cult/pylon/swarm/Initialize()
	. = ..()
	active_beams = list()

/obj/structure/cult/pylon/swarm/CanPass(atom/movable/mover, turf/target)
	if(istype(mover, /mob/living))
		var/mob/living/L = mover
		if(L.faction == "swarmer")
			return TRUE
	else if(istype(mover, /obj/item/projectile))
		var/obj/item/projectile/P = mover
		if(istype(P.firer) && P.firer.faction == "swarmer")
			return TRUE
	return ..()

/obj/structure/cult/pylon/swarm/Destroy()
	STOP_PROCESSING(SSobj, src)
	if(active_beams)
		for(var/datum/beam/B in active_beams)
			QDEL_NULL(B)
	active_beams = null
	return ..()

/obj/structure/cult/pylon/swarm/zp_well
	name = "Zero Point Well"
	desc = "Infinite cosmic power, itty bitty usability."
	icon_state = "trap"

/obj/structure/cult/pylon/swarm/zp_well/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/cult/pylon/swarm/zp_well/Process()
	if(QDELETED(src))
		return
	for(var/datum/beam/B in active_beams.Copy())
		if(QDELETED(B))
			active_beams -= B
	for(var/mob/living/silicon/robot/drone/swarm/S in view(3, src))
		var/has_beam = FALSE
		for(var/datum/beam/B in active_beams)
			if(B.target == S)
				has_beam = TRUE
				break
		if(!has_beam)
			var/datum/beam/B = Beam(S, time = 3 SECONDS, maxdistance = 3, beam_type = /obj/effect/ebeam)
			if(istype(B))
				active_beams |= B
		if(S.cell)
			S.cell.give(rand(30, 120))

/obj/structure/cult/pylon/swarm/defender
	name = "Zero Point Wall"
	desc = "Infinite cosmic power, itty bitty passability."
	icon_state = "barricade"