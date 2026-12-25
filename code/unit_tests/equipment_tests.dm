#define SUCCESS 1
#define FAILURE 0


/datum/unit_test/vision_glasses
	name = "EQUIPMENT: Vision Template"
	template = /datum/unit_test/vision_glasses
	var/mob/living/carbon/human/H = null
	var/expectation = SEE_INVISIBLE_NOLIGHTING
	var/glasses_type = null
	async = 1

/datum/unit_test/vision_glasses/start_test()
	spawn(0)
		var/list/test = create_test_mob_with_mind(null, /mob/living/carbon/human)
		if(isnull(test))
			fail("Check Runtimed in Mob creation")

		if(test["result"] == FAILURE)
			fail(test["msg"])
			async = 0
			return

		H = locate(test["mobref"])

		var/obj/item/clothing/glasses/G = new glasses_type()
		H.glasses = G

	return 1


/datum/unit_test/vision_glasses/check_result()

	if(isnull(H) || H.life_tick < 2)
		return 0

	if(isnull(H.glasses))
		fail("Mob doesn't have glasses on")

	H.handle_vision()	// Because Life has a client check that bypasses updating vision

	if(H.see_invisible == expectation)
		pass("Mob See invisible is [H.see_invisible]")
	else
		fail("Mob See invisible is [H.see_invisible] / expected [expectation]")

	return 1

/datum/unit_test/vision_glasses/NVG
	name = "EQUIPMENT: NVG see_invis"
	glasses_type = /obj/item/clothing/glasses/night

/datum/unit_test/vision_glasses/mesons
	name = "EQUIPMENT: Mesons see_invis"
	glasses_type = /obj/item/clothing/glasses/meson

/datum/unit_test/vision_glasses/plain
	name = "EQUIPMENT: Plain glasses. see_invis"
	glasses_type = /obj/item/clothing/glasses/prescription
	expectation = SEE_INVISIBLE_LIVING

// ============================================================================

/datum/unit_test/storage_capacity_test
	name = "EQUIPMENT: Storage items should be able to actually hold their initial contents"

/datum/unit_test/storage_capacity_test/start_test()
	var/bad_tests = 0

	// obj/item/storage/internal cannot be tested sadly, as they expect their host object to create them
	for(var/storage_type in subtypesof(/obj/item/storage) - typesof(/obj/item/storage/internal))
		var/obj/item/storage/S = new storage_type(null) //should be fine to put it in nullspace...
		var/bad_msg = "[ascii_red]--------------- [S.name] \[[S.type]\]"
		bad_tests += test_storage_capacity(S, bad_msg)

	if(bad_tests)
		fail("\[[bad_tests]\] Some storage item types were not able to hold their default initial contents.")
	else
		pass("All storage item types were able to hold their default initial contents.")

	return 1

/proc/test_storage_capacity(obj/item/storage/S, bad_msg)
	var/bad_tests = 0

	if(!isnull(S.storage_slots) && S.contents.len > S.storage_slots)
		log_unit_test("[bad_msg] Contains more items than it has slots for ([S.contents.len] / [S.storage_slots]). [ascii_reset]")
		bad_tests++

	var/total_storage_space = 0
	for(var/obj/item/I in S.contents)
		if(I.w_class > S.max_w_class)
			log_unit_test("[bad_msg] Contains an item \[[I.type]\] that is too big to be held ([I.w_class] / [S.max_w_class]). [ascii_reset]")
			bad_tests++
		if(istype(I, /obj/item/storage) && I.w_class >= S.w_class)
			log_unit_test("[bad_msg] Contains a storage item \[[I.type]\] the same size or larger than its container ([I.w_class] / [S.w_class]). [ascii_reset]")
			bad_tests++
		total_storage_space += I.get_storage_cost()

	if(total_storage_space > S.max_storage_space)
		log_unit_test("[bad_msg] Contains more items than it has storage space for ([total_storage_space] / [S.max_storage_space]). [ascii_reset]")
		bad_tests++

	return bad_tests

#undef SUCCESS
#undef FAILURE


/datum/unit_test/silicon_extras
	name = "EQUIPMENT: silicon extras and UAV assets"

/datum/unit_test/silicon_extras/start_test()
	TEST_ASSERT("tachi" in icon_states('icons/mob/robots_platform.dmi'), "Platform DMI is missing tachi state.")
	TEST_ASSERT("uav" in icon_states('icons/obj/uav.dmi'), "UAV DMI is missing uav state.")
	TEST_ASSERT("swarmer" in icon_states('icons/mob/swarmbot.dmi'), "Swarm DMI is missing swarmer state.")
	TEST_ASSERT("radial_pickup" in icon_states('icons/mob/radial.dmi'), "Radial DMI is missing radial_pickup state.")
	TEST_ASSERT("drone-lost" in icon_states('icons/mob/robots_flying.dmi'), "Flying robot DMI is missing drone-lost state.")
	TEST_ASSERT("sleek-gravekeeper" in icon_states('icons/mob/robots.dmi'), "Robot DMI is missing sleek-gravekeeper state.")
	TEST_ASSERT("swarm_replicate" in icon_states('icons/mob/screen_spells.dmi'), "Spell DMI is missing swarm_replicate state.")
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for silicon extras test.")
	var/mob/living/silicon/robot/ai_shell/shell = new /mob/living/silicon/robot/ai_shell(T)
	TEST_ASSERT(shell.shell && istype(shell.mmi, /obj/item/device/mmi/inert/ai_remote), "AI shell did not initialize its inert MMI.")
	TEST_ASSERT(shell in GLOB.available_ai_shells, "AI shell was not registered in available_ai_shells.")
	qdel(shell)
	var/mob/living/silicon/robot/platform/platform = new /mob/living/silicon/robot/platform(T)
	TEST_ASSERT(istype(platform.module, /obj/item/robot_module/robot/platform), "Platform did not load its default module.")
	TEST_ASSERT(istype(platform.idcard, /obj/item/card/id/platform), "Platform did not create its ID card.")
	var/mob/living/silicon/robot/drone/swarm/swarm = new /mob/living/silicon/robot/drone/swarm(T)
	TEST_ASSERT(istype(swarm.laws, /datum/ai_laws/swarm_drone), "Swarm drone did not initialize its lawset.")
	TEST_ASSERT(istype(swarm.module, /obj/item/robot_module/drone/swarm), "Swarm drone did not load its module.")
	for(var/spell_type in list(/datum/spell/aoe_turf/conjure/swarmer, /datum/spell/aoe_turf/conjure/forcewall/swarm, /datum/spell/aoe_turf/conjure/zeropointwell, /datum/spell/aoe_turf/conjure/zeropointbarricade, /datum/spell/aoe_turf/random_blink/swarm, /datum/spell/aoe_turf/conjure/swarmer/gunner, /datum/spell/aoe_turf/conjure/swarmer/melee))
		var/datum/spell/test_spell = new spell_type()
		TEST_ASSERT(test_spell, "Swarm spell [spell_type] failed to instantiate.")
		if(spell_type == /datum/spell/aoe_turf/conjure/swarmer)
			swarm.add_spell(test_spell)
		else
			qdel(test_spell)
	TEST_ASSERT(swarm.ability_master && length(swarm.ability_master.spell_objects) == 1, "Swarm spell was not added to the ability master.")
	qdel(swarm)
	var/list/pod_mob_result = create_test_mob_with_mind(T, /mob/living/carbon/human)
	var/mob/living/carbon/human/pod_user = locate(pod_mob_result["mobref"])
	var/obj/structure/ghost_pod/ghost_activated/swarm_drone/swarm_pod = new(T)
	swarm_pod.create_occupant(pod_user)
	var/mob/living/silicon/robot/drone/swarm/pod_drone = locate(/mob/living/silicon/robot/drone/swarm, T)
	TEST_ASSERT(pod_drone, "Swarm ghost pod did not create a drone.")
	TEST_ASSERT(pod_drone.ability_master && length(pod_drone.ability_master.spell_objects) > 1, "Swarm ghost pod did not grant abilities.")
	qdel(pod_drone)
	qdel(pod_user)
	var/mob/living/silicon/robot/gravekeeper/grave = new /mob/living/silicon/robot/gravekeeper(T)
	TEST_ASSERT(istype(grave.module, /obj/item/robot_module/robot/gravekeeper), "Gravekeeper did not load its module.")
	qdel(grave)
	var/mob/living/silicon/robot/flying/lost/lost = new /mob/living/silicon/robot/flying/lost(T)
	TEST_ASSERT(istype(lost.module, /obj/item/robot_module/robot/lost), "Lost drone did not load its module.")
	qdel(lost)
	var/obj/item/uav/loaded/uav = new /obj/item/uav/loaded(T)
	TEST_ASSERT(uav.cell, "UAV loaded variant did not initialize its cell.")
	var/obj/item/pen/pen = new /obj/item/pen(T)
	var/obj/item/robot_module/robot/platform/platform_module = platform.module
	TEST_ASSERT(platform.can_store_atom(pen, platform), "Platform should be able to store a small item.")
	platform.store_atom(pen, platform)
	TEST_ASSERT(length(platform_module.stored_atoms) == 1, "Platform should record stored cargo.")
	platform.drop_stored_atom(pen, platform)
	TEST_ASSERT(pen.loc == T, "Platform should eject stored cargo onto its turf.")
	qdel(pen)
	platform.use_power()
	qdel(platform)
	var/mob/living/silicon/robot/platform/recon_platform = new /mob/living/silicon/robot/platform(T)
	qdel(recon_platform.module)
	recon_platform.module = null
	new /obj/item/robot_module/robot/platform/explorer(recon_platform)
	TEST_ASSERT(istype(recon_platform.module, /obj/item/robot_module/robot/platform/explorer), "Platform recon module failed to initialize.")
	qdel(recon_platform)
	var/mob/living/silicon/robot/platform/cargo_platform = new /mob/living/silicon/robot/platform(T)
	qdel(cargo_platform.module)
	cargo_platform.module = null
	new /obj/item/robot_module/robot/platform/cargo(cargo_platform)
	TEST_ASSERT(istype(cargo_platform.module, /obj/item/robot_module/robot/platform/cargo), "Platform logistics module failed to initialize.")
	qdel(cargo_platform)
	var/obj/item/modular_computer/tablet/tablet = new /obj/item/modular_computer/tablet(T)
	tablet.paired_uavs = list(weakref(uav))
	var/datum/tgui_module/uav/uav_module = new /datum/tgui_module/uav(tablet)
	uav_module.set_current(uav)
	var/list/uav_data = uav_module.tgui_data(null)
	TEST_ASSERT(islist(uav_data) && length(uav_data["paired_uavs"]) == 1, "UAV TGUI module should expose paired UAVs.")
	TEST_ASSERT(uav.toggle_power() && uav.check_eye() == 0, "UAV should power up and provide a view.")
	TEST_ASSERT(uav.toggle_power() && uav.check_eye() < 0, "UAV should power down and clear its view.")
	qdel(uav_module)
	qdel(tablet)
	qdel(uav)
	var/mob/living/silicon/ai/test_ai = new /mob/living/silicon/ai(T, null, null, 1)
	TEST_ASSERT(test_ai.eyeobj, "AI did not initialize its primary eye.")
	var/datum/multicam_viewport/vp = test_ai.drop_new_multicam(TRUE)
	TEST_ASSERT(vp, "AI failed to create a multicam viewport.")
	TEST_ASSERT(test_ai.multicam_on, "Creating a multicam viewport did not activate multicam mode.")
	TEST_ASSERT(length(test_ai.multicam_viewports) == 1, "AI did not track its multicam viewport.")
	TEST_ASSERT(vp.x == T.x && vp.y == T.y && vp.z == T.z, "Multicam viewport did not capture the eye turf.")
	TEST_ASSERT(vp.width == 3 && vp.height == 3, "Multicam viewport did not use the default size.")
	var/list/mc_data = test_ai.tgui_data(null)
	TEST_ASSERT(islist(mc_data) && length(mc_data["viewports"]) == 1, "Multicam TGUI data missing its viewport.")
	TEST_ASSERT(istext(vp.image_b64) && length(vp.image_b64) > 0, "Multicam viewport did not render a snapshot.")
	TEST_ASSERT(test_ai.get_multicam_viewport("[vp.id]") == vp, "Multicam viewport lookup failed.")
	vp.resize(1)
	TEST_ASSERT(vp.width == 4 && vp.height == 4, "Multicam viewport resize did not grow.")
	for(var/i in 2 to test_ai.max_multicams)
		TEST_ASSERT(test_ai.drop_new_multicam(TRUE), "AI failed to create multicam viewport [i].")
	TEST_ASSERT(!test_ai.drop_new_multicam(TRUE), "AI exceeded the multicam viewport limit.")
	TEST_ASSERT(length(test_ai.multicam_viewports) == test_ai.max_multicams, "AI did not cap multicam viewports at max_multicams.")
	for(var/datum/multicam_viewport/extra in test_ai.multicam_viewports)
		qdel(extra)
	test_ai.multicam_viewports.Cut()
	test_ai.toggle_multicam()
	TEST_ASSERT(!test_ai.multicam_on, "AI multicam did not deactivate.")
	test_ai.toggle_multicam()
	TEST_ASSERT(test_ai.multicam_on, "AI multicam did not activate.")
	TEST_ASSERT(length(test_ai.multicam_viewports) == 1, "AI multicam did not recreate a default viewport.")
	test_ai.toggle_multicam()
	TEST_ASSERT(!test_ai.multicam_on, "AI multicam did not deactivate again.")
	var/list/shell_mob_result = create_test_mob_with_mind(T, /mob/living/carbon/human)
	var/mob/living/carbon/human/shell_pilot = locate(shell_mob_result["mobref"])
	shell_pilot.mind.transfer_to(test_ai)
	var/mob/living/silicon/robot/ai_shell/test_shell = new /mob/living/silicon/robot/ai_shell(T)
	test_shell.deploy_init(test_ai)
	TEST_ASSERT(test_shell.deployed && test_shell.mainframe == test_ai && test_shell.connected_ai == test_ai, "AI shell deploy_init did not connect to the AI.")
	test_ai.mind.transfer_to(test_shell)
	test_shell.undeploy("Unit test shell release.")
	TEST_ASSERT(!test_shell.deployed && !test_shell.mainframe && !test_shell.connected_ai, "AI shell undeploy did not clear control state.")
	TEST_ASSERT(test_ai.mind, "AI shell undeploy did not return the mind to the AI.")
	qdel(test_shell)
	qdel(shell_pilot)
	qdel(test_ai)
	pass("Silicon extras and UAV assets initialized correctly.")
	return 1
