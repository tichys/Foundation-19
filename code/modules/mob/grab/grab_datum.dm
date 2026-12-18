/datum/grab

	var/type_name
	var/state_name
	var/fancy_desc

	/// The grab that this will upgrade to if it upgrades, null means no upgrade
	var/datum/grab/upgrab
	/// The grab that this will downgrade to if it downgrades, null means break grab on downgrade
	var/datum/grab/downgrab

	/// For things that need to be timed
	var/datum/time_counter

	/// Whether or not the grabbed person can move out of the grab
	var/stop_move = FALSE
	/// Whether or not the grabbed person is forced to be standing
	var/force_stand = FALSE
	// Whether the person being grabbed is facing forwards or backwards.
	var/reverse_facing = FALSE
	/// Whether this grab state is strong enough to, as a changeling, absorb the person you're grabbing.
	var/can_absorb = FALSE
	/// Whether the person you're grabbing will shield you from bullets.
	var/shield_assailant = FALSE
	/// If the grabbed person and the grabbing person are on the same tile.
	var/same_tile = FALSE
	/// If the grabber can carry the grabbed person up or down ladders.
	var/ladder_carry = FALSE
	/// If the grabber can throw the person grabbed.
	var/can_throw = FALSE
	/// If the grab needs to be downgraded when the grabber does stuff.
	var/downgrade_on_action = FALSE
	/// If the grab needs to be downgraded when the grabber moves.
	var/downgrade_on_move = FALSE
	/// If the grab is strong enough to be able to force someone to do something harmful to them.
	var/force_danger = FALSE
	/// If the grab acts like cuffs and prevents action from the victim.
	var/restrains = FALSE

	/// How much the grab increases point blank damage.
	var/point_blank_mult = 1
	/// Affects how much damage is being dealt using certain actions.
	var/damage_stage = 1

	var/grab_slowdown = 7

	var/shift = 0

	var/success_up = "You upgrade the grab."
	var/success_down = "You downgrade the grab."

	var/fail_up = "You fail to upgrade the grab."
	var/fail_down = "You fail to downgrade the grab."

	var/upgrab_name
	var/downgrab_name

	var/icon
	var/icon_state

	var/upgrade_cooldown = 4 SECONDS
	var/action_cooldown = 4 SECONDS

	var/can_downgrade_on_resist = 1
	var/list/break_chance_table = list(100)
	var/breakability = 2

	var/can_grab_self = 1

	// The names of different intents for use in attack logs
	var/help_action = "help intent"
	var/disarm_action = "disarm intent"
	var/grab_action = "grab intent"
	var/harm_action = "harm intent"

/*
	These procs shouldn't be overriden in the children unless you know what you're doing with them; they handle important core functions.
	Even if you do override them, you should likely be using ..() if you want the behaviour to function properly. That is, of course,
	unless you're writing your own custom handling of things.
*/

/datum/grab/proc/refresh_updown()
	if(upgrab_name)
		upgrab = all_grabstates[upgrab_name]

	if(downgrab_name)
		downgrab = all_grabstates[downgrab_name]

// This is for the strings defined as datum variables. It takes them and swaps out keywords for relevent ones from the grab
// object involved.
/datum/grab/proc/string_process(obj/item/grab/G, to_write, obj/item/used_item)
	to_write = replacetext(to_write, "rep_affecting", G.affecting)
	to_write = replacetext(to_write, "rep_assailant", G.assailant)
	if(used_item)
		to_write = replacetext(to_write, "rep_item", used_item)
	return to_write

/datum/grab/proc/upgrade(obj/item/grab/G)
	if(!upgrab)
		return

	if (can_upgrade(G))
		upgrade_effect(G)
		admin_attack_log(G.assailant, G.affecting, "tightens their grip on their victim to [upgrab.state_name]", "was grabbed more tightly to [upgrab.state_name]", "tightens grip to [upgrab.state_name] on")
		return upgrab
	else
		to_chat(G.assailant, SPAN_WARNING("[string_process(G, fail_up)]"))
		return

/datum/grab/proc/downgrade(obj/item/grab/G)
	// Starts the process of letting go if there's no downgrade grab
	if(can_downgrade())
		downgrade_effect(G)
		return downgrab
	else
		to_chat(G.assailant, SPAN_WARNING("[string_process(G, fail_down)]"))
		return

/datum/grab/proc/let_go(obj/item/grab/G)
	if (G)
		let_go_effect(G)
		G.force_drop()

/datum/grab/proc/on_target_change(obj/item/grab/G, old_zone, new_zone)
	G.special_target_functional = check_special_target(G)
	if(G.special_target_functional)
		special_target_change(G, old_zone, new_zone)
		special_target_effect(G)

/datum/grab/proc/process(obj/item/grab/G)
	// a stunned or knocked out or dead grabber can't keep a hold; sitting buckled is fine so wheelchair users keep theirs~
	if(G.assailant.incapacitated(INCAPACITATION_DISABLED|INCAPACITATION_WEAKENED|INCAPACITATION_RESTRAINED))
		G.affecting.visible_message(SPAN_WARNING("[G.assailant] loses [G.assailant.p_their()] grip on [G.affecting]!"))
		let_go(G)
		return
	special_target_effect(G)
	process_effect(G)

/datum/grab/proc/throw_held(obj/item/grab/G)
	if(G.assailant == G.affecting)
		return

	var/mob/living/carbon/human/affecting = G.affecting

	if(can_throw)
		. = affecting
		var/mob/thrower = G.loc

		animate(affecting, pixel_x = 0, pixel_y = 0, 4, 1)
		qdel(G)

		// check if we're grabbing with our inactive hand
		G = thrower.get_inactive_hand()
		if(!istype(G))	return
		qdel(G)
		return

/datum/grab/proc/hit_with_grab(obj/item/grab/G)
	if(downgrade_on_action)
		G.downgrade()

	// a pin or jointlock do_after is still running and shows its own progress; the cooldown has run out by now so a wait message would count below zero~
	if(G.attacking)
		return

	if(!G.check_action_cooldown())
		G.affecting.balloon_alert(G.assailant, "wait [max(1, round(((G.last_action + action_cooldown) - world.time) / (1 SECOND), 1))] seconds!") // never shows 0; under half a second still reads as 1~
		return

	var/intent = G.assailant.a_intent
	switch(intent)

		if(I_HELP)
			if(on_hit_help(G))
				G.action_used()
				make_log(G, help_action)

		if(I_DISARM)
			if(on_hit_disarm(G))
				G.action_used()
				make_log(G, disarm_action)

		if(I_GRAB)
			if(on_hit_grab(G))
				G.action_used()
				make_log(G, grab_action)

		if(I_HURT)
			if(on_hit_harm(G))
				G.action_used()
				make_log(G, harm_action)

/datum/grab/proc/make_log(obj/item/grab/G, action)
	admin_attack_log(G.assailant, G.affecting, "[action]s their victim", "was [action]ed", "used [action] on")


/datum/grab/proc/adjust_position(obj/item/grab/G)
	var/mob/living/carbon/human/affecting = G.affecting
	var/mob/living/carbon/human/assailant = G.assailant
	var/adir = get_dir(assailant, affecting)

	if(same_tile)
		affecting.forceMove(assailant.loc)
		adir = assailant.dir
		affecting.setDir(assailant.dir)

	switch(adir)
		if(NORTH)
			animate(affecting, pixel_x = 0, pixel_y =-shift, 5, 1, LINEAR_EASING)
			G.draw_affecting_under()
		if(SOUTH)
			animate(affecting, pixel_x = 0, pixel_y = shift, 5, 1, LINEAR_EASING)
			G.draw_affecting_over()
		if(WEST)
			animate(affecting, pixel_x = shift, pixel_y = 0, 5, 1, LINEAR_EASING)
			G.draw_affecting_under()
		if(EAST)
			animate(affecting, pixel_x =-shift, pixel_y = 0, 5, 1, LINEAR_EASING)
			G.draw_affecting_under()

	affecting.reset_plane_and_layer()

/datum/grab/proc/reset_position(obj/item/grab/G)
	var/mob/living/carbon/human/affecting = G.affecting

	if(!affecting.buckled)
		animate(affecting, pixel_x = 0, pixel_y = 0, 4, 1, LINEAR_EASING)
	affecting.reset_plane_and_layer()

// This is called whenever the assailant moves.
/datum/grab/proc/assailant_moved(obj/item/grab/G)
	adjust_position(G)
	moved_effect(G)
	if(downgrade_on_move)
		G.downgrade()

/*
	Override these procs to set how the grab state will work. Some of them are best
	overriden in the parent of the grab set (for example, the behaviour for on_hit_intent(var/obj/item/grab/G)
	procs is determined in /datum/grab/normal and then inherited by each intent).
*/

// What happens when you upgrade from one grab state to the next.
/datum/grab/proc/upgrade_effect(obj/item/grab/G)

// Conditions to see if upgrading is possible
/datum/grab/proc/can_upgrade(obj/item/grab/G)
	return 1

// What happens when you downgrade from one grab state to the next.
/datum/grab/proc/downgrade_effect(obj/item/grab/G)

// Conditions to see if downgrading is possible
/datum/grab/proc/can_downgrade(obj/item/grab/G)
	return 1

// What happens when you let go of someone by either dropping the grab
// or by downgrading from the lowest grab state.
/datum/grab/proc/let_go_effect(obj/item/grab/G)

// What happens each tic when process is called.
/datum/grab/proc/process_effect(obj/item/grab/G)

// Handles special targeting like eyes and mouth being covered.
/datum/grab/proc/special_target_effect(obj/item/grab/G)

// Handles when they change targeted areas and something is supposed to happen.
/datum/grab/proc/special_target_change(obj/item/grab/G, diff_zone)

// Checks if the special target works on the grabbed humanoid.
/datum/grab/proc/check_special_target(obj/item/grab/G)

// What happens when you hit the grabbed person with the grab on help intent.
/datum/grab/proc/on_hit_help(obj/item/grab/G)
	return 1

// What happens when you hit the grabbed person with the grab on disarm intent.
/datum/grab/proc/on_hit_disarm(obj/item/grab/G)
	return 1

// What happens when you hit the grabbed person with the grab on grab intent.
/datum/grab/proc/on_hit_grab(obj/item/grab/G)
	return 1

// What happens when you hit the grabbed person with the grab on harm intent.
/datum/grab/proc/on_hit_harm(obj/item/grab/G)
	return 1

// What happens when you hit the grabbed person with an open hand and you want it
// to do some special snowflake action based on some other factor such as
// intent.
/datum/grab/proc/resolve_openhand_attack(obj/item/grab/G)
	return 0

// Used when you want an effect to happen when the grab enters this state as an upgrade
/datum/grab/proc/enter_as_up(obj/item/grab/G)

/datum/grab/proc/item_attack(obj/item/grab/G, obj/item)

/datum/grab/proc/resolve_item_attack(obj/item/grab/G, mob/living/carbon/human/user, obj/item/I, target_zone)
	return 0

/datum/grab/proc/handle_resist(obj/item/grab/G)
	// the struggle grab calls this from a 1 second timer; the hold can be gone by then~
	if(QDELETED(G) || !G.assailant || !G.affecting)
		return
	var/mob/living/carbon/human/affecting = G.affecting
	var/mob/living/carbon/human/assailant = G.assailant

	// the grabber is down; the hold breaks without a roll instead of waiting for their next Life() tick~
	if(assailant.incapacitated(INCAPACITATION_DISABLED|INCAPACITATION_WEAKENED|INCAPACITATION_RESTRAINED))
		affecting.visible_message(SPAN_WARNING("[affecting] slips out of [assailant]'s slack grip!"))
		let_go(G)
		return

	if(affecting.incapacitated(INCAPACITATION_KNOCKOUT | INCAPACITATION_STUNNED))
		to_chat(G.affecting, SPAN_WARNING("You can't resist in your current state!"))
	var/skill_mod = Clamp(affecting.get_skill_difference(SKILL_COMBAT, assailant), -1, 1)
	var/break_strength = breakability + size_difference(affecting, assailant) + skill_mod

	if(affecting.incapacitated(INCAPACITATION_ALL))
		break_strength--
	if(affecting.has_status_effect(/datum/status_effect/confusion))
		break_strength--
	if(affecting.is_blind())
		break_strength--
	if(affecting.has_status_effect(/datum/status_effect/eye_blur))
		break_strength--
	// pain shock; each threshold costs one step on the break table~
	var/victim_shock = affecting.get_shock()
	if(victim_shock >= 10)
		break_strength--
	if(victim_shock >= 30)
		break_strength--
	if(victim_shock >= 50)
		break_strength--

	// the same conditions on the grabber loosen their hold~
	if(assailant.has_status_effect(/datum/status_effect/confusion))
		break_strength++
	if(assailant.is_blind())
		break_strength++
	if(assailant.has_status_effect(/datum/status_effect/eye_blur))
		break_strength++
	var/grabber_shock = assailant.get_shock()
	if(grabber_shock >= 10)
		break_strength++
	if(grabber_shock >= 30)
		break_strength++
	if(grabber_shock >= 50)
		break_strength++

	if(break_strength < 1)
		to_chat(G.affecting, SPAN_WARNING("You try to break free but feel that unless something changes, you'll never escape!"))
		return

	var/break_chance = break_chance_table[Clamp(break_strength, 1, break_chance_table.len)]
	if(prob(break_chance))
		if(can_downgrade_on_resist && !prob((break_chance+100)/2))
			affecting.visible_message(SPAN_WARNING("[affecting] has loosened [assailant]'s grip!"))
			G.downgrade()
			return
		else
			affecting.visible_message(SPAN_WARNING("[affecting] has broken free of [assailant]'s grip!"))
			let_go(G)

/datum/grab/proc/size_difference(mob/A, mob/B)
	return mob_size_difference(A.mob_size, B.mob_size)

/datum/grab/proc/moved_effect(obj/item/grab/G)
