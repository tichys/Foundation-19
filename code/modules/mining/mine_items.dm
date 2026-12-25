/**********************Miner Lockers**************************/

/obj/structure/closet/secure_closet/miner
	name = "miner's equipment"
	closet_appearance = /decl/closet_appearance/secure_closet/mining
	req_access = list(ACCESS_MINING)

/obj/structure/closet/secure_closet/miner/WillContain()
	return list(
		new /datum/atom_creator/weighted(list(
				/obj/item/storage/backpack/industrial,
				/obj/item/storage/backpack/satchel/eng
			)),
		/obj/item/device/radio/headset/headset_cargo,
		/obj/item/clothing/under/rank/miner,
		/obj/item/clothing/gloves/thick,
		/obj/item/clothing/shoes/black,
		/obj/item/device/scanner/gas,
		/obj/item/storage/ore,
		/obj/item/device/flashlight/lantern,
		/obj/item/shovel,
		/obj/item/pickaxe,
		/obj/item/clothing/glasses/meson
	)

/**********'pickaxes' but theyre drills actually***************/

/obj/item/pickaxe
	name = "mining drill"
	desc = "The most basic of mining drills, for short excavations and small mineral extractions."
	icon = 'icons/obj/tools.dmi'
	obj_flags = OBJ_FLAG_CONDUCTIBLE
	slot_flags = SLOT_BELT
	force = 15.0
	throwforce = 4.0
	icon_state = "drill"
	item_state = "jackhammer"
	w_class = ITEM_SIZE_HUGE
	matter = list(MATERIAL_STEEL = 3750)
	var/digspeed = 4 SECONDS //moving the delay to an item var so R&D can make improved picks. --NEO
	origin_tech = list(TECH_MATERIAL = 1, TECH_ENGINEERING = 1)
	attack_verb = list("hit", "pierced", "sliced", "attacked")
	var/drill_sound = 'sounds/weapons/Genhit.ogg'
	var/drill_verb = "drilling"

	var/excavation_amount = 200
	var/build_from_parts = FALSE
	var/hardware_color

/obj/item/pickaxe/Initialize()
	if(build_from_parts)
		icon_state = "pick_hardware"
		color = hardware_color
		add_overlay(overlay_image(icon, "pick_handle", flags=RESET_COLOR))
	. = ..()

/obj/item/pickaxe/hammer
	name = "sledgehammer"
	desc = "A mining hammer made of reinforced metal. You feel like smashing your boss in the face with this."
	icon = 'icons/obj/weapons/melee_physical.dmi'

/obj/item/pickaxe/drill
	name = "advanced mining drill" // Can dig sand as well!
	icon_state = "handdrill"
	item_state = "jackhammer"
	digspeed = 3 SECONDS
	origin_tech = list(TECH_MATERIAL = 2, TECH_POWER = 3, TECH_ENGINEERING = 2)
	desc = "Yours is the drill that will pierce through the rock walls."
	drill_verb = "drilling"

/obj/item/pickaxe/jackhammer
	name = "sonic jackhammer"
	icon_state = "jackhammer"
	item_state = "jackhammer"
	digspeed = 20 //faster than drill, but cannot dig
	origin_tech = list(TECH_MATERIAL = 3, TECH_POWER = 2, TECH_ENGINEERING = 2)
	desc = "Cracks rocks with sonic blasts, perfect for killing cave lizards."
	drill_verb = "hammering"

/obj/item/pickaxe/diamonddrill //When people ask about the badass leader of the mining tools, they are talking about ME!
	name = "diamond mining drill"
	icon_state = "diamonddrill"
	item_state = "jackhammer"
	digspeed = 0.5 SECONDS //Digs through walls, girders, and can dig up sand
	origin_tech = list(TECH_MATERIAL = 6, TECH_POWER = 4, TECH_ENGINEERING = 5)
	desc = "Yours is the drill that will pierce the heavens!"
	drill_verb = "drilling"

/obj/item/pickaxe/borgdrill
	name = "cyborg mining drill"
	icon_state = "diamonddrill"
	item_state = "jackhammer"
	digspeed = 1.5 SECONDS
	desc = ""
	drill_verb = "drilling"

//****************************actual pickaxes***********************
/obj/item/pickaxe/silver
	name = "silver pickaxe"
	desc = "This makes no metallurgic sense."
	icon_state = "pick_preview"
	item_state = "pickaxe"
	digspeed = 3 SECONDS
	origin_tech = list(TECH_MATERIAL = 3)
	drill_verb = "picking"
	sharp = TRUE
	build_from_parts = TRUE
	hardware_color = COLOR_SILVER

/obj/item/pickaxe/gold
	name = "golden pickaxe"
	desc = "This makes no metallurgic sense."
	icon_state = "pick_preview"
	item_state = "pickaxe"
	digspeed = 2 SECONDS
	origin_tech = list(TECH_MATERIAL = 4)
	drill_verb = "picking"
	sharp = TRUE
	build_from_parts = TRUE
	hardware_color = COLOR_GOLD

/obj/item/pickaxe/diamond
	name = "diamond pickaxe"
	desc = "A pickaxe with a diamond pick head."
	icon_state = "pick_preview"
	item_state = "pickaxe"
	digspeed = 1 SECOND
	origin_tech = list(TECH_MATERIAL = 6, TECH_ENGINEERING = 4)
	drill_verb = "picking"
	sharp = TRUE
	build_from_parts = TRUE
	hardware_color = COLOR_DIAMOND

/obj/item/pickaxe/makeshift
	name = "improvised pickaxe"
	desc = "Anything is a pickaxe if you try hard enough."
	icon_state = "pick_makeshift"
	item_state = null
	build_from_parts = FALSE
	digspeed = 8 SECONDS
	drill_verb = "chipping"
/*****************************Shovel********************************/

/obj/item/shovel
	name = "shovel"
	desc = "A large tool for digging and moving dirt."
	icon = 'icons/obj/tools.dmi'
	icon_state = "shovel"
	obj_flags = OBJ_FLAG_CONDUCTIBLE
	slot_flags = SLOT_BELT
	force = 8.0
	throwforce = 4.0
	item_state = "shovel"
	w_class = ITEM_SIZE_HUGE
	origin_tech = list(TECH_MATERIAL = 1, TECH_ENGINEERING = 1)
	matter = list(MATERIAL_STEEL = 50)
	attack_verb = list("bashed", "bludgeoned", "thrashed", "whacked")
	edge = TRUE

/obj/item/shovel/spade
	name = "spade"
	desc = "A small tool for digging and moving dirt."
	icon_state = "spade"
	item_state = "spade"
	force = 5.0
	throwforce = 7.0
	w_class = ITEM_SIZE_SMALL

/obj/item/shovel/makeshift
	name = "improvised shovel"
	desc = "A spoon is basically a tiny shovel."
	icon_state = "shovel_makeshift"
	item_state = null
	force = 3.0
	w_class = ITEM_SIZE_NORMAL

// Flags.
/obj/item/stack/flag
	name = "beacon"
	desc = "Some deployable high-visibilty beacons."
	singular_name = "beacon"
	icon_state = "folded"
	amount = 10
	max_amount = 10
	icon = 'icons/obj/marking_beacon.dmi'

	var/upright = 0
	var/fringe = null

/obj/item/stack/flag/red
	light_color = COLOR_RED

/obj/item/stack/flag/yellow
	light_color = COLOR_YELLOW

/obj/item/stack/flag/green
	light_color = COLOR_LIME

/obj/item/stack/flag/blue
	light_color = COLOR_BLUE

/obj/item/stack/flag/teal
	light_color = COLOR_TEAL

/obj/item/stack/flag/Initialize()
	. = ..()
	update_icon()

/obj/item/stack/flag/attackby(obj/item/W, mob/user)
	if(upright)
		attack_hand(user)
		return
	return ..()

/obj/item/stack/flag/attack_hand(mob/user)
	if(upright)
		knock_down()
		user.visible_message("\The [user] knocks down \the [singular_name].")
		return
	return ..()

/obj/item/stack/flag/attack_self(mob/user)
	var/turf/T = get_turf(src)

	if(isspaceturf(T) || istype(T, /turf/simulated/open))
		to_chat(user, SPAN_WARNING("There's no solid surface to plant \the [singular_name] on."))
		return

	for(var/obj/item/stack/flag/F in T)
		if(F.upright)
			to_chat(user, SPAN_WARNING("\The [F] is already planted here."))
			return

	if(use(1)) // Don't skip use() checks even if you only need one! Stacks with the amount of 0 are possible, e.g. on synthetics!
		var/obj/item/stack/flag/newflag = new src.type(T, 1)
		newflag.set_up()
		if(istype(T, /turf/simulated/floor/asteroid) || istype(T, /turf/simulated/floor/exoplanet))
			user.visible_message("\The [user] plants \the [newflag.singular_name] firmly in the ground.")
		else
			user.visible_message("\The [user] attaches \the [newflag.singular_name] firmly to the ground.")

/obj/item/stack/flag/proc/set_up()
	upright = 1
	anchored = TRUE
	update_icon()

/obj/item/stack/flag/on_update_icon()
	cut_overlays()
	if(upright)
		pixel_x = 0
		pixel_y = 0
		icon_state = "base"
		var/image/addon = image(icon = icon, icon_state = "glowbit")
		addon.color = light_color
		addon.layer = ABOVE_LIGHTING_LAYER
		addon.plane = EFFECTS_ABOVE_LIGHTING_PLANE
		add_overlay(addon)
		set_light(0.5, 0.5, 3)
	else
		pixel_x = rand(-randpixel, randpixel)
		pixel_y = rand(-randpixel, randpixel)
		icon_state = "folded"
		var/image/addon = image(icon = icon, icon_state = "basebit")
		addon.color = light_color
		add_overlay(addon)
		set_light(0)

/obj/item/stack/flag/proc/knock_down()
	upright = 0
	anchored = FALSE
	update_icon()


/obj/item/mining_scanner
	name = "deep scan device"
	desc = "A complex device used to locate ore deep underground."
	icon = 'icons/obj/device.dmi'
	icon_state = "ore"
	item_state = "electronic"
	origin_tech = list(TECH_MAGNET = 1, TECH_ENGINEERING = 1)
	matter = list(MATERIAL_STEEL = 150)
	w_class = ITEM_SIZE_SMALL
	var/scan_time = 2 SECONDS
	var/range = 2
	var/exact = FALSE

/obj/item/mining_scanner/attack_self(mob/user)
	to_chat(user, SPAN_NOTICE("You begin sweeping \the [src] about, scanning for metal deposits."))
	playsound(src, 'sounds/items/goggles_charge.ogg', 50, 1, -6)
	if(!do_after(user, scan_time))
		return
	ScanTurf(get_turf(user), user)

/obj/item/mining_scanner/proc/ScanTurf(atom/target, mob/user)
	var/list/metals = list(
		"surface minerals" = 0,
		"industrial metals" = 0,
		"precious metals" = 0,
		"precious gems" = 0,
		"nuclear fuel" = 0,
		"exotic matter" = 0,
		"anomalous matter" = 0
		)

	var/turf/Turf = get_turf(target)
	if(!Turf)
		return

	for(var/turf/simulated/mineral/T in range(range, Turf))
		if(!T.mineral)
			continue
		var/ore_type
		switch(T.mineral.name)
			if(MATERIAL_SAND, MATERIAL_GRAPHITE, MATERIAL_QUARTZ, MATERIAL_ROCK_SALT)
				ore_type = "surface minerals"
			if(MATERIAL_HEMATITE, MATERIAL_COPPER, MATERIAL_BAUXITE, MATERIAL_SPODUMENE, MATERIAL_PYRITE, MATERIAL_CINNABAR, MATERIAL_PHOSPHORITE, MATERIAL_POTASH)
				ore_type = "industrial metals"
			if(MATERIAL_GOLD, MATERIAL_SILVER, MATERIAL_RUTILE, MATERIAL_PLATINUM, MATERIAL_OSMIUM)
				ore_type = "precious metals"
			if(MATERIAL_DIAMOND)
				ore_type = "precious gems"
			if(MATERIAL_PITCHBLENDE)
				ore_type = "nuclear fuel"
			if(MATERIAL_PHORON, MATERIAL_HYDROGEN)
				ore_type = "exotic matter"
		if(ore_type)
			metals[ore_type] += T.mineral.ore_result_amount ? T.mineral.ore_result_amount : 1

	var/message = SPAN_NOTICE("The scanner beeps and displays a readout.")
	for(var/ore_type in metals)
		var/result = "no sign"
		if(!exact)
			switch(metals[ore_type])
				if(1 to 25)
					result = "trace amounts"
				if(26 to 75)
					result = "significant amounts"
				if(76 to INFINITY)
					result = "huge quantities"
		else
			result = "[metals[ore_type]]"
		message += "<br>[SPAN_NOTICE("- [result] of [ore_type].")]"
	to_chat(user, message)

/obj/item/mining_scanner/advanced
	name = "advanced ore detector"
	desc = "An advanced device used to locate ore deep underground."
	description_info = "This scanner has variable range; use the Set Scanner Range verb, or alt-click the device. Drills dig in 5x5."
	origin_tech = list(TECH_MAGNET = 4, TECH_ENGINEERING = 4)
	matter = list(MATERIAL_STEEL = 150)
	scan_time = 0.5 SECONDS
	exact = TRUE

/obj/item/mining_scanner/advanced/AltClick(mob/user)
	change_size()

/obj/item/mining_scanner/advanced/verb/change_size()
	set name = "Set Scanner Range"
	set category = "Object"
	var/custom_range = input(usr, "Scanner Range", "Pick a range to scan.") as null|anything in list(0,1,2,3,4,5,6,7)
	if(!isnull(custom_range))
		range = custom_range
		to_chat(usr, SPAN_NOTICE("Scanner will now look up to [range] tile(s) away."))


GLOBAL_LIST_EMPTY(total_extraction_beacons)

/obj/item/extraction_pack
	name = "Fulton extraction pack"
	desc = "A balloon that can be used to extract equipment or personnel to a Fulton Recovery Beacon. Anything not bolted down can be moved. Link the pack to a beacon by using the pack in hand."
	icon = 'icons/obj/fulton.dmi'
	icon_state = "extraction_pack"
	w_class = ITEM_SIZE_NORMAL
	var/obj/structure/extraction_point/beacon
	var/list/beacon_networks = list("station")
	var/uses_left = 3
	var/can_use_indoors = FALSE
	var/safe_for_living_creatures = TRUE

/obj/item/extraction_pack/examine(mob/user, distance, infix, suffix)
	. = ..()
	. += SPAN_NOTICE("It has [uses_left] use\s remaining.")

/obj/item/extraction_pack/attack_self(mob/user)
	var/list/possible_beacons = list()
	for(var/B in GLOB.total_extraction_beacons)
		var/obj/structure/extraction_point/EP = B
		if(EP.beacon_network in beacon_networks)
			possible_beacons += EP

	if(!possible_beacons.len)
		to_chat(user, SPAN_WARNING("There are no extraction beacons in existence!"))
		return

	var/obj/structure/extraction_point/A = input(user, "Select a beacon to connect to", "Balloon Extraction Pack", beacon) as null|anything in possible_beacons
	if(!A)
		return
	beacon = A
	to_chat(user, SPAN_NOTICE("You link the extraction pack to the beacon system."))

/obj/item/extraction_pack/afterattack(atom/movable/A, mob/living/carbon/human/user, flag, params)
	if(!beacon)
		to_chat(user, SPAN_WARNING("[src] is not linked to a beacon, and cannot be used."))
		return
	if(!can_use_indoors)
		var/turf/T = get_turf(A)
		if(T && !T.is_outside())
			to_chat(user, SPAN_WARNING("[src] can only be used on things that are outdoors!"))
			return
	if(!flag)
		return
	if(!istype(A))
		return
	if(!safe_for_living_creatures && check_for_living_mobs(A))
		to_chat(user, SPAN_WARNING("[src] is not safe for use with living creatures, they wouldn't survive the trip back!"))
		return
	if(!isturf(A.loc))
		return
	if(A.anchored)
		return
	to_chat(user, SPAN_NOTICE("You start attaching the pack to [A]..."))
	if(!do_after(user, 5 SECONDS, target = A))
		return
	to_chat(user, SPAN_NOTICE("You attach the pack to [A] and activate it."))
	uses_left--
	if(isliving(A))
		var/mob/living/M = A
		M.AdjustStunned(20)
		if(M.buckled)
			M.buckled.unbuckle_mob()
	else
		A.anchored = TRUE
		A.density = FALSE
	var/obj/effect/extraction_holder/holder_obj = new(A.loc)
	holder_obj.appearance = A.appearance
	A.forceMove(holder_obj)
	var/mutable_appearance/balloon2 = mutable_appearance('icons/obj/fulton_balloon.dmi', "fulton_expand")
	balloon2.pixel_y = 10
	balloon2.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	holder_obj.add_overlay(balloon2)
	sleep(4)
	var/mutable_appearance/balloon = mutable_appearance('icons/obj/fulton_balloon.dmi', "fulton_balloon")
	balloon.pixel_y = 10
	balloon.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	holder_obj.cut_overlay(balloon2)
	holder_obj.add_overlay(balloon)
	playsound(holder_obj, 'sounds/effects/weightdrop.ogg', 50, 1, -3)
	animate(holder_obj, pixel_z = 10, time = 20)
	sleep(20)
	animate(holder_obj, pixel_z = 15, time = 10)
	sleep(10)
	animate(holder_obj, pixel_z = 10, time = 10)
	sleep(10)
	animate(holder_obj, pixel_z = 15, time = 10)
	sleep(10)
	animate(holder_obj, pixel_z = 10, time = 10)
	sleep(10)
	playsound(holder_obj, 'sounds/effects/escape_pod_launch.ogg', 50, 1, -3)
	animate(holder_obj, pixel_z = 1000, time = 30)
	if(ishuman(A))
		var/mob/living/carbon/human/L = A
		L.AdjustStunned(20)
	sleep(30)
	var/list/flooring_near_beacon = list()
	if(beacon)
		for(var/turf/simulated/floor/floor in orange(1, beacon))
			flooring_near_beacon += floor
	var/turf/drop_turf = length(flooring_near_beacon) ? pick(flooring_near_beacon) : get_turf(beacon)
	if(!drop_turf)
		drop_turf = get_turf(holder_obj)
	holder_obj.forceMove(drop_turf)
	animate(holder_obj, pixel_z = 10, time = 50)
	sleep(50)
	animate(holder_obj, pixel_z = 15, time = 10)
	sleep(10)
	animate(holder_obj, pixel_z = 10, time = 10)
	sleep(10)
	var/mutable_appearance/balloon3 = mutable_appearance('icons/obj/fulton_balloon.dmi', "fulton_retract")
	balloon3.pixel_y = 10
	balloon3.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	holder_obj.cut_overlay(balloon)
	holder_obj.add_overlay(balloon3)
	sleep(4)
	holder_obj.cut_overlay(balloon3)
	A.anchored = FALSE
	A.density = initial(A.density)
	animate(holder_obj, pixel_z = 0, time = 5)
	sleep(5)
	A.forceMove(holder_obj.loc)
	qdel(holder_obj)
	if(uses_left <= 0)
		qdel(src)

/obj/item/fulton_core
	name = "extraction beacon signaller"
	desc = "Emits a signal which Fulton recovery devices can lock onto. Activate in hand to create a beacon."
	icon = 'icons/obj/stock_parts.dmi'
	icon_state = "subspace_amplifier"

/obj/item/fulton_core/attack_self(mob/user)
	var/turf/T = get_turf(user)
	var/outdoors = T && T.is_outside()
	if(!outdoors)
		to_chat(user, SPAN_WARNING("You cannot place a recovery beacon indoors."))
		return
	if(do_after(user, 1.5 SECONDS, target = user) && !QDELETED(src) && outdoors)
		new /obj/structure/extraction_point(get_turf(user))
		qdel(src)

/obj/structure/extraction_point
	name = "Fulton recovery beacon"
	desc = "A beacon for the Fulton recovery system. Activate a pack in your hand to link it to a beacon."
	icon = 'icons/obj/fulton.dmi'
	icon_state = "extraction_point"
	anchored = TRUE
	density = FALSE
	var/beacon_network = "station"

/obj/structure/extraction_point/Initialize()
	. = ..()
	name += " ([rand(100,999)])"
	GLOB.total_extraction_beacons += src

/obj/structure/extraction_point/Destroy()
	GLOB.total_extraction_beacons -= src
	return ..()

/obj/effect/extraction_holder
	name = "extraction holder"
	desc = "you shouldn't see this"

/obj/item/extraction_pack/proc/check_for_living_mobs(atom/A)
	if(isliving(A))
		var/mob/living/L = A
		if(L.stat != DEAD)
			return TRUE
	for(var/thing in A.GetAllContents())
		if(isliving(thing))
			var/mob/living/L = thing
			if(L.stat != DEAD)
				return TRUE
	return FALSE

/obj/effect/extraction_holder/singularity_pull()
	return


/**********************Mining Equipment Voucher**********************/

/obj/item/mining_voucher
	name = "mining voucher"
	desc = "A token to redeem a piece of equipment. Use it on a mining equipment vendor."
	icon = 'icons/obj/card.dmi'
	icon_state = "data_3"
	w_class = ITEM_SIZE_TINY

/**********************Mining Point Card**********************/

/obj/item/card/mining_point_card
	name = "mining point card"
	desc = "A small card preloaded with mining points. Swipe your ID card over it to transfer the points, then discard."
	icon = 'icons/obj/card.dmi'
	icon_state = "data_1"
	var/mine_points = 500
	var/survey_points = 0

/obj/item/card/mining_point_card/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/card/id))
		var/obj/item/card/id/C = I
		if(mine_points)
			C.mining_points += mine_points
			to_chat(user, SPAN_NOTICE("You transfer [mine_points] excavation points to \the [C]."))
			mine_points = 0
		else
			to_chat(user, SPAN_NOTICE("There are no excavation points left on \the [src]."))
		if(survey_points)
			C.survey_points += survey_points
			to_chat(user, SPAN_NOTICE("You transfer [survey_points] survey points to \the [C]."))
			survey_points = 0
		else
			to_chat(user, SPAN_NOTICE("There are no survey points left on \the [src]."))
	return ..()

/obj/item/card/mining_point_card/examine(mob/user, distance, infix, suffix)
	. = ..()
	. += "There are [mine_points] excavation points on the card."
	. += "There are [survey_points] survey points on the card."

/obj/item/card/mining_point_card/survey
	mine_points = 0
	survey_points = 50


/**********************Mining Equipment Vendor**************************/

/datum/data/mining_equipment
	var/equipment_name = "generic"
	var/equipment_path = null
	var/cost = 0

/datum/data/mining_equipment/New(name, path, cost)
	src.equipment_name = name
	src.equipment_path = path
	src.cost = cost

/obj/machinery/mineral/equipment_vendor
	name = "mining equipment vendor"
	desc = "An equipment vendor for miners, points collected at an ore processor can be spent here."
	icon = 'icons/obj/vending.dmi'
	icon_state = "adh-tool"
	density = TRUE
	anchored = TRUE
	var/icon_deny = "adh-tool-deny"
	var/icon_vend = "adh-tool-vend"
	var/obj/item/card/id/inserted_id
	var/point_label = "mining points"
	var/vendor_title = "Mining Equipment Vendor"
	var/vendor_window = "miningvendor"
	var/list/prize_list = list(
		new /datum/data/mining_equipment("Ore Satchel", /obj/item/storage/ore, 50),
		new /datum/data/mining_equipment("Mining Drill", /obj/item/pickaxe, 100),
		new /datum/data/mining_equipment("Advanced Mining Drill", /obj/item/pickaxe/drill, 300),
		new /datum/data/mining_equipment("Silver Pickaxe", /obj/item/pickaxe/silver, 600),
		new /datum/data/mining_equipment("Golden Pickaxe", /obj/item/pickaxe/gold, 900),
		new /datum/data/mining_equipment("Diamond Pickaxe", /obj/item/pickaxe/diamond, 1500),
		new /datum/data/mining_equipment("Shovel", /obj/item/shovel, 50),
		new /datum/data/mining_equipment("Gas Scanner", /obj/item/device/scanner/gas, 150),
		new /datum/data/mining_equipment("Lantern", /obj/item/device/flashlight/lantern, 100),
		new /datum/data/mining_equipment("Meson Glasses", /obj/item/clothing/glasses/meson, 200),
		new /datum/data/mining_equipment("Mining Jumpsuit", /obj/item/clothing/under/rank/miner, 100),
		new /datum/data/mining_equipment("Thick Gloves", /obj/item/clothing/gloves/thick, 100),
		new /datum/data/mining_equipment("Mining Void Suit", /obj/item/clothing/suit/space/void/mining, 800),
		new /datum/data/mining_equipment("Mining Void Helmet", /obj/item/clothing/head/helmet/space/void/mining, 400),
		new /datum/data/mining_equipment("Deep Scan Device", /obj/item/mining_scanner, 250),
		new /datum/data/mining_equipment("Advanced Ore Detector", /obj/item/mining_scanner/advanced, 800),
		new /datum/data/mining_equipment("Fulton Extraction Pack", /obj/item/extraction_pack, 120),
		new /datum/data/mining_equipment("Fulton Recovery Beacon", /obj/item/fulton_core, 500),
		new /datum/data/mining_equipment("Point Transfer Card", /obj/item/card/mining_point_card, 500),
		new /datum/data/mining_equipment("Nanopaste Tube", /obj/item/stack/nanopaste, 1000),
		new /datum/data/mining_equipment("Smoke Bomb", /obj/item/grenade/smokebomb, 100),
		new /datum/data/mining_equipment("Stimulant Injector", /obj/item/reagent_containers/hypospray/autoinjector/stimpack, 300),
		new /datum/data/mining_equipment("Anti-rad Injector", /obj/item/reagent_containers/hypospray/autoinjector/antirad, 300),
		new /datum/data/mining_equipment("Measuring Tape", /obj/item/device/measuring_tape, 125),
		new /datum/data/mining_equipment("Standard Tablet", /obj/item/modular_computer/tablet/preset/custom_loadout/standard, 500),
		new /datum/data/mining_equipment("Advanced Tablet", /obj/item/modular_computer/tablet/preset/custom_loadout/advanced, 1000),
		new /datum/data/mining_equipment("Industrial Hardsuit", /obj/item/rig/industrial, 5000),
		new /datum/data/mining_equipment("Hardsuit Drill", /obj/item/rig_module/device/drill, 2500),
		new /datum/data/mining_equipment("Hardsuit Ore Scanner", /obj/item/rig_module/device/orescanner, 500),
		new /datum/data/mining_equipment("Hardsuit Plasma Cutter", /obj/item/rig_module/mounted/plasmacutter, 800),
		new /datum/data/mining_equipment("Hardsuit Maneuvering Jets", /obj/item/rig_module/maneuvering_jets, 600),
		new /datum/data/mining_equipment("Hardsuit AI Storage", /obj/item/rig_module/ai_container, 1200),
		new /datum/data/mining_equipment("Hardsuit Meson Optics", /obj/item/rig_module/vision/meson, 400)
	)

/obj/machinery/mineral/equipment_vendor/proc/get_points(obj/item/card/id/id)
	return id.mining_points

/obj/machinery/mineral/equipment_vendor/proc/spend_points(obj/item/card/id/id, amount)
	id.mining_points -= amount

/obj/machinery/mineral/equipment_vendor/interface_interact(mob/user)
	interact(user)
	return TRUE

/obj/machinery/mineral/equipment_vendor/interact(mob/user)
	if(!user)
		return
	var/dat = "<div class='statusDisplay'>"
	if(istype(inserted_id))
		dat += "You have [get_points(inserted_id)] [point_label] collected. <A href='?src=\ref[src];choice=eject'>Eject ID.</A><br>"
	else
		dat += "No ID inserted. <A href='?src=\ref[src];choice=insert'>Insert ID.</A><br>"
	dat += "</div>"
	dat += "<br><b>Equipment point cost list:</b><BR><table border='0' width='100%'>"
	for(var/datum/data/mining_equipment/prize in prize_list)
		dat += "<tr><td>[prize.equipment_name]</td><td>[prize.cost]</td><td><A href='?src=\ref[src];purchase=\ref[prize]'>Purchase</A></td></tr>"
	dat += "</table>"
	var/datum/browser/popup = new(user, vendor_window, vendor_title, 400, 600, src)
	popup.set_content(dat)
	popup.open()
	add_fingerprint(user)

/obj/machinery/mineral/equipment_vendor/Topic(href, href_list)
	if((. = ..()))
		return
	usr.set_machine(src)
	add_fingerprint(usr)

	if(href_list["choice"])
		if(istype(inserted_id))
			if(href_list["choice"] == "eject")
				to_chat(usr, SPAN_NOTICE("You eject the ID from [src]'s card slot."))
				if(ishuman(usr) || isrobot(usr))
					usr.put_in_hands(inserted_id)
				else
					inserted_id.forceMove(get_turf(src))
				inserted_id = null
		else if(href_list["choice"] == "insert")
			var/obj/item/card/id/I = usr.get_active_hand()
			if(istype(I) && !inserted_id && usr.unEquip(I))
				I.forceMove(src)
				inserted_id = I
				to_chat(usr, SPAN_NOTICE("You insert the ID into [src]'s card slot."))
			else
				to_chat(usr, SPAN_WARNING("No valid ID."))
				flick(icon_deny, src)

	if(href_list["purchase"])
		if(istype(inserted_id))
			var/datum/data/mining_equipment/prize = locate(href_list["purchase"])
			if(!prize || !(prize in prize_list))
				to_chat(usr, SPAN_WARNING("Error: Invalid choice!"))
				flick(icon_deny, src)
				return TRUE
			if(prize.cost > get_points(inserted_id))
				to_chat(usr, SPAN_WARNING("Error: Insufficient points for [prize.equipment_name]!"))
				flick(icon_deny, src)
			else
				spend_points(inserted_id, prize.cost)
				to_chat(usr, SPAN_NOTICE("[src] clanks to life briefly before vending [prize.equipment_name]!"))
				new prize.equipment_path(drop_location())
				flick(icon_vend, src)
		else
			to_chat(usr, SPAN_WARNING("Error: Please insert a valid ID!"))
			flick(icon_deny, src)

	if(istype(usr))
		interact(usr)
	return TRUE

/obj/machinery/mineral/equipment_vendor/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/mining_voucher))
		RedeemVoucher(I, user)
		return TRUE
	if(istype(I, /obj/item/card/id))
		if(!inserted_id && user.unEquip(I))
			I.forceMove(src)
			inserted_id = I
			to_chat(user, SPAN_NOTICE("You insert the ID into [src]'s card slot."))
			interact(user)
		return TRUE
	return ..()

/obj/machinery/mineral/equipment_vendor/proc/RedeemVoucher(obj/item/mining_voucher/voucher, mob/redeemer)
	var/selection = input(redeemer, "Pick your equipment", "Mining Voucher Redemption") as null|anything in list("Mining Drill", "Advanced Mining Drill", "Silver Pickaxe", "Deep Scan Device", "Advanced Ore Detector", "Fulton Extraction Pack")
	if(!selection || !Adjacent(redeemer) || voucher.loc != redeemer)
		return
	switch(selection)
		if("Mining Drill")
			new /obj/item/pickaxe(drop_location())
		if("Advanced Mining Drill")
			new /obj/item/pickaxe/drill(drop_location())
		if("Silver Pickaxe")
			new /obj/item/pickaxe/silver(drop_location())
		if("Deep Scan Device")
			new /obj/item/mining_scanner(drop_location())
		if("Advanced Ore Detector")
			new /obj/item/mining_scanner/advanced(drop_location())
		if("Fulton Extraction Pack")
			new /obj/item/extraction_pack(drop_location())
	qdel(voucher)

/obj/machinery/mineral/equipment_vendor/proc/new_prize(name, path, cost)
	if(!cost)
		cost = 100
	if(!path)
		path = /obj/item/pickaxe
	if(!name)
		name = "Generic Entry"
	prize_list += new /datum/data/mining_equipment(name, path, cost)

/obj/machinery/mineral/equipment_vendor/Destroy()
	if(inserted_id)
		inserted_id.forceMove(get_turf(src))
		inserted_id = null
	return ..()


/obj/machinery/mineral/equipment_vendor/survey
	name = "exploration equipment vendor"
	desc = "An equipment vendor for explorers; points collected with a survey scanner can be spent here."
	point_label = "survey points"
	vendor_title = "Survey Equipment Vendor"
	vendor_window = "surveyvendor"
	prize_list = list(
		new /datum/data/mining_equipment("Marker Beacons", /obj/item/stack/flag/yellow, 10),
		new /datum/data/mining_equipment("Whiskey", /obj/item/reagent_containers/food/drinks/bottle/whiskey, 120),
		new /datum/data/mining_equipment("Deep Scan Device", /obj/item/mining_scanner, 100),
		new /datum/data/mining_equipment("Advanced Ore Detector", /obj/item/mining_scanner/advanced, 300),
		new /datum/data/mining_equipment("Fulton Recovery Beacon", /obj/item/fulton_core, 100),
		new /datum/data/mining_equipment("Fulton Extraction Pack", /obj/item/extraction_pack, 50),
		new /datum/data/mining_equipment("Survey Point Card", /obj/item/card/mining_point_card/survey, 50),
		new /datum/data/mining_equipment("Shovel", /obj/item/shovel, 20),
		new /datum/data/mining_equipment("Lantern", /obj/item/device/flashlight/lantern, 30),
		new /datum/data/mining_equipment("Gas Scanner", /obj/item/device/scanner/gas, 50),
		new /datum/data/mining_equipment("Meson Glasses", /obj/item/clothing/glasses/meson, 75),
		new /datum/data/mining_equipment("Standard Tablet", /obj/item/modular_computer/tablet/preset/custom_loadout/standard, 100),
		new /datum/data/mining_equipment("Advanced Tablet", /obj/item/modular_computer/tablet/preset/custom_loadout/advanced, 300),
		new /datum/data/mining_equipment("Stimulant Injector", /obj/item/reagent_containers/hypospray/autoinjector/stimpack, 30),
		new /datum/data/mining_equipment("Anti-rad Injector", /obj/item/reagent_containers/hypospray/autoinjector/antirad, 30),
		new /datum/data/mining_equipment("Measuring Tape", /obj/item/device/measuring_tape, 25)
	)

/obj/machinery/mineral/equipment_vendor/survey/get_points(obj/item/card/id/id)
	return id.survey_points

/obj/machinery/mineral/equipment_vendor/survey/spend_points(obj/item/card/id/id, amount)
	id.survey_points -= amount
