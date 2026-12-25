/obj/item/robot_module/drone
	name = "drone module"
	hide_on_manifest = 1
	no_slip = 1
	networks = list(
		NETWORK_ENGINEERING
	)
	languages = list(
		LANGUAGE_HUMAN_GERMAN = FALSE
	)
	equipment = list(
		/obj/item/weldingtool,
		/obj/item/screwdriver,
		/obj/item/wrench,
		/obj/item/crowbar,
		/obj/item/wirecutters,
		/obj/item/device/multitool,
		/obj/item/device/t_scanner,
		/obj/item/device/lightreplacer,
		/obj/item/gripper,
		/obj/item/soap,
		/obj/item/gripper/no_use/loader,
		/obj/item/extinguisher/mini,
		/obj/item/device/paint_sprayer,
		/obj/item/inducer/borg,
		/obj/item/device/plunger/robot,
		/obj/item/inflatable_dispenser/robot,
		/obj/item/reagent_containers/spray/cleaner/drone,
		/obj/item/borg/sight/hud/jani,
		/obj/item/tank/jetpack/carbondioxide,
		/obj/item/matter_decompiler,
		/obj/item/stack/material/cyborg/steel,
		/obj/item/stack/material/rods/cyborg,
		/obj/item/stack/tile/floor/cyborg,
		/obj/item/stack/material/cyborg/glass,
		/obj/item/stack/material/cyborg/glass/reinforced,
		/obj/item/stack/tile/wood/cyborg,
		/obj/item/stack/material/cyborg/wood,
		/obj/item/stack/cable_coil/cyborg,
		/obj/item/stack/material/cyborg/plastic
	)
	synths = list(
		/datum/matter_synth/metal =   25000,
		/datum/matter_synth/glass =   25000,
		/datum/matter_synth/wood =    2000,
		/datum/matter_synth/plastic = 1000,
		/datum/matter_synth/wire =    30
	)
	emag = /obj/item/gun/energy/plasmacutter
	skills = list(
		SKILL_ATMOS        = SKILL_EXPERIENCED,
		SKILL_ENGINES      = SKILL_EXPERIENCED,
		SKILL_CONSTRUCTION = SKILL_EXPERIENCED,
		SKILL_ELECTRICAL   = SKILL_EXPERIENCED
	)

/obj/item/robot_module/drone/finalize_equipment(mob/living/silicon/robot/R)
	. = ..()
	if(istype(R))
		R.internals = locate(/obj/item/tank/jetpack/carbondioxide) in equipment

/obj/item/robot_module/drone/finalize_emag()
	. = ..()
	emag.SetName("Plasma Cutter")

/obj/item/robot_module/drone/finalize_synths()
	. = ..()
	var/datum/matter_synth/metal/metal =     locate() in synths
	var/datum/matter_synth/glass/glass =     locate() in synths
	var/datum/matter_synth/wood/wood =       locate() in synths
	var/datum/matter_synth/plastic/plastic = locate() in synths
	var/datum/matter_synth/wire/wire =       locate() in synths

	var/obj/item/matter_decompiler/MD = locate() in equipment
	MD.metal = metal
	MD.glass = glass
	MD.wood = wood
	MD.plastic = plastic

	for(var/thing in list(
		 /obj/item/stack/material/cyborg/steel,
		 /obj/item/stack/material/rods/cyborg,
		 /obj/item/stack/tile/floor/cyborg,
		 /obj/item/stack/material/cyborg/glass/reinforced
		))
		var/obj/item/stack/stack = locate(thing) in equipment
		LAZYOR(stack.synths, metal)

	for(var/thing in list(
		 /obj/item/stack/material/cyborg/glass,
		 /obj/item/stack/material/cyborg/glass/reinforced
		))
		var/obj/item/stack/stack = locate(thing) in equipment
		LAZYOR(stack.synths, glass)

	for(var/thing in list(
		 /obj/item/stack/tile/wood/cyborg,
		 /obj/item/stack/material/cyborg/wood
		))
		var/obj/item/stack/stack = locate(thing) in equipment
		LAZYOR(stack.synths, wood)

	var/obj/item/stack/cable_coil/cyborg/C = locate() in equipment
	C.synths = list(wire)

	var/obj/item/stack/material/cyborg/plastic/P = locate() in equipment
	P.synths = list(plastic)

/obj/item/robot_module/drone/respawn_consumable(mob/living/silicon/robot/R, amount)
	..()
	var/obj/item/reagent_containers/spray/cleaner/drone/SC = locate() in equipment
	SC.reagents.add_reagent(/datum/reagent/hydroxylsan, 8 * amount)

/obj/item/robot_module/drone/construction
	name = "construction drone module"
	hide_on_manifest = 1

/obj/item/robot_module/drone/construction/Initialize()
	equipment += /obj/item/rcd/borg
	. = ..()

/obj/item/robot_module/drone/respawn_consumable(mob/living/silicon/robot/R, amount)
	var/obj/item/device/lightreplacer/LR = locate() in equipment
	LR.Charge(R, amount)
	..()

/obj/item/robot_module/robot/platform
	name = "platform module"
	display_name = "Support Platform"
	module_category = ROBOT_MODULE_TYPE_PLATFORM
	upgrade_locked = TRUE
	hide_on_manifest = TRUE
	sprites = list("Platform" = "tachi")
	var/pupil_color = "#00FFFF"
	var/base_color = "#FFFFFF"
	var/eye_color = "#F5DEB3"
	var/armor_color = "#68A2F2"
	var/user_icon = 'icons/mob/robots_platform.dmi'
	var/user_icon_state = "tachi"
	var/list/decals
	var/list/available_decals = list("Stripe" = "stripe", "Vertical Stripe" = "stripe_vertical")
	var/list/stored_atoms
	var/max_stored_atoms = 1
	var/list/can_store_types = list(/mob/living, /obj/item, /obj/structure, /obj/machinery)
	var/list/cannot_store_types = list(/obj/machinery/power/supermatter)
	equipment = list(
		/obj/item/device/flash,
		/obj/item/device/scanner/health,
		/obj/item/wrench,
		/obj/item/screwdriver,
		/obj/item/crowbar,
		/obj/item/weldingtool/mini,
		/obj/item/device/multitool,
		/obj/item/gripper,
		/obj/item/device/lightreplacer
	)

/obj/item/robot_module/robot/platform/Destroy()
	stored_atoms = null
	return ..()

/obj/item/robot_module/robot/platform/finalize_emag()
	return

/obj/item/robot_module/robot/platform/verb/set_eye_colour()
	set name = "Set Eye Colour"
	set desc = "Select an eye colour to use."
	set category = "Silicon Commands"
	set src in usr

	var/new_pupil_color = input(usr, "Select a pupil colour.", "Pupil Colour Selection") as color|null
	if(usr.incapacitated() || QDELETED(usr) || QDELETED(src) || loc != usr)
		return
	pupil_color = new_pupil_color || initial(pupil_color)
	usr.update_icon()

/obj/item/robot_module/robot/platform/explorer
	name = "recon platform module"
	display_name = "Recon"
	upgrade_locked = FALSE
	armor_color = "#528052"
	eye_color = "#7b7b46"
	decals = list(
		"stripe_vertical" = "#52b8b8",
		"stripe" = "#52b8b8"
	)
	channels = list("Science" = TRUE)
	equipment = list(
		/obj/item/device/flash,
		/obj/item/wrench,
		/obj/item/weldingtool,
		/obj/item/wirecutters,
		/obj/item/screwdriver,
		/obj/item/pickaxe/borgdrill,
		/obj/item/device/scanner/mining,
		/obj/item/device/scanner/health,
		/obj/item/stack/medical/bruise_pack
	)
	synths = list(/datum/matter_synth/medicine = 7500)

/obj/item/robot_module/robot/platform/explorer/finalize_synths()
	. = ..()
	var/datum/matter_synth/medicine/medicine = locate() in synths
	var/obj/item/stack/medical/bruise_pack/bandaid = locate() in equipment
	if(medicine && bandaid)
		bandaid.uses_charge = 1
		bandaid.charge_costs = list(1000)
		bandaid.synths = list(medicine)

/obj/item/robot_module/robot/platform/cargo
	name = "logistics platform module"
	display_name = "Logistics"
	upgrade_locked = FALSE
	armor_color = "#d5b222"
	eye_color = "#686846"
	decals = list(
		"stripe_vertical" = "#bfbfa1",
		"stripe" = "#bfbfa1"
	)
	channels = list("Supply" = TRUE)
	networks = list(NETWORK_MINE)
	max_stored_atoms = 3
	equipment = list(
		/obj/item/device/flash,
		/obj/item/stack/package_wrap/cyborg,
		/obj/item/pen/robopen,
		/obj/item/device/destTagger,
		/obj/item/stamp/denied
	)
	synths = list(/datum/matter_synth/package_wrap)

/obj/item/robot_module/robot/platform/cargo/finalize_synths()
	. = ..()
	var/datum/matter_synth/package_wrap/wrap = locate() in synths
	var/obj/item/stack/package_wrap/cyborg/wrap_item = locate() in equipment
	if(wrap && wrap_item)
		wrap_item.synths = list(wrap)

/obj/item/robot_module/drone/swarm
	name = "swarm drone module"
	display_name = "Swarm Drone"
	upgrade_locked = TRUE
	hide_on_manifest = TRUE
	sprites = list("Swarm" = "swarmer")
	equipment = list(
		/obj/item/matter_decompiler/swarm,
		/obj/item/device/flash,
		/obj/item/melee/baton/robot,
		/obj/item/gun/energy/taser/mounted/cyborg,
		/obj/item/gripper,
		/obj/item/stack/cable_coil/cyborg,
		/obj/item/stack/material/cyborg/steel,
		/obj/item/stack/material/cyborg/glass,
		/obj/item/stack/material/cyborg/wood,
		/obj/item/stack/material/cyborg/plastic
	)
	synths = list(
		/datum/matter_synth/metal = 25000,
		/datum/matter_synth/glass = 25000,
		/datum/matter_synth/wood = 2000,
		/datum/matter_synth/plastic = 1000,
		/datum/matter_synth/wire = 30
	)
	emag = /obj/item/gun/energy/plasmacutter

/obj/item/robot_module/drone/swarm/finalize_synths()
	var/datum/matter_synth/metal/metal = locate() in synths
	var/datum/matter_synth/glass/glass = locate() in synths
	var/datum/matter_synth/wood/wood = locate() in synths
	var/datum/matter_synth/plastic/plastic = locate() in synths
	var/datum/matter_synth/wire/wire = locate() in synths
	var/obj/item/matter_decompiler/swarm/MD = locate() in equipment
	if(MD)
		MD.metal = metal
		MD.glass = glass
		MD.wood = wood
		MD.plastic = plastic
	var/obj/item/stack/cable_coil/cyborg/C = locate() in equipment
	if(C)
		C.synths = list(wire)
	for(var/thing in list(/obj/item/stack/material/cyborg/steel, /obj/item/stack/material/cyborg/glass, /obj/item/stack/material/cyborg/wood, /obj/item/stack/material/cyborg/plastic))
		var/obj/item/stack/stack = locate(thing) in equipment
		if(!stack)
			continue
		switch(thing)
			if(/obj/item/stack/material/cyborg/steel)
				LAZYOR(stack.synths, metal)
			if(/obj/item/stack/material/cyborg/glass)
				LAZYOR(stack.synths, glass)
			if(/obj/item/stack/material/cyborg/wood)
				LAZYOR(stack.synths, wood)
			if(/obj/item/stack/material/cyborg/plastic)
				LAZYOR(stack.synths, plastic)

/obj/item/robot_module/drone/swarm/ranged
	name = "swarm gunner module"
	display_name = "Swarm Gunner"
	sprites = list("Swarm" = "swarmer_ranged")

/obj/item/robot_module/drone/swarm/ranged/Initialize()
	equipment += /obj/item/gun/energy/xray/swarm
	return ..()

/obj/item/robot_module/drone/swarm/melee
	name = "swarm impaler module"
	display_name = "Swarm Impaler"
	sprites = list("Swarm" = "swarmer_melee")

/obj/item/robot_module/drone/swarm/melee/Initialize()
	equipment += /obj/item/melee/energy/sword
	return ..()

/obj/item/robot_module/robot/lost
	name = "lost robot module"
	display_name = "Unregistered"
	module_category = ROBOT_MODULE_TYPE_FLYING
	upgrade_locked = TRUE
	hide_on_manifest = TRUE
	sprites = list("Drone" = "drone-lost")
	equipment = list(
		/obj/item/melee/baton/robot,
		/obj/item/borg/combat/shield,
		/obj/item/device/scanner/health,
		/obj/item/weldingtool,
		/obj/item/screwdriver,
		/obj/item/wrench,
		/obj/item/wirecutters,
		/obj/item/device/multitool,
		/obj/item/device/robotanalyzer,
		/obj/item/stack/cable_coil/cyborg
	)
	synths = list(/datum/matter_synth/wire)

/obj/item/robot_module/robot/lost/finalize_synths()
	var/datum/matter_synth/wire/wire = locate() in synths
	var/obj/item/stack/cable_coil/cyborg/C = locate() in equipment
	if(C)
		C.synths = list(wire)

/obj/item/robot_module/robot/lost/finalize_emag()
	return

/obj/item/robot_module/robot/gravekeeper
	name = "gravekeeper robot module"
	display_name = "Gravekeeper"
	upgrade_locked = TRUE
	hide_on_manifest = TRUE
	sprites = list("Gravekeeper" = "sleek-gravekeeper")
	equipment = list(
		/obj/item/melee/baton/robot,
		/obj/item/borg/combat/shield,
		/obj/item/weldingtool,
		/obj/item/screwdriver,
		/obj/item/wrench,
		/obj/item/material/minihoe,
		/obj/item/material/hatchet,
		/obj/item/device/scanner/plant,
		/obj/item/storage/plants,
		/obj/item/robot_harvester,
		/obj/item/gripper,
		/obj/item/stack/material/cyborg/wood
	)
	synths = list(/datum/matter_synth/wood = 25000)

/obj/item/robot_module/robot/gravekeeper/finalize_synths()
	var/datum/matter_synth/wood/wood = locate() in synths
	var/obj/item/stack/material/cyborg/wood/W = locate() in equipment
	if(W)
		W.synths = list(wood)

/obj/item/robot_module/robot/gravekeeper/finalize_emag()
	return