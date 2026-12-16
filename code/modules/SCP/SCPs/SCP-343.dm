/mob/living/carbon/human/scp343
	name = "strange elderly man"
	desc = "A mysterious powerful man. He looks a lot like what you would imagine god to look like."
	icon = 'icons/SCP/scp-343.dmi'
	icon_state = null

	see_invisible = SEE_INVISIBLE_NOLIGHTING
	see_in_dark = 7

	status_flags = CANPUSH|GODMODE

	roundstart_traits = list(TRAIT_ADVANCED_TOOL_USER)

	/// Next world.time the benevolent presence may speak.
	var/next_phrase = 0
	/// How often the presence murmurs a calming line.
	var/phrase_interval = 45 SECONDS
	/// Range at which his calming presence is felt.
	var/presence_range = 6
	var/static/list/pleasant_phrases = list(
		"Peace be with you.",
		"Do not be afraid. All things pass.",
		"Every ending is a beginning.",
		"The universe is kinder than you think.",
		"You are loved, whether you know it or not.",
		"Be gentle with yourself.",
		"Even the longest night ends.",
		"Kindness costs nothing and means everything.",
		"You are more than your suffering.",
		"The walls of this place are... suggestions.",
	)

	//Config

	///Cooldown for our phasing ability
	var/phase_cooldown = 5 SECONDS
	///How long it takes us to phase
	var/phase_time = 2 SECONDS
	var/move_delay = 3.0
	//Mechanical
/mob/living/carbon/human/scp343/verb/object_phase()
	phase_time = 1 SECOND

	var/obj/target_object = null
	for(var/obj/O in get_step(src, dir))
		// Things that we will ignore
		if(!isstructure(O) && !ismachinery(O))
			continue

		if(!O.density)
			continue

		// Things that will block our phasing
		if(istype(O, /obj/machinery/shieldwall) || istype(O, /obj/machinery/shieldwallgen))
			to_chat(src, SPAN_WARNING("You cannot phase through [O]."))
			return

		// There can be more than one available dense object, but that doesn't matter
		target_object = O

	if(!istype(target_object))
		to_chat(src, SPAN_WARNING("There's nothing to phase through in that direction."))
		return

	var/turf/target_turf = get_step(target_object, dir)
	if(target_turf.density)
		to_chat(src, SPAN_WARNING("\The [target_turf] is preventing us from phasing in that direction."))
		return

	// Mob effects
	var/old_layer = layer
	var/anim_x = 0
	var/anim_y = 0
	layer = OBSERVER_LAYER

	if(dir in list(NORTH, NORTHEAST, NORTHWEST))
		anim_y = 32
	if(dir in list(SOUTH, SOUTHEAST, SOUTHWEST))
		anim_y = -32
	if(dir in list(EAST, NORTHEAST, SOUTHEAST))
		anim_x = 32
	if(dir in list(WEST, NORTHWEST, SOUTHWEST))
		anim_x = -32
	animate(src, pixel_x = anim_x, pixel_y = anim_y, time = phase_time)

	//if(do_after(src, phase_time, target_object))
	forceMove(get_step(src, dir))
	visible_message(SPAN_NOTICE("[src] silently phases through [target_object]"))

	layer = old_layer
	pixel_x = 0
	pixel_y = 0
	///Cooldow tracker for our phasing ability
/mob/living/carbon/human/scp343/Initialize(mapload, new_species = "SCP-343")
	. = ..()
	SCP = new /datum/scp/god(
		src,
		"strange elderly man",
		SCP_SAFE,
		"343",
		SCP_PLAYABLE|SCP_ROLEPLAY
	)

	add_language(LANGUAGE_ENGLISH)
	add_language(LANGUAGE_HUMAN_FRENCH)
	add_language(LANGUAGE_HUMAN_GERMAN)
	add_language(LANGUAGE_HUMAN_SPANISH)
	if(!(MUTATION_XRAY in mutations))
		mutations.Add(MUTATION_XRAY)
		update_mutations()
		update_sight()

	add_verb(src, list(
		/mob/living/carbon/human/scp343/verb/object_phase,
		/mob/living/carbon/human/scp343/verb/change_shell,
		/mob/living/carbon/human/scp343/verb/conjure,
		/mob/living/carbon/human/scp343/verb/cleanse,
		/mob/living/carbon/human/scp343/verb/divine_step,
	))

	SCP.min_time = 15 MINUTES
	SCP.min_playercount = 20

	if(SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)

// 343 is a benevolent, godlike presence. Looking upon him RESTORES sanity
// rather than draining it -- he's the only SCP whose exposure heals.
/datum/scp/god

/datum/scp/god/OnExamine(datum/source, mob/examinee)
	if(!ishuman(examinee))
		return
	var/mob/living/carbon/human/H = examinee
	// Anomalies are immune to each other; no self-healing loops either.
	if(H.SCP)
		return
	if(H.sanity)
		// Calming presence: +4 sanity, and eases SCP-exposure trauma --
		// having met a benevolent god makes the other anomalies less awful.
		H.sanity.adjust_sanity(4, "scp343_gaze")
		H.sanity.remove_trauma(TRAUMA_SCP_EXPOSURE, 5)
		H.sanity.hallucination_level = max(0, H.sanity.hallucination_level - 5)
		if(prob(10))
			to_chat(examinee, SPAN_NOTICE("A strange calm washes over you as you look upon [H]."))
	// Codex + job designation info still apply.
	codex_on_first_examine(H, designation)
	var/datum/job/job = SSjobs.get_by_title(H.job)
	if(job && (job.department_flag & (COM|SCI|SEC)))
		to_chat(examinee, SPAN_CLASS("scp", "You know this is SCP-[designation]!"))

//Mechanics

/mob/living/carbon/human/scp343/Life()
	. = ..()
	if(stat == DEAD)
		return
	process_benevolent_presence()

/mob/living/carbon/human/scp343/proc/process_benevolent_presence()
	if(world.time < next_phrase)
		return
	next_phrase = world.time + phrase_interval
	var/list/hearers = list()
	for(var/mob/living/carbon/human/H in range(presence_range, src))
		if(H == src || H.stat == DEAD || H.SCP)
			continue
		if(H.client)
			hearers += H
		if(H.sanity)
			H.sanity.adjust_sanity(1, "scp343_presence")
			H.sanity.hallucination_level = max(0, H.sanity.hallucination_level - 2)
		if(H.health < H.maxHealth)
			H.adjustBruteLoss(-2)
			H.adjustFireLoss(-2)
			H.adjustToxLoss(-1)
			H.adjustOxyLoss(-1)
	if(length(hearers) && length(pleasant_phrases))
		say(pick(pleasant_phrases))

//Overrides

/mob/living/carbon/human/scp343/UnarmedAttack(atom/A, proximity)
	if((a_intent == I_HURT) && iscarbon(A))
		to_chat(src, SPAN_WARNING("You know better than to hurt one of your own children."))
		return

	if((a_intent == I_HELP) && ismob(A))
		var/mob/living/target = A
		to_chat(src, SPAN_WARNING("You start to heal [target]'s wounds"))
		visible_message(SPAN_NOTICE("\The [src] starts to heal [target]'s wounds"))
		if(!do_after(src, 12 SECONDS, A, bonus_percentage = 25))
			return
		target.revive()
		visible_message(SPAN_NOTICE("\The [src] has fully healed [target]!"))
		return

	return ..()

/mob/living/carbon/human/scp343/get_pressure_weakness()
	return 0

/mob/living/carbon/human/scp343/handle_breath()
	return 1

/mob/living/carbon/human/scp343/movement_delay(decl/move_intent/using_intent = move_intent)
	return 3.0

//TODO: Change pathing of SCPs to no longer be humans so that we dont have to do this bullshit.
/mob/living/carbon/human/scp343/update_icons()
	return

/mob/living/carbon/human/scp343/on_update_icon()
	if(lying || resting)
		var/matrix/M =  matrix()
		transform = M.Turn(90)
	else
		transform = null
	return


/mob/living/carbon/human/scp343/verb/change_shell()
	set name = "Change shell"
	set category = "SCP"
	set desc = "Become unreal"

	// Invisible
	if (alpha < 255)
		alpha = 255
		move_delay = 3.0 // Default speed
	else if (alpha == 255)
		alpha = 0
		move_delay = 1.0 // Max speed


	to_chat(src, SPAN_WARNING("You change your visibility."))

/mob/living/carbon/human/scp343/movement_delay()
	return move_delay

/mob/living/carbon/human/scp343/verb/conjure()
	set name = "Conjure"
	set category = "SCP"
	set desc = "Bring food or drink into existence from nothing."
	var/choice = tgui_input_list(src, "What would you like to bring into existence?", "Conjure", list("Cheese Wheel", "Meat Steak", "Wine Bottle"))
	if(!choice)
		return
	var/path
	switch(choice)
		if("Cheese Wheel")
			path = /obj/item/reagent_containers/food/snacks/sliceable/cheesewheel
		if("Meat Steak")
			path = /obj/item/reagent_containers/food/snacks/meatsteak
		if("Wine Bottle")
			path = /obj/item/reagent_containers/food/drinks/bottle/wine
	if(!path)
		return
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/obj/item/I = new path(T)
	visible_message(SPAN_NOTICE("\The [src] gestures, and \a [I] simply appears out of nothing."))
	hook_scp_interaction("343", src, "conjured [I.name]")

/mob/living/carbon/human/scp343/verb/cleanse()
	set name = "Cleanse"
	set category = "SCP"
	set desc = "Wash away affliction from someone nearby."
	var/mob/living/carbon/human/target
	for(var/mob/living/carbon/human/H in oview(src, 2))
		if(H != src && H.stat != DEAD && !H.SCP)
			target = H
			break
	if(!target)
		to_chat(src, SPAN_WARNING("There is no one nearby to cleanse."))
		return
	if(length(target.diseases))
		for(var/datum/disease/D in target.diseases.Copy())
			D.Cure()
	target.adjustToxLoss(-50)
	target.adjustBruteLoss(-25)
	target.adjustFireLoss(-25)
	if(target.sanity)
		target.sanity.adjust_sanity(25, "scp343_cleanse")
		target.sanity.hallucination_level = 0
	target.visible_message(SPAN_NOTICE("\The [src] lays a hand on [target], and a calm light washes their afflictions away."), SPAN_NOTICE("A warm, weightless calm washes over you. Your afflictions are gone."))
	hook_scp_interaction("343", src, "cleansed [target.real_name]")

/mob/living/carbon/human/scp343/verb/divine_step()
	set name = "Divine step"
	set category = "SCP"
	set desc = "Step through reality to somewhere nearby."
	var/list/candidates = list()
	for(var/turf/T in range(7, src))
		if(T.density || !istype(T, /turf/simulated/floor))
			continue
		candidates += T
	if(!length(candidates))
		to_chat(src, SPAN_WARNING("There is nowhere to step to."))
		return
	var/turf/dest = pick(candidates)
	visible_message(SPAN_NOTICE("\The [src] simply... steps out of reality."))
	forceMove(dest)
	visible_message(SPAN_NOTICE("\The [src] steps back into reality nearby."))
