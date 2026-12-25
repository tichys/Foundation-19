/mob/living/carbon/human/scp049
	name = "plague doctor"
	desc = "A mysterious plague doctor."
	icon = 'icons/SCP/scp-049.dmi'

	status_flags = NO_ANTAG | SPECIES_FLAG_NO_EMBED | SPECIES_FLAG_NEED_DIRECT_ABSORB

	roundstart_traits = list(TRAIT_ADVANCED_TOOL_USER)

	handcuffs_breakout_modifier = 0.2
	ai_controller_type = /datum/ai_controller/scp049

	//Config

	/// Emote cooldown
	var/emote_cooldown = 5 SECONDS
	/// Door force open cooldown
	var/door_cooldown = 10 SECONDS
	/// Base regen
	var/base_regen = 0.05
	/// How much our regen is multiplied by for each instance of 049-1. (be careful this is exponential)
	var/regen_multiply = 1.5
	/// Heal cooldown
	var/heal_cooldown = 2 SECONDS

	// Mechanical

	/// Amount of zombies we achieved so far
	var/cured_count = 0
	/// Amount of ticks left before bonus move speed dissipates. The higher it is - the higher is move speed
	var/anger_timer = 0
	/// How high can anger_timer go
	var/anger_timer_max = 40
	/// Last speech heard up closed
	var/last_interaction_time = 0
	/// How much time should pass without interactions to be able to get up and leave
	var/patience_limit = 25 MINUTES
	/// The area we spawned in
	var/area/home_area = null

	/// Emote cooldown tracker
	var/emote_cooldown_track
	/// Door cooldown tracker
	var/door_cooldown_track
	/// Heal cooldown tracker
	var/heal_cooldown_track
	/// Cooldown for patience message
	var/patience_cooldown_track

	var/cures_attempted = 0
	var/cures_successful = 0
	var/containment_breaches = 0
	var/session_start_time = 0
	var/breach_cooldown_track = 0
	var/breach_cooldown = 60 SECONDS
	var/breach_range = 7
	var/next_dialogue_time = 0
	var/dialogue_cooldown = 30 SECONDS
	var/list/servant_refs = list()
	var/obj/item/paper/my_journal
	var/mob/living/carbon/human/scp049_ai_cure_target = null
	var/next_servant_command = 0
	/// Timed suppression of the cure compulsion from cross-anomaly influences.
	var/compulsion_suppressed_until = 0

/mob/living/carbon/human/scp049/Initialize(mapload, new_species = "SCP-049")
	. = ..()
	SCP = new /datum/scp(
		src, // Ref to actual SCP atom
		"plague doctor", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_EUCLID, //Obj Class
		"049", //Numerical Designation
		SCP_PLAYABLE|SCP_ROLEPLAY
	)

	SCP.min_time = 25 MINUTES
	SCP.min_playercount = 25 //mostly a RP scp, cant escape as soon as they spawn in
	SCP.custom_possession_announce = TRUE // do_possession sends its own motion-sensor line

	add_verb(src, list(
		/mob/living/carbon/human/scp049/verb/Greetings,
		/mob/living/carbon/human/scp049/verb/YetAnotherVictim,
		/mob/living/carbon/human/scp049/verb/YouAreNotDoctor,
		/mob/living/carbon/human/scp049/verb/SenseDiseaseInYou,
		/mob/living/carbon/human/scp049/verb/HereToCureYou,
		/mob/living/carbon/human/scp049/verb/CommandServants,
		/mob/living/carbon/human/scp049/verb/ForceBreach,
		/mob/living/carbon/human/scp049/verb/WriteJournalEntry,
		/mob/living/carbon/human/scp049/verb/SessionReport,
	))

	InitSkills()
	add_language(LANGUAGE_ENGLISH)
	add_language(LANGUAGE_HUMAN_FRENCH)
	add_language(LANGUAGE_HUMAN_GERMAN)
	add_language(LANGUAGE_HUMAN_SPANISH)
	add_language(LANGUAGE_PLAGUESPEAK_GLOBAL)

	home_area = get_area(src)
	session_start_time = world.time

	var/obj/item/storage/firstaid/adv/bag = new(src)
	bag.name = "doctor's bag"
	my_journal = new /obj/item/paper(bag)
	my_journal.name = "SCP-049 journal"
	my_journal.desc = "A worn leather journal filled with neat, patient observations."
	my_journal.info = "The Pestilence spreads through this place. I will cure them all, one by one."
	equip_to_slot_or_del(bag, slot_back)

/mob/living/carbon/human/scp049/proc/InitSkills()
	skillset.skill_list = list()
	for(var/decl/hierarchy/skill/S in GLOB.skills)
		skillset.skill_list[S.type] = SKILL_UNTRAINED
	skillset.skill_list[SKILL_COOKING] = SKILL_TRAINED
	skillset.skill_list[SKILL_HAULING] = SKILL_MASTER
	skillset.skill_list[SKILL_COMBAT] = SKILL_EXPERIENCED
	skillset.skill_list[SKILL_ANATOMY] = SKILL_MASTER
	skillset.skill_list[SKILL_CHEMISTRY] = SKILL_MASTER
	skillset.skill_list[SKILL_MEDICAL] = SKILL_MASTER
	skillset.skill_list[SKILL_SCIENCE] = SKILL_EXPERIENCED
	skillset.on_levels_change()
	if(!(MUTATION_XRAY in mutations))
		mutations.Add(MUTATION_XRAY)
		update_mutations()
		update_sight()

/mob/living/carbon/human/scp049/do_possession(mob/observer/ghost/possessor)
	if(!..())
		return
	priority_announcement.Announce("Motion sensors triggered in the containment chamber of SCP-049, on-site security personnel are to investigate the issue.", "Motion Sensors", 'sounds/AI/049.ogg')
	last_interaction_time = world.time + 5 MINUTES

//Mechanics

/mob/living/carbon/human/scp049/proc/AttackVoiceLine() //for when we're up to no good!
	var/voiceline = list('sounds/scp/voice/SCP049_1.ogg','sounds/scp/voice/SCP049_2.ogg','sounds/scp/voice/SCP049_3.ogg','sounds/scp/voice/SCP049_4.ogg','sounds/scp/voice/SCP049_5.ogg')
	playsound(src, pick(voiceline), 30)
	show_sound_effect(loc, src)

/mob/living/carbon/human/scp049/proc/OpenDoor(obj/machinery/door/A)
	if((world.time - door_cooldown_track) < door_cooldown)
		to_chat(src, SPAN_WARNING("You cant open another door just yet!"))
		return

	if(!istype(A))
		return

	if(!A.density)
		return

	if(!A.Adjacent(src))
		to_chat(src, SPAN_WARNING("\The [A] is too far away."))
		return

	var/open_time = 8 SECONDS - anger_timer * 2
	if(istype(A, /obj/machinery/door/blast))
		if(get_area(src) == home_area && world.time <= last_interaction_time + patience_limit && anger_timer < 5)
			to_chat(src, SPAN_WARNING("You don't feel like leaving just yet."))
			return
		open_time += 10 SECONDS

	if(istype(A, /obj/machinery/door/airlock))
		var/obj/machinery/door/airlock/AR = A
		if(AR.locked)
			open_time += 3 SECONDS
		if(AR.welded)
			open_time += 3 SECONDS
		if(AR.secured_wires)
			open_time += 3 SECONDS

	if(istype(A, /obj/machinery/door/airlock/highsecurity))
		open_time += 6 SECONDS

	A.visible_message(SPAN_WARNING("\The [src] begins to pry open \the [A]!"))
	playsound(get_turf(A), 'sounds/machines/airlock_creaking.ogg', 35, 1)
	door_cooldown_track = world.time + open_time // To avoid sound spam

	if(!do_after(src, open_time, A))
		return

	if(istype(A, /obj/machinery/door/blast))
		var/obj/machinery/door/blast/DB = A
		DB.visible_message(SPAN_DANGER("\The [src] forcefully opens \the [DB]!"))
		DB.force_open()
		return

	if(istype(A, /obj/machinery/door/airlock))
		var/obj/machinery/door/airlock/AR = A
		AR.unlock(TRUE) // No more bolting in the SCPs and calling it a day
		AR.welded = FALSE

	A.set_broken(TRUE)
	A.do_animate("spark")
	var/check = A.open(1)
	visible_message("\The [src] slices \the [A]'s controls[check ? ", ripping it open!" : ", breaking it!"]")

//Overrides

/mob/living/carbon/human/scp049/on_update_icon()
	if(lying || resting)
		var/matrix/M =  matrix()
		transform = M.Turn(90)
	else
		transform = null
	return

/mob/living/carbon/human/scp049/Life()
	. = ..()

	handle_regular_hud_updates()
	process_pestilence_hud(src)
	anger_timer = max(anger_timer - 1, 0)

	if(world.time >= next_dialogue_time)
		next_dialogue_time = world.time + dialogue_cooldown
		passive_pestilence_sense()

	// Breach message
	if(world.time > patience_cooldown_track && world.time > last_interaction_time + patience_limit && get_area(src) == home_area)
		patience_cooldown_track = world.time + 5 MINUTES
		to_chat(src, SPAN_DANGER("They really abandoned you in here..? Seems like it's time to take a walk."))
		anger_timer = min(anger_timer + 15, anger_timer_max)

	//Regen (The more zombies we have the more we heal)
	if((world.time - heal_cooldown_track) < heal_cooldown || cured_count < 1)
		return

	var/heal_amount = -max((base_regen * (cured_count * regen_multiply)), base_regen)
	adjustBruteLoss(heal_amount)

	// Bones knit themselves back together over time. mend_fracture() only
	// succeeds once the limb has regenerated past the re-break threshold,
	// so freshly-broken bones stay broken until the regen catches up.
	for(var/obj/item/organ/external/E in organs)
		if((E.status & ORGAN_BROKEN) && E.mend_fracture())
			to_chat(src, SPAN_NOTICE("You feel the shattered bones in your [E.name] knit back together."))

/mob/living/carbon/human/scp049/UnarmedAttack(atom/target as obj|mob)
	if(!istype(target))
		return

	if(istype(target, /obj/machinery/door))
		setClickCooldown(CLICK_CD_ATTACK)
		OpenDoor(target)
		return

	if(!ishuman(target) || isscp049(target))
		return ..()

	var/mob/living/carbon/human/H = target

	if(isspecies(H, SPECIES_SCP049_1))
		return ..()

	if(!H.humanStageHandler.getStage("Pestilence"))
		to_chat(src, SPAN_DANGER("They are not infected with the Pestilence."))
		return

	if(H.SCP)
		to_chat(src, SPAN_WARNING("This thing... it isnt normal... you cannot cure it."))
		return

	setClickCooldown(CLICK_CD_ATTACK)

	switch(a_intent)
		if(I_HELP)
			to_chat(src, SPAN_NOTICE("You refrain from curing as your intent is set to help."))
			return ..()
		if(I_HURT)
			if(H.stat == DEAD)
				to_chat(src, SPAN_NOTICE("They are ready for your cure."))
			else if(can_touch_bare_skin(H))
				visible_message(SPAN_DANGER(SPAN_ITALIC("[src] reaches towards [H]!")))
				AttackVoiceLine()
				H.death(deathmessage = "suddenly becomes very still...", show_dead_message = "You have been killed by SCP-[SCP.designation]. Be patient as you may yet be cured...")
			else
				// Crowd control tool!
				if(anger_timer >= anger_timer_max * 0.75)
					visible_message(SPAN_DANGER(SPAN_ITALIC("[src] reaches towards [H], making them stumble!")))
					H.Weaken(10)
					return
				visible_message(SPAN_WARNING(SPAN_ITALIC("[src] reaches towards [H], but nothing happens...")))
				to_chat(src, SPAN_WARNING("\The target's [zone_sel.selecting] is covered. You must make contact with bare skin to kill!"))
			return
	return ..()

/mob/living/carbon/human/scp049/attack_hand(mob/living/carbon/human/M)
	if(isspecies(M, SPECIES_SCP049_1))
		to_chat(M, SPAN_DANGER(SPAN_BOLD("Do not attack your master!")))
		return

	if(M.a_intent != I_HELP && M != src)
		M.humanStageHandler.setStage("Pestilence", 1)
		anger_timer = min(anger_timer + 2, anger_timer_max)

	return ..()

/mob/living/carbon/human/scp049/bullet_act(obj/item/projectile/P, def_zone)
	if(!ishuman(P.firer))
		return

	if(isspecies(P.firer, SPECIES_SCP049_1))
		to_chat(P.firer, SPAN_DANGER(SPAN_BOLD("Do not attack your master!")))
		return

	if(P.damage && !P.nodamage && (P.firer != src))
		var/mob/living/carbon/human/H = P.firer
		H.humanStageHandler.setStage("Pestilence", 1)
		anger_timer = min(anger_timer + 2, anger_timer_max)

	return ..()

/mob/living/carbon/human/scp049/attackby(obj/item/W, mob/user)
	if(isspecies(user, SPECIES_SCP049_1))
		to_chat(user, SPAN_DANGER(SPAN_BOLD("Do not attack your master!")))
		return

	if((W.force > 0) && ishuman(user) && (user != src))
		var/mob/living/carbon/human/H = user
		H.humanStageHandler.setStage("Pestilence", 1)
		anger_timer = min(anger_timer + 2, anger_timer_max)

	return ..()

/mob/living/carbon/human/scp049/GetUnbuckleTime()
	return 15 SECONDS

// SCP-049 wrenches his way out of restraints with unnatural strength.
// Routes through the standard cuff-break path (7 second still-stand, cuffs
// destroyed) instead of the slow fiddle-escape.
/mob/living/carbon/human/scp049/can_break_cuffs()
	return TRUE

/mob/living/carbon/human/scp049/examinate(atom/A)
	. = ..()
	if(!ishuman(A))
		return
	var/mob/living/carbon/human/H = A
	if(H.humanStageHandler.getStage("Pestilence"))
		var/pest_message = pick("They reek of the disease.", "They need to be cured.", "The disease is strong in them.", "You sense the pestilence in them.")
		to_chat(src, "[SPAN_DANGER(SPAN_BOLD(pest_message))]")

/mob/living/carbon/human/scp049/hear_say(message, verb = "says", datum/language/language = null, alt_name = "", italics = 0, mob/speaker = null, sound/speech_sound, sound_vol)
	. = ..()
	// Check if the speaker is not SCP-049 itself
	if(speaker == src)
		return
	// Update the last interaction time to the current time
	last_interaction_time = world.time

//Util Overrides

/mob/living/carbon/human/scp049/update_icons()
	return

/mob/living/carbon/human/scp049/get_pressure_weakness()
	return 0

/mob/living/carbon/human/scp049/handle_breath()
	return 1

/mob/living/carbon/human/scp049/movement_delay(decl/move_intent/using_intent = move_intent)
	return 3.0 - round(anger_timer * 0.03, 0.1)

// Override for footstep volume
/mob/living/carbon/human/scp049/handle_footsteps()
	if(!has_footsteps())
		return

	 //every other turf makes a sound
	if((step_count % 2) && MOVING_QUICKLY(src))
		return

	// don't need to step as often when you hop around
	if((step_count % 3) && !has_gravity(src))
		return

	if(istype(move_intent, /decl/move_intent/creep)) //We don't make sounds if we're tiptoeing
		return

	var/turf/T = get_turf(src)
	if(istype(T))
		var/footsound = T.get_footstep_sound(src)
		if(footsound)
			var/range = -(world.view - 2)
			var/volume = 70
			if(MOVING_DELIBERATELY(src))
				volume -= 45
				range -= 0.333
			playsound(T, footsound, volume, 1, range)
			play_special_footstep_sound(T, volume, range)

	show_sound_effect(T, src)

// Emotes

/mob/living/carbon/human/scp049/verb/Greetings()
	set category = "SCP-049"
	set name = "Greetings"

	if(!CanSpecialEmote())
		return

	playsound(src, 'sounds/scp/voice/SCP049_1.ogg', 30)
	say("Greetings.")
	show_sound_effect(loc, src)

/mob/living/carbon/human/scp049/verb/YetAnotherVictim()
	set category = "SCP-049"
	set name = "Yet another victim"

	if(!CanSpecialEmote())
		return

	playsound(src, 'sounds/scp/voice/SCP049_2.ogg', 30)
	say("Oh my, yet another victim of the disease...")
	show_sound_effect(loc, src)

/mob/living/carbon/human/scp049/verb/YouAreNotDoctor()
	set category = "SCP-049"
	set name = "You are not a doctor"

	if(!CanSpecialEmote())
		return

	playsound(src, 'sounds/scp/voice/SCP049_3.ogg', 30)
	say("You are not a doctor...")
	show_sound_effect(loc, src)

/mob/living/carbon/human/scp049/verb/SenseDiseaseInYou()
	set category = "SCP-049"
	set name = "I sense the disease in you"

	if(!CanSpecialEmote())
		return

	playsound(src, 'sounds/scp/voice/SCP049_4.ogg', 30)
	say("I sense the disease in you.")
	show_sound_effect(loc, src)

/mob/living/carbon/human/scp049/verb/HereToCureYou()
	set category = "SCP-049"
	set name = "I'm here to cure you"

	if(!CanSpecialEmote())
		return

	playsound(src, 'sounds/scp/voice/SCP049_5.ogg', 30)
	say("Stop resisting... I'm here to cure you.")
	show_sound_effect(loc, src)

/mob/living/carbon/human/scp049/proc/CanSpecialEmote()
	if((world.time - emote_cooldown_track) > emote_cooldown)
		emote_cooldown_track = world.time
		return TRUE
	return FALSE

// Cure procs

/mob/living/carbon/human/scp049/proc/PlagueDoctorCure(mob/living/carbon/human/target)
	if(!(target.species.name in GLOB.zombie_species) || !target.humanStageHandler.getStage("Pestilence"))
		return

	if(isspecies(target, SPECIES_DIONA) || isspecies(target, SPECIES_SCP049_1) || target.isSynthetic())
		return

	if(target.mind)
		if(target.mind.special_role == ANTAG_SCP049_1)
			return
		target.mind.special_role = ANTAG_SCP049_1

	cures_attempted++
	var/turf/T = get_turf(target)
	new /obj/effect/decal/cleanable/blood(T)
	playsound(T, 'sounds/effects/splat.ogg', 20, 1)
	cured_count++

	target.SCP = new /datum/scp(
		target, // Ref to actual SCP atom
		"plague zombie", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_EUCLID, //Obj Class
		"049-[cured_count]", //Numerical Designation
		SCP_PLAYABLE
	)

	target.visible_message(SPAN_DANGER(SPAN_BOLD("The lifeless corpse of [target] begins to convulse violently!")))
	target.humanStageHandler.setStage("Pestilence", 0)

	target.adjust_jitter(30 SECONDS)
	target.adjustBruteLoss(100)

	addtimer(CALLBACK(src, PROC_REF(FinishPlagueDoctorCure), target), 15 SECONDS)

/mob/living/carbon/human/scp049/proc/FinishPlagueDoctorCure(mob/living/carbon/human/target)
	if(QDELETED(target))
		return

	if(isspecies(target, SPECIES_SCP049_1))
		return

	target.revive()
	target.ChangeToHusk()
	target.visible_message(\
		SPAN_DANGER("\The [target]'s skin decays before your very eyes!"), \
		SPAN_DANGER("You feel the last of your mind drift away... You must follow the one who cured you of your wretched disease."))
	log_admin("[key_name(target)] has transformed into an instance of 049-1!")
	// Research web: completed cure is an insight discovery trigger.
	if(GLOB.scp_research_director)
		GLOB.scp_research_director.observe_event("resurrection_pathology", "049", null)

	target.Weaken(4)

	if(target.skillset && target.skillset.skill_list)
		target.skillset.skill_list = list()
		for(var/decl/hierarchy/skill/S in GLOB.skills) //Only want trained CQC and athletics
			skillset.skill_list[S.type] = SKILL_UNTRAINED
		target.skillset.skill_list[SKILL_HAULING] = SKILL_TRAINED
		target.skillset.skill_list[SKILL_COMBAT] = SKILL_TRAINED
		target.skillset.on_levels_change()

	target.species = all_species[SPECIES_SCP049_1]
	target.species.handle_post_spawn(target)
	if(!target.ai_controller)
		target.ai_controller = new /datum/ai_controller/humanoid_hunter/scp049_1(target)

	cures_successful++
	servant_refs += weakref(target)
	if(istype(target.ai_controller, /datum/ai_controller/humanoid_hunter/scp049_1))
		var/datum/ai_controller/humanoid_hunter/scp049_1/servant_ai = target.ai_controller
		servant_ai.master = src
		servant_ai.order = "follow"
		servant_ai.order_point = get_turf(src)

	playsound(get_turf(target), 'sounds/hallucinations/wail.ogg', 25, 1)

/mob/living/carbon/human/scp049/proc/passive_pestilence_sense()
	if(!client)
		return
	for(var/mob/living/carbon/human/H in view(7, src))
		if(H == src || H.SCP || isspecies(H, SPECIES_SCP049_1))
			continue
		if(!H.humanStageHandler || !H.humanStageHandler.getStage("Pestilence"))
			continue
		if(prob(50))
			to_chat(src, SPAN_DANGER("You sense the Pestilence festering within [H]..."))
		return

/mob/living/carbon/human/scp049/proc/get_servants()
	var/list/living = list()
	for(var/mob/living/carbon/human/S in resolveWeakrefList(servant_refs))
		if(!QDELETED(S) && istype(S.ai_controller, /datum/ai_controller/humanoid_hunter/scp049_1))
			living += S
	servant_refs = list()
	for(var/mob/living/carbon/human/S in living)
		servant_refs += weakref(S)
	return living

/mob/living/carbon/human/scp049/proc/command_servants(order)
	var/list/servants = get_servants()
	if(!length(servants))
		to_chat(src, SPAN_WARNING("You have no servants to command."))
		return FALSE
	for(var/mob/living/carbon/human/S in servants)
		var/datum/ai_controller/humanoid_hunter/scp049_1/servant_ai = S.ai_controller
		servant_ai.master = src
		servant_ai.order = order
		servant_ai.order_point = get_turf(src)
	to_chat(src, SPAN_NOTICE("You command your servants to [order]."))
	visible_message(SPAN_WARNING(SPAN_ITALIC("[src] issues a command to its servants.")))
	return TRUE

/mob/living/carbon/human/scp049/verb/CommandServants()
	set category = "SCP-049"
	set name = "Command servants"
	var/choice = tgui_input_list(src, "Issue a command to your servants:", "Command Servants", list("follow", "guard", "attack", "spread"))
	if(!choice)
		return
	command_servants(choice)

/mob/living/carbon/human/scp049/proc/force_breach()
	if(world.time < breach_cooldown_track)
		to_chat(src, SPAN_WARNING("You need a moment before forcing the doors again."))
		return FALSE
	breach_cooldown_track = world.time + breach_cooldown
	containment_breaches++
	visible_message(SPAN_DANGER(SPAN_ITALIC("[src] slams a hand against the wall; bolts shear and doors grind open!")))
	playsound(src, 'sounds/hallucinations/growl2.ogg', 50, TRUE)
	var/opened = 0
	for(var/obj/machinery/door/D in range(breach_range, src))
		if(!D.density)
			continue
		D.open(1)
		opened++
	if(opened)
		to_chat(src, SPAN_NOTICE("You force [opened] door(s) open."))
	return TRUE

/mob/living/carbon/human/scp049/verb/ForceBreach()
	set category = "SCP-049"
	set name = "Force breach"
	force_breach()

/mob/living/carbon/human/scp049/verb/WriteJournalEntry()
	set category = "SCP-049"
	set name = "Write journal entry"
	if(!my_journal || QDELETED(my_journal))
		to_chat(src, SPAN_WARNING("You have no journal."))
		return
	var/entry = tgui_input_text(src, "Write an entry in your journal:", "SCP-049 Journal", null, 500, TRUE)
	if(!entry)
		return
	my_journal.info = "[my_journal.info]\n\n[entry]"
	to_chat(src, SPAN_NOTICE("You record your thoughts in your journal."))

/mob/living/carbon/human/scp049/verb/SessionReport()
	set category = "SCP-049"
	set name = "Session report"
	var/minutes = round((world.time - session_start_time) / 600)
	var/list/servants = get_servants()
	to_chat(src, SPAN_NOTICE("Session report: [cures_successful] cured ([cures_attempted] attempts), [containment_breaches] breaches, [length(servants)] servants. Active for [minutes] minutes."))

// ---------------------------------------------------------------------------
// SCP-049 AI
// ---------------------------------------------------------------------------

/mob/living/carbon/human/scp049/is_valid_ai_target(mob/living/target)
	return scp049_is_valid_cure_target(target)

/mob/living/carbon/human/scp049/proc/scp049_is_abandoned()
	return world.time > last_interaction_time + patience_limit

/mob/living/carbon/human/scp049/proc/scp049_is_valid_cure_target(mob/living/carbon/human/target)
	if(world.time < compulsion_suppressed_until)
		return FALSE
	if(!istype(target) || target == src)
		return FALSE
	if(target.SCP || isspecies(target, SPECIES_SCP049_1) || isspecies(target, SPECIES_DIONA) || target.isSynthetic())
		return FALSE
	if(!(target.species.name in GLOB.zombie_species))
		return FALSE
	if(!target.humanStageHandler || !target.humanStageHandler.getStage("Pestilence"))
		return FALSE
	return TRUE

/mob/living/carbon/human/scp049/proc/scp049_can_open_door(obj/machinery/door/door)
	if(!istype(door) || !door.density || !door.Adjacent(src))
		return FALSE
	if((world.time - door_cooldown_track) < door_cooldown)
		return FALSE
	if(istype(door, /obj/machinery/door/blast) && get_area(src) == home_area && world.time <= last_interaction_time + patience_limit && anger_timer < 5)
		return FALSE
	return TRUE

/mob/living/carbon/human/scp049/proc/scp049_open_door(obj/machinery/door/door)
	if(!scp049_can_open_door(door))
		return FALSE
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp049, OpenDoor), door)
	return TRUE

/mob/living/carbon/human/scp049/proc/scp049_get_blocking_door_toward(atom/target)
	if(!target)
		return null
	var/direction = get_dir(src, target)
	if(!direction)
		return null
	var/turf/next = get_step(src, direction)
	if(!next)
		return null
	var/obj/machinery/door/door = locate() in next
	if(door && scp049_can_open_door(door))
		return door
	return null

/mob/living/carbon/human/scp049/proc/scp049_find_adjacent_pryable_door()
	for(var/direction in GLOB.cardinal)
		var/turf/T = get_step(src, direction)
		if(!T)
			continue
		var/obj/machinery/door/door = locate() in T
		if(door && scp049_can_open_door(door))
			return door
	return null

/mob/living/carbon/human/scp049/proc/scp049_find_cure_target(max_range = 15)
	var/mob/living/carbon/human/best
	var/best_score = -999
	for(var/mob/living/carbon/human/H in range(max_range, src))
		if(!scp049_is_valid_cure_target(H))
			continue
		var/score = max_range - get_dist(src, H)
		if(H.stat != DEAD)
			score += 10
		if(can_touch_bare_skin(H))
			score += 15
		if(H.health && H.maxHealth && H.health <= H.maxHealth * 0.5)
			score += 5
		if(score > best_score)
			best_score = score
			best = H
	return best

/mob/living/carbon/human/scp049/proc/scp049_choose_bare_zone(mob/living/carbon/human/target)
	if(!zone_sel)
		zone_sel = new /atom/movable/screen/zone_sel(null)
	for(var/zone in list(BP_HEAD, BP_CHEST, BP_GROIN, BP_R_ARM, BP_L_ARM, BP_R_LEG, BP_L_LEG, BP_R_HAND, BP_L_HAND, BP_R_FOOT, BP_L_FOOT))
		zone_sel.selecting = zone
		if(can_touch_bare_skin(target))
			return zone
	return null

/mob/living/carbon/human/scp049/proc/scp049_kill_for_cure(mob/living/carbon/human/target)
	if(!scp049_is_valid_cure_target(target) || target.stat == DEAD || !Adjacent(target))
		return FALSE
	if(!scp049_choose_bare_zone(target))
		return FALSE
	var/old_intent = a_intent
	a_intent = I_HURT
	UnarmedAttack(target)
	a_intent = old_intent
	return target.stat == DEAD

/mob/living/carbon/human/scp049/proc/scp049_prepare_cure_grab(mob/living/carbon/human/target)
	if(!scp049_is_valid_cure_target(target) || target.stat != DEAD || !Adjacent(target))
		return null
	if(scp049_ai_cure_target && !QDELETED(scp049_ai_cure_target) && scp049_ai_cure_target != target)
		return null
	var/obj/item/grab/G = get_active_hand()
	if(G && (!istype(G) || G.affecting != target))
		return null
	if(!G)
		if(!zone_sel)
			zone_sel = new /atom/movable/screen/zone_sel(null)
		zone_sel.selecting = BP_CHEST
		if(!make_grab(src, target, GRAB_PLAGUE_DOCTOR))
			return null
		G = get_active_hand()
		if(!istype(G) || G.affecting != target)
			return null
	if(!istype(G.current_grab, /datum/grab/plague_doctor/aggressive) && istype(G.current_grab, /datum/grab/plague_doctor))
		var/old_intent = a_intent
		a_intent = I_HURT
		G.attack_self(src)
		a_intent = old_intent
	if(!istype(G.current_grab, /datum/grab/plague_doctor/aggressive))
		return null
	return G

/mob/living/carbon/human/scp049/proc/scp049_try_cure(mob/living/carbon/human/target)
	if(!scp049_is_valid_cure_target(target))
		return FALSE
	if(scp049_ai_cure_target)
		return scp049_ai_cure_target == target
	if(target.stat != DEAD)
		return scp049_kill_for_cure(target)
	var/obj/item/grab/G = scp049_prepare_cure_grab(target)
	if(!G)
		return FALSE
	if(!G.check_action_cooldown())
		return TRUE
	scp049_ai_cure_target = target
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/carbon/human/scp049, scp049_ai_run_cure), G, target)
	return TRUE

/mob/living/carbon/human/scp049/proc/scp049_ai_run_cure(obj/item/grab/G, mob/living/carbon/human/target)
	if(!QDELETED(G) && !QDELETED(src) && !QDELETED(target))
		var/old_intent = a_intent
		a_intent = I_HURT
		G.attack(target, src)
		a_intent = old_intent
	if(scp049_ai_cure_target == target)
		scp049_ai_cure_target = null

/datum/bt_node/action/scp049_acquire_patient
	var/scan_interval = 4
	var/next_scan = 0

/datum/bt_node/action/scp049_acquire_patient/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp049/doctor = controller.get_pawn()
	if(!istype(doctor))
		return BT_FAILURE
	var/mob/living/carbon/human/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(istype(target) && !QDELETED(target) && target.z == doctor.z && get_dist(doctor, target) <= 18 && doctor.scp049_is_valid_cure_target(target))
		controller.set_blackboard_key(AI_BB_LAST_SEEN, get_turf(target))
		return BT_SUCCESS
	if(target && (QDELETED(target) || !doctor.scp049_is_valid_cure_target(target)))
		controller.clear_blackboard_key(AI_BB_TARGET)
	if(world.time < next_scan)
		return BT_FAILURE
	next_scan = world.time + scan_interval
	var/mob/living/carbon/human/previous_target = controller.get_blackboard_value(AI_BB_TARGET)
	target = doctor.scp049_find_cure_target(15)
	if(!target)
		var/mob/living/heard = controller.find_heard_target(15)
		if(ishuman(heard))
			target = heard
	if(target)
		controller.set_blackboard_key(AI_BB_TARGET, target)
		controller.set_blackboard_key(AI_BB_LAST_SEEN, get_turf(target))
		if(previous_target != target)
			controller.alert_allies(target)
		return BT_SUCCESS
	controller.clear_blackboard_key(AI_BB_TARGET)
	return BT_FAILURE

/datum/bt_node/action/scp049_skill_think
/datum/bt_node/action/scp049_skill_think/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp049/doctor = controller.get_pawn()
	var/datum/ai_controller/scp049/doctor_ai = controller
	if(!istype(doctor) || !istype(doctor_ai))
		return BT_FAILURE
	if(world.time < doctor_ai.next_skill_time)
		return BT_FAILURE
	doctor_ai.next_skill_time = world.time + 10
	if(doctor_ai.execute_best_skill(doctor))
		return BT_SUCCESS
	return BT_FAILURE

/datum/bt_node/action/scp049_move_to_patient
/datum/bt_node/action/scp049_move_to_patient/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp049/doctor = controller.get_pawn()
	if(!istype(doctor))
		return BT_FAILURE
	if(doctor.scp049_ai_cure_target)
		return BT_RUNNING
	var/mob/living/carbon/human/target = controller.get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != doctor.z || !doctor.scp049_is_valid_cure_target(target))
		return BT_FAILURE
	if(doctor.Adjacent(target))
		return BT_RUNNING
	var/obj/machinery/door/door = doctor.scp049_get_blocking_door_toward(target)
	if(door && doctor.scp049_open_door(door))
		return BT_RUNNING
	if(controller.follow_path(target))
		return BT_RUNNING
	if(controller.path_pending)
		return BT_RUNNING
	if(controller.last_blocked_turf)
		for(var/obj/machinery/door/blocked_door in controller.last_blocked_turf)
			if(blocked_door.density && doctor.scp049_open_door(blocked_door))
				return BT_RUNNING
		if(controller.clear_obstacle(doctor, controller.last_blocked_turf))
			return BT_RUNNING
	var/turf/next = get_step_towards(doctor, target)
	if(next)
		var/obj/machinery/door/next_door = locate() in next
		if(next_door && next_door.density && doctor.scp049_open_door(next_door))
			return BT_RUNNING
		var/move_result = controller.move_to_turf(next)
		if(move_result == MOVEMENT_SUCCESSFUL || move_result == MOVEMENT_ON_COOLDOWN)
			return BT_RUNNING
		if(controller.clear_obstacle(doctor, next))
			return BT_RUNNING
	return BT_RUNNING

/datum/bt_node/action/scp049_abandoned
/datum/bt_node/action/scp049_abandoned/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp049/doctor = controller.get_pawn()
	if(istype(doctor) && doctor.scp049_is_abandoned())
		return BT_SUCCESS
	return BT_FAILURE

/datum/bt_node/action/scp049_roam
	var/next_step = 0

/datum/bt_node/action/scp049_roam/tick(datum/ai_controller/controller)
	var/mob/living/carbon/human/scp049/doctor = controller.get_pawn()
	if(!istype(doctor) || !doctor.scp049_is_abandoned())
		return BT_FAILURE
	var/obj/machinery/door/door = doctor.scp049_find_adjacent_pryable_door()
	if(door && doctor.scp049_open_door(door))
		return BT_RUNNING
	if(world.time < next_step)
		return BT_RUNNING
	next_step = world.time + 20
	var/turf/roam_step = get_step(doctor, pick(GLOB.cardinal))
	if(roam_step)
		controller.move_to_turf(roam_step)
	return BT_RUNNING

/datum/ai_controller/scp049
	var/target_range = 15
	var/list/last_skill_scores = list()
	var/last_skill_used = null
	var/next_skill_time = 0

/datum/ai_controller/scp049/proc/score_skills(mob/living/carbon/human/scp049/doctor)
	var/list/scores = list()
	if(!istype(doctor) || doctor.scp049_ai_cure_target)
		last_skill_scores = scores
		return scores
	var/mob/living/carbon/human/target = get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != doctor.z || !doctor.scp049_is_valid_cure_target(target))
		target = null
	if(target)
		if(doctor.Adjacent(target))
			scores["cure"] = 100
		var/obj/machinery/door/door = doctor.scp049_get_blocking_door_toward(target)
		if(door)
			scores["open_door"] = 60
	if((doctor.scp049_is_abandoned() || doctor.anger_timer >= doctor.anger_timer_max * 0.75) && world.time >= doctor.breach_cooldown_track)
		scores["breach"] = (target && doctor.Adjacent(target)) ? 20 : 50
	if(world.time >= doctor.next_servant_command)
		var/num_servants = length(doctor.get_servants())
		if(num_servants)
			scores["command_servants"] = 30 + min(num_servants, 5) * 5
	last_skill_scores = scores
	return scores

/datum/ai_controller/scp049/proc/execute_best_skill(mob/living/carbon/human/scp049/doctor)
	if(!istype(doctor))
		return FALSE
	var/list/scores = score_skills(doctor)
	var/best_key = null
	var/best_score = 0
	for(var/key in scores)
		if(scores[key] > best_score)
			best_score = scores[key]
			best_key = key
	if(!best_key)
		return FALSE
	var/mob/living/carbon/human/target = get_blackboard_value(AI_BB_TARGET)
	if(!istype(target) || QDELETED(target) || target.z != doctor.z || !doctor.scp049_is_valid_cure_target(target))
		target = null
	switch(best_key)
		if("cure")
			if(target && doctor.scp049_try_cure(target))
				last_skill_used = best_key
				return TRUE
		if("open_door")
			var/obj/machinery/door/door = target ? doctor.scp049_get_blocking_door_toward(target) : doctor.scp049_find_adjacent_pryable_door()
			if(door && doctor.scp049_open_door(door))
				last_skill_used = best_key
				return TRUE
		if("breach")
			if(doctor.force_breach())
				last_skill_used = best_key
				return TRUE
		if("command_servants")
			var/order
			if(doctor.scp049_is_abandoned() || doctor.anger_timer >= doctor.anger_timer_max * 0.5)
				order = "spread"
			else if(target && doctor.Adjacent(target))
				order = "guard"
			else
				order = "follow"
			if(doctor.command_servants(order))
				doctor.next_servant_command = world.time + 20 SECONDS
				last_skill_used = best_key
				return TRUE
	return FALSE

/datum/ai_controller/scp049/setup_behavior()
	var/datum/bt_node/selector/root = new
	var/datum/bt_node/sequence/hunt_sequence = new
	hunt_sequence.add_child(new /datum/bt_node/action/scp049_acquire_patient)
	var/datum/bt_node/selector/hunt_action = new
	hunt_action.add_child(new /datum/bt_node/action/scp049_skill_think)
	hunt_action.add_child(new /datum/bt_node/action/scp049_move_to_patient)
	hunt_sequence.add_child(hunt_action)
	root.add_child(hunt_sequence)
	var/datum/bt_node/sequence/abandoned_sequence = new
	abandoned_sequence.add_child(new /datum/bt_node/action/scp049_abandoned)
	var/datum/bt_node/selector/abandoned_action = new
	abandoned_action.add_child(new /datum/bt_node/action/scp049_skill_think)
	abandoned_action.add_child(new /datum/bt_node/action/scp049_roam)
	abandoned_sequence.add_child(abandoned_action)
	root.add_child(abandoned_sequence)
	var/datum/bt_node/selector/idle = new
	idle.add_child(new /datum/bt_node/action/scp049_skill_think)
	idle.add_child(new /datum/bt_node/action/wander)
	root.add_child(idle)
	behavior = root
