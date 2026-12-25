/// SCP Select menu (Become an SCP).
/// Lists EVERY playable SCP -- locked entries stay visible, greyed, with
/// their exact unlock requirements inline (player count, round time,
/// already-possessed, occupied, banned categories) so ghosts can plan
/// what to unlock and when, instead of guessing.

/datum/scp/proc/get_lock_reasons(mob/observer/ghost/asker)
	var/list/reasons = list()
	if(!(metaFlags & SCP_PLAYABLE))
		return list("Not playable")
	// Admin override: admins ignore timers, player counts and whitelists.
	if(asker && check_rights(R_ADMIN, 0, asker.client))
		return reasons
	if(world.time < min_time)
		var/minutes_left = round((min_time - world.time) / (1 MINUTES), 0.1)
		reasons += "Round time: [minutes_left] min remaining"
	if(!has_minimum_players())
		reasons += "Players: [GLOB.round_player_list.len]/[min_playercount] online"
	if(possessed && is_held())
		reasons += "Already taken"
	if(ismob(parent))
		var/mob/M = parent
		if(M.client)
			reasons += "Controlled by player"
		if(M.stat == DEAD)
			reasons += "Deceased"
	if(classification == SCP_SAFE)
		if(asker && jobban_isbanned(asker, "Safe SCP"))
			reasons += "You are banned from Safe SCPs"
	else if(asker && jobban_isbanned(asker, "Non-Safe SCP"))
		reasons += "You are banned from Non-Safe SCPs"
	if(asker && SSscp_blacklist.manager.is_blacklisted(asker.ckey, designation))
		reasons += "Banned from this SCP"
	return reasons

/datum/scp_select_menu
	var/mob/observer/ghost/owner

/datum/scp_select_menu/New(mob/observer/ghost/G)
	if(!istype(G))
		qdel(src)
		return
	owner = G
	GLOB.open_scp_select_menus += src

/datum/scp_select_menu/Destroy()
	GLOB.open_scp_select_menus -= src
	owner = null
	return ..()

/datum/scp_select_menu/tgui_interact(mob/user, datum/tgui/ui)
	if(user != owner)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpSelectMenu", "Become an SCP", 560, 640)
		// The list is rebuilt by the server on every act that changes
		// state; no polling needed.
		ui.set_autoupdate(FALSE)
		ui.open()

// Personal ghost utility: interactive for every ghost.
/datum/scp_select_menu/tgui_state(mob/user)
	return GLOB.input_modal_tgui_state

/// Cached flattened icons for the SCP select menu, keyed by SCP type. The
/// menu used to run getFlatIcon per SCP on every rebuild (every ghost open,
/// every shared-state update) - the icons are static previews, so flatten
/// once per round. Per-client asset delivery still happens per request via
/// icon2html on the cached icon.
GLOBAL_LIST_EMPTY(scp_menu_flat_icons)

/proc/scp_menu_flat_icon(atom/SCP_atom)
	var/type_key = SCP_atom.type
	var/icon/cached = GLOB.scp_menu_flat_icons[type_key]
	if(!cached)
		cached = getFlatIcon(SCP_atom)
		GLOB.scp_menu_flat_icons[type_key] = cached
	return cached

/datum/scp_select_menu/tgui_data(mob/user)
	if(!owner)
		return list()
	var/list/data = list()
	var/list/scps = list()
	for(var/atom/PossibleSCP in GLOB.SCP_list)
		var/datum/scp/PSCP = PossibleSCP.SCP
		if(!PSCP || !(PSCP.metaFlags & SCP_PLAYABLE))
			continue
		var/list/reasons = PSCP.get_lock_reasons(owner)
		var/mob/M = PossibleSCP
		var/admin_override = !length(reasons) && owner.client && check_rights(R_ADMIN, 0, owner.client)
		scps += list(list(
			"designation" = PSCP.designation,
			"name" = PSCP.name,
			"classification" = PSCP.classification,
			"roleplay" = (PSCP.metaFlags & SCP_ROLEPLAY) ? TRUE : FALSE,
			"locked" = length(reasons) > 0,
			"lock_reasons" = reasons,
			"admin_override" = admin_override,
			"icon" = icon2html(scp_menu_flat_icon(PossibleSCP), owner, sourceonly = TRUE),
			"ref" = "[REF(PossibleSCP)]",
			"occupied" = ismob(PossibleSCP) && M.client ? TRUE : FALSE,
		))
	data["scps"] = scps
	data["player_count"] = GLOB.round_player_list.len
	return data

/datum/scp_select_menu/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/user = ui?.user || usr
	if(!owner || user != owner)
		return
	switch(action)
		if("select", "attempt_possession") // frontend sends attempt_possession
			var/atom/selected = locate(params["ref"]) in GLOB.SCP_list
			if(!istype(selected) || !owner.canBecomeSCP(selected))
				var/datum/scp/PSCP = selected?.SCP
				to_chat(owner, SPAN_WARNING("SCP-[PSCP?.designation || "?"] is not available right now!"))
				return
			// Hand off to the confirm + possession flow.
			owner.confirm_scp_possession(selected)
			if(ui)
				ui.close()
			return TRUE
		if("refresh")
			if(ui)
				ui.close()
			tgui_interact(owner)
			return TRUE

/mob/observer/ghost
	var/datum/scp_select_menu/scp_select_menu_datum

/mob/observer/ghost/verb/become_scp()
	set category = "Ghost"
	set name = "Become an SCP"
	set desc = "Take control of a clientless SCP."

	if(!MayRespawn(TRUE, SCP_SPAWN_DELAY))
		return

	scp_select_menu()

/mob/observer/ghost/proc/scp_select_menu()
	if(!scp_select_menu_datum || QDELETED(scp_select_menu_datum))
		scp_select_menu_datum = new(src)
	scp_select_menu_datum.tgui_interact(src)

/mob/observer/ghost/Destroy()
	if(scp_select_menu_datum)
		qdel(scp_select_menu_datum)
		scp_select_menu_datum = null
	return ..()

// The possession-confirm tail of the old verb, callable from the menu.
/mob/observer/ghost/proc/confirm_scp_possession(atom/selected_scp)
	if(!istype(selected_scp) || !selected_scp.SCP)
		return
	var/roleplay_note = (selected_scp.SCP.metaFlags & SCP_ROLEPLAY) ? " Additionally, this is a roleplay oriented SCP. That means you are expected to behave like the SCP would in lore, and failing to do so would result in ban from playing roleplay SCPs." : ""
	var/agreement = tgui_alert(src, "Warning! SCPs are likely to spend a long amount of time within their containment chamber and are not guaranteed to be let out![roleplay_note]", "Are you sure?", list("Yes","No"))
	if(!LAZYLEN(agreement) || (agreement == "No"))
		return
	if(!canBecomeSCP(selected_scp))
		to_chat(src, SPAN_WARNING("SCP-[selected_scp.SCP.designation] is no longer available!"))
		return
	// Count as a round participant for population checks. Recorded
	// before do_possession because the ghost datum is consumed by the
	// ckey transfer (and several overrides don't return success).
	selected_scp.SCP.record_possession_join(src)
	selected_scp.do_possession(src)
	if(!QDELETED(selected_scp) && selected_scp.SCP && ismob(selected_scp))
		var/mob/possession_mob = selected_scp
		if(possession_mob.client)
			assign_scp_objective(possession_mob)
