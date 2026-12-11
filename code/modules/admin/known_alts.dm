// Known alternate-account correlation for ban evasion detection.
// Backed by the `known_alts` SQL table (see sql/migrate/V010__Add_known_alts.sql)
// with an in-memory cache. All DB access is guarded so a missing connection or
// table degrades to cache-only behaviour rather than erroring.

GLOBAL_LIST_EMPTY(known_alts)
var/global/known_alts_loaded = FALSE

/proc/ensure_known_alts_loaded()
	if(known_alts_loaded)
		return
	if(!SSdbcore || !SSdbcore.IsConnected())
		return // try again on the next call; the database may still be connecting~
	known_alts_loaded = TRUE
	var/datum/db_query/Q = SSdbcore.NewQuery("SELECT ckey, alt_ckey FROM [format_table_name("known_alts")]")
	if(!Q.Execute(async = FALSE))
		qdel(Q)
		return
	while(Q.NextRow())
		var/a = ckey(Q.item[1])
		var/b = ckey(Q.item[2])
		if(!a || !b || a == b)
			continue
		LAZYADD(GLOB.known_alts[a], b)
		LAZYADD(GLOB.known_alts[b], a)
	qdel(Q)

/proc/check_known_alt(ckey1, ckey2)
	if(!length(GLOB.known_alts))
		return FALSE
	var/a = ckey(ckey1)
	var/b = ckey(ckey2)
	if(!a || !b || a == b)
		return FALSE
	return (b in GLOB.known_alts[a])

/proc/add_known_alt(ckey1, ckey2)
	var/a = ckey(ckey1)
	var/b = ckey(ckey2)
	if(!a || !b || a == b)
		return
	if(!GLOB.known_alts[a])
		GLOB.known_alts[a] = list()
	if(b in GLOB.known_alts[a])
		return
	GLOB.known_alts[a] += b
	if(!GLOB.known_alts[b])
		GLOB.known_alts[b] = list()
	GLOB.known_alts[b] += a
	if(!SSdbcore || !SSdbcore.IsConnected())
		return
	var/datum/db_query/Q = SSdbcore.NewQuery("INSERT INTO [format_table_name("known_alts")] (ckey, alt_ckey, first_seen) VALUES (:ck, :alt, UTC_TIMESTAMP()) ON DUPLICATE KEY UPDATE ckey = ckey", list("ck" = a, "alt" = b))
	Q.Execute(async = TRUE)
	qdel(Q)

/// links target_ckey with every other ckey the server logged on the same computer id~
/// reads erro_connection_log; the server writes it on login so a client can't forge it~
/proc/record_server_known_alts(target_ckey, computer_id)
	target_ckey = ckey(target_ckey)
	if(!target_ckey || !computer_id)
		return
	if(!SSdbcore || !SSdbcore.IsConnected())
		return
	var/datum/db_query/Q = SSdbcore.NewQuery("SELECT DISTINCT ckey FROM erro_connection_log WHERE computerid = :cid AND ckey != :ck", list("cid" = computer_id, "ck" = target_ckey))
	if(!Q.Execute())
		qdel(Q)
		return
	var/list/alts = list()
	while(Q.NextRow())
		alts += Q.item[1]
	qdel(Q)
	for(var/alt in alts)
		add_known_alt(target_ckey, alt) // after the query is freed; each one may run its own insert~
