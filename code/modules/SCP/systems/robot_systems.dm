// Clean-room cyborg upgrades, module rewriter, and docking station.

/obj/item/borg/upgrade/speed
	name = "cyborg speed upgrade"
	desc = "A booster unit that lets a cyborg move at high speed."
	icon_state = "cyborg_upgrade2"
	require_module = 1

/obj/item/borg/upgrade/speed/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	if(R.speed <= -4)
		to_chat(usr, SPAN_WARNING("Maximum speed bonus already installed."))
		return 0
	R.speed--
	return 1

/obj/item/borg/upgrade/efficiency
	name = "cyborg efficiency upgrade"
	desc = "A cooling system that increases the cyborg's available power reserve."
	icon_state = "cyborg_upgrade2"
	require_module = 1

/obj/item/borg/upgrade/efficiency/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	if(!R.cell)
		to_chat(usr, SPAN_WARNING("No power cell detected."))
		return 0
	R.cell.maxcharge += 5000
	R.cell.give(5000)
	to_chat(R, SPAN_NOTICE("Power reserve upgraded."))
	return 1

/obj/item/borg/upgrade/recharge_pack
	name = "cyborg recharge pack"
	desc = "A single-use reserve battery that recharges a cyborg's cell."
	icon_state = "cyborg_upgrade3"

/obj/item/borg/upgrade/recharge_pack/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	if(!R.cell)
		return 0
	R.cell.give(15000)
	to_chat(R, SPAN_NOTICE("Reserve battery discharged into the power cell."))
	return 1

/obj/item/borg/upgrade/repair_pack
	name = "cyborg repair pack"
	desc = "A single-use construction unit that repairs up to half of a cyborg's structure."
	icon_state = "cyborg_upgrade1"

/obj/item/borg/upgrade/repair_pack/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.health = min(R.maxHealth, R.health + 50)
	to_chat(R, SPAN_NOTICE("Structural damage repaired."))
	return 1

/obj/item/borg/upgrade/self_repair
	name = "cyborg self-repair upgrade"
	desc = "An arc welder attachment that repairs some cyborg structural damage."
	icon_state = "cyborg_upgrade1"
	require_module = 1

/obj/item/borg/upgrade/self_repair/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.health = min(R.maxHealth, R.health + 25)
	to_chat(R, SPAN_NOTICE("Self-repair systems online."))
	return 1

/obj/item/borg/upgrade/force_shield
	name = "cyborg force shield upgrade"
	desc = "A force field generator that reinforces a cyborg against physical harm."
	icon_state = "cyborg_upgrade3"
	require_module = 1

/obj/item/borg/upgrade/force_shield/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.maxHealth += 25
	R.health = min(R.maxHealth, R.health + 25)
	to_chat(R, SPAN_NOTICE("Force shield projector engaged."))
	return 1

/obj/item/borg/upgrade/heat_shield
	name = "cyborg heat shield upgrade"
	desc = "An air diffusion field that reinforces a cyborg against heat damage."
	icon_state = "cyborg_upgrade3"
	require_module = 1

/obj/item/borg/upgrade/heat_shield/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.maxHealth += 25
	R.health = min(R.maxHealth, R.health + 25)
	to_chat(R, SPAN_NOTICE("Heat shield field engaged."))
	return 1

/obj/item/borg/upgrade/recovery
	name = "cyborg recovery upgrade"
	desc = "Allows a cyborg to reboot its systems and recover from incapacitation."
	icon_state = "cyborg_upgrade1"

/obj/item/borg/upgrade/recovery/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.set_stat(CONSCIOUS)
	R.Weaken(0)
	R.Stun(0)
	R.sleeping = 0
	to_chat(R, SPAN_NOTICE("System reboot complete."))
	return 1

/obj/item/borg/upgrade/mag_boot
	name = "cyborg magnetic traction upgrade"
	desc = "Mag-tractors that keep a cyborg anchored to the floor."
	icon_state = "cyborg_upgrade3"
	require_module = 1

/obj/item/borg/upgrade/mag_boot/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.anchored = TRUE
	to_chat(R, SPAN_NOTICE("Magnetic traction engaged."))
	return 1

/obj/item/borg/upgrade/expansion
	name = "cyborg expansion upgrade"
	desc = "A module expansion that adds an extra utility tool to a cyborg module."
	icon_state = "cyborg_upgrade5"
	require_module = 1

/obj/item/borg/upgrade/expansion/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	if(!R.module)
		return 0
	R.module.equipment += new /obj/item/device/multitool(R.module)
	to_chat(R, SPAN_NOTICE("Module expansion installed: multipurpose tool added."))
	return 1

/obj/item/borg/upgrade/teleporter
	name = "cyborg teleporter upgrade"
	desc = "A personal teleportation device that grants access to the cyborg teleport command."
	icon_state = "cyborg_upgrade3"
	require_module = 1

/obj/item/borg/upgrade/teleporter/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	if(!R.module)
		return 0
	if(/mob/living/silicon/robot/proc/borg_teleport in R.verbs)
		to_chat(usr, SPAN_WARNING("A teleporter module is already installed."))
		return 0
	R.verbs |= /mob/living/silicon/robot/proc/borg_teleport
	to_chat(R, SPAN_NOTICE("Cyborg teleport module installed. Use the Cyborg Teleport command."))
	return 1

/obj/item/borg/upgrade/sensor_pack
	name = "cyborg sensor array upgrade"
	desc = "A sensing array that improves a cyborg's dark vision and onboard sensing."
	icon_state = "cyborg_upgrade2"
	require_module = 1

/obj/item/borg/upgrade/sensor_pack/action(mob/living/silicon/robot/R)
	if((. = ..()))
		return 0
	R.see_in_dark = max(R.see_in_dark, 8)
	to_chat(R, SPAN_NOTICE("Sensor array online."))
	return 1

/obj/item/borg/upgrade/sensor_pack/meson
	name = "cyborg optical meson upgrade"
	desc = "A sensing array that enables a cyborg to see more clearly in the dark."
	icon_state = "cyborg_upgrade2"

/obj/item/borg/upgrade/sensor_pack/sechud
	name = "cyborg Security HUD upgrade"
	desc = "A hardened sensor array that improves situational awareness."
	icon_state = "cyborg_upgrade2"

/obj/item/borg/upgrade/sensor_pack/prodoc
	name = "cyborg ProDoc scanner upgrade"
	desc = "An advanced sensor array for assessing organic life."
	icon_state = "cyborg_upgrade2"

/obj/item/borg/upgrade/sensor_pack/spectro
	name = "cyborg spectroscopic scanner upgrade"
	desc = "A sensor array for examining chemical composition."
	icon_state = "cyborg_upgrade2"

/obj/item/borg/upgrade/sensor_pack/pressure

	name = "cyborg pressure visualizer upgrade"
	desc = "A sensing array that enables a cyborg to see atmospheric pressures."
	icon_state = "cyborg_upgrade2"

/obj/item/borg/upgrade/sensor_pack/construction

	name = "cyborg construction visualizer upgrade"
	desc = "A database uplink and projector for displaying construction blueprints."
	icon_state = "cyborg_upgrade2"

/obj/machinery/robot_module_rewriter
	name = "cyborg module rewriter"
	desc = "A machine used to reconfigure cyborg modules."
	icon = 'icons/obj/computer.dmi'
	icon_state = "aiupload"
	anchored = TRUE
	density = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 100
	req_access = list(ACCESS_ROBOTICS)

/obj/machinery/robot_module_rewriter/attack_hand(mob/user)
	if(!ishuman(user))
		return TRUE
	var/mob/living/carbon/human/H = user
	if(!allowed(H))
		to_chat(H, SPAN_WARNING("Access denied."))
		return TRUE
	var/mob/living/silicon/robot/target
	for(var/mob/living/silicon/robot/R in range(1, src))
		if(!QDELETED(R))
			target = R
			break
	if(!target)
		to_chat(H, SPAN_WARNING("No cyborg detected adjacent to the rewriter."))
		return TRUE
	if(!SSrobots)
		to_chat(H, SPAN_WARNING("Robot module registry unavailable."))
		return TRUE
	var/list/available = SSrobots.get_available_modules(target.module_category, FALSE, FALSE)
	if(!length(available))
		to_chat(H, SPAN_WARNING("No modules available for this cyborg category."))
		return TRUE
	var/titles = list()
	for(var/title in available)
		titles += title
	var/choice = tgui_input_list(H, "Select a new module for [target]:", name, titles)
	if(!choice || !available[choice])
		return TRUE
	target.reset_module(TRUE)
	target.pick_module(choice)
	to_chat(H, SPAN_NOTICE("[target] has been reconfigured to the [choice] module."))
	return TRUE

/obj/machinery/recharge_station/robot_docking_station
	name = "cyborg docking station"
	desc = "A recharging station with an integrated upgrade dock that installs upgrades into docked cyborgs."
	var/list/obj/item/borg/upgrade/stored_upgrades = list()

/obj/machinery/recharge_station/robot_docking_station/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/borg/upgrade))
		if(length(stored_upgrades) >= 6)
			to_chat(user, SPAN_WARNING("The docking bay is full."))
			return TRUE
		W.forceMove(src)
		stored_upgrades += W
		to_chat(user, SPAN_NOTICE("You load [W.name] into the docking bay."))
		return TRUE
	return ..()

/obj/machinery/recharge_station/robot_docking_station/Process()
	. = ..()
	if(occupant && isrobot(occupant) && length(stored_upgrades))
		install_stored_upgrades(occupant)

/obj/machinery/recharge_station/robot_docking_station/proc/install_stored_upgrades(mob/living/silicon/robot/R)
	for(var/obj/item/borg/upgrade/U in stored_upgrades.Copy())
		if(QDELETED(U))
			stored_upgrades -= U
			continue
		if(U.locked)
			continue
		if(!R.module && U.require_module)
			continue
		if(U.action(R))
			stored_upgrades -= U
			qdel(U)
			to_chat(R, SPAN_NOTICE("[U.name] installed by the docking station."))

/mob/living/silicon/robot/proc/borg_teleport()
	set name = "Cyborg Teleport"
	set category = "Robot Commands"
	set desc = "Teleport to a functioning teleporter beacon."
	if(!client || !cell || cell.charge < 500)
		to_chat(src, SPAN_WARNING("Insufficient cell charge for teleport."))
		return
	var/list/choices = list()
	var/list/beacons = list()
	for(var/obj/machinery/tele_beacon/B in world)
		if(QDELETED(B) || !B.anchored || B.power_cut || (B.stat & (BROKEN | NOPOWER)))
			continue
		var/label = B.beacon_name ? B.beacon_name : B.name
		var/area/B_area = get_area(B)
		if(B_area)
			label = "[label] ([B_area.name])"
		var/suffix = 1
		var/base_label = label
		while(label in choices)
			suffix++
			label = "[base_label] #[suffix]"
		choices += label
		beacons[label] = B
	if(!length(choices))
		to_chat(src, SPAN_WARNING("No functioning teleporter beacons detected."))
		return
	var/choice = tgui_input_list(src, "Select a teleporter beacon:", "Cyborg Teleport", choices)
	if(!choice || !beacons[choice])
		return
	var/obj/machinery/tele_beacon/target = beacons[choice]
	if(QDELETED(target) || QDELETED(src) || !cell || cell.charge < 500)
		to_chat(src, SPAN_WARNING("Teleportation failed."))
		return
	cell.use(500)
	do_teleport(src, get_turf(target))
	to_chat(src, SPAN_NOTICE("You teleport to [target.beacon_name ? target.beacon_name : target.name]."))
