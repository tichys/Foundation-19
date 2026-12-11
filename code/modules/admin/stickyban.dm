// Sticky bans: persistent bans matched by ckey, IP, or CID, backed by the
// `stickyban` SQL table (see sql/migrate/V012__Add_stickyban.sql) with an
// in-memory cache. All DB access is guarded so a missing connection/table
// degrades safely.

GLOBAL_LIST_EMPTY(stickybans)
var/global/stickybans_loaded = FALSE

/proc/ensure_stickybans_loaded()
	if(stickybans_loaded)
		return
	if(!SSdbcore || !SSdbcore.IsConnected())
		return // try again on the next call; the database may still be connecting~
	stickybans_loaded = TRUE
	var/datum/db_query/Q = SSdbcore.NewQuery("SELECT id, ckey, ip, cid, reason FROM [format_table_name("stickyban")] WHERE active = 1")
	if(!Q.Execute(async = FALSE))
		qdel(Q)
		return
	while(Q.NextRow())
		GLOB.stickybans += list(list(
			"id" = Q.item[1],
			"ckey" = Q.item[2] ? ckey(Q.item[2]) : null,
			"ip" = Q.item[3],
			"cid" = Q.item[4],
			"reason" = Q.item[5],
		))
	qdel(Q)

/proc/check_stickyban(target_ckey, ip, cid)
	if(!length(GLOB.stickybans))
		return null
	var/want_ckey = target_ckey ? ckey(target_ckey) : null
	for(var/list/S in GLOB.stickybans)
		if((want_ckey && S["ckey"] == want_ckey) || (ip && S["ip"] == ip) || (cid && S["cid"] == cid))
			return S
	return null

/proc/add_stickyban(target_ckey, ip, cid, reason, admin_ckey)
	if(!SSdbcore || !SSdbcore.IsConnected())
		return FALSE
	if(!target_ckey && !ip && !cid)
		return FALSE
	var/ck = target_ckey ? ckey(target_ckey) : null
	var/datum/db_query/Q = SSdbcore.NewQuery("INSERT INTO [format_table_name("stickyban")] (ckey, ip, cid, reason, admin_ckey, timestamp, active) VALUES (:ck, :ip, :cid, :reason, :admin, UTC_TIMESTAMP(), 1)", list(
		"ck" = ck,
		"ip" = ip,
		"cid" = cid,
		"reason" = reason,
		"admin" = admin_ckey ? ckey(admin_ckey) : null,
	))
	var/ok = Q.Execute(async = TRUE)
	var/new_id = Q.last_insert_id // kept so "Remove Stickyban" can find this ban before the next restart~
	qdel(Q)
	if(ok)
		GLOB.stickybans += list(list("id" = new_id, "ckey" = ck, "ip" = ip, "cid" = cid, "reason" = reason))
	return ok

/proc/remove_stickyban(ban_id)
	if(!SSdbcore || !SSdbcore.IsConnected() || !ban_id)
		return FALSE
	var/datum/db_query/Q = SSdbcore.NewQuery("UPDATE [format_table_name("stickyban")] SET active = 0 WHERE id = :id", list("id" = text2num(ban_id)))
	var/ok = Q.Execute(async = TRUE)
	qdel(Q)
	var/list/kept = list()
	for(var/list/S in GLOB.stickybans)
		if("[S["id"]]" != "[ban_id]")
			kept += S
	GLOB.stickybans = kept
	return ok

/client/proc/add_stickyban_verb()
	set category = "Admin"
	set name = "Add Stickyban"
	if(!check_rights(R_BAN))
		return
	var/target = input(src, "Target ckey (leave blank to ban by IP/CID only):", "Stickyban") as null|text
	var/ip = input(src, "IP (optional):", "Stickyban") as null|text
	var/cid = input(src, "CID (optional):", "Stickyban") as null|text
	var/reason = input(src, "Reason:", "Stickyban") as null|message
	if(!reason)
		return
	if(add_stickyban(target, ip, cid, reason, src.ckey))
		to_chat(mob, SPAN_NOTICE("Stickyban added."))
	else
		to_chat(mob, SPAN_WARNING("Could not add stickyban (database unavailable or migration not applied)."))

/client/proc/view_stickybans_verb()
	set category = "Admin"
	set name = "View Stickybans"
	if(!check_rights(R_BAN))
		return
	ensure_stickybans_loaded()
	if(!length(GLOB.stickybans))
		to_chat(mob, SPAN_NOTICE("No active stickybans."))
		return
	for(var/list/S in GLOB.stickybans)
		to_chat(mob, SPAN_WARNING("#[S["id"]] ckey:[S["ckey"] || "-"] ip:[S["ip"] || "-"] cid:[S["cid"] || "-"]: [S["reason"]]"))

/client/proc/remove_stickyban_verb()
	set category = "Admin"
	set name = "Remove Stickyban"
	if(!check_rights(R_BAN))
		return
	var/ban_id = input(src, "Stickyban ID to remove:", "Stickyban") as null|num
	if(!ban_id)
		return
	if(remove_stickyban(ban_id))
		to_chat(mob, SPAN_NOTICE("Stickyban #[ban_id] removed."))
	else
		to_chat(mob, SPAN_WARNING("Could not remove stickyban (database unavailable or migration not applied)."))
