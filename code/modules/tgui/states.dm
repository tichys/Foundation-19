/*!
 * Base state and helpers for states. Just does some sanity checks,
 * implement a proper state for in-depth checks.
 *
 * Copyright (c) 2020 Aleksej Komarov
 * SPDX-License-Identifier: MIT
 */

/**
 * public
 *
 * Checks the UI state for a mob.
 *
 * required user mob The mob who opened/is using the UI.
 * required state datum/tgui_state The state to check.
 *
 * return UI_state The state of the UI.
 */
/datum/proc/tgui_status(mob/user, datum/tgui_state/state)
	var/src_object = tgui_host(user)
	. = UI_CLOSE
	if(!state)
		return

	if(isobserver(user))
		// If they turn on ghost AI control, admins can always interact.
		if(isghost(user) && user.can_admin_interact())
			. = max(., UI_INTERACTIVE)

		// Regular ghosts can always at least view if in range.
		if(user.client)
			var/clientviewlist = getviewsize(user.client.view)
			if(get_dist(src_object, user) < max(clientviewlist[1], clientviewlist[2]))
				. = max(., UI_UPDATE)

	// Check if the state allows interaction
	var/result = state.can_use_tgui_topic(src_object, user)
	. = max(., result)

/**
 * private
 *
 * Checks if a user can use src_object's UI, and returns the state.
 * Can call a mob proc, which allows overrides for each mob.
 *
 * required src_object datum The object/datum which owns the UI.
 * required user mob The mob who opened/is using the UI.
 *
 * return UI_state The state of the UI.
 */
/datum/tgui_state/proc/can_use_tgui_topic(src_object, mob/user)
	// Don't allow interaction by default.
	return UI_CLOSE

/**
 * public
 *
 * Standard interaction/sanity checks. Different mob types may have overrides.
 *
 * return UI_state The state of the UI.
 */
/mob/proc/shared_ui_interaction(src_object)
	// Close UIs if mindless.
	if(!client)
		return UI_CLOSE
	// Disable UIs if unconcious or UI is blocked.
	else if(stat || HAS_TRAIT(src, TRAIT_UI_BLOCKED))
		return UI_DISABLED
	// Update UIs if incapicitated but concious.
	else if(incapacitated())
		return UI_UPDATE
	return UI_INTERACTIVE

/mob/living/silicon/robot/shared_ui_interaction(src_object)
	// Disable UIs if the object isn't installed in the borg AND the borg is either locked, has a dead cell, or no cell.
	var/atom/device = src_object
	if((istype(device) && device.loc != src) && (!cell || cell.charge <= 0 || lockcharge))
		return UI_DISABLED
	return ..()

/mob/living/silicon/ai/shared_ui_interaction(src_object)
	// Disable UIs if the AI is unpowered.
	if(!has_power() || self_shutdown)
		return UI_DISABLED
	return ..()


/**
 * public
 *
 * Distance versus interaction check.
 *
 * required src_object atom/movable The object which owns the UI.
 *
 * return UI_state The state of the UI.
 */
/mob/living/proc/shared_living_ui_distance(atom/movable/src_object, viewcheck = TRUE, allow_tk = TRUE)
	if(viewcheck && !(src_object in view(src)))
		return UI_CLOSE
	var/dist = get_dist(src_object, src)
	var/tk_range = allow_tk ? get_telekinesis_range() : 0
	if(dist <= 1 || (tk_range && dist <= tk_range))
		return UI_INTERACTIVE
	else if(dist <= 2)
		return UI_UPDATE
	else if(dist <= 5)
		return UI_DISABLED
	return UI_CLOSE

/mob/living/proc/get_telekinesis_range()
	if(!psi)
		return 0
	if(!(locate(/obj/item/psychic_power/telekinesis) in src))
		return 0
	return max(1, psi.get_rank(PSI_PSYCHOKINESIS))
