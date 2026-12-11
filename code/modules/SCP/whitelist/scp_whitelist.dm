// SCP possession whitelist for Foundation-19.
//
// Round-affecting SCPs (106, 343, 999, 079, 073, 076) are flagged
// SCP_WHITELISTED and additionally require an admin-granted whitelist.
// Grants are ckey + designation pairs, persisted to data/scp_whitelist.json
// across rounds, and can be granted/revoked at runtime.
//
// Admin UI: "SCP Whitelists" verb (Server category, R_BAN rights).
// Runtime API: SSscp_whitelist.has_whitelist(ckey, designation),
// grant_whitelist(), revoke_whitelist().

SUBSYSTEM_DEF(scp_whitelist)
	name = "SCP Whitelist"
	init_order = SS_INIT_MISC
	flags = SS_NO_FIRE
	var/datum/scp_whitelist_manager/manager

/datum/controller/subsystem/scp_whitelist/Initialize()
	manager = new
	manager.load()
	log_game("SCP Whitelist: loaded [length(manager.grants)] grant record\s")
	return ..()

// ---------------------------------------------------------------------------

/datum/scp_whitelist_manager
	/// Associative: ckey -> list of designations ("106", "343", ...)
	var/list/grants = list()
	/// Associative: designation -> list of ckeys (mirror, kept in sync)
	var/list/by_designation = list()
	/// ckey -> administering admin ckey (for the panel display)
	var/list/granted_by = list()

	var/savefile = "data/scp_whitelist.json"

/datum/scp_whitelist_manager/proc/has_whitelist(ckey, designation)
	if(!ckey || !designation || !islist(grants))
		return FALSE
	var/list/desgs = grants[ckey]
	return desgs && (desgs[designation])

/// Grant does nothing if already present; returns TRUE on new grant.
/datum/scp_whitelist_manager/proc/grant_whitelist(ckey_in, designation, admin_ckey)
	ckey_in = ckey(ckey_in)
	if(!ckey_in || !designation)
		return FALSE
	if(!islist(grants))
		grants = list()
	if(!islist(by_designation))
		by_designation = list()
	if(!islist(granted_by))
		granted_by = list()
	if(has_whitelist(ckey_in, designation))
		return FALSE
	if(!grants[ckey_in])
		grants[ckey_in] = list()
	grants[ckey_in][designation] = TRUE
	if(!by_designation[designation])
		by_designation[designation] = list()
	by_designation[designation][ckey_in] = TRUE
	granted_by[ckey_in] = admin_ckey
	save()
	// Live ghosts holding the select menu get the unlock immediately.
	update_open_menus()
	return TRUE

/// Revoke returns TRUE if the entry existed.
/datum/scp_whitelist_manager/proc/revoke_whitelist(ckey_in, designation)
	ckey_in = ckey(ckey_in)
	if(!has_whitelist(ckey_in, designation))
		return FALSE
	grants[ckey_in] -= designation
	if(!length(grants[ckey_in]))
		grants -= ckey_in
		granted_by -= ckey_in
	if(by_designation[designation])
		by_designation[designation] -= ckey_in
		if(!length(by_designation[designation]))
			by_designation -= designation
	save()
	update_open_menus()
	return TRUE

/// All whitelists for one ckey (designation -> TRUE), or empty list.
/datum/scp_whitelist_manager/proc/get_ckey_grants(ckey_in)
	return grants[ckey(ckey_in)] || list()

/// All ckeys whitelisted for one designation.
/datum/scp_whitelist_manager/proc/get_designation_holders(designation)
	return by_designation[designation] || list()

/datum/scp_whitelist_manager/proc/save()
	var/list/serializable = list()
	for(var/key in grants)
		serializable[key] = list()
		for(var/desg in grants[key])
			serializable[key] += desg
	var/list/data = list(
		"grants" = serializable,
		"granted_by" = granted_by,
	)
	var/result = rustg_file_write(json_encode(data), savefile)
	if(result && result != "ok" && result != "true") // rust_g returns "" on success in the shipped dll build
		log_game("SCP Whitelist: save error [result]")

/datum/scp_whitelist_manager/proc/load()
	grants = list()
	by_designation = list()
	granted_by = list()
	if(!fexists(savefile))
		return FALSE
	var/json_data = file2text(savefile)
	if(!rustg_json_is_valid(json_data))
		log_game("SCP Whitelist: invalid JSON in save file, starting empty")
		return FALSE
	var/list/data = json_decode(json_data)
	if(!data)
		return FALSE
	var/list/raw = data["grants"] || list()
	for(var/key in raw)
		var/list/desgs = raw[key]
		if(!islist(desgs))
			continue
		grants[key] = list()
		for(var/desg in desgs)
			grants[key][desg] = TRUE
			if(!by_designation[desg])
				by_designation[desg] = list()
			by_designation[desg][key] = TRUE
	granted_by = data["granted_by"] || list()
	return TRUE

/// Nudge any open ScpSelectMenu instances so lock states refresh instantly.
/datum/scp_whitelist_manager/proc/update_open_menus()
	if(!islist(GLOB.open_scp_select_menus))
		return
	for(var/datum/scp_select_menu/menu in GLOB.open_scp_select_menus)
		if(!menu || !menu.owner)
			continue
		SStgui.update_uis(menu)

// ---------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(open_scp_select_menus)

// Admin UI ---------------------------------------------------------------

/client/proc/scp_whitelist_panel()
	set category = "Server"
	set name = "SCP Whitelists"
	set desc = "Grant or revoke SCP possession whitelists."

	if(!check_rights(R_BAN))
		return

	if(!client_scp_wl_panel || QDELETED(client_scp_wl_panel))
		client_scp_wl_panel = new /datum/scp_wl_panel(src)
	else
		client_scp_wl_panel.tgui_interact(mob)

/client/var/datum/scp_wl_panel/client_scp_wl_panel

/datum/scp_wl_panel
	var/client/holder
	var/pending_ckey
	var/pending_designation

/datum/scp_wl_panel/New(user)
	if(istype(user, /client))
		holder = user
	else
		var/mob/M = user
		holder = M?.client
	if(!holder || !check_rights(R_BAN, TRUE, holder))
		qdel(src)
		return
	tgui_interact(holder.mob)

/datum/scp_wl_panel/Destroy()
	// keep the global list clean and drop the client's cached ref
	if(holder)
		holder.client_scp_wl_panel = null
	GLOB.open_scp_select_menus -= src
	return ..()

/// R_BAN to match the verb that opens the panel. admin_tgui_state
/// (R_ADMIN|R_MOD) locked out staff ranks holding only R_BAN: the verb
/// passed check_rights but the tgui state check closed the panel.
GLOBAL_DATUM_INIT(scp_wl_panel_state, /datum/tgui_state/scp_wl_panel_state, new)

/datum/tgui_state/scp_wl_panel_state/can_use_tgui_topic(src_object, mob/user)
	if(check_rights(R_BAN, FALSE, user?.client))
		return UI_INTERACTIVE
	return UI_CLOSE

/datum/scp_wl_panel/tgui_state(mob/user)
	return GLOB.scp_wl_panel_state

/datum/scp_wl_panel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpWhitelistPanel", "SCP Whitelists", 520, 620)
		ui.open()

/datum/scp_wl_panel/tgui_data(mob/user)
	var/list/data = list()
	var/list/desgs = list()
	// Build the designation list from live SCPs so the panel always
	// reflects the current round's whitelist-gated SCPs.
	for(var/atom/A in GLOB.SCP_list)
		var/datum/scp/S = A.SCP
		if(S && (S.metaFlags & SCP_WHITELISTED) && !(S.designation in desgs))
			desgs += S.designation
	// If none spawned yet, fall back to the canonical set.
	if(!length(desgs))
		desgs = list("073", "076", "079", "106", "343", "999")
	desgs = sortList(desgs)
	data["designations"] = desgs
	var/list/entries = list()
	var/list/gb = islist(SSscp_whitelist.manager.granted_by) ? SSscp_whitelist.manager.granted_by : list()
	if(islist(SSscp_whitelist.manager.grants))
		for(var/key in SSscp_whitelist.manager.grants)
			var/list/desgs_for = SSscp_whitelist.manager.grants[key]
			if(!islist(desgs_for))
				continue
			for(var/desg in desgs_for)
				entries += list(list(
					"ckey" = key,
					"designation" = desg,
					"granted_by" = gb[key] || "?",
				))
	entries = sortByKey(entries, "ckey")
	data["entries"] = entries
	// Online players for the picker
	var/list/players = list()
	for(var/client/C in GLOB.clients)
		players += C.ckey
	players = sortList(players)
	data["players"] = players
	// Pending grant form state
	data["pending_ckey"] = pending_ckey
	data["pending_designation"] = pending_designation
	return data

/datum/scp_wl_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("pick_player")
			pending_ckey = ckey(params["ckey"])
			return TRUE
		if("type_ckey")
			pending_ckey = ckey(params["ckey"])
			return TRUE
		if("pick_designation")
			pending_designation = params["designation"]
			return TRUE
		if("grant")
			if(!pending_ckey || !pending_designation)
				return TRUE
			if(SSscp_whitelist.manager.grant_whitelist(pending_ckey, pending_designation, holder.ckey))
				log_and_message_staff("granted SCP-[pending_designation] whitelist to [pending_ckey].")
				pending_ckey = null
				pending_designation = null
			return TRUE
		if("revoke")
			var/ckey_in = ckey(params["ckey"])
			var/desg = params["designation"]
			if(!ckey_in || !desg)
				return TRUE
			if(SSscp_whitelist.manager.revoke_whitelist(ckey_in, desg))
				log_and_message_staff("revoked SCP-[desg] whitelist from [ckey_in].")
			return TRUE
	return FALSE
