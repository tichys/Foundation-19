/datum/mapPrefab/unit_test_prefab
	stored_as_subtypes = TRUE

/datum/mapPrefab/unit_test_prefab/alpha
	name = "alpha"
	prefabPath = "unit_test_alpha"
	probability = 100
	tags = list("test", "alpha")

/datum/mapPrefab/unit_test_prefab/beta
	name = "beta"
	prefabPath = "unit_test_beta"
	probability = 50
	required = TRUE
	maxNum = 1
	tags = list("test", "beta")

/datum/unit_test/map_prefab_system
	name = "WORLDGEN: Map prefab registry and picker"

/datum/unit_test/map_prefab_system/start_test()
	var/list/prefabs = get_map_prefabs(/datum/mapPrefab/unit_test_prefab)
	TEST_ASSERT(islist(prefabs), "get_map_prefabs did not return a list")
	TEST_ASSERT_EQUAL(length(prefabs), 2, "expected two unit test prefabs")
	TEST_ASSERT(prefabs["alpha"], "alpha prefab missing")
	TEST_ASSERT(prefabs["beta"], "beta prefab missing")
	var/datum/mapPrefab/alpha = prefabs["alpha"]
	var/datum/mapPrefab/beta = prefabs["beta"]

	var/datum/mapPrefab/picked = pick_map_prefab(/datum/mapPrefab/unit_test_prefab, null, list("test"))
	TEST_ASSERT(picked == beta, "required prefab beta should be picked first, got [picked ? picked.name : "null"]")

	beta.nPlaced = beta.maxNum
	picked = pick_map_prefab(/datum/mapPrefab/unit_test_prefab, null, list("test"))
	TEST_ASSERT(picked == alpha, "expected alpha after beta reached maxNum, got [picked ? picked.name : "null"]")
	beta.nPlaced = 0

	picked = pick_map_prefab(/datum/mapPrefab/unit_test_prefab, list("beta"))
	TEST_ASSERT(picked == beta, "wanted_tags_any failed to select beta")
	picked = pick_map_prefab(/datum/mapPrefab/unit_test_prefab, null, list("alpha"))
	TEST_ASSERT(picked == alpha, "wanted_tags_all failed to select alpha")
	picked = pick_map_prefab(/datum/mapPrefab/unit_test_prefab, null, list("test"), list("beta"))
	TEST_ASSERT(picked == alpha, "unwanted_tags failed to exclude beta")
	TEST_ASSERT(isnull(pick_map_prefab(/datum/mapPrefab/unit_test_prefab, null, list("nonexistent"))), "unexpected prefab picked for impossible tags")

	alpha.prefabSizeX = world.maxx + 10
	TEST_ASSERT(isnull(alpha.adjust_position(locate(1, 1, 1))), "adjust_position accepted an oversized prefab")
	alpha.prefabSizeX = null
	TEST_ASSERT(!isnull(alpha.adjust_position(locate(1, 1, 1))), "adjust_position rejected a normal prefab")

	pass("Map prefab registry and picker behaved as expected.")
	return 1

