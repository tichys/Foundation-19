SUBSYSTEM_DEF(scp_blacklist)
	name = "SCP Blacklist"
	init_order = SS_INIT_MISC
	flags = SS_NO_FIRE
	var/datum/scp_blacklist_manager/manager

/datum/controller/subsystem/scp_blacklist/Initialize()
	manager = new
	manager.load()
	log_game("SCP Blacklist: loaded [length(manager.bans)] ban record\s")
	return ..()

/datum/scp_blacklist_manager
	var/list/bans = list()
	var/list/by_designation = list()
	var/list/set_by = list()

	var/savefile = "data/scp_blacklist.json"

/datum/scp_blacklist_manager/proc/is_blacklisted(ckey, designation)
	if(!ckey || !designation || !islist(bans))
		return FALSE
	var/list/desgs = bans[ckey]
	return desgs && (desgs[designation])

/datum/scp_blacklist_manager/proc/add_blacklist(ckey_in, designation, admin_ckey)
	ckey_in = ckey(ckey_in)
	if(!ckey_in || !designation)
		return FALSE
	if(!islist(bans))
		bans = list()
	if(!islist(by_designation))
		by_designation = list()
	if(!islist(set_by))
		set_by = list()
	if(is_blacklisted(ckey_in, designation))
		return FALSE
	if(!bans[ckey_in])
		bans[ckey_in] = list()
	bans[ckey_in][designation] = TRUE
	if(!by_designation[designation])
		by_designation[designation] = list()
	by_designation[designation][ckey_in] = TRUE
	set_by[ckey_in] = admin_ckey
	save()
	update_open_menus()
	return TRUE

/datum/scp_blacklist_manager/proc/remove_blacklist(ckey_in, designation)
	ckey_in = ckey(ckey_in)
	if(!is_blacklisted(ckey_in, designation))
		return FALSE
	bans[ckey_in] -= designation
	if(!length(bans[ckey_in]))
		bans -= ckey_in
		set_by -= ckey_in
	if(by_designation[designation])
		by_designation[designation] -= ckey_in
		if(!length(by_designation[designation]))
			by_designation -= designation
	save()
	update_open_menus()
	return TRUE

/datum/scp_blacklist_manager/proc/get_ckey_bans(ckey_in)
	return bans[ckey(ckey_in)] || list()

/datum/scp_blacklist_manager/proc/get_designation_bans(designation)
	return by_designation[designation] || list()

/datum/scp_blacklist_manager/proc/save()
	var/list/serializable = list()
	for(var/key in bans)
		serializable[key] = list()
		for(var/desg in bans[key])
			serializable[key] += desg
	var/list/data = list(
		"bans" = serializable,
		"set_by" = set_by,
	)
	var/result = rustg_file_write(json_encode(data), savefile)
	if(result && result != "ok" && result != "true")
		log_game("SCP Blacklist: save error [result]")

/datum/scp_blacklist_manager/proc/load()
	bans = list()
	by_designation = list()
	set_by = list()
	if(!fexists(savefile))
		return FALSE
	var/json_data = file2text(savefile)
	if(!rustg_json_is_valid(json_data))
		log_game("SCP Blacklist: invalid JSON in save file, starting empty")
		return FALSE
	var/list/data = json_decode(json_data)
	if(!data)
		return FALSE
	var/list/raw = data["bans"] || list()
	for(var/key in raw)
		var/list/desgs = raw[key]
		if(!islist(desgs))
			continue
		bans[key] = list()
		for(var/desg in desgs)
			bans[key][desg] = TRUE
			if(!by_designation[desg])
				by_designation[desg] = list()
			by_designation[desg][key] = TRUE
	set_by = data["set_by"] || list()
	return TRUE

/datum/scp_blacklist_manager/proc/update_open_menus()
	if(!islist(GLOB.open_scp_select_menus))
		return
	for(var/datum/scp_select_menu/menu in GLOB.open_scp_select_menus)
		if(!menu || !menu.owner)
			continue
		SStgui.update_uis(menu)

GLOBAL_LIST_EMPTY(open_scp_select_menus)

/client/proc/scp_blacklist_panel()
	set category = "Server"
	set name = "SCP Blacklists"
	set desc = "Ban or unban specific players from possessing specific SCPs."

	if(!check_rights(R_BAN))
		return

	if(!client_scp_bl_panel || QDELETED(client_scp_bl_panel))
		client_scp_bl_panel = new /datum/scp_bl_panel(src)
	else
		client_scp_bl_panel.tgui_interact(mob)

/client/var/datum/scp_bl_panel/client_scp_bl_panel

/datum/scp_bl_panel
	var/client/holder
	var/pending_ckey
	var/pending_designation

/datum/scp_bl_panel/New(user)
	if(istype(user, /client))
		holder = user
	else
		var/mob/M = user
		holder = M?.client
	if(!holder || !check_rights(R_BAN, TRUE, holder))
		qdel(src)
		return
	tgui_interact(holder.mob)

/datum/scp_bl_panel/Destroy()
	if(holder)
		holder.client_scp_bl_panel = null
	GLOB.open_scp_select_menus -= src
	return ..()

GLOBAL_DATUM_INIT(scp_bl_panel_state, /datum/tgui_state/scp_bl_panel_state, new)

/datum/tgui_state/scp_bl_panel_state/can_use_tgui_topic(src_object, mob/user)
	if(check_rights(R_BAN, FALSE, user?.client))
		return UI_INTERACTIVE
	return UI_CLOSE

/datum/scp_bl_panel/tgui_state(mob/user)
	return GLOB.scp_bl_panel_state

/datum/scp_bl_panel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpBlacklistPanel", "SCP Blacklists", 520, 620)
		ui.open()

/datum/scp_bl_panel/tgui_data(mob/user)
	var/list/data = list()
	var/list/desgs = list()
	for(var/atom/A in GLOB.SCP_list)
		var/datum/scp/S = A.SCP
		if(S && (S.metaFlags & SCP_PLAYABLE) && !(S.designation in desgs))
			desgs += S.designation
	if(!length(desgs))
		desgs = list("073", "079", "106", "343", "999")
	desgs = sortList(desgs)
	data["designations"] = desgs
	var/list/entries = list()
	var/list/sb = islist(SSscp_blacklist.manager.set_by) ? SSscp_blacklist.manager.set_by : list()
	if(islist(SSscp_blacklist.manager.bans))
		for(var/key in SSscp_blacklist.manager.bans)
			var/list/desgs_for = SSscp_blacklist.manager.bans[key]
			if(!islist(desgs_for))
				continue
			for(var/desg in desgs_for)
				entries += list(list(
					"ckey" = key,
					"designation" = desg,
					"set_by" = sb[key] || "?",
				))
	entries = sortByKey(entries, "ckey")
	data["entries"] = entries
	var/list/players = list()
	for(var/client/C in GLOB.clients)
		players += C.ckey
	players = sortList(players)
	data["players"] = players
	data["pending_ckey"] = pending_ckey
	data["pending_designation"] = pending_designation
	return data

/datum/scp_bl_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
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
		if("ban")
			if(!pending_ckey || !pending_designation)
				return TRUE
			if(SSscp_blacklist.manager.add_blacklist(pending_ckey, pending_designation, holder.ckey))
				log_and_message_staff("banned [pending_ckey] from SCP-[pending_designation].")
				pending_ckey = null
				pending_designation = null
			return TRUE
		if("unban")
			var/ckey_in = ckey(params["ckey"])
			var/desg = params["designation"]
			if(!ckey_in || !desg)
				return TRUE
			if(SSscp_blacklist.manager.remove_blacklist(ckey_in, desg))
				log_and_message_staff("unbanned [ckey_in] from SCP-[desg].")
			return TRUE
	return FALSE
