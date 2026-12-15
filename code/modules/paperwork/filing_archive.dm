// Filing cabinet cross-round persistence.
// Papers (and bundles/photos/samples) that are STAMPED and left inside a
// filing cabinet survive the round: on world start the cabinet regenerates
// them from JSON. Old medical records, breach reports and signed forms
// accumulate on site instead of vanishing every shift.
//
// Rules:
//  - Only stamped paper counts as "filed for the archive". Blank or
//    unstamped paperwork despawns with the round as usual (keeps the
//    archive meaningful and the save file small).
//  - Paper bundles persist if their first page is stamped; photos and
//    samples persist when filed alongside a stamped paper (they ride in
//    the same cabinet).
//  - Cap per cabinet + cap per save file to bound save size.
// Data file: data/filing_cabinets.json

#define FILING_ARCHIVE_MAX_PER_CABINET 40
#define FILING_ARCHIVE_MAX_TOTAL 600

GLOBAL_LIST_EMPTY(filing_cabinets)

/// Items with this flag FALSE are excluded from the cross-round archive.
/// Map-placed papers swept into cabinets at boot must not be archived: they
/// respawn from the map every round, so archiving them would restore one
/// more copy per round and grow the save forever.
/obj/item
	var/archive_persist = TRUE

SUBSYSTEM_DEF(filing_archive)
	name = "Filing Archive"
	// SS_NO_FIRE: no fire(), don't waste an MC slot.
	// SS_NEEDS_SHUTDOWN: Master.Shutdown must call save_archive() or the
	// round's filed papers are lost.
	flags = SS_NO_FIRE | SS_NEEDS_SHUTDOWN
	var/list/loaded_cabinets = list() // cabinet tag -> list of paper data
	var/save_dirty = FALSE

/datum/controller/subsystem/filing_archive/Initialize()
	load_archive()
	return ..()

/datum/controller/subsystem/filing_archive/Shutdown()
	save_archive()
	return ..()

/datum/controller/subsystem/filing_archive/proc/save_archive()
	if(SSdbcore.Connect() && save_archive_sql())
		return
	save_archive_json()

/datum/controller/subsystem/filing_archive/proc/save_archive_sql()
	var/datum/db_query/D = SSdbcore.NewQuery("DELETE FROM erro_filing_archive")
	var/ok = D.Execute()
	qdel(D)
	if(!ok)
		return FALSE
	var/total = 0
	for(var/obj/structure/filingcabinet/cabinet in GLOB.filing_cabinets)
		if(QDELETED(cabinet))
			GLOB.filing_cabinets -= cabinet
			continue
		var/list/items = cabinet.archive_items()
		if(!length(items))
			continue
		var/tag = cabinet.archive_tag()
		var/order = 0
		for(var/list/entry in items)
			if(total >= FILING_ARCHIVE_MAX_TOTAL)
				return TRUE
			var/stamped_json = entry["stamped"] ? json_encode(entry["stamped"]) : null
			var/datum/db_query/Q = SSdbcore.NewQuery("INSERT INTO erro_filing_archive (cabinet_tag, sort_order, kind, item_type, item_name, paper_raw, stamped, stamps_text, language, author_ckey) VALUES (:tag, :ord, :kind, :type, :name, :raw, :stamped, :stext, :lang, :author)", list(
				"tag" = tag,
				"ord" = order,
				"kind" = entry["kind"],
				"type" = entry["type"],
				"name" = entry["name"],
				"raw" = entry["raw"],
				"stamped" = stamped_json,
				"stext" = entry["stamps_text"],
				"lang" = entry["language"],
				"author" = entry["author_ckey"]
			))
			var/iok = Q.Execute()
			qdel(Q)
			if(!iok)
				return FALSE
			order++
			total++
	return TRUE

/datum/controller/subsystem/filing_archive/proc/save_archive_json()
	var/list/data = list("cabinets" = list())
	var/total = 0
	for(var/obj/structure/filingcabinet/cabinet in GLOB.filing_cabinets)
		if(QDELETED(cabinet))
			GLOB.filing_cabinets -= cabinet
			continue
		var/list/items = cabinet.archive_items()
		if(!length(items))
			continue
		data["cabinets"][cabinet.archive_tag()] = items
		total += length(items)
		if(total >= FILING_ARCHIVE_MAX_TOTAL)
			break
	var/f = file("data/filing_cabinets.json")
	fdel(f)
	f << json_encode(data)

/datum/controller/subsystem/filing_archive/proc/load_archive()
	loaded_cabinets = list()
	if(SSdbcore.Connect() && load_archive_sql() && length(loaded_cabinets))
		log_game("Filing Archive: loaded [length(loaded_cabinets)] cabinet records (SQL)")
		return
	load_archive_json()
	log_game("Filing Archive: loaded [length(loaded_cabinets)] cabinet records (JSON)")

/datum/controller/subsystem/filing_archive/proc/load_archive_sql()
	var/datum/db_query/Q = SSdbcore.NewQuery("SELECT cabinet_tag, kind, item_type, item_name, paper_raw, stamped, stamps_text, language, author_ckey FROM erro_filing_archive ORDER BY cabinet_tag, sort_order")
	if(!Q.Execute())
		qdel(Q)
		return FALSE
	while(Q.NextRow())
		var/tag = Q.item[1]
		var/list/entry = list(
			"kind" = Q.item[2],
			"type" = Q.item[3],
			"name" = Q.item[4],
			"raw" = Q.item[5],
			"stamps_text" = Q.item[7],
			"language" = Q.item[8],
			"author_ckey" = Q.item[9]
		)
		var/list/stamps = Q.item[6] ? json_decode(Q.item[6]) : null
		if(islist(stamps))
			entry["stamped"] = stamps
		if(!islist(loaded_cabinets[tag]))
			loaded_cabinets[tag] = list()
		loaded_cabinets[tag] += list(entry)
	qdel(Q)
	return TRUE

/datum/controller/subsystem/filing_archive/proc/load_archive_json()
	if(!fexists("data/filing_cabinets.json"))
		return
	var/legacy = file2text("data/filing_cabinets.json")
	if(!rustg_json_is_valid(legacy))
		return
	var/list/ldata = json_decode(legacy)
	var/list/cabs = ldata ? (ldata["cabinets"] || list()) : list()
	if(islist(cabs))
		loaded_cabinets = cabs

// Cabinets call this after Initialize to regrow their archived contents.
/datum/controller/subsystem/filing_archive/proc/restore_into(obj/structure/filingcabinet/cabinet)
	if(!loaded_cabinets || !loaded_cabinets[cabinet.archive_tag()])
		return FALSE
	var/list/items = loaded_cabinets[cabinet.archive_tag()]
	for(var/list/entry in items)
		cabinet.spawn_archived_item(entry)
	return TRUE

/// Deferred restore: called by cabinet Initialize timers after map load.
/proc/archive_restore_later(obj/structure/filingcabinet/cabinet)
	if(!QDELETED(cabinet))
		SSfiling_archive.restore_into(cabinet)

// ---------------------------------------------------------------------------
// Serialization helpers

/proc/filing_archive_serialize_paper(obj/item/paper/P)
	return list(
		"kind" = "paper",
		"type" = "[P.type]",
		"name" = P.name,
		"raw" = P.info,
		"stamped" = P.stamped ? P.stamped.Copy() : list(),
		"stamps_text" = P.stamps,
		"language" = P.language ? "[P.language]" : null,
		"author_ckey" = P.last_modified_ckey,
	)

/proc/filing_archive_serialize_generic(obj/item/I)
	return list(
		"kind" = "item",
		"type" = "[I.type]",
		"name" = I.name,
	)

// ---------------------------------------------------------------------------
/obj/structure/filingcabinet
	/// Stable archive key derived from area name + tile position; the same
	/// cabinet regrows the same archive as long as the map keeps it put.
	var/archive_tag = ""
	var/persist_stamped = TRUE // secure-area cabinets may opt out

/datum/controller/subsystem/filing_archive/proc/derive_tag(obj/structure/filingcabinet/cabinet)
	var/area/A = get_area(cabinet)
	var/area_name = A ? A.name : "nowhere"
	var/turf/T = get_turf(cabinet)
	return "[area_name]/[T ? "[T.x],[T.y],[T.z]" : "?,?,?"]"

/obj/structure/filingcabinet/proc/archive_tag()
	if(!archive_tag)
		archive_tag = SSfiling_archive.derive_tag(src)
	return archive_tag

/// Papers that qualify for the archive (stamped) + everything filed with them.
/obj/structure/filingcabinet/proc/archive_items()
	var/list/out = list()
	if(!persist_stamped)
		return out
	var/list/stamped_papers = list()
	var/list/riders = list()
	var/list/seen_signatures = list()
	for(var/obj/item/I in contents)
		if(!I.archive_persist)
			continue
		if(istype(I, /obj/item/paper))
			var/obj/item/paper/P = I
			if(length(P.stamped))
				stamped_papers += I
			else
				riders += I // unstamped paper only rides along? No - skip.
		else
			riders += I
	// Unstamped papers are NOT archived (see file header); but generic items
	// (photos/samples/folders) filed together with at least one stamped
	// paper are archived so evidence packets stay together.
	if(!length(stamped_papers))
		return out
	for(var/obj/item/paper/P in stamped_papers)
		if(length(out) >= FILING_ARCHIVE_MAX_PER_CABINET)
			break
		// Deduplicate identical copies so a stale save (or any future dupe
		// path) collapses instead of accumulating on every save.
		var/signature = "[P.name]|[P.info]"
		if(seen_signatures[signature])
			continue
		seen_signatures[signature] = TRUE
		out += list(filing_archive_serialize_paper(P))
	for(var/obj/item/I in riders)
		if(length(out) >= FILING_ARCHIVE_MAX_PER_CABINET)
			break
		if(I.archive_persist && (istype(I, /obj/item/photo) || istype(I, /obj/item/sample) || istype(I, /obj/item/paper_bundle)))
			out += list(filing_archive_serialize_generic(I))
	return out

/// Rebuild one archived item inside this cabinet.
/obj/structure/filingcabinet/proc/spawn_archived_item(list/entry)
	var/kind = entry["kind"]
	var/type_path = text2path(entry["type"] || "")
	if(kind == "paper" && type_path)
		var/obj/item/paper/P = new type_path(src)
		P.name = entry["name"]
		P.set_content_direct(entry["raw"])
		var/list/stamps = entry["stamped"]
		if(istype(stamps, /list) && length(stamps))
			P.stamped = stamps.Copy()
		P.stamps = entry["stamps_text"]
		if(entry["author_ckey"])
			P.last_modified_ckey = entry["author_ckey"]
		if(entry["language"] && global.all_languages[entry["language"]])
			P.language = global.all_languages[entry["language"]]
		return P
	else if(kind == "item" && type_path)
		var/obj/item/I = new type_path(src)
		return I
	return null

#undef FILING_ARCHIVE_MAX_PER_CABINET
#undef FILING_ARCHIVE_MAX_TOTAL
