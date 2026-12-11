// DB-backed admin messages (notes + watchlist). All access is guarded so a
// missing connection or unapplied migration degrades to a safe "unavailable"
// result instead of erroring. See sql/migrate/V011__Add_admin_messages.sql.

/proc/sql_add_message(msg_type, target_ckey, admin_ckey, text)
	if(!SSdbcore || !SSdbcore.IsConnected())
		return FALSE
	if(!target_ckey || !text)
		return FALSE
	var/datum/db_query/Q = SSdbcore.NewQuery("INSERT INTO [format_table_name("admin_messages")] (type, target_ckey, admin_ckey, text, timestamp, server_name) VALUES (:type, :target, :admin, :text, UTC_TIMESTAMP(), :server)", list(
		"type" = msg_type,
		"target" = ckey(target_ckey),
		"admin" = admin_ckey ? ckey(admin_ckey) : null,
		"text" = text,
		"server" = config.server_name,
	))
	var/ok = Q.Execute(async = TRUE)
	qdel(Q)
	return ok

/proc/sql_get_messages(target_ckey, msg_type = null)
	. = list()
	if(!SSdbcore || !SSdbcore.IsConnected() || !target_ckey)
		return
	var/datum/db_query/Q
	if(msg_type)
		Q = SSdbcore.NewQuery("SELECT id, admin_ckey, text, timestamp FROM [format_table_name("admin_messages")] WHERE target_ckey = :target AND type = :type AND deleted = 0 ORDER BY timestamp ASC", list("target" = ckey(target_ckey), "type" = msg_type))
	else
		Q = SSdbcore.NewQuery("SELECT id, admin_ckey, text, timestamp FROM [format_table_name("admin_messages")] WHERE target_ckey = :target AND deleted = 0 ORDER BY timestamp ASC", list("target" = ckey(target_ckey)))
	if(!Q.Execute(async = FALSE))
		qdel(Q)
		return
	while(Q.NextRow())
		. += list(list(
			"id" = Q.item[1],
			"admin_ckey" = Q.item[2],
			"text" = Q.item[3],
			"timestamp" = Q.item[4],
		))
	qdel(Q)

/proc/sql_delete_message(message_id)
	if(!SSdbcore || !SSdbcore.IsConnected() || !message_id)
		return FALSE
	var/datum/db_query/Q = SSdbcore.NewQuery("UPDATE [format_table_name("admin_messages")] SET deleted = 1 WHERE id = :id", list("id" = text2num(message_id)))
	var/ok = Q.Execute(async = TRUE)
	qdel(Q)
	return ok

/client/proc/add_db_note()
	set category = "Admin"
	set name = "Add DB Note"
	if(!check_rights(R_ADMIN))
		return
	var/target = input(src, "Target ckey:", "DB Note") as null|text
	if(!target)
		return
	var/text = input(src, "Note text:", "DB Note") as null|message
	if(!text)
		return
	if(sql_add_message("note", target, src.ckey, text))
		to_chat(mob, SPAN_NOTICE("Note stored for [target]."))
	else
		to_chat(mob, SPAN_WARNING("Could not store note (database unavailable or migration not applied)."))

/client/proc/view_db_notes()
	set category = "Admin"
	set name = "View DB Notes"
	if(!check_rights(R_ADMIN))
		return
	var/target = input(src, "Target ckey:", "DB Notes") as null|text
	if(!target)
		return
	var/list/notes = sql_get_messages(target, "note")
	if(!length(notes))
		to_chat(mob, SPAN_NOTICE("No notes for [target]."))
		return
	for(var/list/N in notes)
		to_chat(mob, SPAN_NOTICE("#[N["id"]] [N["admin_ckey"]] ([N["timestamp"]]): [N["text"]]"))

/client/proc/add_watchlist()
	set category = "Admin"
	set name = "Add Watchlist Entry"
	if(!check_rights(R_ADMIN))
		return
	var/target = input(src, "Target ckey:", "Watchlist") as null|text
	if(!target)
		return
	var/text = input(src, "Reason:", "Watchlist") as null|message
	if(!text)
		return
	if(sql_add_message("watchlist", target, src.ckey, text))
		to_chat(mob, SPAN_NOTICE("[target] added to watchlist."))
	else
		to_chat(mob, SPAN_WARNING("Could not store watchlist entry (database unavailable or migration not applied)."))

/client/proc/view_watchlist()
	set category = "Admin"
	set name = "View Watchlist"
	if(!check_rights(R_ADMIN))
		return
	var/target = input(src, "Target ckey:", "Watchlist") as null|text
	if(!target)
		return
	var/list/entries = sql_get_messages(target, "watchlist")
	if(!length(entries))
		to_chat(mob, SPAN_NOTICE("[target] is not on the watchlist."))
		return
	for(var/list/E in entries)
		to_chat(mob, SPAN_WARNING("WATCHLIST #[E["id"]] [E["admin_ckey"]] ([E["timestamp"]]): [E["text"]]"))
