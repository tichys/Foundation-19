/mob/living/carbon/human/unit_test_hearer
	var/list/heard_messages = list()
	var/list/heard_verbs = list()

/mob/living/carbon/human/unit_test_hearer/hear_say(message, verb = "says", datum/language/language = null, alt_name = "", italics = 0, mob/speaker = null, sound/speech_sound, sound_vol)
	heard_messages += message
	heard_verbs += verb
	return message

/datum/unit_test/multiz
	name = "MULTIZ template"
	template = /datum/unit_test/multiz
	async = 1
	var/turf/lower_turf
	var/turf/upper_turf
	var/turf/hole_turf
	var/list/tracked = list()
	var/check_deadline

/datum/unit_test/multiz/proc/find_multiz_turfs(require_air = FALSE)
	for(var/turf/simulated/open/hole in world)
		if(!hole.below || !TURF_IS_MIMICING(hole))
			continue
		var/area/hole_area = get_area(hole)
		if(!hole_area || !hole_area.has_gravity())
			continue
		if(locate(/obj/structure/lattice, hole) || locate(/obj/structure/catwalk, hole))
			continue
		var/turf/lower = hole.below
		if(!istype(lower, /turf/simulated) || lower.above != hole || isopenspace(lower) || isspaceturf(lower) || lower.density)
			continue
		var/area/lower_area = get_area(lower)
		if(!lower_area || !lower_area.has_gravity())
			continue
		if(require_air)
			var/datum/gas_mixture/lower_air = lower.return_air()
			if(!lower_air || lower_air.return_pressure() <= SOUND_MINIMUM_PRESSURE)
				continue
		for(var/dir in GLOB.cardinal)
			var/turf/upper = get_step(hole, dir)
			if(!upper || isopenspace(upper) || isspaceturf(upper) || upper.density)
				continue
			var/area/upper_area = get_area(upper)
			if(!upper_area || !upper_area.has_gravity())
				continue
			if(require_air)
				var/datum/gas_mixture/upper_air = upper.return_air()
				if(!upper_air || upper_air.return_pressure() <= SOUND_MINIMUM_PRESSURE)
					continue
			lower_turf = lower
			hole_turf = hole
			upper_turf = upper
			return TRUE
	return FALSE

/datum/unit_test/multiz/proc/track(atom/A)
	tracked += A
	return A

/datum/unit_test/multiz/proc/prepare_human(mob/living/carbon/human/H, godmode = TRUE)
	H.stat = CONSCIOUS
	H.sleeping = 0
	H.paralysis = 0
	H.stunned = 0
	H.weakened = 0
	H.ear_deaf = 0
	H.sdisabilities &= ~DEAFENED
	H.status_flags &= ~FAKEDEATH
	if(godmode)
		H.status_flags |= GODMODE
	var/datum/language/english = all_languages[LANGUAGE_ENGLISH]
	if(english)
		H.languages |= english
		H.default_language = english
	return H

/datum/unit_test/multiz/proc/cleanup()
	for(var/atom/A in tracked)
		if(QDELETED(A))
			continue
		if(ismob(A))
			GLOB.player_list -= A
		qdel(A)
	tracked.Cut()
	lower_turf = null
	upper_turf = null
	hole_turf = null

/datum/unit_test/multiz/cross_z_hearing
	name = "MULTIZ: Cross-z hearing through open space"
	var/mob/living/carbon/human/lower_mob
	var/mob/living/carbon/human/upper_mob

/datum/unit_test/multiz/cross_z_hearing/start_test()
	if(!find_multiz_turfs())
		skip("No multi-z open-space pair available.")
		return TRUE
	lower_mob = prepare_human(track(new /mob/living/carbon/human(lower_turf)))
	upper_mob = prepare_human(track(new /mob/living/carbon/human(upper_turf)))
	hole_turf.update_mimic()
	check_deadline = world.time + 10 SECONDS
	return TRUE

/datum/unit_test/multiz/cross_z_hearing/check_result()
	if(!lower_mob || !upper_mob)
		return TRUE
	if(!lower_mob.bound_overlay)
		if(world.time >= check_deadline)
			cleanup()
			fail("Lower mob never received a z-mimic overlay.")
			return TRUE
		return FALSE
	var/upper_heard = upper_mob.can_hear(lower_mob)
	var/lower_heard = lower_mob.can_hear(upper_mob)
	if(!upper_heard || !lower_heard)
		cleanup()
		fail("Cross-z hearing failed (upper heard lower: [upper_heard], lower heard upper: [lower_heard]).")
		return TRUE
	cleanup()
	pass("Both decks could hear each other through open space.")
	return TRUE

/datum/unit_test/multiz/cross_z_speech
	name = "MULTIZ: Cross-z speech through open space"
	var/mob/living/carbon/human/speaker
	var/mob/living/carbon/human/unit_test_hearer/hearer
	var/stage = 0

/datum/unit_test/multiz/cross_z_speech/start_test()
	if(!find_multiz_turfs(TRUE))
		skip("No pressurized multi-z open-space pair available.")
		return TRUE
	speaker = prepare_human(track(new /mob/living/carbon/human(lower_turf)))
	hearer = prepare_human(track(new /mob/living/carbon/human/unit_test_hearer(upper_turf)))
	speaker.universal_speak = TRUE
	hearer.universal_understand = TRUE
	GLOB.player_list |= hearer
	hole_turf.update_mimic()
	check_deadline = world.time + 10 SECONDS
	return TRUE

/datum/unit_test/multiz/cross_z_speech/check_result()
	if(!speaker || !hearer)
		return TRUE
	if(stage == 0)
		if(!speaker.bound_overlay)
			if(world.time >= check_deadline)
				cleanup()
				fail("Lower-deck speaker never received a z-mimic overlay.")
				return TRUE
			return FALSE
		speaker.say("lower to upper")
		if(!length(hearer.heard_messages) || !findtext(hearer.heard_messages[length(hearer.heard_messages)], "lower to upper"))
			var/heard_up = length(hearer.heard_messages) ? hearer.heard_messages[length(hearer.heard_messages)] : "none"
			cleanup()
			fail("Upper-deck listener did not receive lower-deck speech (heard: [heard_up]).")
			return TRUE
		hearer.heard_messages.Cut()
		hearer.heard_verbs.Cut()
		speaker.forceMove(upper_turf)
		hearer.forceMove(lower_turf)
		hole_turf.update_mimic()
		check_deadline = world.time + 10 SECONDS
		stage = 1
		return FALSE
	if(!hearer.bound_overlay)
		if(world.time >= check_deadline)
			cleanup()
			fail("Lower-deck listener never received a z-mimic overlay.")
			return TRUE
		return FALSE
	speaker.say("upper to lower")
	if(!length(hearer.heard_messages) || !findtext(hearer.heard_messages[length(hearer.heard_messages)], "upper to lower"))
		var/heard_down = length(hearer.heard_messages) ? hearer.heard_messages[length(hearer.heard_messages)] : "none"
		cleanup()
		fail("Lower-deck listener did not receive upper-deck speech (heard: [heard_down]).")
		return TRUE
	var/verb = hearer.heard_verbs[length(hearer.heard_verbs)]
	if(!findtext(verb, "from above"))
		cleanup()
		fail("Lower-deck listener heard speech with unexpected verb '[verb]'.")
		return TRUE
	cleanup()
	pass("Cross-z speech worked in both directions with 'from above' on the lower deck.")
	return TRUE

/datum/unit_test/multiz/cross_z_shooting
	name = "MULTIZ: Cross-z projectile impact through open space"
	async = 1
	var/mob/living/carbon/human/target_mob
	var/obj/item/projectile/test_projectile

/datum/unit_test/multiz/cross_z_shooting/start_test()
	if(!find_multiz_turfs())
		skip("No multi-z open-space pair available.")
		return TRUE
	target_mob = prepare_human(track(new /mob/living/carbon/human(lower_turf)), FALSE)
	target_mob.lying = TRUE
	target_mob.a_intent = I_HELP
	test_projectile = track(new /obj/item/projectile(upper_turf))
	test_projectile.fired = TRUE
	test_projectile.hitscan = FALSE
	test_projectile.starting = upper_turf
	test_projectile.original = target_mob
	test_projectile.def_zone = BP_CHEST
	test_projectile.hitchance_mod = 100
	test_projectile.forceMove(hole_turf)
	check_deadline = world.time + 10 SECONDS
	return TRUE

/datum/unit_test/multiz/cross_z_shooting/check_result()
	if(!target_mob)
		return TRUE
	if(target_mob.getBruteLoss() > 0)
		cleanup()
		pass("Projectile fell through open space and hit the lower-deck target.")
		return TRUE
	if(world.time >= check_deadline)
		var/brute = target_mob.getBruteLoss()
		cleanup()
		fail("Projectile did not damage the lower-deck target (brute [brute]).")
		return TRUE
	return FALSE
