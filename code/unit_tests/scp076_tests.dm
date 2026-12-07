/datum/unit_test/scp076_emerge
	name = "SCP-076 - dormant to emerged with fast-forwarded timers"
	async = 1

	var/obj/structure/scp076_sarcophagus/box
	var/mob/living/scp076/abel
	var/check_at

/datum/unit_test/scp076_emerge/start_test()
	var/turf/safe_turf = get_safe_turf()
	if(!safe_turf)
		fail("No safe turf landmark for SCP-076 test")
		return 1

	box = new(safe_turf)
	abel = box.contained_scp
	if(!istype(abel))
		fail("Sarcophagus did not spawn SCP-076")
		return 1

	if(abel.loc != box)
		fail("SCP-076 not inside sarcophagus at spawn, loc: [abel.loc]")
		return 1

	if(abel.current_state != SCP076_STATE_DORMANT)
		fail("SCP-076 not dormant at spawn, state: [abel.current_state]")
		return 1

	if(!abel.is_processing)
		fail("SCP-076 is not registered with SSmobs")
		return 1

	// Fast-forward: stir now, awaken in 2s, then emerge.
	abel.dormant_timer = world.time + 2 SECONDS

	check_at = world.time + 15 SECONDS
	return 1

/datum/unit_test/scp076_emerge/check_result()
	if(world.time < check_at)
		return 0

	if(abel.current_state != SCP076_STATE_ACTIVE)
		fail("SCP-076 state is [abel.current_state] after fast-forwarded timers, expected active")
		return 1

	if(abel.loc == box)
		fail("SCP-076 still inside sarcophagus after entering active state")
		return 1

	if(!isturf(abel.loc))
		fail("SCP-076 loc is [abel.loc], expected a turf after emerging")
		return 1

	if(box.icon_state != "open")
		fail("Sarcophagus icon_state is '[box.icon_state]', expected open lid")
		return 1

	pass("SCP-076 emerged onto [abel.loc] with the lid open")
	return 1
