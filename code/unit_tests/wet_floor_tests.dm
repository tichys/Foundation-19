/datum/unit_test/wet_floor_component
	name = "Wet Floor Component - add, sync, dry"
	async = 1

	var/turf/simulated/floor/test_turf
	var/check_at

/datum/unit_test/wet_floor_component/start_test()
	test_turf = locate(/turf/simulated/floor) in world
	if(!test_turf)
		fail("No /turf/simulated/floor found in world")
		return 1

	add_wet_floor(test_turf, 2, 5 SECONDS, 0)

	if(test_turf.wet != 2)
		fail("Turf wet is [test_turf.wet], expected 2 after add_wet_floor(2)")
		return 1

	var/datum/component/wet_floor/WF = test_turf.GetComponent(/datum/component/wet_floor)
	if(!WF)
		fail("wet_floor component missing after add_wet_floor")
		return 1

	add_wet_floor(test_turf, 1, 5 SECONDS, 0)
	if(test_turf.wet != 2)
		fail("Turf wet downgraded to [test_turf.wet], expected existing strength 2 to hold")
		return 1

	check_at = world.time + 8 SECONDS
	return 1

/datum/unit_test/wet_floor_component/check_result()
	if(world.time < check_at)
		return 0
	if(!QDELETED(test_turf.GetComponent(/datum/component/wet_floor)))
		fail("wet_floor component still present after its duration elapsed")
		return 1
	if(test_turf.wet != 0)
		fail("Turf wet is [test_turf.wet], expected 0 after drying")
		return 1
	pass("Wet floor applied and dried cleanly")
	return 1

/datum/unit_test/wet_floor_reagent_touch
	name = "Water Reagent - touch_turf wets floor"

/datum/unit_test/wet_floor_reagent_touch/start_test()
	var/turf/simulated/floor/test_turf = locate(/turf/simulated/floor) in world
	if(!test_turf)
		fail("No /turf/simulated/floor found in world")
		return 1

	var/datum/reagents/R = new /datum/reagents(120, GLOB.temp_reagents_holder)
	R.add_reagent(/datum/reagent/water, 40)
	R.touch_turf(test_turf)
	qdel(R)

	if(test_turf.wet < 1)
		fail("Turf wet is [test_turf.wet], expected >= 1 after 40u water touch_turf")
		return 1

	pass("Water touch_turf wetted the floor to [test_turf.wet]")
	return 1
