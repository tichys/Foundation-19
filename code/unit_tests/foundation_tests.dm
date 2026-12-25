/datum/unit_test/foundation
	name = "FOUNDATION template"
	template = /datum/unit_test/foundation
	async = 0

/datum/unit_test/foundation/step_shall_return_true_on_success
	name = "FOUNDATION: step() shall return true on success"

/datum/unit_test/foundation/step_shall_return_true_on_success/start_test()
	var/mob_step_result = TestStep(/mob)
	var/obj_step_result = TestStep(/obj)

	if(mob_step_result && obj_step_result)
		pass("step() returned true.")
	else
		fail("step() did not return true: Mob result: [mob_step_result] - Obj result: [obj_step_result].")

	return 1

/datum/unit_test/foundation/proc/TestStep(type_to_test)
	var/turf/start = get_safe_turf()
	var/atom/movable/T = new type_to_test(start)

	. = step(T, NORTH)
	. = . && start.x == T.x
	. = . && start.y + 1 == T.y
	. = . && start.z == T.z

/datum/unit_test/foundation/event_controller_lanes
	name = "FOUNDATION: event controller lanes are populated and unique"

/datum/unit_test/foundation/event_controller_lanes/start_test()
	var/datum/controller/subsystem/foundation_events/FE = SSfoundation_events
	TEST_ASSERT(FE, "Foundation events subsystem is missing.")
	TEST_ASSERT(length(FE.available_events) >= 18, "Expected at least 18 foundation events.")
	var/list/seen_ids = list()
	for(var/datum/foundation_event/E in FE.available_events)
		TEST_ASSERT(E.id, "Foundation event [E.type] has no id.")
		TEST_ASSERT(!(E.id in seen_ids), "Duplicate foundation event id [E.id].")
		seen_ids += E.id
		TEST_ASSERT(E.lane in FE.lane_timings, "Event [E.id] has invalid lane [E.lane].")
		TEST_ASSERT(E in FE.lane_events[E.lane], "Event [E.id] is missing from its lane list.")
	TEST_ASSERT(length(FE.lane_events[FOUNDATION_EVENT_LANE_MAJOR]) > 0, "Major lane is empty.")
	TEST_ASSERT(length(FE.lane_events[FOUNDATION_EVENT_LANE_MINOR]) > 0, "Minor lane is empty.")
	pass("Foundation event lanes are populated and unique.")
	return 1

/datum/unit_test/foundation/event_controller_policy_timings
	name = "FOUNDATION: storyteller policies adjust event lane timings"

/datum/unit_test/foundation/event_controller_policy_timings/start_test()
	var/datum/storyteller_policy/standard = new /datum/storyteller_policy
	var/datum/storyteller_policy/calm = new /datum/storyteller_policy/calm
	var/datum/storyteller_policy/chaotic = new /datum/storyteller_policy/chaotic
	var/list/standard_major = standard.get_lane_timing(FOUNDATION_EVENT_LANE_MAJOR)
	var/list/calm_major = calm.get_lane_timing(FOUNDATION_EVENT_LANE_MAJOR)
	var/list/chaotic_major = chaotic.get_lane_timing(FOUNDATION_EVENT_LANE_MAJOR)
	TEST_ASSERT(calm_major["start"] > standard_major["start"], "Calm major lane should start later than Standard.")
	TEST_ASSERT(chaotic_major["start"] < standard_major["start"], "Chaotic major lane should start earlier than Standard.")
	TEST_ASSERT(calm.get_lane_timing(FOUNDATION_EVENT_LANE_START)["start"] == 0, "Start lane should not have an automatic timer.")
	TEST_ASSERT_EQUAL(calm.breach_chance_multiplier, 0, "Calm policy should disable automatic breach rolls.")
	TEST_ASSERT_EQUAL(calm.containment_drain_multiplier, 0, "Calm policy should disable passive containment drain.")
	TEST_ASSERT(!calm.allow_automatic_containment_threats, "Calm policy should block containment-threat events.")
	TEST_ASSERT(standard.allow_automatic_containment_threats, "Standard policy should allow containment-threat events.")
	pass("Storyteller policy lane timings and containment rules differ as expected.")
	return 1

/datum/unit_test/foundation/event_controller_queue
	name = "FOUNDATION: event controller queue add and remove"

/datum/unit_test/foundation/event_controller_queue/start_test()
	var/datum/controller/subsystem/foundation_events/FE = SSfoundation_events
	var/datum/foundation_event/event = FE.find_event_by_id("interdepartmental_meeting")
	TEST_ASSERT(event, "Expected interdepartmental_meeting event to exist.")
	var/old_len = length(FE.queued_events)
	var/queue_id = FE.queue_event(event, world.time + 10 MINUTES)
	TEST_ASSERT(queue_id, "queue_event should return a queue id (got [queue_id], next=[FE.next_queue_id], len=[length(FE.queued_events)]).")
	TEST_ASSERT(length(FE.queued_events) == old_len + 1, "queue_event should add an entry.")
	TEST_ASSERT(FE.unschedule_event(queue_id), "unschedule_event should remove the queued event.")
	TEST_ASSERT(length(FE.queued_events) == old_len, "unschedule_event should restore queue length.")
	pass("Foundation event queue add/remove works.")
	return 1

/datum/unit_test/foundation/event_controller_fairness_and_legacy
	name = "FOUNDATION: storyteller fairness metrics and legacy event queue"

/datum/unit_test/foundation/event_controller_fairness_and_legacy/start_test()
	var/datum/controller/subsystem/foundation_events/FE = SSfoundation_events
	var/chance = FE.get_latejoin_antag_chance()
	TEST_ASSERT(isnum(chance) && chance >= 0 && chance <= 100, "Latejoin antag chance should be a percentage.")
	TEST_ASSERT(FE.get_autoantag_next_spawn(FALSE) > world.time, "Autoantag next spawn should be in the future.")
	var/list/metrics = FE.get_player_metrics()
	TEST_ASSERT(!isnull(metrics["security"]), "Player metrics should include security count.")
	var/datum/storyteller_policy/calm = new /datum/storyteller_policy/calm
	var/datum/storyteller_policy/chaotic = new /datum/storyteller_policy/chaotic
	TEST_ASSERT(calm.latejoin_antag_chance_base < chaotic.latejoin_antag_chance_base, "Chaotic policy should roll latejoin antags more often.")
	TEST_ASSERT(SSevent && SSevent.event_containers, "Legacy event subsystem is unavailable.")
	var/datum/event_container/EC = SSevent.event_containers[EVENT_LEVEL_MUNDANE]
	TEST_ASSERT(EC && length(EC.available_events), "Legacy mundane container has no events.")
	var/datum/event_meta/EM = EC.available_events[1]
	var/old_len = length(FE.queued_events)
	var/queue_id = FE.queue_legacy_event(EM, world.time + 10 MINUTES)
	TEST_ASSERT(queue_id, "queue_legacy_event should return a queue id.")
	TEST_ASSERT(length(FE.queued_events) == old_len + 1, "queue_legacy_event should add an entry.")
	TEST_ASSERT(FE.unschedule_event(queue_id), "unschedule_event should remove the legacy queue entry.")
	TEST_ASSERT(length(FE.queued_events) == old_len, "Legacy queue removal should restore queue length.")
	pass("Fairness metrics and legacy queue scheduling work.")
	return 1

/datum/unit_test/foundation/event_controller_spawn_lanes_and_customization
	name = "FOUNDATION: spawn/respawn lane content and event customization"

/datum/unit_test/foundation/event_controller_spawn_lanes_and_customization/start_test()
	var/datum/controller/subsystem/foundation_events/FE = SSfoundation_events
	TEST_ASSERT(length(FE.lane_events[FOUNDATION_EVENT_LANE_SPAWN]) > 0, "Spawn lane should contain an event.")
	TEST_ASSERT(length(FE.lane_events[FOUNDATION_EVENT_LANE_RESPAWN]) > 0, "Respawn lane should contain an event.")
	TEST_ASSERT(length(FE.lane_events[FOUNDATION_EVENT_LANE_START]) > 0, "Start lane should contain an event.")
	TEST_ASSERT(length(FE.lane_events[FOUNDATION_EVENT_LANE_SPECIAL]) > 0, "Special lane should contain an event.")
	TEST_ASSERT(SSintensity_director && length(SSintensity_director.get_tier_event_options()) > 0, "Intensity director should expose tier event options.")
	var/datum/storyteller_policy/calm = new /datum/storyteller_policy/calm
	var/datum/storyteller_policy/standard = new /datum/storyteller_policy
	var/datum/foundation_event/degradation = FE.find_event_by_id("containment_degradation")
	TEST_ASSERT(degradation && degradation.containment_threat, "Containment degradation should be flagged as a containment threat.")
	TEST_ASSERT(!FE.is_event_allowed_for_policy(degradation, calm), "Calm policy should block automatic containment degradation.")
	TEST_ASSERT(FE.is_event_allowed_for_policy(degradation, standard), "Standard policy should allow containment degradation.")
	var/datum/foundation_event/research_boost/boost = FE.find_event_by_id("research_boost")
	TEST_ASSERT(boost && boost.customizable, "Research boost should be customizable.")
	var/old_value = boost.boost_multiplier
	TEST_ASSERT(boost.set_custom_value("boost_multiplier", 4), "Customization should accept multiplier changes.")
	TEST_ASSERT(boost.boost_multiplier == 4, "Customization should update the event value.")
	boost.set_custom_value("boost_multiplier", old_value)
	var/datum/foundation_event/emergency_medical_resupply/medical = FE.find_event_by_id("emergency_medical_resupply")
	TEST_ASSERT(medical && medical.customizable, "Emergency medical resupply should be customizable.")
	TEST_ASSERT(medical.set_custom_value("cache_count", 5), "Customization should accept cache count changes.")
	TEST_ASSERT(medical.cache_count == 5, "Medical resupply cache count should update.")
	medical.set_custom_value("cache_count", 3)
	pass("Spawn/respawn lanes and event customization work.")
	return 1

/datum/unit_test/foundation/event_controller_polaris_batch
	name = "FOUNDATION: metric snapshot, ghost query, and Polaris event content"

/datum/unit_test/foundation/event_controller_polaris_batch/start_test()
	var/datum/controller/subsystem/foundation_events/FE = SSfoundation_events
	TEST_ASSERT(GLOB.round_metric, "Round metric datum is missing.")
	TEST_ASSERT(length(GLOB.round_metric.departments) > 0, "Metric should define departments.")
	var/datum/job/site_director = SSjobs.get_by_title("Site Director")
	TEST_ASSERT(site_director, "Expected Site Director job to exist.")
	var/list/depts = GLOB.round_metric.get_job_departments(site_director)
	TEST_ASSERT(METRIC_DEPT_COMMAND in depts, "Site Director should map to the Command department.")
	var/list/snapshot = FE.get_metric_snapshot()
	TEST_ASSERT(islist(snapshot) && islist(snapshot["departments"]), "Metric snapshot should contain department data.")
	TEST_ASSERT(isnum(snapshot["playerActivity"]), "Metric snapshot should contain player activity.")
	for(var/id in list("stowaway_pod", "rogue_drones", "carp_migration", "airlock_failure", "atmospheric_leak", "window_breach", "security_screening"))
		TEST_ASSERT(FE.find_event_by_id(id), "Expected Polaris event [id] to be registered.")
	var/datum/foundation_event/stowaway_pod/pod_event = FE.find_event_by_id("stowaway_pod")
	TEST_ASSERT(pod_event && pod_event.customizable, "Stowaway pod event should be customizable.")
	TEST_ASSERT(pod_event.set_custom_value("pod_count", 2), "Stowaway pod count should accept customization.")
	TEST_ASSERT(pod_event.pod_count == 2, "Stowaway pod count should update.")
	pod_event.set_custom_value("pod_count", 1)
	var/datum/ghost_query/stowaway/query = new()
	TEST_ASSERT(query.role_name == "Stowaway", "Ghost query stowaway subtype should exist.")
	pass("Metric snapshot, ghost query, and Polaris event content work.")
	return 1

/datum/unit_test/anomalous_and_containment
	name = "SCP: anomalous content, apparition, and containment upgrades"

/datum/unit_test/anomalous_and_containment/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for anomalous content test.")
	var/datum/hallucination/apparition/app = new()
	TEST_ASSERT(app, "Apparition hallucination type failed to instantiate.")
	qdel(app)
	for(var/item_type in list(
		/obj/item/anomalous/mirror,
		/obj/item/anomalous/pen,
		/obj/item/anomalous/coin,
		/obj/item/anomalous/map,
		/obj/item/anomalous/radio,
		/obj/item/anomalous/stone,
		/obj/item/anomalous/compass,
		/obj/item/anomalous/watch,
		/obj/item/anomalous/photo,
		/obj/item/anomalous/phone,
		/obj/item/anomalous/die,
		/obj/item/anomalous/eye,
		/obj/item/anomalous/music_box,
		/obj/item/anomalous/candle,
		/obj/item/anomalous/note,
		/obj/item/anomalous/helmet,
	))
		var/obj/item/anomalous/item = new item_type(T)
		TEST_ASSERT(item, "Anomalous item [item_type] failed to initialize.")
		qdel(item)
	TEST_ASSERT(spawn_anomalous_item(T), "spawn_anomalous_item failed.")
	for(var/obj/item/anomalous/spawned_item in T)
		qdel(spawned_item)
	TEST_ASSERT(spawn_anomalous_fauna(T, 4), "spawn_anomalous_fauna failed.")
	var/list/fauna = list()
	for(var/mob/living/simple_animal/basic/anomalous/F in T)
		fauna += F
	TEST_ASSERT(length(fauna) == 4, "spawn_anomalous_fauna did not create the requested fauna.")
	for(var/mob/living/simple_animal/basic/anomalous/F in fauna)
		qdel(F)
	var/mob/living/simple_animal/hostile/retaliate/scp1507/flamingo = new(T)
	TEST_ASSERT(flamingo.scp_containment_system, "SCP-1507 did not create its containment system.")
	var/list/options = flamingo.scp_containment_system.get_interact_options()
	var/found_flock = FALSE
	var/found_stand = FALSE
	for(var/list/entry in options)
		if(entry["id"] == "flock_call")
			found_flock = TRUE
		if(entry["id"] == "stand_still")
			found_stand = TRUE
	TEST_ASSERT(found_flock && found_stand, "SCP-1507 containment interactions are missing.")
	var/list/stress_data = flamingo.scp_containment_system.stress.get_data()
	TEST_ASSERT(islist(stress_data) && islist(stress_data["available_work_types"]) && length(stress_data["available_work_types"]) > 0, "Containment stress data is missing work types.")
	qdel(flamingo)
	pass("Anomalous content, apparition, and containment upgrades work.")
	return 1

/datum/unit_test/weather_fsm_upgrade
	name = "FOUNDATION: weather state transitions and markers"

/datum/unit_test/weather_fsm_upgrade/start_test()
	var/datum/weather/rain = new /datum/weather/rain
	TEST_ASSERT(rain.state_key == "rain" && length(rain.transitions), "Rain weather state metadata is missing.")
	var/datum/weather/hail_state = new /datum/weather/hail
	TEST_ASSERT(hail_state.state_key == "hail", "Hail weather state is missing.")
	TEST_ASSERT(SSweather.get_weather_type("Hail") == /datum/weather/hail, "Hail weather type lookup failed.")
	TEST_ASSERT(SSweather.get_weather_type("Sandfall") == /datum/weather/sandfall, "Sandfall weather type lookup failed.")
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for weather test.")
	var/obj/effect/weather_marker/marker = new /obj/effect/weather_marker(T)
	marker.has_icy_weather = TRUE
	marker.has_water_weather = FALSE
	marker.autostart = FALSE
	SSweather.register_weather_marker(marker)
	TEST_ASSERT(marker in SSweather.weather_markers, "Weather marker was not registered.")
	TEST_ASSERT(SSweather.weather_state_supported(T.z, /datum/weather/snow), "Icy weather marker should allow snow.")
	TEST_ASSERT(!SSweather.weather_state_supported(T.z, /datum/weather/rain), "Icy-only weather marker should block rain.")
	TEST_ASSERT(SSweather.set_weather(T.z, "Hail", 1), "Set Weather failed for Hail.")
	var/datum/weather/active = SSweather.get_weather_for_z(T.z)
	TEST_ASSERT(active && active.state_key == "hail", "Set Weather did not activate the Hail state.")
	SSweather.set_weather(T.z, "Clear")
	qdel(marker)
	qdel(rain)
	qdel(hail_state)
	pass("Weather state transitions and markers work.")
	return 1

/datum/unit_test/recontainment_upgrades
	name = "FOUNDATION: remaining recontainment devices"

/datum/unit_test/recontainment_upgrades/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for recontainment test.")
	var/obj/machinery/scp_recontainment/light_chamber/chamber = new(T)
	TEST_ASSERT(chamber, "SCP-017 light chamber failed to initialize.")
	var/list/chamber_data = chamber.tgui_data(null)
	TEST_ASSERT(islist(chamber_data) && istext(chamber_data["scp017_status"]), "SCP-017 chamber data missing.")
	var/obj/machinery/scp_recontainment/remote_shutoff/shutoff = new(T)
	TEST_ASSERT(shutoff, "SCP-263 remote shutoff failed to initialize.")
	var/list/shutoff_data = shutoff.tgui_data(null)
	TEST_ASSERT(islist(shutoff_data) && ("tv_active" in shutoff_data), "SCP-263 shutoff data missing.")
	var/obj/machinery/scp_recontainment/sealing_terminal/terminal = new(T)
	TEST_ASSERT(terminal, "SCP-076 sealing terminal failed to initialize.")
	var/list/terminal_data = terminal.tgui_data(null)
	TEST_ASSERT(islist(terminal_data) && ("scp_state" in terminal_data), "SCP-076 terminal data missing.")
	var/obj/item/stock_parts/circuitboard/scp076_sealing_terminal/board = new(T)
	TEST_ASSERT(board.build_path == /obj/machinery/scp_recontainment/sealing_terminal, "SCP-076 circuitboard build path mismatch.")
	var/obj/item/scp017_light_suppressor/suppressor = new(T)
	var/obj/item/scp939_sound_lure/lure = new(T)
	TEST_ASSERT(suppressor && lure, "Portable recontainment items failed to initialize.")
	var/obj/scp263/tv = new(T)
	TEST_ASSERT(tv && !tv.shutdown_contest(), "Idle SCP-263 should report no active broadcast to shut down.")
	qdel(tv)
	qdel(lure)
	qdel(suppressor)
	qdel(board)
	qdel(terminal)
	qdel(shutoff)
	qdel(chamber)
	pass("Remaining recontainment devices initialize and expose controls.")
	return 1

/datum/unit_test/roundstart_containment_reset
	name = "FOUNDATION: stale persistence does not trigger cascade at round start"

/datum/unit_test/roundstart_containment_reset/start_test()
	var/datum/scp_persistence_manager/M = SSscp_persistence.manager
	TEST_ASSERT(M, "SCP persistence manager is missing.")
	var/datum/scp_instance/stale = new /datum/scp_instance("9999")
	stale.containment_status = SCP_STATUS_BREACHED
	stale.containment_health = 0
	stale.current_state = "breached"
	M.scp_instances["9999"] = stale
	var/datum/scp_chain_breach/CB = new /datum/scp_chain_breach()
	TEST_ASSERT(CB.count_breached() == 0, "Stale persisted breach should not count as an active breach.")
	M.reset_round_state()
	TEST_ASSERT(stale.containment_status == "contained" && stale.containment_health == 100, "Round state reset should clear loaded breach state.")
	TEST_ASSERT(M.active_breaches == 0, "Round state reset should clear active breaches.")
	M.scp_instances.Remove("9999")
	qdel(CB)
	qdel(stale)
	pass("Round-start persistence reset prevents stale cascade alerts.")
	return 1

/datum/unit_test/scp457_skill_ai
	name = "SCP-457: AI evaluates and uses its skills"

/datum/unit_test/scp457_skill_ai/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-457 AI test.")
	var/mob/living/simple_animal/hostile/scp457/flame = new /mob/living/simple_animal/hostile/scp457(T)
	TEST_ASSERT(flame && istype(flame.ai_controller, /datum/ai_controller/scp457), "SCP-457 did not initialize its AI controller.")
	var/datum/ai_controller/scp457/controller = flame.ai_controller
	var/mob/living/carbon/human/test_target = new /mob/living/carbon/human(T)
	flame.faction = "test_flame"
	test_target.faction = "test_target"
	var/obj/item/paper/fuel = new /obj/item/paper(T)
	flame.current_heat = 10
	var/list/scores = controller.score_skills(flame)
	TEST_ASSERT((scores["consume"] || 0) >= 20, "AI should value consuming nearby fuel when heat is low.")
	flame.current_heat = 100
	controller.set_blackboard_key(AI_BB_TARGET, test_target)
	scores = controller.score_skills(flame)
	TEST_ASSERT((scores["heat_vent"] || 0) > 0, "AI should value Heat Vent against a nearby threat.")
	TEST_ASSERT((scores["fire_wall"] || 0) > 0, "AI should value Fire Wall against a nearby threat.")
	TEST_ASSERT(controller.execute_best_skill(flame), "AI failed to execute a selected skill.")
	TEST_ASSERT(controller.last_skill_used, "AI did not record the skill it used.")
	qdel(fuel)
	qdel(test_target)
	qdel(flame)
	pass("SCP-457 AI evaluates and uses its skills.")
	return 1

/datum/unit_test/scp_unique_ais
	name = "SCP-082, SCP-049 and SCP-106: tailored AIs evaluate and use their skills"

/datum/unit_test/scp_unique_ais/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP unique AI test.")

	var/mob/living/carbon/human/scp082/gourmand = new /mob/living/carbon/human/scp082(T)
	TEST_ASSERT(istype(gourmand.ai_controller, /datum/ai_controller/scp082), "SCP-082 did not initialize its AI controller.")
	var/datum/ai_controller/scp082/gourmand_ai = gourmand.ai_controller
	var/mob/living/carbon/human/victim = new /mob/living/carbon/human(T)
	gourmand.last_interaction_time = world.time
	gourmand.hungering = TRUE
	gourmand_ai.set_blackboard_key(AI_BB_TARGET, victim)
	var/list/scores = gourmand_ai.score_skills(gourmand)
	TEST_ASSERT((scores["feast"] || 0) > 0, "SCP-082 AI should value feasting on an adjacent human while hungering.")
	TEST_ASSERT(gourmand_ai.execute_best_skill(gourmand), "SCP-082 AI failed to execute its feast skill.")
	TEST_ASSERT(gourmand_ai.last_skill_used == "feast", "SCP-082 AI did not record its feast skill.")
	TEST_ASSERT(!gourmand.hungering, "SCP-082 feast should sate its hunger.")
	qdel(victim)
	qdel(gourmand)

	var/mob/living/carbon/human/scp049/doctor = new /mob/living/carbon/human/scp049(T)
	TEST_ASSERT(istype(doctor.ai_controller, /datum/ai_controller/scp049), "SCP-049 did not initialize its AI controller.")
	var/datum/ai_controller/scp049/doctor_ai = doctor.ai_controller
	var/mob/living/carbon/human/patient = new /mob/living/carbon/human(T)
	doctor.last_interaction_time = world.time
	patient.humanStageHandler.setStage("Pestilence", 1)
	doctor_ai.set_blackboard_key(AI_BB_TARGET, patient)
	scores = doctor_ai.score_skills(doctor)
	TEST_ASSERT((scores["cure"] || 0) > 0, "SCP-049 AI should value curing an adjacent infected human.")
	TEST_ASSERT(doctor_ai.execute_best_skill(doctor), "SCP-049 AI failed to execute its cure skill.")
	TEST_ASSERT(doctor_ai.last_skill_used == "cure", "SCP-049 AI did not record its cure skill.")
	TEST_ASSERT(patient.stat == DEAD, "SCP-049 AI should attempt to cure a live infected human.")
	doctor_ai.set_blackboard_key(AI_BB_TARGET, patient)
	TEST_ASSERT(doctor_ai.execute_best_skill(doctor), "SCP-049 AI failed to prepare its cure grab.")
	var/obj/item/grab/cure_grab = doctor.get_active_hand()
	TEST_ASSERT(istype(cure_grab) && istype(cure_grab.current_grab, /datum/grab/plague_doctor/aggressive), "SCP-049 AI did not ready an aggressive cure grab.")
	qdel(patient)
	qdel(doctor)

	var/mob/living/carbon/human/scp106/oldman = new /mob/living/carbon/human/scp106(T)
	TEST_ASSERT(istype(oldman.ai_controller, /datum/ai_controller/scp106), "SCP-106 did not initialize its AI controller.")
	var/datum/ai_controller/scp106/oldman_ai = oldman.ai_controller
	var/mob/living/carbon/human/prey = new /mob/living/carbon/human(T)
	oldman_ai.set_blackboard_key(AI_BB_TARGET, prey)
	scores = oldman_ai.score_skills(oldman)
	TEST_ASSERT((scores["strike"] || 0) > 0, "SCP-106 AI should value striking an adjacent human.")
	TEST_ASSERT(oldman_ai.execute_best_skill(oldman), "SCP-106 AI failed to execute its strike skill.")
	TEST_ASSERT(oldman_ai.last_skill_used == "strike", "SCP-106 AI did not record its strike skill.")
	TEST_ASSERT(prey.weakened > 0, "SCP-106 strike should knock down its prey.")
	qdel(prey)
	qdel(oldman)

	pass("SCP-082, SCP-049 and SCP-106 have tailored AIs that evaluate and use their skills.")
	return 1

/datum/unit_test/scp_lowpop_policy
	name = "SCP low-pop policy gates autonomous AI and breaches"

/datum/unit_test/scp_lowpop_policy/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP low-pop policy test.")
	var/list/old_round_players = GLOB.round_player_list.Copy()
	GLOB.round_player_list.Cut()
	var/mob/living/carbon/human/scp082/gourmand = new /mob/living/carbon/human/scp082(T)
	TEST_ASSERT(scp_lowpop_suppression_active(), "Low-pop suppression should be active with no joined players.")
	TEST_ASSERT(get_scp_autonomous_threat_cap() == 0, "Low-pop threat cap should be zero.")
	TEST_ASSERT(scp_autonomous_containment_scale() == 0, "Low-pop containment pressure should be disabled.")
	TEST_ASSERT(!scp_can_run_autonomous_ai(gourmand), "Low-pop should suppress unpossessed hostile SCP AI.")
	TEST_ASSERT(!scp_can_autonomously_breach(gourmand), "Low-pop should suppress autonomous hostile SCP breaches.")
	TEST_ASSERT(scp_can_autonomously_breach(gourmand, TRUE), "Forced breaches should bypass low-pop suppression.")
	var/datum/controller/subsystem/foundation_events/foundation = SSfoundation_events
	TEST_ASSERT(foundation, "Foundation events subsystem missing.")
	foundation.scp_lowpop_override = TRUE
	TEST_ASSERT(scp_lowpop_override_active(), "Admin low-pop override flag should be active.")
	TEST_ASSERT(!scp_lowpop_suppression_active(), "Admin override should disable low-pop suppression.")
	TEST_ASSERT(get_scp_autonomous_threat_cap() > 0, "Admin override should lift the low-pop threat cap.")
	TEST_ASSERT(scp_can_run_autonomous_ai(gourmand), "Admin override should allow SCP autonomous AI below population threshold.")
	TEST_ASSERT(scp_can_autonomously_breach(gourmand), "Admin override should allow autonomous SCP breaches below population threshold.")
	foundation.scp_lowpop_override = FALSE
	for(var/i in 1 to SCP_LOWPOP_THRESHOLD)
		GLOB.round_player_list += new /datum()
	TEST_ASSERT(!scp_lowpop_suppression_active(), "Reaching the low-pop threshold should exit suppression.")
	TEST_ASSERT(get_scp_autonomous_threat_cap() >= 1, "Threat cap should be positive at the low-pop threshold.")
	TEST_ASSERT(scp_autonomous_containment_scale() > 0, "Containment pressure should resume at the low-pop threshold.")
	GLOB.round_player_list.Cut()
	GLOB.round_player_list += old_round_players
	qdel(gourmand)
	pass("SCP low-pop policy gates autonomous AI and breaches.")
	return 1

/datum/unit_test/scp247_1507_theming
	name = "SCP-247 and SCP-1507: lore-aligned AI, containment and codex"

/datum/unit_test/scp247_1507_theming/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-247/1507 theming test.")

	var/mob/living/simple_animal/hostile/scp247/kitty = new(T)
	TEST_ASSERT(istype(kitty.ai_controller, /datum/ai_controller/scp247), "SCP-247 did not initialize its lure AI controller.")
	TEST_ASSERT(kitty.min_fire_distance >= 7, "SCP-247 illusion field should cover a wider range.")
	var/datum/ai_controller/scp247/kitty_ai = kitty.ai_controller
	var/mob/living/carbon/human/victim = new /mob/living/carbon/human(T)
	kitty_ai.begin_lure(victim)
	TEST_ASSERT(kitty_ai.luring_target == victim && !kitty_ai.mauling, "SCP-247 should begin by luring its target.")
	for(var/i in 1 to 4)
		kitty_ai.on_petted(victim)
	TEST_ASSERT(kitty_ai.mauling, "SCP-247 should maul after accepting enough affection.")
	qdel(victim)
	qdel(kitty)

	var/mob/living/simple_animal/hostile/retaliate/scp1507/flamingo = new(T)
	TEST_ASSERT(flamingo.SCP && flamingo.SCP.min_playercount == 15, "SCP-1507 should have a population gate.")
	SSweather.set_weather(T.z, "Clear")
	TEST_ASSERT(!flamingo.is_in_rain(), "SCP-1507 should not be distressed without active rain.")
	TEST_ASSERT(SSscp_codex && SSscp_codex.manager && SSscp_codex.manager.entries["1507"], "SCP-1507 codex entry missing.")
	qdel(flamingo)

	var/obj/machinery/scp_recontainment/speaker/lure = new(T)
	TEST_ASSERT(findtext(lure.name, "Handler Lure"), "SCP-1507 recontainment device should be framed as a handler lure.")
	qdel(lure)

	pass("SCP-247 and SCP-1507 match their lore: lure-and-maul AI, wider illusion, silent rain-averse flock, handler lure and codex.")
	return 1

/datum/unit_test/scp_research_phase1
	name = "SCP research: unified console data, next steps, insight progress, safety and decay"

/datum/unit_test/scp_research_phase1/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP research phase 1 test.")

	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	var/mob/living/simple_animal/hostile/scp017/voidling = null
	if(!research)
		voidling = new /mob/living/simple_animal/hostile/scp017(T)
		research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 did not register a research datum.")
	var/list/data = scp_database_full_data(null, "017", "detail")
	TEST_ASSERT(islist(data["tier_thresholds"]) && length(data["tier_thresholds"]) == 5, "Research tier thresholds missing from console data.")
	TEST_ASSERT(islist(data["tier_names"]) && length(data["tier_names"]) == 6, "Research tier names missing from console data.")
	TEST_ASSERT(islist(data["experiments"]) && length(data["experiments"]) > 0, "Experiments not included in unified console data.")
	var/found_step = FALSE
	if(islist(data["next_steps"]))
		for(var/list/step in data["next_steps"])
			if(istext(step["text"]))
				found_step = TRUE
				break
	TEST_ASSERT(found_step, "Next steps did not include any actionable research step.")

	var/datum/scp_research_director/D = GLOB.scp_research_director
	var/datum/scp_tech_tree/tree = D.tech_tree
	D.observe_progress("anomaly_residual_charge", 5, 15, "017", null)
	var/list/progress = tree.insight_progress["anomaly_residual_charge"]
	TEST_ASSERT(islist(progress) && progress["current"] >= 5 && progress["target"] == 15, "Insight progress was not tracked.")

	D.safety_rating = 100
	D.record_safety_violation("safety_standard")
	TEST_ASSERT(D.safety_rating == 95, "Safety violation should reduce the site safety rating.")
	D.restore_safety(2)
	TEST_ASSERT(D.safety_rating == 97, "Safe practice should restore the safety rating.")
	D.safety_rating = 100

	var/mob/living/carbon/human/scp106/oldman = new /mob/living/carbon/human/scp106(T)
	if(!tree.nodes["basic_containment"].unlocked)
		tree.unlock_node("basic_containment", "test")
	var/datum/scp_tech_node/victim = tree.apply_round_decay("106")
	TEST_ASSERT(victim, "Keter breach decay should select an unlocked capability node.")
	TEST_ASSERT(!victim.unlocked && victim.decayed, "Decayed node should be locked and marked degraded.")
	TEST_ASSERT(!tree.unlocked_nodes[victim.node_id], "Decayed node should be removed from unlocked nodes.")
	TEST_ASSERT(victim.research_cost == round(victim.base_research_cost / 2), "Decayed node should re-purchase at half cost.")
	victim.unlocked = TRUE
	victim.decayed = FALSE
	victim.research_cost = victim.base_research_cost
	tree.unlocked_nodes[victim.node_id] = victim
	qdel(oldman)
	if(voidling)
		qdel(voidling)
	pass("SCP research phase 1 data, tracker, safety and decay behavior works.")
	return 1

/datum/unit_test/scp_research_phase2
	name = "SCP research: timed procedures replace instant tests and enforce requirements"

/datum/unit_test/scp_research_phase2/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP research phase 2 test.")
	var/mob/living/scp/scp1128/voidling = new /mob/living/scp/scp1128(T)
	TEST_ASSERT(voidling && voidling.SCP && voidling.SCP.research, "SCP-1128 did not register a research datum.")
	var/datum/scp_research/research = voidling.SCP.research
	research.research_level = SCP_RESEARCH_BASIC
	var/datum/scp_experiment/instrumented = scp_experiment_get("instrumented_assay")
	TEST_ASSERT(instrumented && instrumented.requires_tool == /obj/item/device/scp_anomaly_scanner, "Instrumented Assay should require an anomalous object scanner.")
	var/datum/scp_experiment/cross_test = scp_experiment_get("cross_anomaly_test")
	TEST_ASSERT(cross_test && cross_test.second_scp_required, "Cross-Anomaly Trial should require a second anomaly.")
	var/datum/scp_experiment/field = scp_experiment_get("field_interaction")
	TEST_ASSERT(field, "Direct Interaction Trial procedure is missing.")
	TEST_ASSERT(scp_experiment_get("scp1507_flock_dynamics") && scp_experiment_get("scp247_affection_threshold"), "New per-SCP procedures are missing.")

	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	var/list/reasons_no_tool = instrumented.get_reasons(research, "1128", researcher)
	TEST_ASSERT(reasons_no_tool.len && findtext(jointext(reasons_no_tool, " "), "scanner"), "Missing scanner should be reported as a procedure requirement.")
	var/obj/item/device/scp_anomaly_scanner/scanner = new /obj/item/device/scp_anomaly_scanner(researcher)
	researcher.put_in_active_hand(scanner)
	var/list/reasons_with_tool = instrumented.get_reasons(research, "1128", researcher)
	TEST_ASSERT(!findtext(jointext(reasons_with_tool, " "), "scanner"), "Holding a scanner should satisfy the tool requirement.")
	cross_test.second_scp_range = -1
	var/list/cross_reasons = cross_test.get_reasons(research, "1128", researcher)
	TEST_ASSERT(findtext(jointext(cross_reasons, " "), "another anomaly"), "Cross-Anomaly Trial should report the missing second anomaly.")
	cross_test.second_scp_range = 8
	TEST_ASSERT(scp_researcher_has_tool(researcher, /obj/item/device/scp_anomaly_scanner), "Scanner should be detected in hand.")
	TEST_ASSERT(!scp_second_scp_in_range("1128", -1), "Lone anomaly should not satisfy the second anomaly requirement.")

	TEST_ASSERT(!scp_research_handle_action("PRG_log_test", list("test_type" = "observation", "risk" = "low"), researcher, "1128", T, TRUE), "Instant test action should no longer be handled.")
	TEST_ASSERT(start_scp_experiment("field_interaction", researcher, "1128"), "Direct Interaction Trial procedure should start.")
	TEST_ASSERT(SSscp_experiments.is_running_for_designation("1128"), "Started procedure should be running.")
	TEST_ASSERT(jointext(field.get_reasons(research, "1128", researcher), " "), "Second procedure on same anomaly should be blocked while one runs.")
	TEST_ASSERT(abort_scp_experiment("1128", researcher), "Started procedure should abort cleanly.")
	qdel(researcher)
	qdel(voidling)
	pass("SCP research phase 2 procedures enforce requirements and replace instant test actions.")
	return 1

/datum/unit_test/scp_research_phase3
	name = "SCP research: project templates, team bonuses and specialization lock"

/datum/unit_test/scp_research_phase3/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP research phase 3 test.")
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	D.reset_round_state()
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase3"
	var/datum/scp_project_template/template = get_scp_project_template("containment_reinforcement")
	TEST_ASSERT(template && template.required_points == 300 && template.reward_buff_stat == "containment_floor", "Containment Reinforcement template missing or malformed.")
	var/datum/scp_project_template/cm_template = get_scp_project_template("countermeasure_trial")
	TEST_ASSERT(cm_template && cm_template.requires_target && cm_template.reward_unlock_cm_node, "Countermeasure Field Trial template missing or malformed.")
	TEST_ASSERT(scp_countermeasure_node_for_designation("513") == "cm_513_dampener", "Countermeasure node mapping helper failed.")

	var/datum/scp_research_team/team = D.create_team("Phase 3 Test Team", researcher)
	TEST_ASSERT(team && (researcher.ckey in team.members), "Team creation failed.")
	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 research datum missing.")

	var/datum/researcher_profile/profile = SSresearcher_progression.get_profile(researcher.ckey)
	var/xp_before = profile.xp
	var/datum/scp_research_project/project = D.create_project_from_template("containment_reinforcement", researcher)
	TEST_ASSERT(project && project.template_id == "containment_reinforcement", "Project creation from template failed.")
	TEST_ASSERT(project.team_id == team.id, "Project should auto-link to the creator's team.")
	TEST_ASSERT(project.proposed_by_ckey == researcher.ckey && (researcher.ckey in project.contributors), "Project proposer should be recorded as contributor.")
	TEST_ASSERT(D.approve_project(project, researcher), "Project approval failed.")
	project.milestones_reached = list(25, 50, 75)
	var/pool_before = D.site_research_points
	project.contributed_points = project.required_points - 5
	D.on_points_earned(research, 10, "phase3_test", researcher)
	TEST_ASSERT(project.status == "completed", "Project should complete when contributed points reach required points.")
	TEST_ASSERT(D.get_buff_bonus("containment_floor") >= 5, "Completed containment project should grant the containment floor buff.")
	TEST_ASSERT(D.site_research_points > pool_before, "Completed project should award a site pool bonus.")
	var/expected_xp = round(template.reward_xp * 1.1)
	TEST_ASSERT(profile.xp - xp_before == expected_xp, "Team project should award reward XP plus 10% team bonus.")
	TEST_ASSERT(length(D.get_active_buffs_data()) >= 1, "Active project buff data missing.")

	var/datum/scp_experiment/instrumented = scp_experiment_get("instrumented_assay")
	TEST_ASSERT(instrumented.get_test_category() == "passive", "Procedure test category mapping failed.")
	TEST_ASSERT(SSresearcher_progression.set_specialization(researcher.ckey, "memetic_science"), "Initial specialization selection should be allowed.")
	TEST_ASSERT(profile.round_active, "Research activity should mark the researcher active for the round.")
	TEST_ASSERT(!SSresearcher_progression.set_specialization(researcher.ckey, "field_research"), "Specialization should lock after research activity starts this round.")
	TEST_ASSERT(SSresearcher_progression.can_change_specialization(researcher.ckey, "field_research"), "Locked specialization change should report a reason.")
	D.reset_round_state()
	TEST_ASSERT(!profile.round_active, "Round reset should clear researcher activity lock.")
	TEST_ASSERT(SSresearcher_progression.set_specialization(researcher.ckey, "field_research"), "Specialization change should be allowed again after round reset.")
	TEST_ASSERT(D.get_buff_bonus("containment_floor") == 0, "Round reset should clear active project buffs.")
	SSresearcher_progression.profiles -= researcher.ckey
	qdel(voidling)
	qdel(researcher)
	pass("SCP research phase 3 project templates, team XP and specialization locks work.")
	return 1

/datum/unit_test/scp_research_phase4
	name = "SCP research: buff display, codex hints, expanded procedures and team picker"

/datum/unit_test/scp_research_phase4/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP research phase 4 test.")
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	D.reset_round_state()
	D.add_site_buff("ut_buff", "Test Research Buff", "research_multiplier", 0.10, 5 MINUTES)
	var/list/buffs = D.get_active_buffs_data()
	TEST_ASSERT(length(buffs) == 1 && findtext(buffs[1]["display"], "+10% research"), "Buff data should include a formatted display string.")
	D.reset_round_state()

	var/mob/living/carbon/human/scp912/armor = new /mob/living/carbon/human/scp912(T)
	TEST_ASSERT(armor && armor.SCP && armor.SCP.research, "SCP-912 did not register a research datum.")
	var/list/research_data = armor.SCP.research.get_data()
	TEST_ASSERT(!("can_test" in research_data), "Legacy can_test field should be removed from research data.")

	var/datum/scp_experiment/meter_audit = scp_experiment_get("containment_audit")
	TEST_ASSERT(meter_audit && meter_audit.requires_tool == /obj/item/device/scp_containment_meter, "Containment Stress Audit should require a containment meter.")
	TEST_ASSERT(meter_audit.equipment_label() == "a containment meter", "Containment meter equipment label incorrect.")
	TEST_ASSERT(scp_experiment_get("scp457_combustion_assay") && scp_experiment_get("scp1048_assembly_study") && scp_experiment_get("scp610_infection_assay") && scp_experiment_get("scp343_compliance_interview") && scp_experiment_get("scp2427_starvation_study"), "New per-SCP procedures are missing.")

	var/list/cm_data = get_countermeasure_data("096")
	TEST_ASSERT(cm_data && cm_data["name"] == "SCRAMBLE Goggles" && cm_data["node_id"] == "cm_096_scramble_goggles", "SCP-096 countermeasure data missing.")
	TEST_ASSERT(scp_countermeasure_node_for_designation("035") == "cm_035_memetic_scrubber" && scp_countermeasure_node_for_designation("966") == "cm_966_thermal_optics", "New countermeasure node mappings missing.")
	TEST_ASSERT(D.tech_tree.get_node("cm_096_scramble_goggles") && D.tech_tree.get_node("cm_035_memetic_scrubber") && D.tech_tree.get_node("cm_966_thermal_optics"), "New countermeasure tech nodes missing.")
	TEST_ASSERT(D.tech_tree.get_node("peer_review_boards") && D.tech_tree.get_node("trauma_mitigation") && D.tech_tree.get_node("signal_analysis") && D.tech_tree.get_node("prototype_machining"), "New capability tech nodes missing.")

	var/list/codex_display = SSscp_codex?.manager ? SSscp_codex.manager.get_entry_display("ut_phase4_ckey", "999") : null
	TEST_ASSERT(islist(codex_display) && istext(codex_display["next_unlock"]), "Codex display should explain the next unlock step.")
	if(SSscp_codex?.manager)
		SSscp_codex.manager.player_codexes -= "ut_phase4_ckey"

	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase4"
	var/datum/scp_research_team/team_a = D.create_team("Alpha Phase 4 Team", researcher)
	var/datum/scp_research_team/team_b = D.create_team("Beta Phase 4 Team", researcher)
	var/datum/scp_research_project/project = D.create_project_from_template("cross_anomaly_survey", researcher, null, team_b.id)
	TEST_ASSERT(project && project.team_id == team_b.id && team_b.id != team_a.id, "Explicit team picker should override auto team assignment.")
	D.reset_round_state()
	SSresearcher_progression.profiles -= researcher.ckey
	qdel(researcher)
	qdel(armor)
	pass("SCP research phase 4 formatting, content and team picker behavior works.")
	return 1

/datum/unit_test/scp939_sound_ai
	name = "SCP-939: own AI only pursues heard sounds and does not smash windows"

/datum/unit_test/scp939_sound_ai/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-939 AI test.")
	var/turf/mid
	var/turf/target_turf
	for(var/direction in list(EAST, WEST, NORTH, SOUTH))
		var/turf/a = get_step(T, direction)
		var/turf/b = a ? get_step(a, direction) : null
		if(!a || !b || a.density || b.density || a.opacity || b.opacity)
			continue
		var/blocked = FALSE
		for(var/atom/A in a)
			if(A.opacity)
				blocked = TRUE
				break
		for(var/atom/A in b)
			if(A.opacity)
				blocked = TRUE
				break
		if(blocked)
			continue
		mid = a
		target_turf = b
		break
	TEST_ASSERT(mid && target_turf, "No clear 2-tile test line available for SCP-939 AI test.")
	var/mob/living/simple_animal/hostile/scp939/hunter = new /mob/living/simple_animal/hostile/scp939(T)
	TEST_ASSERT(hunter && istype(hunter.ai_controller, /datum/ai_controller/scp939), "SCP-939 did not initialize its own AI controller.")
	var/datum/ai_controller/scp939/controller = hunter.ai_controller
	controller.paused = TRUE
	var/mob/living/carbon/human/prey = new /mob/living/carbon/human(target_turf)
	prey.noise_level = 0
	hunter.add_perceived(prey, "sound")
	controller.set_blackboard_key(AI_BB_TARGET, prey)
	var/datum/bt_node/action/scp939_validate/validate = new
	TEST_ASSERT(validate.tick(controller) == BT_FAILURE, "Silent targets should be rejected even if a stale perceived entry exists.")
	TEST_ASSERT(!controller.get_blackboard_value(AI_BB_TARGET), "Silent target should be cleared from the blackboard.")

	prey.noise_level = 10
	hunter.add_perceived(prey, "sound")
	controller.set_blackboard_key(AI_BB_TARGET, prey)
	TEST_ASSERT(validate.tick(controller) == BT_SUCCESS, "A noisy target in earshot should validate as prey.")

	var/obj/structure/window/basic/glass = new /obj/structure/window/basic(mid)
	TEST_ASSERT(glass && glass.density, "Test window did not initialize.")
	var/window_health = glass.get_current_health()
	hunter.add_perceived(prey, "pack")
	controller.use_pathfinding = FALSE
	var/datum/bt_node/action/scp939_move_to_sound/mover = new
	TEST_ASSERT(mover.tick(controller) == BT_FAILURE, "939 should give up on prey behind a dense window instead of smashing it.")
	TEST_ASSERT(glass.get_current_health() == window_health, "939 should not damage windows while moving.")
	TEST_ASSERT(!controller.get_blackboard_value(AI_BB_TARGET), "Blocked target should be cleared.")
	qdel(glass)
	qdel(prey)
	qdel(hunter)
	pass("SCP-939 AI only hunts heard prey and refuses to smash windows.")
	return 1

/datum/unit_test/scp_cross_interactions
	name = "SCP cross-interactions: registry coverage, research gating and 294/500 hook"

/datum/unit_test/scp_cross_interactions/start_test()
	var/datum/controller/subsystem/scp_cross_interactions/S = SSscp_cross_interactions
	TEST_ASSERT(S && S.setup_complete, "Cross-interaction subsystem is missing or not initialized.")
	TEST_ASSERT(length(S.interactions) >= 70, "Expected at least 70 registered cross-interactions, found [length(S.interactions)].")
	var/list/expected = list(
		"914_refine_500", "914_refine_113", "914_refine_513", "914_refine_427",
		"500_cure_008", "500_cure_049_touch", "500_cure_513_stalked", "500_cure_013",
		"427_heal_008_infection", "5000_suit_035", "3349_liquid_008", "216_vault_500",
		"263_quiz_012", "682_999", "682_076", "682_096", "073_076", "073_096",
		"076_079", "939_079", "247_1507", "082_1507", "1128_1507", "999_966",
		"999_1048", "178_966", "714_035", "079_263", "079_2427-3", "049_sense_610_flesh",
		"610_3199", "294_500", "105_966", "408_173", "458_082", "458_999",
		"420-J_999", "079_1981", "106_1499", "399_914", "078_999", "912_076",
		"912_035", "1102_079",
	)
	for(var/id in expected)
		TEST_ASSERT(S.interactions[id], "Cross-interaction '[id]' is not registered.")

	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for cross-interaction test.")
	var/obj/machinery/scp294/machine = new /obj/machinery/scp294(T)
	var/obj/item/reagent_containers/pill/scp500/pill = new /obj/item/reagent_containers/pill/scp500(T)
	TEST_ASSERT(machine && pill, "Failed to create test atoms for cross-interaction test.")
	var/list/found294 = find_scp_atoms("294")
	var/list/found500 = find_scp_atoms("500")
	TEST_ASSERT(machine in found294, "find_scp_atoms did not include the test SCP-294.")
	TEST_ASSERT(pill in found500, "find_scp_atoms did not include the test SCP-500.")

	var/datum/cross_scp_interaction/I = S.interactions["294_500"]
	TEST_ASSERT(I, "SCP-294/SCP-500 interaction datum missing.")
	var/old_discovered = I.discovered
	var/old_last = I.last_trigger_time
	var/old_count = I.trigger_count
	I.discovered = FALSE
	I.last_trigger_time = world.time - I.cooldown - 1
	I.trigger_count = 0
	TEST_ASSERT(!S.trigger_cross_interaction("294_500", machine, pill), "Undiscovered interaction should not trigger.")

	I.discovered = FALSE
	var/list/masked_data = scp_database_full_data(null, null, "overview")
	var/masked_ok = FALSE
	if(islist(masked_data["interactions"]))
		for(var/list/entry in masked_data["interactions"])
			if(entry["id"] == "294_500")
				masked_ok = entry["scp1"] == "?" && entry["scp2"] == "?" && entry["name"] != I.name
				break
	TEST_ASSERT(masked_ok, "Undiscovered interactions should be masked in console data.")

	I.discovered = FALSE
	var/datum/scp_research/r294 = GLOB.scp_research_tracker.get_research("294")
	var/datum/scp_research/r500 = GLOB.scp_research_tracker.get_research("500")
	TEST_ASSERT(r294 && r500, "Research datums for SCP-294/SCP-500 missing.")
	var/old_l294 = r294.research_level
	var/old_l500 = r500.research_level
	r294.research_level = SCP_RESEARCH_FULL
	r500.research_level = SCP_RESEARCH_FULL
	var/found_lead = FALSE
	for(var/list/step in scp_research_build_next_steps(null))
		if(step["kind"] == "cross_interaction")
			found_lead = TRUE
			break
	TEST_ASSERT(found_lead, "Next steps should surface ready cross-interaction leads.")

	I.discovered = TRUE
	I.last_trigger_time = world.time - I.cooldown - 1
	TEST_ASSERT(S.trigger_cross_interaction("294_500", machine, pill), "Discovered interaction with sufficient research should trigger.")
	TEST_ASSERT(I.trigger_count == 1, "Trigger count should increment on a successful interaction.")
	TEST_ASSERT(!(/datum/reagent/scp500 in machine.blacklist), "SCP-294 should synthesize SCP-500 after the interaction.")
	TEST_ASSERT(!S.trigger_cross_interaction("294_500", machine, pill), "Cooldown should block an immediate re-trigger.")

	var/obj/structure/scp078/sign = new /obj/structure/scp078(T)
	var/mob/living/scp999/slime = new /mob/living/scp999(T)
	TEST_ASSERT(sign && slime, "Failed to create SCP-078/SCP-999 test atoms.")
	var/datum/cross_scp_interaction/I_sign = S.interactions["078_999"]
	TEST_ASSERT(I_sign, "SCP-078/SCP-999 interaction datum missing.")
	var/old_disc_sign = I_sign.discovered
	var/old_last_sign = I_sign.last_trigger_time
	var/old_count_sign = I_sign.trigger_count
	I_sign.discovered = FALSE
	I_sign.last_trigger_time = world.time - I_sign.cooldown - 1
	I_sign.trigger_count = 0
	TEST_ASSERT(S.trigger_cross_interaction("078_999", sign, slime, TRUE), "Forced SCP-078/SCP-999 interaction should execute.")
	TEST_ASSERT(I_sign.trigger_count == 1, "Forced interaction should record a trigger.")
	I_sign.discovered = old_disc_sign
	I_sign.last_trigger_time = old_last_sign
	I_sign.trigger_count = old_count_sign
	qdel(sign)
	qdel(slime)

	I.discovered = old_discovered
	I.last_trigger_time = old_last
	I.trigger_count = old_count
	r294.research_level = old_l294
	r500.research_level = old_l500
	qdel(machine)
	qdel(pill)
	pass("Cross-interaction registry coverage, research gating, masking and event hook work.")
	return 1

/datum/unit_test/scp_research_ui_data
	name = "SCP research UI data: readiness flags, active runs, team permissions and template rewards"

/datum/unit_test/scp_research_ui_data/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP research UI data test.")
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	D.reset_round_state()

	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 research datum missing.")

	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_ui_leader"
	var/mob/living/carbon/human/outsider = new /mob/living/carbon/human(T)
	outsider.ckey = "ut_research_ui_outsider"

	var/list/data = scp_database_full_data(researcher, "017", "detail")
	TEST_ASSERT(islist(data["active_experiments_all"]), "UI data should include active_experiments_all.")
	TEST_ASSERT(islist(data["countermeasure_designations"]) && ("096" in data["countermeasure_designations"]), "UI data should include countermeasure designations.")
	TEST_ASSERT(islist(data["experiments"]) && length(data["experiments"]), "UI data should include experiments.")

	var/scanner_flag_checked = FALSE
	var/subject_flag_checked = FALSE
	for(var/list/procedure in data["experiments"])
		var/p_id = procedure["id"]
		var/p_subject = procedure["subject_ready"]
		var/p_scanner = procedure["scanner_ready"]
		var/p_second = procedure["second_scp_ready"]
		TEST_ASSERT(!isnull(p_subject) && !isnull(p_scanner) && !isnull(p_second), "Experiment entry '[p_id]' readiness: subject=[p_subject] scanner=[p_scanner] second=[p_second].")
		if(procedure["id"] == "instrumented_assay")
			scanner_flag_checked = TRUE
			TEST_ASSERT(procedure["requires_scanner"] && !procedure["scanner_ready"], "Scanner readiness should be false without a scanner in hand.")
		if(procedure["id"] == "controlled_exposure")
			subject_flag_checked = TRUE
			TEST_ASSERT(procedure["subject_required"] && !procedure["subject_ready"], "Subject readiness should be false without an arrived Class-D.")
	TEST_ASSERT(scanner_flag_checked && subject_flag_checked, "Expected generic procedures missing from UI experiment data.")

	var/obj/item/device/scp_anomaly_scanner/scanner = new /obj/item/device/scp_anomaly_scanner(researcher)
	researcher.put_in_active_hand(scanner)
	var/list/with_scanner = scp_experiment_data(researcher, "017")
	for(var/list/procedure in with_scanner["experiments"])
		if(procedure["id"] == "instrumented_assay")
			TEST_ASSERT(procedure["scanner_ready"], "Scanner readiness should be true while holding a scanner.")
			break

	var/list/web_nodes = data["director"]["tech_nodes"]
	var/found_blocked_ids = FALSE
	for(var/list/node in web_nodes)
		if(islist(node["missing_prereqs"]) && length(node["missing_prereqs"]))
			TEST_ASSERT(islist(node["missing_prereq_ids"]) && length(node["missing_prereq_ids"]) == length(node["missing_prereqs"]), "Blocked web nodes should expose missing prerequisite ids.")
			found_blocked_ids = TRUE
			break
	TEST_ASSERT(found_blocked_ids, "Expected at least one blocked web node with missing prerequisites.")

	var/list/templates = data["director"]["project_templates"]
	var/cm_template_ok = FALSE
	var/plain_template_ok = FALSE
	for(var/list/template in templates)
		if(template["id"] == "countermeasure_trial")
			cm_template_ok = template["reward_unlock_cm_node"] == TRUE
		if(template["id"] == "containment_reinforcement")
			plain_template_ok = template["reward_unlock_cm_node"] == FALSE
	TEST_ASSERT(cm_template_ok && plain_template_ok, "Template data should expose reward_unlock_cm_node flags.")

	var/old_level = research.research_level
	research.research_level = SCP_RESEARCH_BASIC
	TEST_ASSERT(start_scp_experiment("field_interaction", researcher, "017"), "Test procedure should start.")
	var/list/active = scp_experiment_active_data()
	var/found_run = FALSE
	for(var/list/run in active)
		if(run["designation"] == "017" && run["id"] == "field_interaction")
			found_run = TRUE
			break
	TEST_ASSERT(found_run, "scp_experiment_active_data should report the running procedure with its designation.")
	TEST_ASSERT(scp_research_handle_action("PRG_abort_experiment", list("designation" = "017"), outsider, null, T, TRUE), "Manager abort by designation should be handled.")
	TEST_ASSERT(!SSscp_experiments.is_running_for_designation("017"), "Manager abort should stop another researcher's procedure.")
	research.research_level = old_level

	var/datum/scp_research_team/team = D.create_team("UI Data Team", researcher)
	TEST_ASSERT(team, "Team creation failed.")
	TEST_ASSERT(D.request_team_join(team, outsider), "Join request failed.")
	TEST_ASSERT(!D.approve_join(team, outsider.ckey, outsider), "Non-leader should not approve join requests.")
	TEST_ASSERT(outsider.ckey in team.join_requests, "Failed approval should leave the join request pending.")
	TEST_ASSERT(!D.deny_join(team, outsider.ckey, outsider), "Non-leader should not deny join requests.")
	TEST_ASSERT(outsider.ckey in team.join_requests, "Failed denial should leave the join request pending.")
	TEST_ASSERT(D.approve_join(team, outsider.ckey, researcher), "Team leader should approve join requests.")
	var/out_ckey = outsider.ckey
	var/members_text = jointext(team.members, ",")
	var/requests_text = jointext(team.join_requests, ",")
	var/team_dump = "leader=[team.leader_ckey] members=[members_text] requests=[requests_text]"
	TEST_ASSERT(out_ckey in team.members, "Approved member '[out_ckey]' missing from team membership ([team_dump]).")
	TEST_ASSERT(!(out_ckey in team.join_requests), "Approved member '[out_ckey]' still in pending requests ([team_dump]).")
	TEST_ASSERT(!D.request_team_join(team, outsider), "Existing members should not be able to request join again.")

	D.reset_round_state()
	SSresearcher_progression.profiles -= researcher.ckey
	SSresearcher_progression.profiles -= outsider.ckey
	qdel(scanner)
	qdel(outsider)
	qdel(researcher)
	qdel(voidling)
	pass("Research UI data exposes readiness flags, active runs, template rewards and hardened team permissions.")
	return 1

/datum/unit_test/scp_research_phase5
	name = "SCP research phase 5: node effects, fabrication economy, countermeasure coverage and procedures"

/datum/unit_test/scp_research_phase5/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D && D.tech_tree, "Research director/tech tree missing.")
	var/datum/scp_tech_tree/tree = D.tech_tree

	var/list/effect_nodes = list(
		"automated_telemetry", "data_consensus", "project_overwatch", "saferoom_autonomy",
		"mobile_containment", "stress_dampening", "rapid_response_protocol", "dream_analysis",
		"hume_profiling", "anti_memetic_writing", "noosphere_model", "scranton_prototype",
		"telekill_forging", "fabrication_automation", "countermeasure_mass_production",
	)
	for(var/node_id in effect_nodes)
		var/datum/scp_tech_node/node = tree.get_node(node_id)
		TEST_ASSERT(node, "Expected tech node '[node_id]' missing.")
		TEST_ASSERT(length(node.get_effect_lines()) > 0, "Tech node '[node_id]' should expose functional effect lines.")

	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 5 test.")
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase5"

	// Node effect aggregation + fabrication economy.
	var/datum/scp_tech_node/fab_node = tree.get_node("fabrication_automation")
	var/datum/scp_tech_node/cm_node = tree.get_node("countermeasure_mass_production")
	var/list/added_nodes = list()
	for(var/datum/scp_tech_node/temp_node in list(fab_node, cm_node))
		if(!temp_node.unlocked)
			tree.unlocked_nodes[temp_node.node_id] = temp_node
			added_nodes += temp_node
	TEST_ASSERT(D.get_tech_effect("fabrication_cost") == 0.5, "Fabrication Automation should grant 50% fabrication discount.")
	TEST_ASSERT(D.get_fabrication_cost("catalog") == 10, "Discounted catalog fabrication cost should be 10 site points.")
	TEST_ASSERT(D.get_fabrication_cost("countermeasure") == 25, "Discounted countermeasure fabrication cost should be 25 site points.")
	var/old_pool = D.site_research_points
	D.site_research_points = 100
	var/fab_key = "[T]"
	TEST_ASSERT(D.try_pay_fabrication("catalog", fab_key, researcher), "Fabrication should succeed with enough points and no cooldown.")
	TEST_ASSERT(D.site_research_points == 90, "Fabrication should deduct the site-point cost.")
	TEST_ASSERT(D.get_fabrication_cooldown_left("catalog", fab_key) > 0, "Fabrication should start a cooldown.")
	TEST_ASSERT(!D.try_pay_fabrication("catalog", fab_key, researcher), "Fabrication should be blocked while on cooldown.")
	D.fabrication_cooldowns = list()
	D.site_research_points = old_pool
	for(var/datum/scp_tech_node/temp_node in added_nodes)
		tree.unlocked_nodes.Remove(temp_node.node_id)

	// Countermeasure registry/mapping/item completeness for every countermeasure node.
	for(var/node_id in tree.nodes)
		var/datum/scp_tech_node/node = tree.nodes[node_id]
		if(!node || node.node_type != TECH_TYPE_COUNTERMEASURE || !node.cm_scp_designation)
			continue
		var/list/entry = GLOB.scp_countermeasure_registry[node.cm_scp_designation]
		TEST_ASSERT(entry, "Countermeasure node '[node_id]' has no registry entry for SCP-[node.cm_scp_designation].")
		TEST_ASSERT(entry["type"] && ispath(entry["type"]), "Countermeasure registry item type for SCP-[node.cm_scp_designation] is invalid.")
		var/mapped = scp_countermeasure_node_for_designation(node.cm_scp_designation)
		TEST_ASSERT(mapped == node.node_id, "Countermeasure mapping for SCP-[node.cm_scp_designation] should point at '[node.node_id]' (got '[mapped]').")
	for(var/desg in GLOB.scp_countermeasure_registry)
		var/list/cm = get_countermeasure_data(desg)
		TEST_ASSERT(cm && cm["name"], "Countermeasure data missing for SCP-[desg].")
		TEST_ASSERT(text2path(cm["type"]), "Countermeasure type path invalid for SCP-[desg].")
		TEST_ASSERT(!isnull(cm["cost"]) && !isnull(cm["cooldown_left"]), "Countermeasure data should expose fabrication fields for SCP-[desg].")
	TEST_ASSERT(get_countermeasure_data("106") && get_countermeasure_data("939") && get_countermeasure_data("049") && get_countermeasure_data("682"), "New countermeasure programs should resolve.")

	// Registry coverage for item types.
	TEST_ASSERT(ispath(/obj/item/clothing/suit/bio_suit/scp_corrosion_coating), "Corrosion-resistant suit item missing.")
	TEST_ASSERT(ispath(/obj/item/clothing/ears/scp_mimic_scrambler), "Mimic scrambler item missing.")
	TEST_ASSERT(ispath(/obj/item/clothing/mask/gas/scp_plague_filter), "Plague-doctor filter mask item missing.")
	TEST_ASSERT(ispath(/obj/item/scp_regeneration_inhibitor), "Regeneration inhibitor item missing.")

	// New procedures + capstones registered.
	for(var/exp_id in list("advanced_field_study", "comprehensive_review", "scp017_shadow_observation", "scp035_influence_trial", "scp078_compulsion_mapping", "scp080_shadow_assay", "scp105_photo_study", "scp131_escort_study", "scp1499_dimension_journal", "scp1981_broadcast_analysis", "scp527_observation", "scp513_auditory_study", "scp895_viewer_trial", "scp294_dispense_audit", "scp087_descent_telemetry"))
		TEST_ASSERT(scp_experiment_get(exp_id), "Procedure '[exp_id]' is not registered.")
	var/datum/scp_experiment/advanced = scp_experiment_get("advanced_field_study")
	var/datum/scp_experiment/review = scp_experiment_get("comprehensive_review")
	TEST_ASSERT(advanced.required_tier == SCP_RESEARCH_EXPERT && review.required_tier == SCP_RESEARCH_FULL, "Tier capstone procedure tiers incorrect.")
	var/list/procs_017 = scp_experiments_for("017")
	var/found_017 = FALSE
	for(var/datum/scp_experiment/exp in procs_017)
		if(exp.id == "scp017_shadow_observation")
			found_017 = TRUE
			break
	TEST_ASSERT(found_017, "Signature procedure should appear for SCP-017.")

	qdel(researcher)
	pass("Node effects, fabrication economy, countermeasure coverage and new procedures validate.")
	return 1

/datum/unit_test/scp_research_phase6
	name = "SCP research phase 6: rank perks, new specializations and expanded project templates"

/datum/unit_test/scp_research_phase6/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D && D.tech_tree, "Research director/tech tree missing.")
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 6 test.")
	D.reset_round_state()
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase6"
	var/datum/researcher_profile/profile = SSresearcher_progression.get_profile(researcher.ckey)
	TEST_ASSERT(profile, "Researcher profile missing.")
	profile.xp = 0
	profile.round_active = FALSE
	profile.specialization_id = null
	profile.first_contacts = list()

	// Specializations registered.
	for(var/spec_id in list("countermeasure_engineering", "project_administration", "insight_analysis", "ethics_officer"))
		TEST_ASSERT(SSresearcher_progression.get_specialization(spec_id), "New specialization '[spec_id]' is missing.")

	// Rank thresholds: L2 300, L3 800, L4 1500, L5 2500, L6 4000, L7 6000.
	profile.xp = 300
	TEST_ASSERT(SSresearcher_progression.get_procedure_duration_mult(researcher.ckey) == 0.9, "Level 2 rank should reduce procedure duration by 10%.")
	var/list/perks = SSresearcher_progression.get_rank_perks_data(researcher.ckey)
	TEST_ASSERT(length(perks) >= 6, "Rank perks data should list all rank perks.")
	var/l2_active = FALSE
	var/l3_active = TRUE
	for(var/list/perk in perks)
		if(perk["level"] == 2)
			l2_active = perk["active"]
		if(perk["level"] == 3)
			l3_active = perk["active"]
	TEST_ASSERT(l2_active && !l3_active, "Rank perk active flags should follow level.")

	// First-contact XP bonus at L3.
	profile.xp = 800
	var/xp_before = profile.xp
	SSresearcher_progression.register_test(researcher, "017", "experiment", 0)
	TEST_ASSERT(profile.xp - xp_before > 80, "Level 3 first contact should award bonus XP.")
	profile.first_contacts = list()

	// Level 7 discovery bonus.
	profile.xp = 6000
	TEST_ASSERT(SSresearcher_progression.get_discovery_xp_mult(researcher.ckey) >= 1.25, "Level 7 should grant +25% discovery XP.")

	// New specialization effects.
	profile.xp = 0
	profile.specialization_id = "countermeasure_engineering"
	TEST_ASSERT(SSresearcher_progression.get_fabrication_discount_bonus(researcher.ckey) == 0.25, "Countermeasure Engineering should grant 25% fabrication discount.")
	TEST_ASSERT(D.get_fabrication_cost("catalog", researcher) < D.get_fabrication_cost("catalog", null), "Specialization fabrication discount should reduce user fabrication cost.")

	profile.specialization_id = "project_administration"
	profile.xp = 2500
	var/credit_mult = SSresearcher_progression.get_project_credit_mult(researcher.ckey)
	TEST_ASSERT(credit_mult > 1.19 && credit_mult < 1.21, "Project Administration + L5 should total +20% project credit (got [credit_mult]).")
	profile.xp = 4000
	var/xp_mult = SSresearcher_progression.get_project_xp_mult(researcher.ckey)
	TEST_ASSERT(xp_mult > 1.19 && xp_mult < 1.21, "Project Administration + L6 should boost project XP (got [xp_mult]).")

	profile.xp = 0
	profile.specialization_id = "insight_analysis"
	TEST_ASSERT(SSresearcher_progression.get_insight_progress_bonus(researcher.ckey) == 0.25, "Insight Analysis should grant +25% insight progress.")
	TEST_ASSERT(SSresearcher_progression.get_discovery_xp_mult(researcher.ckey) >= 1.25, "Insight Analysis should boost discovery XP.")

	profile.specialization_id = "ethics_officer"
	TEST_ASSERT(SSresearcher_progression.get_safety_recovery_mult(researcher.ckey) == 1.5, "Ethics Officer should grant +50% safety recovery.")
	TEST_ASSERT(SSresearcher_progression.get_dclass_duration_mult(researcher.ckey) == 1.25, "Ethics Officer should extend D-Class request windows by 25%.")

	// New project templates and reward fields.
	for(var/template_id in list("anomaly_deep_study", "field_medicine_trial", "rapid_response_exercise", "archive_digitization", "dclass_safety_protocol", "cross_division_trial"))
		TEST_ASSERT(get_scp_project_template(template_id), "New project template '[template_id]' is missing.")
	var/datum/scp_project_template/deep_tpl = get_scp_project_template("anomaly_deep_study")
	TEST_ASSERT(deep_tpl.requires_target && deep_tpl.reward_scp_points > 0, "Anomaly Deep Study should require a target and award SCP points.")
	var/datum/scp_project_template/archive_tpl = get_scp_project_template("archive_digitization")
	TEST_ASSERT(archive_tpl.reward_bonus_points > 0, "Archive Digitization should award bonus site points.")
	var/datum/scp_project_template/dclass_tpl = get_scp_project_template("dclass_safety_protocol")
	TEST_ASSERT(dclass_tpl.reward_buff_stat == "dclass_duration", "D-Class Safety Protocol should grant the D-Class duration buff.")

	// Complete a targeted template project and verify rewards/data.
	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research_017 = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research_017, "SCP-017 research datum missing.")
	var/points_before = research_017.research_points
	var/datum/scp_research_project/project = D.create_project_from_template("anomaly_deep_study", researcher, "017")
	TEST_ASSERT(project && project.reward_scp_points == deep_tpl.reward_scp_points, "Template project should copy reward_scp_points.")
	TEST_ASSERT(D.approve_project(project, researcher), "Project approval failed.")
	project.contributed_points = project.required_points
	D.complete_project(project)
	TEST_ASSERT(project.status == "completed", "Project should complete.")
	TEST_ASSERT(research_017.research_points > points_before, "Completed targeted project should award SCP research points.")
	var/list/tpl_data = D.get_project_templates_data()
	var/deep_data_ok = FALSE
	for(var/list/tpl in tpl_data)
		if(tpl["id"] == "anomaly_deep_study" && tpl["reward_scp_points"] > 0 && findtext(tpl["reward_text"], "SCP points"))
			deep_data_ok = TRUE
			break
	TEST_ASSERT(deep_data_ok, "Template data should expose new reward fields/text.")

	D.reset_round_state()
	SSresearcher_progression.profiles -= researcher.ckey
	if(voidling)
		qdel(voidling)
	qdel(researcher)
	pass("Rank perks, new specializations and project templates validate.")
	return 1

/datum/unit_test/scp_research_phase7
	name = "SCP research phase 7: advanced equipment, research goals/events and codex coverage"

/datum/unit_test/scp_research_phase7/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	var/datum/scp_tech_tree/tree = D.tech_tree
	TEST_ASSERT(D && tree, "Research director/tech tree missing.")

	// Advanced equipment items and catalog unlock wiring.
	TEST_ASSERT(ispath(/obj/item/device/scp_anomaly_scanner/advanced), "Advanced anomaly scanner type missing.")
	TEST_ASSERT(ispath(/obj/item/device/scp_containment_meter/advanced), "Advanced containment meter type missing.")
	var/obj/item/device/scp_anomaly_scanner/advanced/adv_scanner = new /obj/item/device/scp_anomaly_scanner/advanced(get_safe_turf())
	var/obj/item/device/scp_containment_meter/advanced/adv_meter = new /obj/item/device/scp_containment_meter/advanced(get_safe_turf())
	TEST_ASSERT(adv_scanner.scan_cooldown < 10 SECONDS && adv_scanner.scan_progress > 1, "Advanced scanner should scan faster and give extra progress.")
	TEST_ASSERT(adv_meter.show_detailed, "Advanced containment meter should enable detailed mode.")
	qdel(adv_scanner)
	qdel(adv_meter)

	var/list/added_nodes = list()
	for(var/node_id in list("prototype_machining", "automated_telemetry", "insight_anomalous_materials"))
		var/datum/scp_tech_node/node = tree.get_node(node_id)
		TEST_ASSERT(node, "Tech node '[node_id]' missing.")
		if(!node.unlocked)
			tree.unlocked_nodes[node_id] = node
			added_nodes += node
	var/list/catalog = tree.get_catalog_items()
	TEST_ASSERT(catalog[/obj/item/device/scp_anomaly_scanner/advanced], "Advanced scanner should unlock in the research catalog.")
	TEST_ASSERT(catalog[/obj/item/device/scp_containment_meter/advanced], "Advanced containment meter should unlock in the research catalog.")
	TEST_ASSERT(D.get_tech_effect("deconstruction_bonus") >= 0.5, "Anomalous Materials should boost deconstruction yield.")
	for(var/datum/scp_tech_node/temp_node in added_nodes)
		tree.unlocked_nodes.Remove(temp_node.node_id)

	// Station goals registration and polling.
	SSstation_goals.register_goal_types()
	var/has_archive_goal = FALSE
	var/has_tech_goal = FALSE
	for(var/datum/station_goal/goal in SSstation_goals.goal_pool)
		if(goal.id == "cross_anomaly_archive")
			has_archive_goal = TRUE
		if(goal.id == "research_tech_initiative")
			has_tech_goal = TRUE
	TEST_ASSERT(has_archive_goal && has_tech_goal, "New research station goals are not registered.")
	var/datum/station_goal/cross_anomaly_archive/archive_goal = new
	archive_goal.poll(SSstation_goals)
	var/discovered_count = 0
	if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
		for(var/iid in SSscp_cross_interactions.interactions)
			var/datum/cross_scp_interaction/I = SSscp_cross_interactions.interactions[iid]
			if(I && I.discovered)
				discovered_count++
	TEST_ASSERT(archive_goal.progress == discovered_count, "Cross-Anomaly Archive goal should track discovered interactions.")
	var/datum/station_goal/research_tech_initiative/tech_goal = new
	tech_goal.on_start(SSstation_goals)
	var/datum/scp_tech_node/noop_node = tree.get_node("observational_basics")
	var/added_noop = FALSE
	if(noop_node && !noop_node.unlocked)
		tree.unlocked_nodes[noop_node.node_id] = noop_node
		added_noop = TRUE
	tech_goal.poll(SSstation_goals)
	TEST_ASSERT(tech_goal.progress >= 1, "Applied Research Initiative goal should track new node unlocks.")
	if(added_noop)
		tree.unlocked_nodes.Remove(noop_node.node_id)

	// Research foundation events.
	var/datum/foundation_event/grant_event = null
	var/datum/foundation_event/symposium_event = null
	for(var/datum/foundation_event/event in SSfoundation_events.available_events)
		if(event.id == "research_funding_grant")
			grant_event = event
		if(event.id == "research_symposium")
			symposium_event = event
	TEST_ASSERT(grant_event && symposium_event, "New research foundation events are not registered.")
	var/old_pool = D.site_research_points
	D.site_research_points = 0
	grant_event.on_start()
	TEST_ASSERT(D.site_research_points > 0, "Research Funding Grant should add site research points.")
	D.site_research_points = old_pool
	D.active_buffs = list()
	symposium_event.on_start()
	TEST_ASSERT(D.get_buff_bonus("research_multiplier") >= 0.10, "Research Symposium should add a research multiplier buff.")
	D.active_buffs = list()

	// Codex coverage entries.
	var/list/new_codex_ids = list("017", "078", "080", "087", "105", "1048", "1128", "1471", "1499", "1981", "3199", "458", "714", "966", "280", "073", "076", "178", "408")
	TEST_ASSERT(SSscp_codex && SSscp_codex.manager, "Codex manager missing.")
	for(var/desg in new_codex_ids)
		TEST_ASSERT(SSscp_codex.manager.entries[desg], "Codex entry for SCP-[desg] missing.")

	pass("Advanced equipment, research goals/events and codex coverage validate.")
	return 1

/datum/unit_test/scp_research_phase8
	name = "SCP research phase 8: cooperative procedures, risk mishaps and hypothesis trial"

/datum/unit_test/scp_research_phase8/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 8 test.")
	var/datum/scp_experiment/hyp = scp_experiment_get("hypothesis_trial")
	TEST_ASSERT(hyp && hyp.second_scp_required && hyp.requires_tool == /obj/item/device/scp_anomaly_scanner, "Hypothesis Trial should require a scanner and second anomaly.")
	TEST_ASSERT(hyp.interaction_bonus > 0, "Hypothesis Trial should boost cross-interaction discovery chance.")

	// Mishap chance scales with risk and safety rating.
	var/datum/scp_experiment/low_exp = scp_experiment_get("baseline_observation")
	var/datum/scp_experiment/high_exp = scp_experiment_get("scp035_influence_trial")
	var/datum/scp_experiment/extreme_exp = scp_experiment_get("stress_assay")
	TEST_ASSERT(scp_experiment_mishap_chance(low_exp, 10) == 0, "Low-risk procedures should not trigger mishaps.")
	TEST_ASSERT(scp_experiment_mishap_chance(high_exp, 100) == 0, "High safety should prevent mishap chance.")
	TEST_ASSERT(scp_experiment_mishap_chance(high_exp, 40) > 0, "Low safety should introduce mishap chance for high-risk procedures.")
	TEST_ASSERT(scp_experiment_mishap_chance(extreme_exp, 10) >= scp_experiment_mishap_chance(high_exp, 10), "Extreme-risk procedures should have at least as much mishap risk as high-risk.")

	// Cooperative assistants detection and duration reduction.
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase8"
	researcher.job = "Researcher"
	var/mob/living/carbon/human/assistant = new /mob/living/carbon/human(T)
	assistant.ckey = "ut_research_phase8_assist"
	assistant.job = "Researcher"
	var/list/assistants = scp_experiment_assistants(researcher, "017")
	var/assist_found = FALSE
	for(var/ckey_name in assistants)
		if(ckey_name == assistant.ckey)
			assist_found = TRUE
	TEST_ASSERT(assist_found, "Nearby science colleague should be detected as a procedure assistant.")

	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 research datum missing.")
	research.research_level = SCP_RESEARCH_BASIC
	var/datum/scp_experiment/field = scp_experiment_get("field_interaction")
	TEST_ASSERT(start_scp_experiment("field_interaction", researcher, "017"), "Direct Interaction Trial should start.")
	var/datum/scp_experiment_run/run = null
	for(var/datum/scp_experiment_run/candidate in SSscp_experiments.runs)
		if(candidate.designation == "017")
			run = candidate
			break
	TEST_ASSERT(run && length(run.assistants) >= 1, "Started procedure should record assistants.")
	TEST_ASSERT(run.end_at - run.started_at < field.duration, "Assisted procedure should run faster than its base duration.")
	TEST_ASSERT(abort_scp_experiment("017", researcher), "Started procedure should abort cleanly.")

	SSresearcher_progression.profiles -= researcher.ckey
	SSresearcher_progression.profiles -= assistant.ckey
	qdel(assistant)
	qdel(researcher)
	qdel(voidling)
	pass("Cooperative assistants, mishap risk and hypothesis trial validate.")
	return 1

/datum/unit_test/scp_research_phase9
	name = "SCP research phase 9: interaction batch and remaining codex coverage"

/datum/unit_test/scp_research_phase9/start_test()
	var/datum/controller/subsystem/scp_cross_interactions/S = SSscp_cross_interactions
	TEST_ASSERT(S && S.setup_complete, "Cross-interaction subsystem missing.")
	for(var/id in list("013_999_comfort", "458_294_lunch_special", "078_012_compulsion_resonance", "087_966_night_terrors", "105_178_double_exposure", "1048_458_picnic"))
		TEST_ASSERT(S.interactions[id], "Interaction '[id]' is not registered.")
	TEST_ASSERT(length(S.interactions) >= 83, "Expected at least 83 interactions after batch, found [length(S.interactions)].")
	TEST_ASSERT(SSscp_codex && SSscp_codex.manager, "Codex manager missing.")
	for(var/desg in list("008", "013", "427", "529", "2020", "2343", "2398", "2427-3", "3008", "3349", "420-J", "5000", "399", "1102-RU"))
		TEST_ASSERT(SSscp_codex.manager.entries[desg], "Codex entry for SCP-[desg] missing.")
	pass("Interaction batch and codex coverage validate.")
	return 1

/datum/unit_test/scp_research_phase10
	name = "SCP research phase 10: signature procedure coverage batch 2"

/datum/unit_test/scp_research_phase10/start_test()
	var/list/new_procs = list(
		"scp008_pestilence_assay", "scp013_blue_lady_trial", "scp073_identity_interview",
		"scp076_sarcophagus_scan", "scp1128_water_probe", "scp1471_manifestation_log",
		"scp178_perception_trial", "scp2020_phase_survey", "scp2343_benevolence_study",
		"scp2398_kinetic_assay", "scp263_broadcast_analysis", "scp280_dark_mass_tracking",
		"scp347_stealth_calibration", "scp399_atomic_assay", "scp408_swarm_observation",
		"scp420j_psychoactive_study", "scp458_pizza_analysis", "scp500_panacea_assay",
		"scp5000_harness_test", "scp529_feline_observation", "scp714_ring_trial",
		"scp914_calibration", "scp912_armor_interview",
	)
	for(var/proc_id in new_procs)
		var/datum/scp_experiment/exp = scp_experiment_get(proc_id)
		TEST_ASSERT(exp, "Procedure '[proc_id]' is not registered.")
		TEST_ASSERT(exp.designation, "Procedure '[proc_id]' should be designations-specific.")
	var/datum/scp_experiment/pest = scp_experiment_get("scp008_pestilence_assay")
	var/datum/scp_experiment/harness = scp_experiment_get("scp5000_harness_test")
	TEST_ASSERT(pest && pest.subject_required, "Pestilence Vector Assay should require a Class-D subject.")
	TEST_ASSERT(harness && harness.requires_tool == /obj/item/device/scp_containment_meter, "Exclusion Harness Field Test should require a containment meter.")
	var/list/procs_914 = scp_experiments_for("914")
	var/found_914 = FALSE
	for(var/datum/scp_experiment/exp in procs_914)
		if(exp.id == "scp914_calibration")
			found_914 = TRUE
			break
	TEST_ASSERT(found_914, "SCP-914 calibration procedure should appear for SCP-914.")
	pass("Signature procedure coverage batch 2 validates.")
	return 1

/datum/unit_test/scp_research_phase11
	name = "SCP research phase 11: scranton anchor, fabrication/insight buffs, extra goals and events"

/datum/unit_test/scp_research_phase11/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	var/datum/scp_tech_tree/tree = D.tech_tree
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 11 test.")
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase11"

	TEST_ASSERT(ispath(/obj/item/device/scp_scranton_anchor), "Scranton reality anchor type missing.")
	var/obj/item/device/scp_scranton_anchor/anchor = new /obj/item/device/scp_scranton_anchor(T)
	TEST_ASSERT(anchor.afterattack(T, researcher, TRUE), "Scranton anchor should deploy on a floor.")
	TEST_ASSERT(anchor.deployed && area_has_active_scranton_anchor(get_area(T)), "Deployed scranton anchor should register in its area.")
	anchor.attack_self(researcher)
	TEST_ASSERT(!anchor.deployed, "Scranton anchor should fold back up.")
	qdel(anchor)

	var/datum/scp_tech_node/scranton_node = tree.get_node("scranton_prototype")
	var/added_scranton = FALSE
	if(scranton_node && !scranton_node.unlocked)
		tree.unlocked_nodes[scranton_node.node_id] = scranton_node
		added_scranton = TRUE
	TEST_ASSERT(tree.get_catalog_items()[/obj/item/device/scp_scranton_anchor], "Scranton anchor should unlock in the research catalog.")
	if(added_scranton)
		tree.unlocked_nodes.Remove(scranton_node.node_id)

	// Fabrication discount buff and insight progress buff.
	D.active_buffs = list()
	var/base_fab_cost = D.get_fabrication_cost("catalog", null)
	D.add_site_buff("ut_fab", "Test Fabrication Discount", "fabrication_discount", 0.25, 5 MINUTES)
	TEST_ASSERT(D.get_fabrication_cost("catalog", null) < base_fab_cost, "Fabrication discount buff should reduce fabrication cost.")
	TEST_ASSERT(findtext(D.get_active_buffs_data()[1]["display"], "fabrication discount"), "Buff display should describe fabrication discounts.")
	D.active_buffs = list()
	D.add_site_buff("ut_insight", "Test Insight Seminar", "insight_progress", 0.25, 5 MINUTES)
	TEST_ASSERT(D.get_buff_bonus("insight_progress") == 0.25, "Insight progress buff should be tracked.")
	D.active_buffs = list()

	// New station goals.
	SSstation_goals.register_goal_types()
	var/has_project_goal = FALSE
	var/has_insight_goal = FALSE
	for(var/datum/station_goal/goal in SSstation_goals.goal_pool)
		if(goal.id == "project_delivery")
			has_project_goal = TRUE
		if(goal.id == "insight_discovery")
			has_insight_goal = TRUE
	TEST_ASSERT(has_project_goal && has_insight_goal, "New research station goals are not registered.")
	var/datum/station_goal/project_delivery/pgoal = new
	var/datum/scp_research_project/fake_project = new
	fake_project.status = "completed"
	D.projects += fake_project
	pgoal.poll(SSstation_goals)
	TEST_ASSERT(pgoal.progress >= 1, "Project Delivery goal should track completed projects.")
	D.projects -= fake_project
	var/datum/station_goal/insight_discovery/igoal = new
	igoal.on_start(SSstation_goals)
	var/datum/scp_tech_node/insight_node = tree.get_node("insight_breach_forensics")
	var/added_insight = FALSE
	if(insight_node && !insight_node.unlocked)
		tree.unlocked_nodes[insight_node.node_id] = insight_node
		added_insight = TRUE
	igoal.poll(SSstation_goals)
	TEST_ASSERT(igoal.progress >= 1, "Insight Discovery goal should track newly unlocked insight nodes.")
	if(added_insight)
		tree.unlocked_nodes.Remove(insight_node.node_id)

	// New foundation events.
	var/datum/foundation_event/surplus_event = null
	var/datum/foundation_event/seminar_event = null
	for(var/datum/foundation_event/event in SSfoundation_events.available_events)
		if(event.id == "equipment_surplus")
			surplus_event = event
		if(event.id == "insight_seminar")
			seminar_event = event
	TEST_ASSERT(surplus_event && seminar_event, "New research foundation events are not registered.")
	D.active_buffs = list()
	surplus_event.on_start()
	TEST_ASSERT(D.get_buff_bonus("fabrication_discount") >= 0.25, "Equipment Surplus event should add a fabrication discount buff.")
	D.active_buffs = list()
	seminar_event.on_start()
	TEST_ASSERT(D.get_buff_bonus("insight_progress") >= 0.25, "Insight Seminar event should add an insight progress buff.")
	D.active_buffs = list()

	SSresearcher_progression.profiles -= researcher.ckey
	qdel(researcher)
	pass("Scranton anchor, buff hooks, station goals and events validate.")
	return 1

/datum/unit_test/scp_research_phase12
	name = "SCP research phase 12: project milestone rewards"

/datum/unit_test/scp_research_phase12/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 12 test.")
	D.reset_round_state()
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase12"
	var/datum/researcher_profile/profile = SSresearcher_progression.get_profile(researcher.ckey)
	profile.xp = 0
	profile.round_active = FALSE
	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 research datum missing.")

	var/datum/scp_research_project/project = D.create_project("Milestone Test Project", "Milestone validation.", list("017"), 100, researcher, null, null)
	TEST_ASSERT(project, "Project creation failed.")
	if(!(researcher.ckey in project.contributors))
		project.contributors += researcher.ckey
	D.approve_project(project, researcher)

	var/xp_before = profile.xp
	project.contributed_points = 30
	D.check_project_milestones(project)
	TEST_ASSERT((25 in project.milestones_reached) && !(50 in project.milestones_reached), "25% milestone should be recorded at 30% progress.")
	TEST_ASSERT(profile.xp == xp_before + project.milestone_xp, "25% milestone should award milestone XP.")
	project.contributed_points = 60
	D.check_project_milestones(project)
	TEST_ASSERT((50 in project.milestones_reached) && !(75 in project.milestones_reached), "50% milestone should be recorded at 60% progress.")
	project.contributed_points = 80
	D.check_project_milestones(project)
	TEST_ASSERT((75 in project.milestones_reached), "75% milestone should be recorded at 80% progress.")
	var/xp_after_three = profile.xp
	D.check_project_milestones(project)
	TEST_ASSERT(profile.xp == xp_after_three, "Milestone rewards should not duplicate on re-check.")
	var/list/pdata = project.get_data()
	TEST_ASSERT(islist(pdata["milestones_reached"]) && length(pdata["milestones_reached"]) == 3, "Project UI data should expose reached milestones.")
	TEST_ASSERT(findtext(project.get_reward_text(), "milestone"), "Project reward text should mention milestones.")

	D.reset_round_state()
	SSresearcher_progression.profiles -= researcher.ckey
	qdel(voidling)
	qdel(researcher)
	pass("Project milestone rewards validate.")
	return 1

/datum/unit_test/scp_research_phase13
	name = "SCP research phase 13: project anti-stacking limits and duplicate guards"

/datum/unit_test/scp_research_phase13/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	D.reset_round_state()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 13 test.")
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase13"
	TEST_ASSERT(D.get_max_active_projects() >= 1 && D.get_max_open_projects() >= D.get_max_active_projects(), "Project caps should be sensible.")

	// Duplicate target guard.
	var/datum/scp_research_project/p1 = D.create_project("Targeted Project A", "Test", list("017"), 100, researcher, null, null)
	TEST_ASSERT(p1, "First targeted project should be created.")
	var/datum/scp_research_project/p1_dup = D.create_project("Targeted Project B", "Test", list("017"), 100, researcher, null, null)
	TEST_ASSERT(!p1_dup, "Duplicate targeted project on same open SCP should be rejected.")
	TEST_ASSERT(D.last_project_error && findtext(D.last_project_error, "SCP-017"), "Duplicate target rejection should report the conflicting SCP.")

	// Duplicate template guard.
	D.reset_round_state()
	var/datum/scp_research_project/t1 = D.create_project_from_template("containment_reinforcement", researcher)
	TEST_ASSERT(t1, "First template project should be created (error: [D.last_project_error]).")
	var/datum/scp_research_project/t2 = D.create_project_from_template("containment_reinforcement", researcher)
	TEST_ASSERT(!t2, "Duplicate template project should be rejected while an instance exists.")
	TEST_ASSERT(D.last_project_error, "Duplicate template rejection should set an error message.")

	// Active project cap.
	D.reset_round_state()
	var/list/created = list()
	var/list/cap_targets = list("017", "096", "173", "682", "999")
	for(var/i in 1 to D.get_max_active_projects())
		var/desg = cap_targets[i]
		var/datum/scp_research_project/p = D.create_project("Cap Project [i]", "Test", list(desg), 100, researcher, null, null)
		TEST_ASSERT(p, "Project [i] should be created under open cap.")
		created += p
	for(var/datum/scp_research_project/proj in created)
		TEST_ASSERT(D.approve_project(proj, researcher), "Project '[proj.title]' should approve within active cap.")
	TEST_ASSERT(D.get_active_project_count() == D.get_max_active_projects(), "Active project count should match the cap.")
	var/datum/scp_research_project/over = D.create_project("Over Cap Project", "Test", list("182"), 100, researcher, null, null)
	TEST_ASSERT(over, "Could not create over-cap proposed project for test.")
	if(over)
		TEST_ASSERT(!D.approve_project(over, researcher), "Approving beyond the active project cap should fail.")
		TEST_ASSERT(D.last_project_error && findtext(D.last_project_error, "limit"), "Over-cap rejection should report the active project limit.")

	// Only one active project credits a point award (targeted beats any-SCP).
	D.reset_round_state()
	var/datum/scp_research_project/targeted = D.create_project("Credit Target", "Test", list("017"), 500, researcher, null, null)
	if(!(researcher.ckey in targeted.contributors))
		targeted.contributors += researcher.ckey
	D.approve_project(targeted, researcher)
	var/datum/scp_research_project/anyproj = new
	anyproj.id = 9999
	anyproj.title = "Any SCP Overlap"
	anyproj.required_points = 500
	anyproj.status = "active"
	D.projects += anyproj
	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 research datum missing.")
	D.on_points_earned(research, 10, "phase13_test", researcher)
	TEST_ASSERT(targeted.contributed_points > 0, "Targeted project should receive the point award.")
	TEST_ASSERT(anyproj.contributed_points == 0, "Overlapping any-SCP project should not also receive the same point award.")

	D.reset_round_state()
	SSresearcher_progression.profiles -= researcher.ckey
	qdel(voidling)
	qdel(researcher)
	pass("Project anti-stacking limits and duplicate guards validate.")
	return 1

/datum/unit_test/scp_research_phase14
	name = "SCP research phase 14: interaction batch 4, research events and counter goals"

/datum/unit_test/scp_research_phase14/start_test()
	var/datum/scp_research_director/D = GLOB.scp_research_director
	TEST_ASSERT(D, "Research director missing.")
	D.reset_round_state()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for research phase 14 test.")
	var/mob/living/carbon/human/researcher = new /mob/living/carbon/human(T)
	researcher.ckey = "ut_research_phase14"

	// New interaction registrations.
	var/datum/controller/subsystem/scp_cross_interactions/S = SSscp_cross_interactions
	for(var/id in list("013_714_bluelady_ward", "073_682_cains_curse", "076_096_abel_blade", "1048_714_bear_ward", "1128_3199_brood_tide", "2020_1499_rift", "280_096_shadow_face", "408_096_butterfly_veil", "529_966_half_cat_sense", "079_113_data_analysis"))
		TEST_ASSERT(S.interactions[id], "Interaction '[id]' is not registered.")

	// New station goals and counters.
	SSstation_goals.register_goal_types()
	var/has_cm_goal = FALSE
	var/has_verify_goal = FALSE
	for(var/datum/station_goal/goal in SSstation_goals.goal_pool)
		if(goal.id == "countermeasure_program")
			has_cm_goal = TRUE
		if(goal.id == "containment_verification")
			has_verify_goal = TRUE
	TEST_ASSERT(has_cm_goal && has_verify_goal, "New countermeasure/verification goals are not registered.")
	D.countermeasures_fabricated = 2
	D.verification_scans = 3
	var/datum/station_goal/countermeasure_program/cmgoal = new
	var/datum/station_goal/containment_verification/vgoal = new
	cmgoal.poll(SSstation_goals)
	vgoal.poll(SSstation_goals)
	TEST_ASSERT(cmgoal.progress == 2, "Countermeasure Program goal should track fabricated countermeasures.")
	TEST_ASSERT(vgoal.progress == 3, "Containment Verification Sweep goal should track verification scans.")
	D.countermeasures_fabricated = 0
	D.verification_scans = 0

	// New foundation events.
	var/datum/foundation_event/windfall_event = null
	var/datum/foundation_event/audit_event = null
	var/datum/foundation_event/exchange_event = null
	var/datum/foundation_event/shortage_event = null
	for(var/datum/foundation_event/event in SSfoundation_events.available_events)
		switch(event.id)
			if("anomalous_data_windfall")
				windfall_event = event
			if("containment_audit")
				audit_event = event
			if("research_exchange")
				exchange_event = event
			if("equipment_shortage")
				shortage_event = event
	TEST_ASSERT(windfall_event && audit_event && exchange_event && shortage_event, "New research foundation events are not registered.")

	var/mob/living/simple_animal/hostile/scp017/voidling = new /mob/living/simple_animal/hostile/scp017(T)
	var/datum/scp_research/research = GLOB.scp_research_tracker.get_research("017")
	TEST_ASSERT(research, "SCP-017 research datum missing.")
	var/pts_before = 0
	for(var/key in GLOB.scp_research_tracker.research_datums)
		var/datum/scp_research/R = GLOB.scp_research_tracker.research_datums[key]
		if(R)
			pts_before += R.research_points
	windfall_event.on_start()
	var/pts_after = 0
	for(var/key in GLOB.scp_research_tracker.research_datums)
		var/datum/scp_research/R = GLOB.scp_research_tracker.research_datums[key]
		if(R)
			pts_after += R.research_points
	TEST_ASSERT(pts_after > pts_before, "Anomalous Data Windfall should add research points to a tracked anomaly.")

	D.safety_rating = 80
	var/pool_before = D.site_research_points
	audit_event.on_start()
	TEST_ASSERT(D.safety_rating > 80, "Containment Audit should restore safety rating when no breaches are active.")
	TEST_ASSERT(D.site_research_points > pool_before, "Containment Audit should award site pool points when no breaches are active.")

	D.active_buffs = list()
	exchange_event.on_start()
	TEST_ASSERT(D.get_buff_bonus("project_xp") >= 0.25, "Research Exchange should add a project XP buff.")
	D.active_buffs = list()
	shortage_event.on_start()
	TEST_ASSERT(D.get_buff_bonus("fabrication_penalty") >= 0.25, "Equipment Shortage should add a fabrication penalty buff.")
	D.active_buffs = list()

	D.reset_round_state()
	SSresearcher_progression.profiles -= researcher.ckey
	qdel(voidling)
	qdel(researcher)
	pass("Interaction batch 4, research events and counter goals validate.")
	return 1

/datum/unit_test/scp_ai_behavior_fixes
	name = "SCP AI behavior fixes: 076 controller, 966 controller, 173 eyepod sight, 1507 flock call and obstacle clearing"

/datum/unit_test/scp_ai_behavior_fixes/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP AI behavior test.")

	var/turf/adjacent_turf = null
	for(var/d in GLOB.alldirs)
		var/turf/candidate = get_step(T, d)
		if(candidate && !candidate.density)
			adjacent_turf = candidate
			break
	TEST_ASSERT(adjacent_turf, "No adjacent turf for SCP AI behavior test.")

	var/mob/living/scp173/statue = new /mob/living/scp173(T)
	var/mob/living/simple_animal/friendly/scp131/eyepod = new(adjacent_turf)
	eyepod.dir = get_dir(adjacent_turf, T)
	TEST_ASSERT(statue.IsBeingWatched(), "SCP-173 should be watched by an eyepod looking at it.")
	eyepod.dir = turn(get_dir(adjacent_turf, T), 180)
	TEST_ASSERT(!statue.IsBeingWatched(), "SCP-173 should not be watched by an eyepod facing away.")
	var/obj/structure/scp173_cage/cage = new(T)
	statue.forceMove(cage)
	eyepod.dir = get_dir(adjacent_turf, T)
	TEST_ASSERT(statue.IsBeingWatched(), "Caged SCP-173 should be watched when an eyepod looks at the cage.")
	qdel(eyepod)
	qdel(cage)
	qdel(statue)

	var/datum/controller/subsystem/foundation_events/foundation = SSfoundation_events
	TEST_ASSERT(foundation, "Foundation events subsystem missing.")
	var/old_override = foundation.scp_lowpop_override
	foundation.scp_lowpop_override = TRUE
	var/mob/living/scp076/abel = new /mob/living/scp076(T)
	TEST_ASSERT(istype(abel.ai_controller, /datum/ai_controller/scp076), "SCP-076 did not initialize its controller.")
	var/mob/living/carbon/human/target = new /mob/living/carbon/human(T)
	target.a_intent = I_HURT
	abel.ai_controller.next_process = 0
	abel.ai_controller.process()
	TEST_ASSERT(!abel.ai_controller.get_blackboard_value(AI_BB_TARGET), "Dormant SCP-076 AI should not acquire targets.")
	TEST_ASSERT(!abel.is_valid_ai_target(target), "Dormant SCP-076 should reject AI targets.")
	abel.current_state = "active"
	abel.SetParalysis(0)
	target.a_intent = I_HELP
	TEST_ASSERT(!abel.is_valid_ai_target(target), "SCP-076 should reject unworthy humans.")
	target.a_intent = I_HURT
	TEST_ASSERT(abel.is_valid_ai_target(target), "SCP-076 should accept a hostile human as a worthy opponent.")
	var/brute_before = target.getBruteLoss()
	abel.ai_controller.next_process = 0
	abel.ai_controller.process()
	TEST_ASSERT(abel.ai_controller.get_blackboard_value(AI_BB_TARGET) == target, "Active SCP-076 AI should acquire a worthy opponent.")
	TEST_ASSERT(target.getBruteLoss() > brute_before, "Active SCP-076 AI should strike an adjacent worthy opponent.")
	qdel(target)
	qdel(abel)
	foundation.scp_lowpop_override = old_override

	var/mob/living/scp/scp966/sleeper = new /mob/living/scp/scp966(T)
	TEST_ASSERT(istype(sleeper.ai_controller, /datum/ai_controller/scp966), "SCP-966 should use its dedicated sleep-hunter AI controller.")
	qdel(sleeper)

	var/mob/living/simple_animal/hostile/retaliate/scp1507/flock_leader = new(T)
	var/mob/living/simple_animal/hostile/retaliate/scp1507/responder = new(adjacent_turf)
	var/mob/living/carbon/human/lure = new /mob/living/carbon/human(T)
	flock_leader.ai_controller.set_blackboard_key(AI_BB_TARGET, lure)
	flock_leader.FlockCall()
	TEST_ASSERT(responder.ai_controller.get_blackboard_value(AI_BB_TARGET) == lure, "SCP-1507 FlockCall should relay the target to nearby flamingos.")
	SSweather.set_weather(T.z, "Clear")
	responder.ai_controller.clear_blackboard_key(AI_BB_TARGET)
	flock_leader.next_flock_call = 0
	flock_leader.Life()
	TEST_ASSERT(responder.ai_controller.get_blackboard_value(AI_BB_TARGET) == lure, "SCP-1507 Life should relay an active target through FlockCall.")
	qdel(lure)
	qdel(responder)
	qdel(flock_leader)

	var/obj/structure/window/W = new(adjacent_turf)
	TEST_ASSERT(W.density, "Test window should block movement.")
	var/window_health = W.get_current_health()
	var/mob/living/carbon/human/pawn = new /mob/living/carbon/human(T)
	var/datum/bt_node/action/move_to_key/mover = new
	TEST_ASSERT(mover.clear_obstacle(pawn, adjacent_turf), "clear_obstacle should handle a window for non-simple mobs.")
	TEST_ASSERT(QDELETED(W) || W.get_current_health() < window_health, "Non-simple mobs should damage an obstacle they clear.")
	qdel(pawn)
	qdel(W)

	pass("SCP AI behavior fixes validate: 076, 966, 173, 1507 and obstacle clearing.")
	return 1

/datum/unit_test/scp_ai_movement_perception
	name = "SCP AI movement and perception: IMove cooldowns, glide, path generations, reactions and target memory"

/datum/unit_test/scp_ai_movement_perception/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP AI movement test.")
	var/turf/free_turf = null
	for(var/d in GLOB.alldirs)
		var/turf/candidate = get_step(T, d)
		if(!candidate || candidate.density)
			continue
		var/blocked = FALSE
		for(var/atom/A in candidate)
			if(A.density)
				blocked = TRUE
				break
		if(!blocked)
			free_turf = candidate
			break
	TEST_ASSERT(free_turf, "No free adjacent turf for SCP AI movement test.")

	var/mob/living/simple_animal/hostile/creature/subject = new /mob/living/simple_animal/hostile/creature(T)
	subject.melee_attack_delay = 0
	TEST_ASSERT(subject.ai_controller, "Generic hostile did not initialize a controller.")
	var/datum/ai_controller/controller = subject.ai_controller
	var/expected_delay = max(1, subject.movement_delay())
	TEST_ASSERT(controller.move_to_turf(free_turf) == MOVEMENT_SUCCESSFUL, "Controller movement should succeed on a clear tile.")
	TEST_ASSERT(get_turf(subject) == free_turf, "Controller movement should actually move the mob.")
	TEST_ASSERT(subject.glide_size == ADJUSTED_GLIDE_SIZE(expected_delay), "Controller movement should set glide_size from movement delay.")
	TEST_ASSERT(controller.move_to_turf(T) == MOVEMENT_ON_COOLDOWN, "Movement should respect the movement handler cooldown.")
	TEST_ASSERT(get_turf(subject) == free_turf, "Mob should not move while on movement cooldown.")

	var/mob/living/carbon/human/attacker = new /mob/living/carbon/human(T)
	attacker.a_intent = I_HURT
	subject.ai_react_to_attack(attacker)
	TEST_ASSERT(controller.get_blackboard_value(AI_BB_TARGET) == attacker, "Being attacked should immediately set the controller target.")
	TEST_ASSERT(controller.get_blackboard_value(AI_BB_LAST_SEEN) == get_turf(attacker), "Being attacked should record the attacker's last seen turf.")
	TEST_ASSERT(controller.next_process == 0, "Being attacked should wake the controller immediately.")
	controller.current_path = list(T)
	controller.path_pending = TRUE
	controller.path_generation = 7
	controller.build_path(attacker, 6)
	TEST_ASSERT(controller.path_pending && controller.current_path && controller.current_path[1] == T, "Stale async paths should not overwrite a newer pending request.")
	controller.build_path(attacker, 7)
	TEST_ASSERT(!controller.path_pending, "Current path generation should clear path_pending.")
	var/brute_before = attacker.getBruteLoss()
	controller.next_process = 0
	controller.process()
	TEST_ASSERT(controller.get_blackboard_value(AI_BB_TARGET) == attacker, "Controller should keep an adjacent attacker as target.")
	TEST_ASSERT(attacker.getBruteLoss() > brute_before, "Controller should retaliate against an adjacent attacker.")
	qdel(attacker)
	qdel(subject)

	var/mob/living/simple_animal/hostile/scp2427_3/spider = new /mob/living/simple_animal/hostile/scp2427_3(T)
	TEST_ASSERT(spider.ai_controller, "SCP-2427-3 did not initialize a controller.")
	spider.is_sleeping = TRUE
	TEST_ASSERT(spider.ai_controller.move_to_turf(free_turf) == MOVEMENT_ON_COOLDOWN, "SCP-2427-3 sleeping IMove override should block controller movement.")
	TEST_ASSERT(get_turf(spider) == T, "Sleeping SCP-2427-3 should not move.")
	qdel(spider)

	var/mob/living/carbon/human/scp082/gourmand = new /mob/living/carbon/human/scp082(T)
	var/mob/living/carbon/human/assailant = new /mob/living/carbon/human(free_turf)
	gourmand.attack_generic(assailant, 1, "punches")
	TEST_ASSERT(gourmand.ai_controller && gourmand.ai_controller.get_blackboard_value(AI_BB_TARGET) == assailant, "Human SCP damage should wake and target its attacker controller.")
	TEST_ASSERT(gourmand.ai_controller.next_process == 0, "Human SCP controller should wake immediately on damage.")
	qdel(assailant)
	qdel(gourmand)

	var/mob/living/scp173/statue = new /mob/living/scp173(T)
	TEST_ASSERT(istype(statue.ai_controller, /datum/ai_controller/scp173), "SCP-173 should initialize its fast watch-aware controller.")
	TEST_ASSERT(statue.ai_controller.move_interval == 2, "SCP-173 controller should use a smooth fast step interval.")
	qdel(statue)

	var/mob/living/scp096/sad = new /mob/living/scp096(T)
	TEST_ASSERT(istype(sad.ai_controller, /datum/ai_controller/scp096), "SCP-096 should initialize its fast chase controller.")
	TEST_ASSERT(sad.ai_controller.move_interval == 2, "SCP-096 controller should use a smooth fast step interval.")
	qdel(sad)

	var/mob/living/scp/scp966/sleeper = new /mob/living/scp/scp966(T)
	var/mob/living/carbon/human/drowsy = new /mob/living/carbon/human(T)
	drowsy.adjust_drowsiness(20 SECONDS)
	TEST_ASSERT(istype(sleeper.ai_controller, /datum/ai_controller/scp966), "SCP-966 should use its dedicated controller.")
	TEST_ASSERT(sleeper.ai_find_drowsy_target() == drowsy, "SCP-966 should prioritize drowsy prey.")
	var/drowsy_brute = drowsy.getBruteLoss()
	sleeper.next_ai_attack = 0
	sleeper.ai_attack_drowsy(drowsy)
	TEST_ASSERT(drowsy.getBruteLoss() > drowsy_brute, "SCP-966 should slash drowsy prey in melee range.")
	qdel(drowsy)
	qdel(sleeper)

	var/mob/living/scp/scp1048/bear = new /mob/living/scp/scp1048(T)
	TEST_ASSERT(istype(bear.ai_controller, /datum/ai_controller/scp1048), "SCP-1048 should use its dedicated controller.")
	qdel(bear)

	var/mob/living/scp/scp3008_staff/staff = new /mob/living/scp/scp3008_staff(T)
	TEST_ASSERT(istype(staff.ai_controller, /datum/ai_controller/scp3008_staff), "SCP-3008 staff should use its dedicated controller.")
	qdel(staff)

	var/mob/living/scp513_1/stalker = new /mob/living/scp513_1(T)
	TEST_ASSERT(istype(stalker.ai_controller, /datum/ai_controller/scp513_1), "SCP-513-1 should use its dedicated smooth stalker controller.")
	qdel(stalker)

	var/mob/living/scp/scp3199/guardian = new /mob/living/scp/scp3199(T)
	var/mob/living/scp/scp3199/hatchling = new /mob/living/scp/scp3199(T)
	TEST_ASSERT(istype(guardian.ai_controller, /datum/ai_controller/scp3199), "SCP-3199 should use its dedicated controller.")
	hatchling.scp_health = 20
	TEST_ASSERT(guardian.ai_protect_hatchlings_check(guardian.ai_controller), "SCP-3199 should react to a wounded hatchling.")
	TEST_ASSERT(hatchling.scp_health > 20, "SCP-3199 should protect and heal a wounded hatchling.")
	qdel(hatchling)
	qdel(guardian)

	var/turf/space_turf = get_space_turf()
	TEST_ASSERT(space_turf, "No space turf for hearing/alert test.")
	var/turf/space_adj = get_step(space_turf, EAST)
	if(!space_adj)
		space_adj = get_step(space_turf, NORTH)
	TEST_ASSERT(space_adj, "No adjacent space turf for hearing/alert test.")
	for(var/mob/living/M in GLOB.living_mob_list_)
		M.noise_level = 0
	var/mob/living/simple_animal/hostile/creature/caller_creature = new /mob/living/simple_animal/hostile/creature(space_turf)
	var/mob/living/simple_animal/hostile/creature/ally_creature = new /mob/living/simple_animal/hostile/creature(space_adj)
	var/mob/living/carbon/human/noisy_human = new /mob/living/carbon/human(space_adj)
	noisy_human.make_noise(8)
	TEST_ASSERT(caller_creature.ai_controller.find_heard_target(5) == noisy_human, "AI should hear and locate a noisy target without seeing it.")
	caller_creature.ai_react_to_attack(noisy_human)
	TEST_ASSERT(caller_creature.ai_controller.last_attacker == noisy_human, "AI should remember its most recent attacker.")
	TEST_ASSERT(ally_creature.ai_controller.get_blackboard_value(AI_BB_TARGET) == noisy_human, "Allied AI should be alerted when a pack member is attacked.")
	qdel(noisy_human)
	qdel(ally_creature)
	qdel(caller_creature)

	pass("SCP AI movement and perception validate.")
	return 1

/datum/unit_test/scp106_map_diag
	name = "SCP-106 map spawn state: map-spawned human SCPs stay conscious and controller-active"

/datum/unit_test/scp106_map_diag/start_test()
	var/found_106 = FALSE
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /mob/living/carbon/human/scp106))
			found_106 = TRUE
			var/mob/living/carbon/human/scp106/map_oldman = A
			var/datum/ai_controller/scp106/map_ai = map_oldman.ai_controller
			TEST_ASSERT(map_oldman.stat == CONSCIOUS, "Map-spawned SCP-106 should be conscious, not SSD-asleep.")
			TEST_ASSERT(!map_oldman.incapacitated(), "Map-spawned SCP-106 should not be incapacitated.")
			TEST_ASSERT(map_ai && !map_ai.paused && (map_ai in SSai_controllers.active), "Map-spawned SCP-106 controller should be active and unpaused.")
			TEST_ASSERT(map_ai.behavior, "Map-spawned SCP-106 controller should have behavior initialized.")
	TEST_ASSERT(found_106, "No map-spawned SCP-106 found in GLOB.SCP_list.")
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /mob/living/carbon/human/scp049) || istype(A, /mob/living/carbon/human/scp082))
			var/mob/living/carbon/human/human_scp = A
			TEST_ASSERT(human_scp.stat == CONSCIOUS && !human_scp.incapacitated(), "Map-spawned human SCP [human_scp.type] should stay conscious and not SSD-asleep.")
	pass("Map-spawned human SCPs stay conscious with active AI controllers.")
	return 1

/datum/unit_test/scp106_unphase_doafter
	name = "SCP-106 wall unphase completes during do_after and exits onto floor"
	async = 1
	var/mob/living/carbon/human/scp106/oldman
	var/turf/wall_turf
	var/check_at = 0

/datum/unit_test/scp106_unphase_doafter/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-106 unphase test.")
	oldman = new /mob/living/carbon/human/scp106(T)
	for(var/turf/simulated/wall/candidate_wall in range(15, T))
		if(oldman.scp106_find_wall_exit(candidate_wall))
			wall_turf = candidate_wall
			break
	TEST_ASSERT(wall_turf, "No wall with open exit found for SCP-106 unphase test.")
	oldman.WallEye.possess(oldman)
	oldman.WallEye.forceMove(wall_turf)
	oldman.forceMove(oldman.WallEye)
	oldman.phasing = TRUE
	INVOKE_ASYNC(oldman, TYPE_PROC_REF(/mob/living/carbon/human/scp106, wall_unphase), 1)
	check_at = world.time + 3 SECONDS
	return 1

/datum/unit_test/scp106_unphase_doafter/check_result()
	if(world.time < check_at)
		return 0
	TEST_ASSERT(!oldman.phasing, "SCP-106 unphase do_after should complete and clear phasing.")
	TEST_ASSERT(get_turf(oldman) != wall_turf && isfloor(get_turf(oldman)), "SCP-106 unphase should exit onto an open floor.")
	var/mob/living/carbon/human/scp106/subject = oldman
	oldman = null
	qdel(subject)
	pass("SCP-106 unphase do_after completes and exits onto floor.")
	return 1

/datum/unit_test/scp106_ai_runtime
	name = "SCP-106 AI runtime: controller acquires targets and uses skills"

/datum/unit_test/scp106_ai_runtime/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-106 AI runtime test.")
	var/turf/adjacent_turf = null
	for(var/d in GLOB.alldirs)
		var/turf/candidate = get_step(T, d)
		if(!candidate || candidate.density)
			continue
		var/blocked = FALSE
		for(var/atom/A in candidate)
			if(A.density)
				blocked = TRUE
				break
		if(!blocked)
			adjacent_turf = candidate
			break
	TEST_ASSERT(adjacent_turf, "No free adjacent turf for SCP-106 AI test.")
	var/datum/controller/subsystem/foundation_events/foundation = SSfoundation_events
	TEST_ASSERT(foundation, "Foundation events subsystem missing.")
	var/old_override = foundation.scp_lowpop_override
	foundation.scp_lowpop_override = TRUE
	var/mob/living/carbon/human/scp106/oldman = new /mob/living/carbon/human/scp106(T)
	TEST_ASSERT(istype(oldman.ai_controller, /datum/ai_controller/scp106), "SCP-106 did not initialize its controller.")
	var/datum/ai_controller/scp106/oldman_ai = oldman.ai_controller
	TEST_ASSERT(!oldman.incapacitated(), "SCP-106 should not be incapacitated at spawn.")
	var/mob/living/carbon/human/victim = new /mob/living/carbon/human(adjacent_turf)
	oldman_ai.next_process = 0
	oldman_ai.process()
	TEST_ASSERT(oldman_ai.get_blackboard_value(AI_BB_TARGET) == victim, "SCP-106 AI should acquire a nearby human target.")
	TEST_ASSERT(oldman_ai.last_skill_used == "strike", "SCP-106 AI should strike an adjacent target.")
	TEST_ASSERT(victim.weakened > 0 || !victim.loc || istype(get_area(victim), oldman.pocket_dimension_area_type), "SCP-106 strike should weaken or warp its target.")
	TEST_ASSERT(oldman.scp106_ai_range >= 25, "SCP-106 should sense prey across its containment complex.")
	var/turf/far_turf = locate(T.x + 20 <= world.maxx ? T.x + 20 : T.x - 20, T.y, T.z)
	if(!far_turf)
		far_turf = locate(T.x, T.y + 20 <= world.maxy ? T.y + 20 : T.y - 20, T.z)
	TEST_ASSERT(far_turf, "No far turf for SCP-106 sensing test.")
	victim.stat = DEAD
	var/mob/living/carbon/human/far_victim = new /mob/living/carbon/human(far_turf)
	TEST_ASSERT(oldman.scp106_find_prey(oldman.scp106_ai_range) == far_victim, "SCP-106 should sense prey through walls at extended range.")
	var/turf/wall_turf = null
	var/turf/wall_exit = null
	for(var/turf/simulated/wall/candidate_wall in range(15, T))
		var/turf/candidate_exit = oldman.scp106_find_wall_exit(candidate_wall)
		if(candidate_exit)
			wall_turf = candidate_wall
			wall_exit = candidate_exit
			break
	TEST_ASSERT(wall_turf && wall_exit, "No wall with an open exit tile found near SCP-106 test.")
	TEST_ASSERT(!wall_exit.density && isfloor(wall_exit), "SCP-106 wall exit should be an open floor turf.")
	oldman.WallEye.possess(oldman)
	oldman.WallEye.forceMove(wall_turf)
	oldman.forceMove(oldman.WallEye)
	oldman.phasing = TRUE
	oldman.wall_unphase(0)
	TEST_ASSERT(!oldman.phasing, "SCP-106 should leave phasing state after wall_unphase.")
	TEST_ASSERT(get_turf(oldman) != wall_turf && isfloor(get_turf(oldman)), "SCP-106 should emerge onto an open floor tile instead of staying in the wall.")
	qdel(far_victim)
	qdel(victim)
	qdel(oldman)
	foundation.scp_lowpop_override = old_override
	pass("SCP-106 AI runtime acquires targets and uses skills.")
	return 1

/datum/foundation_event/typed_field_test
	id = "typed_field_test"
	name = "Typed field test"
	customizable = TRUE
	var/test_number = 5
	var/test_string = "initial"
	var/test_bool = FALSE
	var/test_select = "alpha"
	var/list/test_list = list()

/datum/foundation_event/typed_field_test/get_custom_fields()
	return list(
		list("key" = "number", "label" = "Number", "type" = "number", "value" = test_number, "min" = 0, "max" = 10, "step" = 1),
		list("key" = "string", "label" = "String", "type" = "string", "value" = test_string, "max_length" = 16),
		list("key" = "bool", "label" = "Bool", "type" = "bool", "value" = test_bool),
		list("key" = "select", "label" = "Select", "type" = "select", "value" = test_select, "options" = list("alpha", "beta")),
		list("key" = "list", "label" = "List", "type" = "list", "value" = test_list),
	)

/datum/foundation_event/typed_field_test/set_custom_value(key, value)
	switch(key)
		if("number")
			test_number = value
			return TRUE
		if("string")
			test_string = value
			return TRUE
		if("bool")
			test_bool = value
			return TRUE
		if("select")
			test_select = value
			return TRUE
		if("list")
			test_list = value
			return TRUE
	return FALSE

/datum/unit_test/scp_amnestic_system
	name = "SCP amnestic system: dispenser, injector, implant, gas vent, surgery steps"

/datum/unit_test/scp_amnestic_system/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for amnestic test.")

	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	TEST_ASSERT(H.humanStageHandler, "Human missing stage handler.")
	TEST_ASSERT(H.sanity, "Human missing sanity datum.")
	H.humanStageHandler.setStage("BlueLady", 2)
	H.humanStageHandler.setStage("513_victim", 1)
	H.sanity.hallucination_level = 50
	H.sanity.insanity_level = 40
	apply_amnestic_effects(H, AMNESTIC_CLASS_C)
	TEST_ASSERT(H.humanStageHandler.getStage("BlueLady") == 0, "Class-C amnestics should cure Bluelady stage 2.")
	TEST_ASSERT(H.humanStageHandler.getStage("513_victim") == 0, "Class-C amnestics should cure SCP-513.")
	TEST_ASSERT(H.sanity.hallucination_level < 50, "Class-C amnestics should reduce hallucination level.")
	TEST_ASSERT(H.sanity.insanity_level < 40, "Class-C amnestics should reduce insanity level.")

	var/obj/machinery/amnestic_dispenser/dispenser = new /obj/machinery/amnestic_dispenser(T)
	TEST_ASSERT(dispenser, "Failed to create amnestic dispenser.")
	dispenser.selected_class = AMNESTIC_CLASS_B
	var/b_stock_before = dispenser.amnestic_stock_b
	TEST_ASSERT(dispenser.dispense_injector(H), "Dispenser failed to dispense an injector.")
	TEST_ASSERT(dispenser.amnestic_stock_b == b_stock_before - 1, "Dispenser should consume Class-B stock.")
	var/obj/item/reagent_containers/syringe/amnestic/injector
	for(var/obj/item/reagent_containers/syringe/amnestic/candidate in H.contents)
		injector = candidate
		break
	if(!injector)
		for(var/obj/item/reagent_containers/syringe/amnestic/candidate in T.contents)
			injector = candidate
			break
	TEST_ASSERT(injector && injector.amnestic_class == AMNESTIC_CLASS_B, "Dispensed injector missing or wrong class.")
	if(injector)
		qdel(injector)
	dispenser.dispense_cooldown = 0
	dispenser.selected_class = AMNESTIC_CLASS_A
	var/a_stock_before = dispenser.amnestic_stock_a
	H.humanStageHandler.setStage("BlueLady", 2)
	TEST_ASSERT(dispenser.administer_amnestic(H, H), "Dispenser failed to administer amnestics.")
	TEST_ASSERT(dispenser.amnestic_stock_a == a_stock_before - 1, "Dispenser should consume Class-A stock.")
	TEST_ASSERT(H.humanStageHandler.getStage("BlueLady") == 0, "Dispenser administration should cure Bluelady stage 2.")

	var/mob/living/carbon/human/H2 = new /mob/living/carbon/human(T)
	H2.humanStageHandler.setStage("BlueLady", 2)
	var/obj/item/reagent_containers/syringe/amnestic/manual_injector = new /obj/item/reagent_containers/syringe/amnestic(T)
	manual_injector.amnestic_class = AMNESTIC_CLASS_A
	manual_injector.afterattack(H2, H2, TRUE)
	TEST_ASSERT(H2.humanStageHandler.getStage("BlueLady") == 0, "Injector should cure Bluelady stage 2.")
	TEST_ASSERT(QDELETED(manual_injector), "Injector should be consumed on use.")

	var/mob/living/carbon/human/H3 = new /mob/living/carbon/human(T)
	H3.humanStageHandler.setStage("BlueLady", 2)
	var/obj/item/implant/amnestic/implant = new /obj/item/implant/amnestic(H3)
	implant.imp_in = H3
	implant.implanted = TRUE
	implant.amnestic_class = AMNESTIC_CLASS_A
	TEST_ASSERT(implant.activate(), "Amnestic implant should activate for a human.")
	TEST_ASSERT(H3.humanStageHandler.getStage("BlueLady") == 0, "Amnestic implant should cure Bluelady stage 2.")
	TEST_ASSERT(QDELETED(implant), "Amnestic implant should be consumed on activation.")

	var/mob/living/carbon/human/H4 = new /mob/living/carbon/human(T)
	H4.humanStageHandler.setStage("BlueLady", 2)
	var/obj/machinery/amnestic_gas_vent/vent = new /obj/machinery/amnestic_gas_vent(T)
	vent.release_gas()
	TEST_ASSERT(H4.humanStageHandler.getStage("BlueLady") == 0, "Gas vent should administer Class-A amnestics in range.")

	var/decl/surgery_step/anomalous_purge/purge_step = new /decl/surgery_step/anomalous_purge
	var/decl/surgery_step/memetic_shielding/shield_step = new /decl/surgery_step/memetic_shielding
	TEST_ASSERT(purge_step && purge_step.name, "Anomalous purge surgery step missing.")
	TEST_ASSERT(shield_step && shield_step.name, "Memetic shielding surgery step missing.")

	qdel(vent)
	qdel(dispenser)
	qdel(H)
	qdel(H2)
	qdel(H3)
	qdel(H4)
	pass("Amnestic dispenser, injector, implant, gas vent, and surgery steps work.")
	return 1

/datum/unit_test/scp148_telekill_shielding
	name = "SCP-148 telekill shielding: gear, status effects, trait, material, cognitohazard protection"

/datum/unit_test/scp148_telekill_shielding/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for telekill test.")

	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	TEST_ASSERT(H.get_telekill_shield_level() == TELEKILL_SHIELD_NONE, "Unaffected human should have no telekill shielding.")
	var/obj/item/clothing/head/helmet/telekill/helmet = new /obj/item/clothing/head/helmet/telekill(T)
	var/obj/item/clothing/suit/armor/vest/telekill/vest = new /obj/item/clothing/suit/armor/vest/telekill(T)
	H.head = helmet
	TEST_ASSERT(H.get_telekill_shield_level() == TELEKILL_SHIELD_PARTIAL, "Telekill helmet should grant partial shielding.")
	H.wear_suit = vest
	TEST_ASSERT(H.get_telekill_shield_level() == TELEKILL_SHIELD_FULL, "Telekill helmet and vest together should grant full shielding.")
	apply_cognitohazard_exposure(H, 25, "unit_test")
	var/datum/status_effect/cognitohazard_exposure/exposure = H.has_status_effect(/datum/status_effect/cognitohazard_exposure)
	TEST_ASSERT(exposure, "Cognitohazard exposure status effect missing.")
	if(exposure)
		TEST_ASSERT(exposure.protection_level >= COGNITOHAZARD_PROTECTION_FULL, "Full telekill gear should give full cognitohazard protection.")

	var/mob/living/carbon/human/H2 = new /mob/living/carbon/human(T)
	H2.apply_status_effect(/datum/status_effect/telekill_shield)
	TEST_ASSERT(H2.get_telekill_shield_level() == TELEKILL_SHIELD_PARTIAL, "Telekill aura should grant partial shielding.")
	H2.apply_status_effect(/datum/status_effect/telekill_shield/strong)
	TEST_ASSERT(H2.get_telekill_shield_level() == TELEKILL_SHIELD_FULL, "Strong telekill shielding should grant full shielding.")

	var/mob/living/carbon/human/H3 = new /mob/living/carbon/human(T)
	ADD_TRAIT(H3, TRAIT_MEMETIC_SHIELDING, "unit_test")
	TEST_ASSERT(H3.get_telekill_shield_level() == TELEKILL_SHIELD_FULL, "Surgical memetic shielding trait should grant full shielding.")

	var/obj/item/stack/material/telekill/stack = new /obj/item/stack/material/telekill(T, 5)
	TEST_ASSERT(stack.material && stack.material.name == MATERIAL_TELEKILL, "Telekill stack should initialize with the telekill material.")
	TEST_ASSERT(stack.amount == 5, "Telekill stack should preserve the requested amount.")
	qdel(stack)

	var/obj/item/storage/box/telekill_kit/kit = new /obj/item/storage/box/telekill_kit(T)
	TEST_ASSERT(kit, "Telekill kit failed to initialize.")
	TEST_ASSERT(length(kit.contents) >= 2, "Telekill kit should contain equipment.")
	qdel(kit)

	H.head = null
	H.wear_suit = null
	qdel(helmet)
	qdel(vest)
	qdel(H)
	qdel(H2)
	qdel(H3)
	pass("Telekill gear, status effects, trait, stack material, and kit work.")
	return 1

/datum/unit_test/event_custom_field_types
	name = "Foundation event controller: typed custom field coercion"

/datum/unit_test/event_custom_field_types/start_test()
	var/datum/foundation_event/typed_field_test/E = new /datum/foundation_event/typed_field_test
	TEST_ASSERT(E.apply_custom_value("number", "7"), "Numeric string should coerce for number field.")
	TEST_ASSERT(E.test_number == 7, "Number field should receive coerced value.")
	TEST_ASSERT(E.apply_custom_value("string", "hello"), "String field should accept text.")
	TEST_ASSERT(E.test_string == "hello", "String field should store text.")
	TEST_ASSERT(E.apply_custom_value("string", "12345678901234567890"), "Long string should be accepted and truncated.")
	TEST_ASSERT(length(E.test_string) <= 16, "Long string should be truncated to max_length.")
	TEST_ASSERT(E.apply_custom_value("bool", "true"), "Truthy string should coerce for bool field.")
	TEST_ASSERT(E.test_bool == TRUE, "Bool field should become TRUE.")
	TEST_ASSERT(E.apply_custom_value("bool", 0), "Zero should coerce to FALSE for bool field.")
	TEST_ASSERT(E.test_bool == FALSE, "Bool field should become FALSE.")
	TEST_ASSERT(E.apply_custom_value("select", "beta"), "Valid select option should be accepted.")
	TEST_ASSERT(E.test_select == "beta", "Select field should store selected option.")
	TEST_ASSERT(!E.apply_custom_value("select", "gamma"), "Invalid select option should be rejected.")
	TEST_ASSERT(E.apply_custom_value("list", "one, two, three"), "Comma-separated text should coerce to list.")
	TEST_ASSERT(length(E.test_list) == 3, "List field should contain three entries.")
	TEST_ASSERT(E.test_list[2] == "two", "List field should trim entries.")
	TEST_ASSERT(!E.apply_custom_value("missing", "x"), "Unknown custom field should be rejected.")

	var/datum/foundation_event/security_screening/SS = new /datum/foundation_event/security_screening
	var/list/scope_field = SS.get_custom_field_descriptor("screening_scope")
	var/list/anonymous_field = SS.get_custom_field_descriptor("anonymous")
	TEST_ASSERT(scope_field && scope_field["type"] == "select", "Security screening scope should be a select field.")
	TEST_ASSERT(anonymous_field && anonymous_field["type"] == "bool", "Security screening anonymous flag should be a bool field.")
	TEST_ASSERT(SS.apply_custom_value("screening_scope", "all"), "Security screening scope should accept all.")
	TEST_ASSERT(SS.screening_scope == "all", "Security screening scope should update.")
	TEST_ASSERT(!SS.apply_custom_value("screening_scope", "invalid"), "Security screening scope should reject invalid values.")
	TEST_ASSERT(SS.apply_custom_value("anonymous", "1"), "Security screening anonymous flag should accept 1.")
	TEST_ASSERT(SS.anonymous == TRUE, "Security screening anonymous flag should update.")

	var/datum/foundation_event/research_funding_grant/RF = new /datum/foundation_event/research_funding_grant
	var/list/grant_source_field = RF.get_custom_field_descriptor("grant_source")
	TEST_ASSERT(grant_source_field && grant_source_field["type"] == "string", "Grant source should be a string field.")
	TEST_ASSERT(RF.apply_custom_value("grant_source", "Unit Test Board"), "Grant source should accept text.")
	TEST_ASSERT(RF.grant_source == "Unit Test Board", "Grant source should update.")
	TEST_ASSERT(RF.apply_custom_value("grant_points", "150"), "Grant points should still accept numeric strings.")
	TEST_ASSERT(RF.grant_points == 150, "Grant points should update.")

	qdel(E)
	qdel(SS)
	qdel(RF)
	pass("Typed custom event fields coerce and validate values.")
	return 1

/datum/unit_test/scp_content_2343_2020
	name = "SCP-2343 deals/tricks and SCP-2020 narrative content"

/datum/unit_test/scp_content_2343_2020/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-2343/2020 test.")
	var/mob/living/carbon/human/scp343/scp2343/trickster = new /mob/living/carbon/human/scp343/scp2343(T)
	var/mob/living/carbon/human/target = new /mob/living/carbon/human(T)
	target.ckey = "ut_scp2343_target"
	var/victim_key = target.ckey
	trickster.active_deals[victim_key] = list("victim" = target, "type" = 1, "timer" = world.time + 60 SECONDS, "accepted" = FALSE)
	target.adjustBruteLoss(30)
	TEST_ASSERT(trickster.accept_deal(target), "SCP-2343 should accept a pending deal.")
	var/list/deal = trickster.active_deals[victim_key]
	TEST_ASSERT(deal && deal["accepted"] == TRUE, "SCP-2343 deal should be marked accepted.")
	trickster.ironic_backfires = 0
	trickster.trigger_deal_backfire(target, deal)
	TEST_ASSERT(trickster.ironic_backfires == 1, "SCP-2343 backfire should increment counter.")
	var/list/trickster_status = trickster.get_status_tab_items()
	TEST_ASSERT(islist(trickster_status) && length(trickster_status) > 0, "SCP-2343 status tab items missing.")

	var/mob/living/carbon/human/scp2020/artie = new /mob/living/carbon/human/scp2020(T)
	artie.update_narrative_phase()
	TEST_ASSERT(artie.narrative_phase, "SCP-2020 narrative phase should be set.")
	artie.narrative_cooldown = 0
	artie.give_dramatic_speech()
	TEST_ASSERT(artie.dramatic_speeches == 1, "SCP-2020 dramatic speech should increment counter.")
	artie.narrative_cooldown = 0
	artie.identify_cliche()
	TEST_ASSERT(artie.cliche_count >= 1, "SCP-2020 cliche identification should increment counter.")
	var/list/artie_status = artie.get_status_tab_items()
	TEST_ASSERT(islist(artie_status) && length(artie_status) > 0, "SCP-2020 status tab items missing.")

	qdel(artie)
	qdel(trickster)
	qdel(target)
	pass("SCP-2343 deals/tricks and SCP-2020 narrative content work.")
	return 1

/datum/unit_test/scp_content_1102_527_529
	name = "SCP-1102 depth/logging, SCP-527 aquatic, SCP-529 pet/feed content"

/datum/unit_test/scp_content_1102_527_529/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-1102/527/529 test.")
	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	H.ckey = "ut_scp_entity_target"

	var/obj/item/storage/briefcase/scp1102ru/portal_case = new /obj/item/storage/briefcase/scp1102ru(T)
	var/obj/structure/ladder/scp1102ladder/ladder = new /obj/structure/ladder/scp1102ladder(T)
	ladder.linked_case = portal_case
	TEST_ASSERT(ladder.get_linked_case() == portal_case, "SCP-1102 ladder should link to the briefcase.")
	TEST_ASSERT(ladder.getTargetLadder(H) == portal_case, "SCP-1102 ladder should target the briefcase.")
	portal_case.log_exploration(H, "unit_test")
	TEST_ASSERT(length(portal_case.exploration_log) >= 1, "SCP-1102 exploration log should record entries.")
	portal_case.apply_dimension_effect(H)
	TEST_ASSERT(portal_case.dimension_stability <= portal_case.max_dimension_stability, "SCP-1102 stability should remain bounded.")

	var/mob/living/carbon/human/scp527/fish = new /mob/living/carbon/human/scp527(T)
	var/comfort_before = fish.comfort
	fish.hear_say("Hello there", "says", null, "", 0, H)
	TEST_ASSERT(fish.conversations_held >= 1, "SCP-527 should count conversations.")
	TEST_ASSERT(fish.comfort >= min(100, comfort_before), "SCP-527 comfort should not decrease from conversation.")
	TEST_ASSERT(!scp527_is_water_turf(null), "Null turf should not be water.")
	fish.dive()
	fish.communicate_with_fish()
	var/list/fish_status = fish.get_status_tab_items()
	TEST_ASSERT(islist(fish_status) && length(fish_status) > 0, "SCP-527 status tab items missing.")

	var/mob/living/simple_animal/friendly/cat/fluff/scp529/cat = new /mob/living/simple_animal/friendly/cat/fluff/scp529(T)
	H.a_intent = I_HELP
	cat.attack_hand(H)
	TEST_ASSERT(cat.pets_received >= 1, "SCP-529 should count pets.")
	TEST_ASSERT(cat.happiness_level > 50, "SCP-529 petting should raise happiness.")
	var/obj/item/reagent_containers/food/snacks/cakeslice/apple/slice = new /obj/item/reagent_containers/food/snacks/cakeslice/apple(T)
	cat.attackby(slice, H)
	TEST_ASSERT(cat.food_given >= 1, "SCP-529 should count food.")
	TEST_ASSERT(QDELETED(slice), "SCP-529 should consume offered food.")
	var/list/cat_status = cat.get_status_tab_items()
	TEST_ASSERT(islist(cat_status) && length(cat_status) > 0, "SCP-529 status tab items missing.")

	qdel(cat)
	qdel(fish)
	qdel(ladder)
	qdel(portal_case)
	qdel(H)
	pass("SCP-1102 depth/logging, SCP-527 aquatic and SCP-529 pet/feed content work.")
	return 1

/datum/unit_test/scp294_custom_liquids
	name = "SCP-294 custom abstract liquids and cup effects"

/datum/unit_test/scp294_custom_liquids/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for SCP-294 test.")
	var/obj/machinery/scp294/dispenser = new /obj/machinery/scp294(T)
	TEST_ASSERT(length(dispenser.custom_effect_definitions) >= 3, "SCP-294 should initialize custom liquid definitions.")
	var/datum/scp294_custom_effect/music/music_effect = new /datum/scp294_custom_effect/music
	var/datum/scp294_custom_effect/purity/purity_effect = new /datum/scp294_custom_effect/purity
	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	music_effect.apply_effect(H)
	TEST_ASSERT(H.has_movespeed_modifier(/datum/movespeed_modifier/scp294_music_buff), "Music liquid should apply its speed buff.")
	dispenser.dispense_custom_effect(H, purity_effect)
	var/obj/item/reagent_containers/food/drinks/sillycup/scp294cup/cup
	for(var/obj/item/reagent_containers/food/drinks/sillycup/scp294cup/candidate in T)
		cup = candidate
		break
	TEST_ASSERT(cup && cup.custom_effect == purity_effect, "SCP-294 should create a custom cup with the chosen effect.")
	if(cup)
		TEST_ASSERT(cup.reagents.total_volume > 0, "Custom SCP-294 cup should contain liquid.")
		cup.standard_feed_mob(H, H)
		TEST_ASSERT(cup.custom_effect_applied, "Drinking a custom SCP-294 cup should apply its effect once.")
		qdel(cup)
	qdel(H)
	qdel(dispenser)
	pass("SCP-294 custom liquids and cup effects work.")
	return 1

/datum/unit_test/scp_specimen_and_dclass_restraints
	name = "SCP specimen kit/vials and D-class escort restraints"

/datum/unit_test/scp_specimen_and_dclass_restraints/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for specimen/restraints test.")
	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	H.ckey = "ut_specimen_user"
	var/obj/item/scp_sample_vial/vial = new /obj/item/scp_sample_vial(T)
	vial.scp_designation = "294"
	vial.scp_class = "Euclid"
	vial.research_value = 25
	TEST_ASSERT(vial.analyze(H), "Specimen vial should analyze once.")
	TEST_ASSERT(vial.analyzed, "Specimen vial should be marked analyzed.")
	TEST_ASSERT(!vial.analyze(H), "Analyzed specimen vial should not analyze twice.")
	var/obj/item/scp_sample_kit/kit = new /obj/item/scp_sample_kit(T)
	kit.vials_remaining = 4
	var/obj/item/scp_sample_vial/unanalyzed = new /obj/item/scp_sample_vial(T)
	TEST_ASSERT(kit.attackby(unanalyzed, H, list()), "Kit should accept an unanalyzed vial back.")
	TEST_ASSERT(QDELETED(unanalyzed), "Returned vial should be consumed.")
	TEST_ASSERT(kit.vials_remaining == 5, "Returned vial should restore kit stock.")

	var/obj/item/storage/box/foundation_restraints/restraint_box = new /obj/item/storage/box/foundation_restraints(T)
	TEST_ASSERT(length(restraint_box.contents) == 4, "Restraint kit should contain four Foundation restraints.")

	var/mob/living/carbon/human/escort = new /mob/living/carbon/human(T)
	escort.ckey = "ut_dclass_escort"
	if(SSdclass && SSdclass.manager)
		SSdclass.manager.get_or_create_player(H.ckey, H)
		var/obj/item/handcuffs/foundation/cuffs = new /obj/item/handcuffs/foundation(T)
		H.equip_to_slot(cuffs, slot_handcuffed)
		dclass_on_handcuffed(H, escort)
		var/tracker_key = "[REF(H)]"
		var/datum/dclass_restraint_tracker/tracker = GLOB.dclass_restraint_trackers[tracker_key]
		TEST_ASSERT(tracker, "D-class escort tracker should be created.")
		if(tracker)
			TEST_ASSERT(tracker.escort == escort, "D-class tracker should hold the escort.")
			TEST_ASSERT(H.has_movespeed_modifier(/datum/movespeed_modifier/dclass_escorted), "Escorted D-class should get escort movespeed modifier.")
			tracker.on_escort_lost()
			TEST_ASSERT(!H.has_movespeed_modifier(/datum/movespeed_modifier/dclass_escorted), "Lost escort should remove movespeed modifier.")
			qdel(tracker)
		SSdclass.manager.dclass_players.Remove(H.ckey)

	qdel(restraint_box)
	qdel(kit)
	qdel(vial)
	qdel(escort)
	qdel(H)
	pass("Specimen vials/kits and D-class escort restraints work.")
	return 1

/datum/unit_test/scp914_recipe_expansion
	name = "SCP-914 recipe expansion: medical, light, armor and storage recipes"

/datum/unit_test/scp914_recipe_expansion/start_test()
	var/obj/item/reagent_containers/syringe/syringe = new
	var/obj/item/reagent_containers/pill/pill = new
	var/obj/item/device/flashlight/flashlight = new
	var/obj/item/clothing/head/helmet/helmet = new
	var/obj/item/clothing/suit/armor/vest/vest = new
	var/obj/item/storage/toolbox/toolbox = new
	var/datum/scp914_recipe/syringe_recipe = scp914_find_recipe(syringe)
	var/datum/scp914_recipe/pill_recipe = scp914_find_recipe(pill)
	var/datum/scp914_recipe/flashlight_recipe = scp914_find_recipe(flashlight)
	var/datum/scp914_recipe/helmet_recipe = scp914_find_recipe(helmet)
	var/datum/scp914_recipe/vest_recipe = scp914_find_recipe(vest)
	var/datum/scp914_recipe/toolbox_recipe = scp914_find_recipe(toolbox)
	TEST_ASSERT(syringe_recipe && syringe_recipe.get_output(MODE_FINE) == /obj/item/reagent_containers/pill, "Syringe should refine into a pill.")
	TEST_ASSERT(pill_recipe && pill_recipe.get_output(MODE_FINE) == /obj/item/reagent_containers/syringe, "Pill should refine into a syringe.")
	TEST_ASSERT(flashlight_recipe && flashlight_recipe.get_output(MODE_ROUGH) == /obj/item/stack/cable_coil, "Flashlight should refine into cable.")
	TEST_ASSERT(helmet_recipe && helmet_recipe.get_output(MODE_ROUGH) == /obj/item/stack/material/iron, "Helmet should refine into iron.")
	TEST_ASSERT(vest_recipe && vest_recipe.get_output(MODE_ROUGH) == /obj/item/stack/material/iron, "Vest should refine into iron.")
	TEST_ASSERT(toolbox_recipe && toolbox_recipe.get_output(MODE_ROUGH) == /obj/item/stack/material/iron, "Toolbox should refine into iron.")
	qdel(syringe)
	qdel(pill)
	qdel(flashlight)
	qdel(helmet)
	qdel(vest)
	qdel(toolbox)
	pass("SCP-914 expanded recipes resolve correctly.")
	return 1

/datum/unit_test/scp_objectives_and_zone_atmosphere
	name = "SCP possession objectives and zone lighting/ambient generator"

/datum/unit_test/scp_objectives_and_zone_atmosphere/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for objectives/zone atmosphere test.")
	var/mob/living/carbon/human/scp2020/artie = new /mob/living/carbon/human/scp2020(T)
	var/datum/scp_objective/O = assign_scp_objective(artie)
	TEST_ASSERT(O, "Assigning an SCP objective should create one.")
	TEST_ASSERT(scp_get_objective(artie.SCP) == O, "SCP objective lookup should find the assigned objective.")
	TEST_ASSERT(artie.SCP.research, "SCP-2020 should have a research datum.")
	if(O && artie.SCP.research)
		artie.SCP.research.containment_status = SCP_BREACHED
		O.progress = O.target - 10
		O.process_tick(10)
		TEST_ASSERT(O.completed, "Breach objective should complete after being uncontained for the target duration.")
		TEST_ASSERT(scp_get_objective(artie.SCP) == O, "Completed objective should remain visible until cleanup.")
		SSscp_objectives.active_objectives.Remove(O)
		qdel(O)
	TEST_ASSERT(!scp_get_objective(null), "Null SCP datum should have no objective.")
	TEST_ASSERT(artie.verbs.Find(/mob/proc/scp_objective_status), "SCP mobs should have the SCP Objective verb.")
	var/mob/living/carbon/human/non_scp = new /mob/living/carbon/human(T)
	TEST_ASSERT(!non_scp.verbs.Find(/mob/proc/scp_objective_status), "Non-SCP mobs should not have the SCP Objective verb.")
	qdel(non_scp)

	var/datum/zone_lighting_controller/C = new /datum/zone_lighting_controller("testzone")
	TEST_ASSERT(C.get_default_color() == "#fffee0", "Unknown zone should use the default light color.")
	TEST_ASSERT(C.get_default_brightness() > 0, "Zone controller should define default brightness.")
	var/transition = C.transition_color("#000000", "#ffffff", 2)
	TEST_ASSERT(!isnull(transition), "Zone lighting color transition should return a color.")
	C.set_color("#ff0000", 0.4, 5)
	qdel(C)

	var/obj/machinery/ambient_generator/gen = new /obj/machinery/ambient_generator(T)
	gen.detect_zone_type()
	gen.stop_ambient()
	qdel(gen)
	TEST_ASSERT(SSzone_ambience && islist(SSzone_ambience.ambient_by_zone) && length(SSzone_ambience.ambient_by_zone) >= 5, "Zone ambience subsystem should define ambience for all facility zones.")
	conditional_restore_zone_lighting("testzone")

	qdel(artie)
	pass("SCP possession objectives and zone lighting/ambient generator work.")
	return 1

/datum/mapPrefab/prefab_runtime_test
	stored_as_subtypes = TRUE

/datum/mapPrefab/prefab_runtime_test/tall
	name = "tall"
	prefabSizeX = 2
	prefabSizeY = 4

/datum/mapPrefab/prefab_runtime_test/short
	name = "short"
	prefabSizeX = 3
	prefabSizeY = 2

/datum/unit_test/observer_map_mapping_helpers_and_prefab_plan
	name = "Observer map, mapping helpers and prefab runtime plan"

/datum/unit_test/observer_map_mapping_helpers_and_prefab_plan/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for observer/mapping helper test.")

	var/obj/machinery/door/airlock/test_airlock = new /obj/machinery/door/airlock(T)
	new /obj/mapping_helper/airlock_bolter(T)
	TEST_ASSERT(test_airlock.locked, "Airlock bolter should lock the airlock.")
	new /obj/mapping_helper/access_spawn/security(T)
	TEST_ASSERT(ACCESS_SECURITY in test_airlock.req_access, "Access spawn should add security access to the airlock.")
	var/obj/machinery/camera/test_camera = new /obj/machinery/camera(T)
	new /obj/mapping_helper/disable_camera(T)
	TEST_ASSERT(test_camera.status == 0, "Disable camera helper should disable the camera.")
	new /obj/mapping_helper/glassware_spawn(T)
	var/obj/item/reagent_containers/glass/beaker/large/beaker = locate(/obj/item/reagent_containers/glass/beaker/large, T)
	TEST_ASSERT(beaker, "Glassware spawn should create a beaker.")
	new /obj/mapping_helper/firedoor_spawn(T)
	var/obj/machinery/door/firedoor/firedoor = locate(/obj/machinery/door/firedoor, T)
	TEST_ASSERT(firedoor, "Firedoor spawn should create a firedoor.")

	var/mob/observer/ghost/G = new /mob/observer/ghost(T)
	G.ckey = "ut_observer_map"
	var/datum/observer_minimap/map = new /datum/observer_minimap(G)
	var/list/map_data = map.tgui_data(G)
	TEST_ASSERT(islist(map_data), "Observer map tgui_data should return a list.")
	TEST_ASSERT(map_data["z"] >= 1, "Observer map should report a valid z level.")
	TEST_ASSERT(islist(map_data["levels"]), "Observer map should expose deck levels.")
	TEST_ASSERT(islist(map_data["markers"]), "Observer map should expose markers list.")
	qdel(map)
	qdel(G)

	var/datum/mapPrefab/tall = new /datum/mapPrefab
	tall.name = "tall"
	tall.prefabSizeX = 2
	tall.prefabSizeY = 4
	var/datum/mapPrefab/short = new /datum/mapPrefab
	short.name = "short"
	short.prefabSizeX = 3
	short.prefabSizeY = 2
	var/list/plan = prefab_runtime_plan(list(tall, short), 12, 10, 1, 1)
	TEST_ASSERT(length(plan) == 2, "Prefab runtime plan should place both prefabs.")
	if(length(plan) == 2)
		TEST_ASSERT(plan[1]["prefab"] == tall, "Prefab runtime plan should place taller prefabs first.")
		TEST_ASSERT(plan[1]["x"] == 1 && plan[1]["y"] == 1, "Tall prefab should start at the margin.")
		TEST_ASSERT(plan[2]["x"] == 4 && plan[2]["y"] == 1, "Short prefab should be placed after the tall prefab with gap.")
	var/list/wrapped = prefab_runtime_plan(list(tall, short), 6, 10, 1, 1)
	TEST_ASSERT(length(wrapped) == 2, "Narrow map should still fit both prefabs on separate rows.")
	if(length(wrapped) == 2)
		TEST_ASSERT(wrapped[2]["prefab"] == short && wrapped[2]["x"] == 1 && wrapped[2]["y"] == 6, "Short prefab should wrap to the next row with gap.")
	qdel(tall)
	qdel(short)

	if(firedoor)
		qdel(firedoor)
	if(beaker)
		qdel(beaker)
	qdel(test_camera)
	qdel(test_airlock)
	pass("Observer map, mapping helpers and prefab runtime plan work.")
	return 1

/datum/unit_test/power_lawrack_and_robot_systems
	name = "Power switchgear/stats, AI law rack and cyborg upgrade/docking systems"

/datum/unit_test/power_lawrack_and_robot_systems/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for power/law/robot test.")

	var/obj/machinery/power/switchgear/gear = new /obj/machinery/power/switchgear(T)
	TEST_ASSERT(gear.set_main_supply(FALSE), "Switchgear should accept main supply off.")
	TEST_ASSERT(!gear.mainsupply, "Switchgear main supply should be off.")
	TEST_ASSERT(gear.set_main_supply(TRUE), "Switchgear should accept main supply on.")
	TEST_ASSERT(gear.mainsupply, "Switchgear main supply should be on.")
	var/obj/machinery/power/reactor_stats/stats = new /obj/machinery/power/reactor_stats(T)
	var/list/sample = stats.sample_data()
	TEST_ASSERT(islist(sample) && ("connected" in sample), "Reactor stats should return a sample map.")
	var/obj/machinery/stats_meter/meter = new /obj/machinery/stats_meter(T)
	meter.get_sample()

	var/obj/machinery/lawrack/rack = new /obj/machinery/lawrack(T)
	var/obj/item/aiModule/asimov/module = new /obj/item/aiModule/asimov(T)
	TEST_ASSERT(rack.SetLaw(module, 1), "Law rack should accept an AI module.")
	TEST_ASSERT(rack.laws && length(rack.laws.inherent_laws) > 0, "Law rack should populate inherent laws from the module.")
	rack.cause_law_glitch("Glitch law", 1, TRUE)
	rack.UpdateLaws()
	TEST_ASSERT(rack.laws && rack.laws.inherent_laws[1] && rack.laws.inherent_laws[1].law == "Glitch law", "Law rack glitch should replace the first law.")
	TEST_ASSERT(rack.DeleteLaw(1), "Law rack should allow non-secured module removal.")
	TEST_ASSERT(!rack.law_circuits[1], "Law slot should be empty after removal.")

	var/mob/living/silicon/robot/R = new /mob/living/silicon/robot(T)
	TEST_ASSERT(R, "Failed to create test cyborg.")
	var/obj/item/borg/upgrade/speed/speed_upgrade = new
	var/speed_before = R.speed
	TEST_ASSERT(speed_upgrade.action(R), "Speed upgrade should apply to the cyborg.")
	TEST_ASSERT(R.speed < speed_before, "Speed upgrade should increase cyborg speed.")
	qdel(speed_upgrade)
	var/obj/item/borg/upgrade/recharge_pack/recharge_pack = new
	if(R.cell)
		R.cell.charge = 0
		TEST_ASSERT(recharge_pack.action(R), "Recharge pack should apply to the cyborg.")
		TEST_ASSERT(R.cell.charge > 0, "Recharge pack should restore cyborg cell charge.")
	qdel(recharge_pack)
	var/obj/machinery/recharge_station/robot_docking_station/dock = new /obj/machinery/recharge_station/robot_docking_station(T)
	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	var/obj/item/borg/upgrade/mag_boot/boot = new(T)
	TEST_ASSERT(dock.attackby(boot, H, list()), "Docking station should accept an upgrade module.")
	TEST_ASSERT(length(dock.stored_upgrades) == 1, "Docking station should store the loaded upgrade.")
	var/obj/machinery/robot_module_rewriter/rewriter = new /obj/machinery/robot_module_rewriter(T)
	TEST_ASSERT(rewriter, "Module rewriter should initialize.")

	qdel(rewriter)
	qdel(dock)
	qdel(H)
	qdel(R)
	qdel(meter)
	qdel(stats)
	qdel(gear)
	qdel(rack)
	qdel(module)
	pass("Power switchgear/stats, AI law rack and cyborg upgrade/docking systems work.")
	return 1

/datum/unit_test/teleport_jammer_and_coords_rack
	name = "Teleportation jammer and telescience coordinates rack"

/datum/unit_test/teleport_jammer_and_coords_rack/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for telejam test.")
	var/turf/D = locate(T.x + 5, T.y, T.z)
	if(!istype(D))
		D = locate(T.x - 5, T.y, T.z)
	if(!istype(D))
		D = locate(T.x, T.y + 5, T.z)
	if(!istype(D))
		D = locate(T.x, T.y - 5, T.z)
	TEST_ASSERT(istype(D), "No far turf for telejam test.")

	var/obj/machinery/telejam/jammer = new /obj/machinery/telejam(T)
	TEST_ASSERT(jammer.cell, "Telejam should start with a power cell.")
	var/initial_charge = jammer.cell.charge
	TEST_ASSERT(jammer.turn_on(), "Telejam should turn on with a charged cell.")
	TEST_ASSERT(jammer.active, "Telejam should report active after turn_on.")
	TEST_ASSERT(jammer in GLOB.active_telejammers, "Active telejam should register globally.")
	jammer.Process()
	TEST_ASSERT(jammer.cell.charge < initial_charge, "Telejam should drain its cell while active.")

	var/obj/item/paper/item = new /obj/item/paper(T)
	TEST_ASSERT(!do_teleport(item, D), "Teleport should be blocked when origin is jammed.")
	TEST_ASSERT(get_turf(item) == T, "Jammed item should remain at origin.")

	var/obj/item/paper/item2 = new /obj/item/paper(D)
	TEST_ASSERT(!do_teleport(item2, T), "Teleport should be blocked when destination is jammed.")
	TEST_ASSERT(get_turf(item2) == D, "Item teleported into jammer field should stay put.")

	jammer.turn_off()
	TEST_ASSERT(!jammer.active, "Telejam should be inactive after turn_off.")
	TEST_ASSERT(!(jammer in GLOB.active_telejammers), "Inactive telejam should unregister.")
	var/obj/item/paper/item3 = new /obj/item/paper(T)
	TEST_ASSERT(do_teleport(item3, D), "Teleport should succeed once jammer is off.")
	TEST_ASSERT(get_turf(item3) == D, "Unjammed item should arrive at destination.")

	var/obj/machinery/coords_rack/rack = new /obj/machinery/coords_rack(T)
	var/datum/stored_coords/alpha = rack.add_destination("Alpha", 10, 20, 3)
	TEST_ASSERT(alpha && alpha.name == "Alpha" && alpha.x == 10 && alpha.y == 20 && alpha.z == 3, "Coords rack should store a destination.")
	var/datum/stored_coords/beta = rack.add_destination("Beta", 30, 40, 5)
	TEST_ASSERT(beta && length(rack.destinations) == 2, "Coords rack should store multiple destinations.")
	TEST_ASSERT(rack.remove_destination(alpha), "Coords rack should remove a destination.")
	TEST_ASSERT(length(rack.destinations) == 1 && (beta in rack.destinations), "Coords rack should retain other destinations.")

	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	var/datum/computer_file/program/telescience/program = new /datum/computer_file/program/telescience
	TEST_ASSERT(rack in program.find_racks(H), "Telescience program should find nearby coordinates racks.")
	TEST_ASSERT(program.load_destination_from_rack(beta, H), "Telescience program should load a rack destination.")
	TEST_ASSERT(program.has_dest && program.dest_x == 30 && program.dest_y == 40 && program.dest_z == 5, "Loaded destination coordinates should match the rack entry.")

	qdel(program)
	qdel(H)
	qdel(rack)
	qdel(item)
	qdel(item2)
	qdel(item3)
	qdel(jammer)
	pass("Teleportation jammer and telescience coordinates rack work.")
	return 1

/datum/unit_test/dclass_riot_system
	name = "D-Class riot negotiation, suppression, escalation and consequences"

/datum/unit_test/dclass_riot_system/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for D-class riot test.")
	if(SSdclass && !SSdclass.manager)
		SSdclass.manager = new /datum/dclass_manager
	TEST_ASSERT(SSdclass && SSdclass.manager, "D-class manager should be available for the riot test.")

	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	H.job = "Class D"
	H.ckey = "riottestckey"
	TEST_ASSERT(dclass_is_dclass_mob(H), "Class D job should be recognized as D-Class.")

	var/mob/living/carbon/human/H2 = new /mob/living/carbon/human(T)
	H2.job = "Class D"
	H2.ckey = "riottestckey2"

	var/mob/living/carbon/human/sec = new /mob/living/carbon/human(T)
	sec.job = "LCZ Guard"
	var/obj/item/card/id/sec_id = new /obj/item/card/id(sec)
	sec_id.access = list(ACCESS_SECURITY_LVL1)
	sec.wear_id = sec_id
	TEST_ASSERT(dclass_is_security_mob(sec), "LCZ Guard job should be recognized as security.")

	var/datum/dclass_riot/R = new
	SSdclass_riot.current_riot = R
	TEST_ASSERT(R.start_riot(FALSE), "Riot should start on an idle subsystem.")
	TEST_ASSERT(R.riot_active && R.stage == DCLASS_RIOT_STAGE_UNREST, "Riot should start at unrest stage.")
	TEST_ASSERT(length(R.demands) >= 2 && length(R.demands) <= 3, "Riot should pick 2-3 demands.")
	TEST_ASSERT(R.dclass_join(H), "D-Class should be able to join the riot.")
	TEST_ASSERT((H in R.rioting_dclass) && (H in R.willing_dclass), "Joined D-Class should be tracked as rioting.")
	TEST_ASSERT(R.dclass_join(H2), "Second D-Class should be able to join the riot.")
	TEST_ASSERT(R.dclass_refuse(H2), "D-Class should be able to refuse the riot.")
	TEST_ASSERT(!(H2 in R.rioting_dclass) && (H2 in R.refused_dclass), "Refused D-Class should leave the rioting group.")
	R.collect_rioting_dclass()
	TEST_ASSERT(!(H2 in R.rioting_dclass), "Refused D-Class should not be re-added while refused.")
	TEST_ASSERT(H in R.rioting_dclass, "Rioting D-Class should remain after collection.")

	var/stage_before = R.stage
	TEST_ASSERT(R.escalate_riot(), "Riot should escalate.")
	TEST_ASSERT(R.stage == stage_before + 1, "Escalation should advance the stage.")
	R.timer_until_escalation = 1
	R.tick()
	TEST_ASSERT(R.stage == stage_before + 2, "Ticking past the escalation timer should escalate again.")
	TEST_ASSERT(H in R.rioting_dclass, "Rioter should still be tracked after escalation tick.")

	var/data_before = R.get_ui_data()
	TEST_ASSERT(data_before["riot_active"] && data_before["stage_name"] == R.get_stage_name(), "Riot UI data should reflect active stage.")

	TEST_ASSERT(R.suppress_riot(100), "Suppression should end the riot.")
	TEST_ASSERT(!R.riot_active, "Riot should be inactive after suppression.")
	var/datum/dclass_player/DP = SSdclass?.manager?.dclass_players["riottestckey"]
	TEST_ASSERT(DP, "Suppressed rioter should have a D-class record created (ckey=[H.ckey], records=[(SSdclass && SSdclass.manager) ? length(SSdclass.manager.dclass_players) : -1]).")
	TEST_ASSERT(DP && DP.strikes == 1, "Suppressed rioter should receive a strike.")
	TEST_ASSERT(DP && DP.faction == DCLASS_FACTION_REBELS, "Suppressed rioter should be marked as a rebel.")

	DP.trust_points = 50
	DP.faction = DCLASS_FACTION_NONE
	var/datum/dclass_riot/R2 = new
	SSdclass_riot.current_riot = R2
	TEST_ASSERT(R2.start_riot(FALSE), "Second riot should start.")
	TEST_ASSERT(R2.dclass_join(H), "Rioter should join the second riot.")
	TEST_ASSERT(!R2.attempt_negotiation(H), "Non-security mob should not be allowed to negotiate.")
	TEST_ASSERT(R2.attempt_negotiation(sec), "Security should be able to begin negotiation.")
	TEST_ASSERT(R2.negotiator == sec, "Negotiator should be recorded.")
	TEST_ASSERT(R2.progress_negotiation(50), "Negotiation progress should apply.")
	TEST_ASSERT(R2.riot_active && R2.negotiation_progress == 50, "Partial negotiation should keep the riot active.")
	TEST_ASSERT(R2.progress_negotiation(60), "Completing negotiation should resolve the riot.")
	TEST_ASSERT(!R2.riot_active, "Negotiated riot should end.")
	TEST_ASSERT(DP.trust_points == 55, "Peacefully resolved riot should restore some trust.")

	DP.trust_points = 50
	var/datum/dclass_riot/R3 = new
	SSdclass_riot.current_riot = R3
	TEST_ASSERT(R3.start_riot(FALSE), "Third riot should start.")
	TEST_ASSERT(R3.dclass_join(H), "Rioter should join the third riot.")
	R3.demands = list("Better food rations", "Access to medical care")
	var/demand_one = R3.demands[1]
	var/demand_two = R3.demands[2]
	TEST_ASSERT(R3.meet_demand(demand_one), "Meeting a valid demand should succeed.")
	TEST_ASSERT(R3.riot_active && (demand_one in R3.met_demands), "Meeting one demand should keep the riot active.")
	TEST_ASSERT(!R3.meet_demand(demand_one), "Meeting the same demand twice should fail.")
	TEST_ASSERT(R3.meet_demand(demand_two), "Meeting the final demand should resolve the riot.")
	TEST_ASSERT(!R3.riot_active, "Riot should end once all demands are met.")
	TEST_ASSERT(DP.trust_points == 60, "Partially winning rioters should gain greater trust.")

	var/obj/machinery/computer/dclass_riot_console/console = new /obj/machinery/computer/dclass_riot_console(T)
	var/datum/dclass_riot/R4 = new
	SSdclass_riot.current_riot = R4
	TEST_ASSERT(R4.start_riot(FALSE), "Fourth riot should start for console test.")
	var/list/console_data = console.tgui_data(sec)
	TEST_ASSERT(console_data["has_access"], "Security ID should have console access.")
	TEST_ASSERT(console_data["riot_active"], "Console should report the active riot.")
	TEST_ASSERT(console_data["can_manage"], "Console should allow management for security.")
	TEST_ASSERT(!console.allowed(H), "D-class should not have console access.")
	R4.end_riot(FALSE, "test_cleanup")

	SSdclass.manager.dclass_players -= "riottestckey"
	qdel(console)
	qdel(sec)
	qdel(H2)
	qdel(H)
	pass("D-Class riot negotiation, suppression, escalation and consequences work.")
	return 1

/datum/unit_test/story_arcs_and_journals
	name = "Narrative story arcs, hooks and journals"

/datum/unit_test/story_arcs_and_journals/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for story arc test.")
	if(SSstory_arcs && !SSstory_arcs.manager)
		SSstory_arcs.manager = new /datum/story_arc_manager
	TEST_ASSERT(SSstory_arcs && SSstory_arcs.manager, "Story arc manager should be available.")
	var/datum/story_arc_manager/M = SSstory_arcs.manager
	var/list/created = list()

	var/datum/story_arc/breach_arc = M.create_arc(STORY_ARC_BREACH, "999")
	TEST_ASSERT(breach_arc, "Story arc manager should create a breach arc.")
	if(breach_arc)
		created += breach_arc.arc_id
		TEST_ASSERT(breach_arc.arc_type == STORY_ARC_BREACH && breach_arc.stage == STORY_BREACH_DETECTED, "Breach arc should start at detected stage.")
		TEST_ASSERT(M.find_arc_by_scp("999", STORY_ARC_BREACH) == breach_arc, "Arc lookup by SCP should find the arc.")
		TEST_ASSERT(length(M.find_arc_by_type(STORY_ARC_BREACH)) >= 1, "Arc lookup by type should find the arc.")
		TEST_ASSERT(breach_arc.advance_stage(STORY_BREACH_RESPONSE), "Breach arc should advance.")
		TEST_ASSERT(breach_arc.stage == STORY_BREACH_RESPONSE, "Breach arc stage should update.")
		TEST_ASSERT(breach_arc.complete(STORY_BREACH_RECONTAINED), "Breach arc should complete.")
		TEST_ASSERT(breach_arc.completed && breach_arc.outcome == STORY_BREACH_RECONTAINED, "Completed arc should record outcome.")
		TEST_ASSERT((!(breach_arc.arc_id in M.active_arcs)) && (breach_arc.arc_id in M.completed_arcs), "Completed arc should move to completed list.")
		TEST_ASSERT(!breach_arc.complete("again"), "Already completed arc should not complete twice.")

	var/datum/story_arc/riot_arc = M.create_arc(STORY_ARC_RIOT, "Class D")
	TEST_ASSERT(riot_arc && riot_arc.stage == STORY_RIOT_UNREST, "Riot arc should start at unrest.")
	if(riot_arc)
		created += riot_arc.arc_id
		TEST_ASSERT(riot_arc.advance_stage(STORY_RIOT_PROTEST), "Riot arc should advance to protest.")
		TEST_ASSERT(riot_arc.complete("suppressed"), "Riot arc should complete.")

	var/datum/story_arc/hooked = hook_story_arc_breach("998", null)
	TEST_ASSERT(hooked && hooked.arc_type == STORY_ARC_BREACH, "Breach hook should create an arc.")
	if(hooked)
		created += hooked.arc_id
		TEST_ASSERT(hook_story_arc_breach("998", null) == hooked, "Breach hook should not duplicate an active arc for the same SCP.")
	hook_story_arc_recontained("998")
	TEST_ASSERT(hooked && hooked.completed && hooked.outcome == STORY_BREACH_RECONTAINED, "Recontainment hook should complete the breach arc.")

	var/datum/story_arc/b1 = hook_story_arc_breach("997", null)
	var/datum/story_arc/b2 = hook_story_arc_breach("996", null)
	var/datum/story_arc/b3 = hook_story_arc_breach("995", null)
	TEST_ASSERT(b1 && b2 && b3, "Breach hooks should create arcs.")
	TEST_ASSERT(b3 && b3.arc_type == STORY_ARC_CASCADE, "Third concurrent breach should create a cascade arc.")
	if(b1)
		created += b1.arc_id
	if(b2)
		created += b2.arc_id
	if(b3)
		created += b3.arc_id
	hook_story_arc_recontained("997")
	hook_story_arc_recontained("996")
	hook_story_arc_recontained("995")

	var/datum/story_arc/goi_arc = hook_story_arc_goi_raid()
	TEST_ASSERT(goi_arc && goi_arc.arc_type == STORY_ARC_GOI_RAID, "GOI hook should create a raid arc.")
	if(goi_arc)
		created += goi_arc.arc_id
		goi_arc.complete("repelled")
	var/datum/story_arc/outbreak_arc = hook_story_arc_outbreak()
	TEST_ASSERT(outbreak_arc && outbreak_arc.arc_type == STORY_ARC_OUTBREAK, "Outbreak hook should create an outbreak arc.")
	if(outbreak_arc)
		created += outbreak_arc.arc_id
		outbreak_arc.complete("contained")

	var/datum/story_arc/corruption_arc = hook_story_arc_corruption("memetic")
	TEST_ASSERT(corruption_arc && corruption_arc.arc_type == STORY_ARC_CORRUPTION, "Corruption hook should create a corruption arc.")
	if(corruption_arc)
		created += corruption_arc.arc_id
		corruption_arc.complete("resisted")
	var/datum/story_arc/takeover_arc = hook_story_arc_takeover("079")
	TEST_ASSERT(takeover_arc && takeover_arc.arc_type == STORY_ARC_TAKEOVER, "Takeover hook should create a takeover arc.")
	if(takeover_arc)
		created += takeover_arc.arc_id
		takeover_arc.complete("purged")

	var/mob/living/carbon/human/H = new /mob/living/carbon/human(T)
	H.ckey = "storytestckey"
	H.name = "Test Author"
	H.job = "Researcher"
	TEST_ASSERT(M.write_journal(H, "First entry"), "Journal should accept a valid entry.")
	TEST_ASSERT(!M.write_journal(H, "Second entry"), "Journal cooldown should reject an immediate second entry.")
	TEST_ASSERT(length(M.get_journal_for("storytestckey")) >= 1, "Journal lookup should return the written entry.")
	TEST_ASSERT(!M.write_journal(null, "No author"), "Journal should reject a null author.")
	TEST_ASSERT(!M.write_journal(H, ""), "Journal should reject an empty entry.")
	M.journal_cooldowns["storytestckey"] = world.time - STORY_JOURNAL_COOLDOWN - 1
	TEST_ASSERT(M.write_journal(H, "Second entry"), "Journal should accept an entry after the cooldown.")

	var/list/summary = M.get_round_summary()
	TEST_ASSERT(islist(summary) && summary["total_arcs"] >= 1 && islist(summary["arcs"]), "Round summary should expose arc data.")
	var/list/chronicle_lines = M.get_chronicle_lines()
	TEST_ASSERT(islist(chronicle_lines) && length(chronicle_lines) > 0, "Chronicle lines should be generated.")

	for(var/arc_id in created)
		M.active_arcs -= arc_id
		M.completed_arcs -= arc_id
	M.journal_entries = list()
	M.journal_cooldowns -= "storytestckey"
	qdel(H)
	pass("Narrative story arcs, hooks and journals work.")
	return 1

/datum/unit_test/crew_apparition_system
	name = "Crew apparition hallucinations"

/datum/unit_test/crew_apparition_system/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for apparition test.")
	var/mob/living/carbon/human/victim = new /mob/living/carbon/human(T)
	victim.ckey = "apparitionvictim"
	victim.name = "Test Victim"
	var/mob/living/carbon/human/source = new /mob/living/carbon/human(T)
	source.ckey = "apparitionsource"
	source.name = "Test Source"
	TEST_ASSERT(crew_apparition_human_eligible(victim, source, 15), "Nearby human should be eligible as apparition source.")
	TEST_ASSERT(!crew_apparition_human_eligible(victim, victim, 15), "Victim should not be eligible against themselves.")
	source.stat = DEAD
	TEST_ASSERT(!crew_apparition_human_eligible(victim, source, 15), "Dead human should not be eligible as apparition source.")
	source.stat = CONSCIOUS
	source.invisibility = 101
	TEST_ASSERT(!crew_apparition_human_eligible(victim, source, 15), "Invisible human should not be eligible as apparition source.")
	source.invisibility = 0
	var/mob/picked = crew_apparition_pick_human(victim, 1)
	TEST_ASSERT(picked && crew_apparition_human_eligible(victim, picked, 1), "Apparition source picker should select an eligible human.")

	var/turf/spawn_turf = crew_apparition_pick_turf(victim, "watcher")
	TEST_ASSERT(spawn_turf && !spawn_turf.density, "Apparition turf picker should return a passable turf.")

	var/obj/crew_apparition_actor/A = spawn_crew_apparition(victim, "watcher", 5 SECONDS, 1)
	TEST_ASSERT(A, "Watcher apparition should spawn.")
	if(A)
		TEST_ASSERT(A.viewer == victim, "Apparition should track its viewer.")
		TEST_ASSERT(A.appearance_source && crew_apparition_human_eligible(victim, A.appearance_source, 15), "Apparition should copy an eligible human's appearance.")
		TEST_ASSERT(A.is_active() && A.remaining_ttl() > 0, "Apparition should start active with a TTL.")
		TEST_ASSERT(A.appearance_source && A.name == A.appearance_source.name, "Apparition should copy the source's name.")
		TEST_ASSERT(A.say_phrase("Hello?"), "Apparition should be able to speak to its viewer.")
		TEST_ASSERT(A.dissolve(), "Apparition should dissolve on demand.")
		TEST_ASSERT(QDELETED(A), "Dissolved apparition should be deleted.")

	var/obj/crew_apparition_actor/walker = spawn_crew_apparition(victim, "walker", 5 SECONDS, 1)
	TEST_ASSERT(walker, "Walker apparition should spawn.")
	if(walker)
		walker.dissolve()
		TEST_ASSERT(QDELETED(walker), "Walker apparition should dissolve.")
	var/obj/crew_apparition_actor/chatter = spawn_crew_apparition(victim, "chatter", 5 SECONDS, 1)
	TEST_ASSERT(chatter, "Chatter apparition should spawn.")
	if(chatter)
		chatter.dissolve()
		TEST_ASSERT(QDELETED(chatter), "Chatter apparition should dissolve.")

	var/obj/crew_apparition_actor/expired = spawn_crew_apparition(victim, "watcher", 5 SECONDS, 1)
	TEST_ASSERT(expired, "Expiry test apparition should spawn.")
	if(expired)
		expired.expiry_time = world.time - 1
		TEST_ASSERT(!expired.is_active(), "Apparition past its expiry should be inactive.")
		TEST_ASSERT(expired.remaining_ttl() == 0, "Expired apparition should report zero remaining TTL.")
		expired.dissolve()

	TEST_ASSERT(!spawn_crew_apparition(null), "Apparition spawn should reject a null victim.")

	qdel(source)
	qdel(victim)
	pass("Crew apparition hallucinations work.")
	return 1

/datum/unit_test/mtf_tactical_squad
	name = "MTF tactical squad state, formations, directives and leader orders"

/datum/unit_test/mtf_tactical_squad/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for MTF tactical test.")
	if(!GLOB.ert)
		GLOB.ert = new /datum/antagonist/ert
	TEST_ASSERT(GLOB.ert, "ERT singleton should be available.")
	if(!GLOB.ert)
		return 0
	if(GLOB.ert.squad)
		GLOB.ert.squad.clear_squad()
		GLOB.ert.squad = null

	var/datum/mtf_task_force/mtf = GLOB.mtf_task_forces[/datum/mtf_task_force/epsilon_11]
	TEST_ASSERT(mtf, "Epsilon-11 task force should be registered.")
	var/datum/mtf_squad/S = reset_mtf_squad(mtf, "Unit test dispatch")
	TEST_ASSERT(S && GLOB.ert.squad == S, "reset_mtf_squad should register the squad on GLOB.ert.")
	if(!S)
		return 0
	TEST_ASSERT(S.task_force == mtf, "Squad should store the dispatched task force.")
	TEST_ASSERT(S.status == MTF_SQUAD_STATUS_STAGING, "New squad should begin in staging status.")
	TEST_ASSERT(S.reason == "Unit test dispatch", "Squad should store the dispatch reason.")

	var/mob/living/carbon/human/leader = new /mob/living/carbon/human(T)
	leader.ckey = "mtftestleader"
	leader.name = "MTF Leader"
	leader.real_name = "MTF Leader"
	leader.mind_initialize()
	var/datum/mind/leader_mind = leader.mind
	leader_mind.key = leader.ckey

	var/mob/living/carbon/human/member = new /mob/living/carbon/human(T)
	member.ckey = "mtftestmember"
	member.name = "MTF Member"
	member.real_name = "MTF Member"
	member.mind_initialize()
	var/datum/mind/member_mind = member.mind
	member_mind.key = member.ckey

	TEST_ASSERT(S.add_member(leader_mind, TRUE), "Squad leader should be added.")
	TEST_ASSERT(S.leader == leader_mind, "Added leader should become squad leader.")
	TEST_ASSERT(S.status == MTF_SQUAD_STATUS_ACTIVE && S.deployed_time > 0, "Adding the first member should deploy the squad.")
	TEST_ASSERT(length(S.members) == 1, "Squad should track the leader as a member.")
	TEST_ASSERT(leader.verbs.Find(/mob/living/carbon/human/proc/mtf_squad_status), "Squad member should receive the status verb.")
	TEST_ASSERT(leader.verbs.Find(/mob/living/carbon/human/proc/mtf_squad_set_formation), "Squad leader should receive the formation verb.")
	TEST_ASSERT(leader.verbs.Find(/mob/living/carbon/human/proc/mtf_squad_set_objective), "Squad leader should receive the objective verb.")
	TEST_ASSERT(leader.verbs.Find(/mob/living/carbon/human/proc/mtf_squad_set_protocol), "Squad leader should receive the protocol verb.")
	TEST_ASSERT(S.add_member(member_mind, FALSE), "Second member should be added.")
	TEST_ASSERT(!S.add_member(member_mind, FALSE), "Duplicate member should be rejected.")
	TEST_ASSERT(length(S.members) == 2, "Squad should track both members.")
	TEST_ASSERT(mtf_squad_for_member(leader) == S, "Leader should resolve their active squad.")
	TEST_ASSERT(mtf_squad_for_leader(leader) == S, "Leader should resolve leader-only verbs.")
	TEST_ASSERT(!mtf_squad_for_leader(member), "Non-leader should not resolve leader-only verbs.")

	var/list/leader_offset = S.get_formation_offset(leader_mind)
	var/list/member_offset = S.get_formation_offset(member_mind)
	TEST_ASSERT(leader_offset[1] == 0 && leader_offset[2] == 0, "Leader should occupy formation origin.")
	TEST_ASSERT(member_offset[1] == 1 && member_offset[2] == 1, "Second member should occupy the wedge slot offset.")
	var/turf/member_turf = S.get_formation_turf(member_mind)
	TEST_ASSERT(istype(member_turf, /turf) && get_dist(T, member_turf) <= 2, "Formation turf should resolve near the leader.")
	TEST_ASSERT(S.set_formation("column"), "Formation should update.")
	member_offset = S.get_formation_offset(member_mind)
	TEST_ASSERT(member_offset[1] == 0 && member_offset[2] == 1, "Column formation should place the second member north of the leader.")
	TEST_ASSERT(!S.set_formation("invalid_formation"), "Invalid formation should be rejected.")
	TEST_ASSERT(S.set_objective("recontain", "173"), "Objective should update with a target SCP.")
	TEST_ASSERT(S.objective == "recontain" && S.target_scp == "173", "Objective and target SCP should be stored.")
	TEST_ASSERT(!S.set_objective("invalid_objective"), "Invalid objective should be rejected.")
	TEST_ASSERT(S.set_engagement_protocol("nonlethal"), "Engagement protocol should update.")
	TEST_ASSERT(!S.set_engagement_protocol("invalid_protocol"), "Invalid engagement protocol should be rejected.")
	TEST_ASSERT(S.set_required_gear(list(/obj/item/card/id)), "Required gear should update.")
	TEST_ASSERT(length(S.required_gear) == 1, "Required gear list should store entries.")
	var/list/squad_ui = S.get_ui_data()
	TEST_ASSERT(islist(squad_ui) && islist(squad_ui["members"]) && length(squad_ui["members"]) == 2, "Squad UI data should include members.")
	TEST_ASSERT(islist(squad_ui["required_gear"]) && length(squad_ui["required_gear"]) == 1, "Squad UI data should include required gear.")
	TEST_ASSERT(findtext(S.get_status_text(), "173"), "Squad status text should include the target SCP.")
	TEST_ASSERT(S.notify_engage(), "Engage notification should succeed.")
	TEST_ASSERT(S.status == MTF_SQUAD_STATUS_ENGAGED && S.engaged_time > 0, "Engage notification should update status and time.")
	TEST_ASSERT(S.notify_extract(), "Extract notification should succeed.")
	TEST_ASSERT(S.status == MTF_SQUAD_STATUS_EXTRACTED && S.extracted_time > 0, "Extract notification should update status and time.")

	TEST_ASSERT(S.remove_member(leader_mind), "Leader should be removable.")
	TEST_ASSERT(S.leader == member_mind, "Removing the leader should promote the next member.")
	TEST_ASSERT(!leader.verbs.Find(/mob/living/carbon/human/proc/mtf_squad_set_formation), "Removed leader should lose leader verbs.")
	TEST_ASSERT(!mtf_squad_for_member(leader), "Removed leader should no longer resolve the squad.")

	TEST_ASSERT(S.clear_squad(), "Clearing the squad should succeed.")
	TEST_ASSERT(length(S.members) == 0 && !S.leader, "Clearing the squad should empty members and leader.")
	GLOB.ert.squad = null
	qdel(leader)
	qdel(member)
	qdel(leader_mind)
	qdel(member_mind)
	pass("MTF tactical squad state, formations, directives and leader orders work.")
	return 1

/datum/unit_test/rotating_alarm_visual_isolation
	name = "Rotating alarms own independent spin effects and update visuals"

/datum/unit_test/rotating_alarm_visual_isolation/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for rotating alarm test.")
	var/obj/machinery/rotating_alarm/security_alarm/A = new /obj/machinery/rotating_alarm/security_alarm(T)
	var/obj/machinery/rotating_alarm/security_alarm/B = new /obj/machinery/rotating_alarm/security_alarm(T)
	A.set_alert("code red", "on", COLOR_RED)
	B.set_alert("code red", "on", COLOR_RED)
	TEST_ASSERT(A.on && B.on, "Alarms should turn on for an active alert.")
	TEST_ASSERT(A.icon_state == "code red" && B.icon_state == "code red", "Alarms should adopt the alert icon state.")
	TEST_ASSERT(A.alarm_light_color == COLOR_RED && B.alarm_light_color == COLOR_RED, "Alarms should adopt the alert color.")
	TEST_ASSERT(A.spin_effect && B.spin_effect, "Active alarms should have a spin effect.")
	TEST_ASSERT(A.spin_effect != B.spin_effect, "Each alarm should own an independent spin effect.")
	TEST_ASSERT(A.vis_contents.Find(A.spin_effect) && B.vis_contents.Find(B.spin_effect), "Each alarm should display its own spin effect.")
	TEST_ASSERT(!A.vis_contents.Find(B.spin_effect) && !B.vis_contents.Find(A.spin_effect), "Alarms should not share spin effects.")
	A.set_alert("code green", "off", COLOR_GREEN)
	B.set_alert("code green", "off", COLOR_GREEN)
	TEST_ASSERT(!A.on && !B.on, "Alarms should turn off for an inactive alert.")
	TEST_ASSERT(!A.vis_contents.Find(A.spin_effect) && !B.vis_contents.Find(B.spin_effect), "Inactive alarms should hide spin effects.")
	TEST_ASSERT(A.alarm_light_color == COLOR_GREEN && B.alarm_light_color == COLOR_GREEN, "Alarms should adopt the inactive alert color.")
	var/obj/spinning_light/effectA = A.spin_effect
	qdel(A)
	TEST_ASSERT(QDELETED(effectA), "Destroying an alarm should delete its owned spin effect.")
	qdel(B)
	pass("Rotating alarms own independent spin effects and update visuals.")
	return 1

/datum/unit_test/zone_lighting_security_levels
	name = "Zone lighting responds to security code changes"

/datum/unit_test/zone_lighting_security_levels/start_test()
	var/decl/security_state/state = scp_get_security_state()
	TEST_ASSERT(state, "Security state should be available.")
	if(!state)
		return 0
	var/decl/security_level/green = decls_repository.get_decl(/decl/security_level/code_green)
	var/decl/security_level/yellow = decls_repository.get_decl(/decl/security_level/code_yellow)
	var/decl/security_level/red = decls_repository.get_decl(/decl/security_level/code_red)
	TEST_ASSERT(green && yellow && red, "Security levels should be available.")
	if(!green || !yellow || !red)
		return 0
	if(!GLOB.zone_lighting_controllers || !length(GLOB.zone_lighting_controllers))
		init_zone_lighting_controllers()
	var/datum/zone_lighting_controller/C = get_zone_lighting_controller(SCP_ZONE_HCZ)
	TEST_ASSERT(C, "HCZ zone lighting controller should exist.")
	if(!C)
		return 0
	TEST_ASSERT(SSzone_lighting && SSzone_lighting.security_signal_source == state, "Zone lighting subsystem should listen to the security state signal.")
	var/area/medical_area
	var/area/cafeteria_area
	for(var/area/A in world)
		if(!medical_area && istype(A, /area/site53/medical/infirmary))
			medical_area = A
		if(!cafeteria_area && istype(A, /area/site53/lowertrams/restaurantkitchenarea))
			cafeteria_area = A
		if(medical_area && cafeteria_area)
			break
	TEST_ASSERT(medical_area && scp_zone_lighting_bucket(medical_area) == "facility", "Medical areas should use the facility lighting bucket.")
	TEST_ASSERT(cafeteria_area && scp_zone_lighting_bucket(cafeteria_area) == "facility", "Cafeteria/lowertrams areas should use the facility lighting bucket.")
	var/datum/zone_lighting_controller/facility = get_zone_lighting_controller("facility")
	TEST_ASSERT(facility, "Facility lighting controller should exist.")
	if(!facility)
		return 0
	C.breach_mode = FALSE
	C.current_color = C.get_default_color()
	C.current_brightness = C.get_default_brightness()
	C.current_range = C.get_default_range()
	C.target_color = C.current_color
	C.target_brightness = C.current_brightness
	C.target_range = C.current_range
	facility.breach_mode = FALSE
	facility.current_color = facility.get_default_color()
	facility.current_brightness = facility.get_default_brightness()
	facility.current_range = facility.get_default_range()
	facility.target_color = facility.current_color
	facility.target_brightness = facility.current_brightness
	facility.target_range = facility.current_range
	var/list/green_profile = C.get_security_light_profile(SEC_LEVEL_GREEN)
	var/list/yellow_profile = C.get_security_light_profile(SEC_LEVEL_YELLOW)
	var/list/blue_profile = C.get_security_light_profile(SEC_LEVEL_BLUE)
	var/list/red_profile = C.get_security_light_profile(SEC_LEVEL_RED)
	TEST_ASSERT(yellow_profile["brightness"] < green_profile["brightness"], "Yellow alert should dim zone brightness.")
	TEST_ASSERT(blue_profile["brightness"] < green_profile["brightness"], "Blue alert should dim zone brightness.")
	TEST_ASSERT(red_profile["color"] == "#8b0000", "Red alert should use emergency red zone lighting.")
	if(state.current_security_level != green)
		state.set_security_level(green, TRUE)
	state.set_security_level(red, TRUE)
	TEST_ASSERT(C.target_color == "#8b0000" && C.target_brightness <= 0.35, "Red alert signal should apply emergency zone lighting.")
	TEST_ASSERT(C.current_color == "#8b0000" && C.current_brightness <= 0.35, "Red alert lighting should apply immediately without waiting for a processing tick.")
	TEST_ASSERT(facility.target_color == "#8b0000" && facility.target_brightness <= 0.35, "Red alert signal should apply emergency lighting to unzoned facility areas.")
	state.set_security_level(yellow, TRUE)
	TEST_ASSERT(C.target_color == C.get_default_color() && C.target_brightness < C.get_default_brightness(), "Yellow alert signal should dim zone lighting.")
	TEST_ASSERT(facility.target_color == facility.get_default_color() && facility.target_brightness < facility.get_default_brightness(), "Yellow alert signal should dim unzoned facility lighting.")
	state.set_security_level(green, TRUE)
	TEST_ASSERT(C.target_color == C.get_default_color() && C.target_brightness == C.get_default_brightness(), "Green alert signal should restore default zone lighting.")
	TEST_ASSERT(facility.target_color == facility.get_default_color() && facility.target_brightness == facility.get_default_brightness(), "Green alert signal should restore default unzoned facility lighting.")
	C.breach_mode = TRUE
	C.target_color = "#8b0000"
	C.target_brightness = 0.35
	TEST_ASSERT(!C.apply_security_level(SEC_LEVEL_GREEN), "Active breach sequence should ignore security lighting overrides.")
	TEST_ASSERT(C.target_color == "#8b0000", "Active breach sequence should retain its target color.")
	C.breach_mode = FALSE
	C.apply_security_level(SEC_LEVEL_GREEN)
	state.set_security_level(green, TRUE)
	pass("Zone lighting responds to security code changes.")
	return 1

/datum/unit_test/scp_medical_triage
	name = "SCP medical triage, quarantine and psychology workflows"

/datum/unit_test/scp_medical_triage/start_test()
	var/turf/T = get_safe_turf()
	TEST_ASSERT(T, "No safe turf for medical triage test.")
	var/datum/controller/subsystem/scp_triage/TR = SSscp_triage
	TEST_ASSERT(TR, "Medical triage subsystem missing.")
	if(!TR)
		return 0
	TR.reset_round_state()
	var/mob/living/carbon/human/doctor = new /mob/living/carbon/human(T)
	doctor.ckey = "uttriagedoc"
	doctor.real_name = "Dr Triage"
	doctor.name = "Dr Triage"
	var/mob/living/carbon/human/patient = new /mob/living/carbon/human(T)
	patient.ckey = "uttriagepat"
	patient.real_name = "Patient One"
	patient.name = "Patient One"
	patient.adjustBruteLoss(40)
	var/case_id = TR.report_patient(patient, "physical_trauma", 4, "Unit test", doctor)
	TEST_ASSERT(case_id, "Reporting a patient should create a triage case.")
	TEST_ASSERT(length(TR.triage_queue) == 1, "Reported patient should enter the triage queue.")
	TEST_ASSERT(TR.report_patient(patient, "physical_trauma", 4, "Unit test", doctor) == case_id, "Duplicate patient report should return the existing case.")
	TEST_ASSERT(length(TR.triage_queue) == 1, "Duplicate report should not queue the patient twice.")
	TEST_ASSERT(TR.triage_patient(case_id, 4, doctor), "Triage should move the patient to active cases.")
	TEST_ASSERT(length(TR.active_cases) == 1 && TR.total_patients_triaged == 1, "Triage should increment active and total counters.")
	TEST_ASSERT(TR.diagnose_patient(case_id, "Blunt trauma", "standard", doctor), "Diagnosis should set the treatment plan.")
	var/brute_before = patient.getBruteLoss()
	TEST_ASSERT(TR.treat_patient(case_id, doctor), "Treatment should complete the case.")
	TEST_ASSERT(patient.getBruteLoss() < brute_before, "Standard treatment should reduce brute damage.")
	TEST_ASSERT(length(TR.treatment_log) == 1 && !length(TR.active_cases), "Completed case should move to the treatment log.")
	var/list/stats = TR.get_doctor_stats(doctor.ckey)
	TEST_ASSERT(stats && stats["total_treated"] == 1, "Treating a case should update doctor statistics.")
	TEST_ASSERT(TR.total_research_contributions > 0, "Treating a patient should contribute medical research.")

	var/mob/living/carbon/human/patient2 = new /mob/living/carbon/human(T)
	patient2.ckey = "uttriagepat2"
	patient2.real_name = "Patient Two"
	patient2.name = "Patient Two"
	patient2.adjustToxLoss(30)
	var/case2 = TR.report_patient(patient2, "toxin_exposure", 3, "Unit test", doctor)
	TEST_ASSERT(case2 && TR.triage_patient(case2, 3, doctor), "Second patient should report and triage.")
	TEST_ASSERT(TR.diagnose_patient(case2, "Toxin exposure", "decontamination", doctor), "Decontamination diagnosis should be accepted.")
	var/tox_before = patient2.getToxLoss()
	TEST_ASSERT(TR.perform_decontamination(case2, doctor), "Decontamination procedure should run.")
	TEST_ASSERT(patient2.getToxLoss() < tox_before, "Decontamination should reduce toxin damage.")
	TEST_ASSERT(TR.treat_patient(case2, doctor), "Decontamination case should complete.")
	TEST_ASSERT(TR.total_decontaminations == 1, "Decontamination counter should increment.")

	var/case3 = TR.report_patient(patient2, "quarantine_risk", 3, "Unit test", doctor)
	TEST_ASSERT(case3 && case3 != case2, "New report should create a new case after the prior case completed.")
	TEST_ASSERT(TR.triage_patient(case3, 3, doctor), "Quarantine patient should triage.")
	TEST_ASSERT(TR.diagnose_patient(case3, "Observation", "quarantine", doctor), "Quarantine diagnosis should be accepted.")
	TEST_ASSERT(TR.quarantine_patient(case3, 60, doctor), "Quarantine action should move the patient to quarantine.")
	TEST_ASSERT(length(TR.quarantine_list) == 1 && TR.total_quarantines == 1, "Quarantine list and counter should update.")
	TEST_ASSERT(TR.release_from_quarantine(case3, doctor), "Releasing from quarantine should complete the case.")
	TEST_ASSERT(!length(TR.quarantine_list) && length(TR.treatment_log) >= 3, "Released case should leave quarantine and enter the log.")

	if(patient.sanity)
		patient.sanity.sanity_level = 40
	var/eval_id = TR.start_evaluation(patient, doctor, "Routine")
	TEST_ASSERT(eval_id && TR.pending_evals == 1, "Starting a psychological evaluation should queue it.")
	var/record_id = TR.record_exposure(patient, "SCP-096", "memetic", "Auditory distress")
	TEST_ASSERT(record_id, "Recording an SCP exposure should create a record.")
	TEST_ASSERT(TR.complete_evaluation(eval_id, "Moderate distress", "Counseling", "Class-B", doctor), "Completing an evaluation should succeed.")
	TEST_ASSERT(TR.completed_evals == 1 && TR.pending_evals == 0 && TR.amnestics_recommended == 1, "Evaluation completion counters should update.")
	var/list/eval_entry = null
	for(var/list/E in TR.evaluations)
		if(E["eval_id"] == eval_id)
			eval_entry = E
			break
	TEST_ASSERT(eval_entry && eval_entry["sanity_score"] == 40 && eval_entry["exposure_level"] > 0, "Evaluation should snapshot sanity and exposure state.")
	var/list/assessment = TR.assess_sanity(patient)
	TEST_ASSERT(assessment["exposure"] > 0, "Assessment should report untreated SCP exposure.")
	TEST_ASSERT(TR.treat_exposure(record_id, "Amnestics"), "Treating an exposure record should succeed.")
	TEST_ASSERT(!TR.treat_exposure(record_id, "Amnestics"), "Treated exposure records should not be treated twice.")
	if(patient.sanity)
		patient.sanity.sanity_level = 20
	var/sanity_before = patient.sanity ? patient.sanity.sanity_level : 0
	TEST_ASSERT(TR.conduct_counseling(patient, doctor), "Counseling should run.")
	TEST_ASSERT(!patient.sanity || patient.sanity.sanity_level > sanity_before, "Counseling should restore sanity.")
	TEST_ASSERT(TR.counseling_sessions == 1, "Counseling counter should increment.")

	TR.reset_round_state()
	TEST_ASSERT(!length(TR.triage_queue) && !length(TR.treatment_log) && TR.completed_evals == 0, "Reset should clear round triage state.")
	qdel(doctor)
	qdel(patient)
	qdel(patient2)
	pass("Medical triage, quarantine and psychology workflows validate.")
	return 1
