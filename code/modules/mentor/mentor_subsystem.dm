/proc/mentor_normalize_ckey(value)
	if(!value)
		return ""
	return ckey("[value]")

/proc/mentor_timestamp()
	return time2text(world.realtime, "YYYY-MM-DD hh:mm:ss")

/proc/parse_mentor_rank(value)
	if(isnum(value))
		return clamp(round(value), MENTOR_RANK_TRIAL, MENTOR_RANK_HEAD)
	var/key = ckey("[value]")
	switch(key)
		if("trial", "trialmentor")
			return MENTOR_RANK_TRIAL
		if("mentor")
			return MENTOR_RANK_MENTOR
		if("senior", "seniormentor")
			return MENTOR_RANK_SENIOR
		if("head", "headmentor")
			return MENTOR_RANK_HEAD
	var/num = text2num("[value]")
	if(isnum(num))
		return clamp(round(num), MENTOR_RANK_TRIAL, MENTOR_RANK_HEAD)
	return MENTOR_RANK_NONE

/proc/mentor_rank_label(rank)
	switch(rank)
		if(MENTOR_RANK_TRIAL)
			return "Trial Mentor"
		if(MENTOR_RANK_MENTOR)
			return "Mentor"
		if(MENTOR_RANK_SENIOR)
			return "Senior Mentor"
		if(MENTOR_RANK_HEAD)
			return "Head Mentor"
	return "None"

/proc/mentor_permissions_for_rank(rank)
	switch(rank)
		if(MENTOR_RANK_TRIAL)
			return MENTOR_PERM_MHELP|MENTOR_PERM_MSAY|MENTOR_PERM_PANEL|MENTOR_PERM_VIEW_OWN_NOTES
		if(MENTOR_RANK_MENTOR)
			return MENTOR_PERM_MHELP|MENTOR_PERM_MSAY|MENTOR_PERM_PANEL|MENTOR_PERM_VIEW_OWN_NOTES|MENTOR_PERM_VIEW_ROSTER
		if(MENTOR_RANK_SENIOR)
			return MENTOR_PERM_MHELP|MENTOR_PERM_MSAY|MENTOR_PERM_PANEL|MENTOR_PERM_VIEW_OWN_NOTES|MENTOR_PERM_VIEW_ROSTER|MENTOR_PERM_VIEW_NOTES|MENTOR_PERM_ADD_NOTES|MENTOR_PERM_VIEW_AUDIT|MENTOR_PERM_REVIEW_TRIAL|MENTOR_PERM_EDIT_MEMO
		if(MENTOR_RANK_HEAD)
			return MENTOR_PERM_MHELP|MENTOR_PERM_MSAY|MENTOR_PERM_PANEL|MENTOR_PERM_VIEW_OWN_NOTES|MENTOR_PERM_VIEW_ROSTER|MENTOR_PERM_VIEW_NOTES|MENTOR_PERM_ADD_NOTES|MENTOR_PERM_VIEW_AUDIT|MENTOR_PERM_REVIEW_TRIAL|MENTOR_PERM_MANAGE_ROSTER|MENTOR_PERM_MANAGE_MUTE|MENTOR_PERM_EDIT_MEMO|MENTOR_PERM_FULL_AUDIT
	return 0

/datum/mentor_record
	var/ckey = ""
	var/rank = MENTOR_RANK_TRIAL
	var/active = TRUE
	var/added_by = ""
	var/added_at = 0
	var/promoted_at = 0
	var/trial_started_at = 0
	var/last_active_at = 0
	var/time_online = 0
	var/rounds_active = 0
	var/requests_handled = 0
	var/replies_sent = 0
	var/trial_flagged_ready = FALSE
	var/list/notes = list()

/datum/mentor_record/New(new_ckey, new_rank = MENTOR_RANK_TRIAL)
	ckey = mentor_normalize_ckey(new_ckey)
	rank = parse_mentor_rank(new_rank)
	if(!rank)
		rank = MENTOR_RANK_TRIAL
	added_at = world.realtime
	promoted_at = world.realtime
	trial_started_at = world.realtime

/datum/mentor_record/proc/get_rank_label()
	return mentor_rank_label(rank)

/datum/mentor_record/proc/get_trial_days()
	if(!trial_started_at)
		return 0
	return max(0, (world.realtime - trial_started_at) / (1 DAYS))

/datum/mentor_record/proc/is_trial_eligible()
	if(rank != MENTOR_RANK_TRIAL || !active)
		return FALSE
	return get_trial_days() >= MENTOR_TRIAL_REQUIRED_DAYS && requests_handled >= MENTOR_TRIAL_REQUIRED_INTERACTIONS

/datum/mentor_record/proc/get_trial_status_text()
	if(rank != MENTOR_RANK_TRIAL)
		return "Not in trial"
	var/days = round(get_trial_days(), 0.1)
	var/status = "[days]/[MENTOR_TRIAL_REQUIRED_DAYS] days, [requests_handled]/[MENTOR_TRIAL_REQUIRED_INTERACTIONS] interactions"
	if(trial_flagged_ready)
		status += " (flagged ready)"
	else if(is_trial_eligible())
		status += " (eligible for review)"
	return status

/datum/mentor_record/proc/add_note(actor_ckey, text)
	if(!text)
		return FALSE
	notes += list(list(
		"author" = actor_ckey,
		"text" = text,
		"time" = mentor_timestamp(),
	))
	return TRUE

/datum/mentor_record/proc/save_data()
	return list(
		"rank" = rank,
		"active" = active,
		"added_by" = added_by,
		"added_at" = added_at,
		"promoted_at" = promoted_at,
		"trial_started_at" = trial_started_at,
		"last_active_at" = last_active_at,
		"time_online" = time_online,
		"rounds_active" = rounds_active,
		"requests_handled" = requests_handled,
		"replies_sent" = replies_sent,
		"trial_flagged_ready" = trial_flagged_ready,
		"notes" = notes,
	)

/datum/mentor_record/proc/load_from(list/raw)
	if(!islist(raw))
		return
	rank = parse_mentor_rank(raw["rank"])
	if(!rank)
		rank = MENTOR_RANK_TRIAL
	active = raw["active"] ? TRUE : FALSE
	added_by = raw["added_by"] || ""
	added_at = isnum(raw["added_at"]) ? raw["added_at"] : 0
	promoted_at = isnum(raw["promoted_at"]) ? raw["promoted_at"] : 0
	trial_started_at = isnum(raw["trial_started_at"]) ? raw["trial_started_at"] : 0
	last_active_at = isnum(raw["last_active_at"]) ? raw["last_active_at"] : 0
	time_online = isnum(raw["time_online"]) ? raw["time_online"] : 0
	rounds_active = isnum(raw["rounds_active"]) ? raw["rounds_active"] : 0
	requests_handled = isnum(raw["requests_handled"]) ? raw["requests_handled"] : 0
	replies_sent = isnum(raw["replies_sent"]) ? raw["replies_sent"] : 0
	trial_flagged_ready = raw["trial_flagged_ready"] ? TRUE : FALSE
	var/list/raw_notes = raw["notes"]
	notes = list()
	if(islist(raw_notes))
		for(var/list/note in raw_notes)
			if(!islist(note))
				continue
			notes += list(list(
				"author" = note["author"] || "",
				"text" = note["text"] || "",
				"time" = note["time"] || "",
			))

/datum/mentor_record/proc/get_ui_data(include_notes = FALSE)
	var/list/out = list(
		"ckey" = ckey,
		"rank" = rank,
		"rank_label" = get_rank_label(),
		"active" = active,
		"added_by" = added_by,
		"added_at" = added_at ? time2text(added_at, "YYYY-MM-DD hh:mm") : "Unknown",
		"promoted_at" = promoted_at ? time2text(promoted_at, "YYYY-MM-DD hh:mm") : "Never",
		"trial_started_at" = trial_started_at ? time2text(trial_started_at, "YYYY-MM-DD hh:mm") : "Unknown",
		"trial_days" = round(get_trial_days(), 0.1),
		"trial_eligible" = is_trial_eligible(),
		"trial_flagged_ready" = trial_flagged_ready,
		"trial_status" = get_trial_status_text(),
		"last_active_at" = last_active_at ? time2text(last_active_at, "YYYY-MM-DD hh:mm") : "Never",
		"time_online_hours" = round(time_online / (1 HOURS), 0.1),
		"rounds_active" = rounds_active,
		"requests_handled" = requests_handled,
		"replies_sent" = replies_sent,
		"notes" = include_notes ? notes : list(),
	)
	return out

/datum/mentor_request
	var/id
	var/owner_ckey = ""
	var/owner_name = ""
	var/status = "open"
	var/claimed_by = null
	var/opened_at = 0
	var/last_activity = 0
	var/list/messages = list()
	var/list/responders = list()

/datum/mentor_request/New(new_id, new_owner_ckey, new_owner_name, message)
	id = new_id
	owner_ckey = mentor_normalize_ckey(new_owner_ckey)
	owner_name = new_owner_name || owner_ckey
	opened_at = world.realtime
	last_activity = world.realtime
	add_message(owner_ckey, message, FALSE)

/datum/mentor_request/proc/add_message(sender_ckey, text, from_mentor = FALSE)
	if(!text)
		return
	last_activity = world.realtime
	messages += list(list(
		"from" = mentor_normalize_ckey(sender_ckey),
		"text" = text,
		"time" = mentor_timestamp(),
		"mentor" = from_mentor ? TRUE : FALSE,
	))

/datum/mentor_request/proc/get_ui_data()
	var/list/out_messages = list()
	for(var/list/message in messages)
		if(!islist(message))
			continue
		out_messages += list(list(
			"from" = message["from"] || "Unknown",
			"text" = message["text"] || "",
			"time" = message["time"] || "",
			"mentor" = message["mentor"] ? TRUE : FALSE,
		))
	return list(
		"id" = id,
		"owner_ckey" = owner_ckey,
		"owner_name" = owner_name,
		"status" = status,
		"claimed_by" = claimed_by,
		"opened_at" = opened_at ? time2text(opened_at, "YYYY-MM-DD hh:mm") : "Unknown",
		"last_activity" = last_activity ? time2text(last_activity, "YYYY-MM-DD hh:mm") : "Unknown",
		"messages" = out_messages,
	)


#define MENTOR_ROSTER_FILE "data/mentor_roster.json"
#define MENTOR_AUDIT_FILE "data/mentor_audit.json"
#define MENTOR_MAX_AUDIT_ENTRIES 500

SUBSYSTEM_DEF(mentor)
	name = "Mentor Program"
	wait = 60 SECONDS
	flags = SS_BACKGROUND

	var/list/datum/mentor_record/mentor_records = list()
	var/list/datum/mentor_request/active_requests = list()
	var/list/datum/mentor_request/closed_requests = list()
	var/list/mentor_audit = list()
	var/next_request_id = 1
	var/last_autosave = 0
	var/autosave_interval = 5 MINUTES
	var/dirty = FALSE

/datum/controller/subsystem/mentor/Initialize()
	load_roster()
	load_audit()
	if(SSticker)
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(on_roundstart)))
	log_game("Mentor Program: initialized with [length(mentor_records)] roster entries.")
	return ..()

/datum/controller/subsystem/mentor/Shutdown()
	if(dirty)
		save_all()
	return ..()

/datum/controller/subsystem/mentor/proc/on_roundstart()
	active_requests.Cut()
	closed_requests.Cut()
	next_request_id = 1
	for(var/record_key in mentor_records)
		var/datum/mentor_record/R = mentor_records[record_key]
		if(!R || !R.active)
			continue
		if(GLOB.ckey_directory[record_key])
			R.rounds_active++
			dirty = TRUE

/datum/controller/subsystem/mentor/fire()
	for(var/record_key in mentor_records)
		var/datum/mentor_record/R = mentor_records[record_key]
		if(!R || !R.active)
			continue
		var/client/C = GLOB.ckey_directory[record_key]
		if(C && C.mob)
			R.time_online += wait
			R.last_active_at = world.realtime
			dirty = TRUE
	if(dirty && world.time >= last_autosave + autosave_interval)
		save_all()

/datum/controller/subsystem/mentor/proc/save_all()
	last_autosave = world.time
	save_roster()
	save_audit()
	dirty = FALSE

/datum/controller/subsystem/mentor/proc/save_roster()
	var/list/records_out = list()
	for(var/record_key in mentor_records)
		var/datum/mentor_record/R = mentor_records[record_key]
		if(R)
			records_out[record_key] = R.save_data()
	var/list/out = list("version" = 1, "records" = records_out)
	var/f = file(MENTOR_ROSTER_FILE)
	fdel(f)
	f << json_encode(out)

/datum/controller/subsystem/mentor/proc/save_audit()
	var/list/out = list("version" = 1, "entries" = mentor_audit)
	var/f = file(MENTOR_AUDIT_FILE)
	fdel(f)
	f << json_encode(out)

/datum/controller/subsystem/mentor/proc/load_roster()
	mentor_records = list()
	if(!fexists(MENTOR_ROSTER_FILE))
		return
	var/json_data = file2text(MENTOR_ROSTER_FILE)
	if(!json_data || !rustg_json_is_valid(json_data))
		log_game("Mentor Program: invalid or missing roster JSON; starting empty.")
		return
	var/list/data = json_decode(json_data)
	if(!islist(data))
		return
	var/list/records = islist(data["records"]) ? data["records"] : data
	for(var/raw_key in records)
		var/list/raw = records[raw_key]
		if(!islist(raw))
			continue
		var/normalized = mentor_normalize_ckey(raw_key)
		if(!normalized)
			continue
		var/datum/mentor_record/R = new(normalized)
		R.load_from(raw)
		mentor_records[normalized] = R

/datum/controller/subsystem/mentor/proc/load_audit()
	mentor_audit = list()
	if(!fexists(MENTOR_AUDIT_FILE))
		return
	var/json_data = file2text(MENTOR_AUDIT_FILE)
	if(!json_data || !rustg_json_is_valid(json_data))
		return
	var/list/data = json_decode(json_data)
	if(!islist(data))
		return
	var/list/entries = islist(data["entries"]) ? data["entries"] : data
	if(islist(entries))
		mentor_audit = entries

/proc/get_mentor_client(target)
	if(!target)
		return null
	if(istype(target, /client))
		return target
	if(ismob(target))
		var/mob/M = target
		return M.client
	if(istext(target))
		return GLOB.ckey_directory[mentor_normalize_ckey(target)]
	return null

/proc/get_mentor_rank(target)
	var/client/C = get_mentor_client(target)
	if(!C)
		return MENTOR_RANK_NONE
	if(SSmentor)
		var/datum/mentor_record/R = SSmentor.mentor_records[mentor_normalize_ckey(C.ckey)]
		if(R && R.active)
			return R.rank
	if(C.holder && (C.holder.rights & R_MENTOR))
		var/inferred = parse_mentor_rank(C.holder.rank)
		if(inferred > MENTOR_RANK_NONE)
			return inferred
		return MENTOR_RANK_MENTOR
	return MENTOR_RANK_NONE

/proc/get_mentor_permissions(target)
	var/client/C = get_mentor_client(target)
	if(!C)
		return 0
	if(check_rights(R_ADMIN, FALSE, C))
		return mentor_permissions_for_rank(MENTOR_RANK_HEAD)
	var/rank = get_mentor_rank(C)
	if(rank <= MENTOR_RANK_NONE)
		return 0
	return mentor_permissions_for_rank(rank)

/proc/has_mentor_perm(target, perm)
	var/client/C = get_mentor_client(target)
	if(!C)
		return FALSE
	if(check_rights(R_ADMIN, FALSE, C))
		return TRUE
	var/rank = get_mentor_rank(C)
	if(rank <= MENTOR_RANK_NONE)
		return FALSE
	return (mentor_permissions_for_rank(rank) & perm) != 0

/datum/controller/subsystem/mentor/proc/get_online_mentors()
	var/list/out = list()
	for(var/client/C in GLOB.clients)
		if(C && is_mentor(C))
			out |= C
	return out

/datum/controller/subsystem/mentor/proc/get_msay_recipients()
	var/list/out = list()
	for(var/client/C in GLOB.admins)
		if(C)
			out |= C
	for(var/client/C in GLOB.clients)
		if(C && is_mentor(C))
			out |= C
	return out

/datum/controller/subsystem/mentor/proc/get_record(target_ckey, create = FALSE)
	var/normalized = mentor_normalize_ckey(target_ckey)
	if(!normalized)
		return null
	var/datum/mentor_record/R = mentor_records[normalized]
	if(!R && create)
		R = new(normalized)
		mentor_records[normalized] = R
	return R

/datum/controller/subsystem/mentor/proc/get_active_record(target_ckey)
	var/datum/mentor_record/R = get_record(target_ckey)
	if(R && R.active)
		return R
	return null

/datum/controller/subsystem/mentor/proc/notify_mentor_target(target_ckey, message)
	var/client/C = GLOB.ckey_directory[mentor_normalize_ckey(target_ckey)]
	if(C && C.mob)
		to_chat(C.mob, SPAN_NOTICE(message))

/datum/controller/subsystem/mentor/proc/audit(actor_ckey, action, target_ckey, details = "")
	var/list/entry = list(
		"time" = mentor_timestamp(),
		"actor" = actor_ckey || "system",
		"action" = action || "unknown",
		"target" = target_ckey || "",
		"details" = details || "",
	)
	mentor_audit += list(entry)
	if(length(mentor_audit) > MENTOR_MAX_AUDIT_ENTRIES)
		mentor_audit.Cut(1, length(mentor_audit) - MENTOR_MAX_AUDIT_ENTRIES + 1)
	log_mentor("MENTOR AUDIT: [entry["actor"]] [entry["action"]] [entry["target"]] [entry["details"]]")
	dirty = TRUE

/datum/controller/subsystem/mentor/proc/sync_client_verbs(client/C)
	if(!C)
		return
	var/should_have = is_mentor(C)
	var/list/base_verbs = list(
		/client/proc/cmd_mentor_say,
		/client/proc/mentor_memo,
		/client/proc/mentor_panel,
	)
	if(should_have)
		for(var/v in base_verbs)
			if(!(v in C.verbs))
				add_verb(C, v)
	else if(!C.holder)
		for(var/v in base_verbs)
			if(v in C.verbs)
				remove_verb(C, v)

/datum/controller/subsystem/mentor/proc/on_client_login(client/C)
	if(!C)
		return
	var/datum/mentor_record/R = get_active_record(C.ckey)
	if(R)
		R.last_active_at = world.realtime
		dirty = TRUE
	sync_client_verbs(C)
	if(C.mob)
		C.init_verbs()

/datum/controller/subsystem/mentor/proc/on_client_logout(client/C)
	if(!C)
		return
	var/datum/mentor_record/R = get_active_record(C.ckey)
	if(R)
		R.last_active_at = world.realtime
		dirty = TRUE

/datum/controller/subsystem/mentor/proc/add_mentor(target_ckey, new_rank, actor_ckey)
	var/normalized = mentor_normalize_ckey(target_ckey)
	if(!normalized)
		return null
	var/rank = parse_mentor_rank(new_rank)
	if(!rank)
		return null
	var/datum/mentor_record/R = get_record(normalized)
	if(R && R.active)
		return null
	if(!R)
		R = get_record(normalized, TRUE)
	R.active = TRUE
	R.rank = rank
	R.added_by = actor_ckey || ""
	R.added_at = world.realtime
	R.promoted_at = world.realtime
	R.trial_started_at = world.realtime
	R.trial_flagged_ready = FALSE
	audit(actor_ckey, "added mentor", normalized, "[mentor_rank_label(rank)]")
	notify_mentor_target(normalized, "You have been added to the mentor roster as [mentor_rank_label(rank)].")
	var/client/C = GLOB.ckey_directory[normalized]
	if(C)
		sync_client_verbs(C)
		if(C.mob)
			C.init_verbs()
	save_all()
	return R

/datum/controller/subsystem/mentor/proc/count_active_heads(exclude_ckey = null)
	var/count = 0
	for(var/record_key in mentor_records)
		var/datum/mentor_record/R = mentor_records[record_key]
		if(!R || !R.active || R.rank != MENTOR_RANK_HEAD)
			continue
		if(exclude_ckey && record_key == exclude_ckey)
			continue
		count++
	return count

/datum/controller/subsystem/mentor/proc/set_mentor_rank(target_ckey, new_rank, actor_ckey)
	var/normalized = mentor_normalize_ckey(target_ckey)
	var/rank = parse_mentor_rank(new_rank)
	if(!normalized || !rank)
		return FALSE
	var/datum/mentor_record/R = get_active_record(normalized)
	if(!R)
		return FALSE
	if(R.rank == MENTOR_RANK_HEAD && rank != MENTOR_RANK_HEAD && count_active_heads(normalized) <= 0)
		return FALSE
	var/old_rank = R.rank
	R.rank = rank
	if(rank == MENTOR_RANK_TRIAL)
		R.trial_started_at = world.realtime
		R.trial_flagged_ready = FALSE
	else
		R.promoted_at = world.realtime
		if(old_rank == MENTOR_RANK_TRIAL)
			R.trial_flagged_ready = FALSE
	audit(actor_ckey, "changed mentor rank", normalized, "[mentor_rank_label(old_rank)] -> [mentor_rank_label(rank)]")
	notify_mentor_target(normalized, "Your mentor rank is now [mentor_rank_label(rank)].")
	var/client/C = GLOB.ckey_directory[normalized]
	if(C)
		sync_client_verbs(C)
		if(C.mob)
			C.init_verbs()
	save_all()
	return TRUE

/datum/controller/subsystem/mentor/proc/remove_mentor(target_ckey, actor_ckey)
	var/normalized = mentor_normalize_ckey(target_ckey)
	if(!normalized)
		return FALSE
	var/datum/mentor_record/R = get_active_record(normalized)
	if(!R)
		return FALSE
	if(R.rank == MENTOR_RANK_HEAD && count_active_heads(normalized) <= 0)
		return FALSE
	R.active = FALSE
	audit(actor_ckey, "removed mentor", normalized, mentor_rank_label(R.rank))
	notify_mentor_target(normalized, "You have been removed from the mentor roster.")
	var/client/C = GLOB.ckey_directory[normalized]
	if(C)
		sync_client_verbs(C)
		if(C.mob)
			C.init_verbs()
	save_all()
	return TRUE

/datum/controller/subsystem/mentor/proc/toggle_trial_flag(target_ckey, actor_ckey)
	var/normalized = mentor_normalize_ckey(target_ckey)
	var/datum/mentor_record/R = get_active_record(normalized)
	if(!R || R.rank != MENTOR_RANK_TRIAL)
		return FALSE
	R.trial_flagged_ready = !R.trial_flagged_ready
	audit(actor_ckey, "trial review flag", normalized, R.trial_flagged_ready ? "flagged ready" : "cleared ready")
	save_all()
	return TRUE

/datum/controller/subsystem/mentor/proc/add_mentor_note(target_ckey, actor_ckey, text)
	var/normalized = mentor_normalize_ckey(target_ckey)
	if(!normalized || !text)
		return FALSE
	var/datum/mentor_record/R = get_record(normalized)
	if(!R)
		return FALSE
	if(!R.add_note(actor_ckey, text))
		return FALSE
	audit(actor_ckey, "added mentor note", normalized, text)
	save_all()
	return TRUE

/datum/controller/subsystem/mentor/proc/toggle_member_mute(target_ckey, actor_ckey)
	var/normalized = mentor_normalize_ckey(target_ckey)
	var/client/C = GLOB.ckey_directory[normalized]
	if(!C || !C.prefs)
		return null
	var/muted
	if(C.prefs.muted & MUTE_MENTOR)
		C.prefs.muted &= ~MUTE_MENTOR
		muted = FALSE
	else
		C.prefs.muted |= MUTE_MENTOR
		muted = TRUE
	audit(actor_ckey, muted ? "muted mentorhelp" : "unmuted mentorhelp", normalized, "")
	notify_mentor_target(normalized, muted ? "You have been muted from mentorhelp and mentor PM." : "You have been unmuted from mentorhelp and mentor PM.")
	save_all()
	return muted

/datum/controller/subsystem/mentor/proc/get_request_by_id(id)
	if(isnull(id))
		return null
	for(var/datum/mentor_request/R in active_requests)
		if(R.id == id)
			return R
	return null

/datum/controller/subsystem/mentor/proc/get_open_request(owner_ckey)
	var/normalized = mentor_normalize_ckey(owner_ckey)
	if(!normalized)
		return null
	for(var/datum/mentor_request/R in active_requests)
		if(R.owner_ckey == normalized && R.status != "closed")
			return R
	return null

/datum/controller/subsystem/mentor/proc/submit_request(owner_ckey, owner_name, message)
	var/normalized = mentor_normalize_ckey(owner_ckey)
	if(!normalized || !message)
		return null
	var/datum/mentor_request/existing = get_open_request(normalized)
	if(existing)
		existing.add_message(normalized, message, FALSE)
		return existing
	var/datum/mentor_request/R = new(next_request_id++, normalized, owner_name, message)
	active_requests += R
	return R

/datum/controller/subsystem/mentor/proc/get_requests_for_owner(owner_ckey)
	var/normalized = mentor_normalize_ckey(owner_ckey)
	var/list/out = list()
	if(!normalized)
		return out
	for(var/i = length(active_requests), i >= 1, i--)
		var/datum/mentor_request/R = active_requests[i]
		if(R && R.owner_ckey == normalized)
			out += R
	for(var/i = length(closed_requests), i >= 1, i--)
		var/datum/mentor_request/R = closed_requests[i]
		if(R && R.owner_ckey == normalized)
			out += R
	return out

/datum/controller/subsystem/mentor/proc/claim_request(id, mentor_ckey)
	var/datum/mentor_request/R = get_request_by_id(id)
	if(!R || R.status == "closed")
		return FALSE
	if(R.claimed_by && R.claimed_by != mentor_ckey)
		return FALSE
	R.claimed_by = mentor_ckey
	if(R.status == "open")
		R.status = "claimed"
	R.last_activity = world.realtime
	return TRUE

/datum/controller/subsystem/mentor/proc/close_request(id, closer_ckey)
	var/datum/mentor_request/R = get_request_by_id(id)
	if(!R || R.status == "closed")
		return FALSE
	R.status = "closed"
	R.last_activity = world.realtime
	active_requests -= R
	closed_requests += R
	if(length(closed_requests) > 100)
		closed_requests.Cut(1, length(closed_requests) - 99)
	audit(closer_ckey, "closed mentor request", R.owner_ckey, "#[R.id]")
	update_mentor_ui()
	return TRUE

/datum/controller/subsystem/mentor/proc/record_reply(mentor_ckey, target_ckey, message)
	var/datum/mentor_record/M = get_active_record(mentor_ckey)
	var/datum/mentor_request/R = get_open_request(target_ckey)
	if(M)
		M.replies_sent++
		dirty = TRUE
	if(R && message)
		var/normalized_mentor = mentor_normalize_ckey(mentor_ckey)
		var/new_responder = !R.responders[normalized_mentor]
		R.responders[normalized_mentor] = TRUE
		if(M && new_responder)
			M.requests_handled++
		if(!R.claimed_by)
			R.claimed_by = normalized_mentor
		if(R.status == "open")
			R.status = "claimed"
		R.add_message(normalized_mentor, message, TRUE)
	return R

/datum/controller/subsystem/mentor/proc/get_memo_entries()
	var/list/out = list()
	if(!config.enable_memos)
		return out
	var/savefile/F = new(MENTOR_MEMO_FILE)
	if(!F || !F.dir)
		return out
	for(var/memo_ckey in F.dir)
		out += list(list(
			"ckey" = memo_ckey,
			"text" = strip_html_properly("[F[memo_ckey]]"),
		))
	return out

/datum/controller/subsystem/mentor/proc/write_memo(client/C, memo)
	if(!C || !memo)
		return FALSE
	memo = sanitize(memo, extra = 0)
	if(!memo)
		var/savefile/F = new(MENTOR_MEMO_FILE)
		if(F)
			F.dir.Remove(C.ckey)
		return TRUE
	if(findtext(memo, "<script", 1, 0))
		return FALSE
	var/savefile/F = new(MENTOR_MEMO_FILE)
	if(!F)
		return FALSE
	to_save(F[C.ckey], "[C.key] on [time2text(world.realtime, "(DDD) DD MMM hh:mm")]<br>[memo]")
	message_staff("[key_name(C)] set a mentor memo:<br>[memo]")
	return TRUE

/datum/controller/subsystem/mentor/proc/delete_memo(memo_ckey)
	var/savefile/F = new(MENTOR_MEMO_FILE)
	if(!F)
		return FALSE
	var/normalized = mentor_normalize_ckey(memo_ckey)
	if(!normalized)
		return FALSE
	F.dir.Remove(normalized)
	return TRUE

/datum/controller/subsystem/mentor/proc/update_mentor_ui()
	if(SStgui)
		SStgui.update_uis(src)


GLOBAL_DATUM_INIT(mentor_tgui_state, /datum/tgui_state/mentor_state, new)

/datum/tgui_state/mentor_state/can_use_tgui_topic(src_object, mob/user)
	if(user.client && (is_mentor(user.client) || check_rights(R_ADMIN, FALSE, user.client)))
		return UI_INTERACTIVE
	return UI_CLOSE

/datum/controller/subsystem/mentor/tgui_state(mob/user)
	return GLOB.mentor_tgui_state

/datum/controller/subsystem/mentor/tgui_interact(mob/user, datum/tgui/ui)
	if(!user || !user.client)
		return
	if(!is_mentor(user.client) && !check_rights(R_ADMIN, FALSE, user.client))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MentorPanel", "Mentor Program")
		ui.open()

/datum/controller/subsystem/mentor/tgui_data(mob/user)
	var/list/data = list()
	var/client/C = user ? user.client : null
	if(!C)
		return data
	var/rank = get_mentor_rank(C)
	var/list/own = null
	var/datum/mentor_record/own_record = get_record(C.ckey)
	if(own_record)
		own = own_record.get_ui_data(TRUE)
		own["online"] = TRUE
	data["myCkey"] = C.ckey
	data["rank"] = rank
	data["rankLabel"] = rank > MENTOR_RANK_NONE ? mentor_rank_label(rank) : (check_rights(R_ADMIN, FALSE, C) ? "Admin Override" : "None")
	data["isMentor"] = is_mentor(C)
	data["isAdmin"] = check_rights(R_ADMIN, FALSE, C)
	data["own"] = own
	data["trialDaysRequired"] = MENTOR_TRIAL_REQUIRED_DAYS
	data["trialInteractionsRequired"] = MENTOR_TRIAL_REQUIRED_INTERACTIONS
	data["canViewRoster"] = has_mentor_perm(C, MENTOR_PERM_VIEW_ROSTER)
	data["canViewNotes"] = has_mentor_perm(C, MENTOR_PERM_VIEW_NOTES)
	data["canAddNotes"] = has_mentor_perm(C, MENTOR_PERM_ADD_NOTES)
	data["canViewAudit"] = has_mentor_perm(C, MENTOR_PERM_VIEW_AUDIT)
	data["canFullAudit"] = has_mentor_perm(C, MENTOR_PERM_FULL_AUDIT)
	data["canReviewTrial"] = has_mentor_perm(C, MENTOR_PERM_REVIEW_TRIAL)
	data["canManageRoster"] = has_mentor_perm(C, MENTOR_PERM_MANAGE_ROSTER)
	data["canManageMute"] = has_mentor_perm(C, MENTOR_PERM_MANAGE_MUTE)
	data["canEditMemo"] = has_mentor_perm(C, MENTOR_PERM_EDIT_MEMO)
	var/list/online = list()
	for(var/client/M in get_online_mentors())
		if(!M)
			continue
		online += list(list(
			"ckey" = M.ckey,
			"rankLabel" = mentor_rank_label(get_mentor_rank(M)),
			"name" = M.mob ? M.mob.real_name || M.mob.name : M.key,
		))
	data["onlineMentors"] = online
	var/list/requests = list()
	for(var/datum/mentor_request/R in active_requests)
		if(R)
			requests += list(R.get_ui_data())
	data["requests"] = requests
	var/list/roster = list()
	if(data["canViewRoster"])
		for(var/record_key in mentor_records)
			var/datum/mentor_record/R = mentor_records[record_key]
			if(!R || !R.active)
				continue
			var/include_notes = data["canViewNotes"] || (record_key == C.ckey)
			var/list/entry = R.get_ui_data(include_notes)
			entry["online"] = GLOB.ckey_directory[record_key] ? TRUE : FALSE
			roster += list(entry)
	data["roster"] = roster
	var/list/audit = list()
	if(data["canViewAudit"])
		var/limit = data["canFullAudit"] ? length(mentor_audit) : min(length(mentor_audit), 100)
		for(var/i = length(mentor_audit); i > max(0, length(mentor_audit) - limit); i--)
			var/list/entry = mentor_audit[i]
			if(islist(entry))
				audit += list(entry)
	data["audit"] = audit
	data["memos"] = get_memo_entries()
	return data

/datum/controller/subsystem/mentor/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/client/C = usr ? usr.client : null
	if(!C)
		return TRUE
	if(!is_mentor(C) && !check_rights(R_ADMIN, FALSE, C))
		return TRUE
	switch(action)
		if("refresh")
			update_mentor_ui()
			return TRUE
		if("claim_request")
			var/request_id = round(get_num_param(params, "id", 0))
			if(claim_request(request_id, C.ckey))
				log_mentor("Mentor request #[request_id] claimed by [C.ckey].")
				update_mentor_ui()
			return TRUE
		if("reply_request")
			var/request_id = round(get_num_param(params, "id", 0))
			var/datum/mentor_request/R = get_request_by_id(request_id)
			if(!R || R.status == "closed")
				return TRUE
			var/client/target = GLOB.ckey_directory[R.owner_ckey]
			if(!target || !target.mob)
				to_chat(usr, SPAN_WARNING("[R.owner_name] is no longer connected."))
				return TRUE
			var/text = tgui_input_text(usr, "Reply to [R.owner_name]:", "Mentor Reply", "", MAX_MESSAGE_LEN)
			if(!text)
				return TRUE
			claim_request(request_id, C.ckey)
			C.mentorpm(target, text)
			update_mentor_ui()
			return TRUE
		if("close_request")
			var/request_id = round(get_num_param(params, "id", 0))
			if(close_request(request_id, C.ckey))
				log_mentor("Mentor request #[request_id] closed by [C.ckey].")
			return TRUE
		if("add_mentor")
			if(!has_mentor_perm(C, MENTOR_PERM_MANAGE_ROSTER))
				return TRUE
			var/target_ckey = params["ckey"]
			var/rank = params["rank"]
			var/datum/mentor_record/R = add_mentor(target_ckey, rank, C.ckey)
			if(R)
				to_chat(usr, SPAN_NOTICE("Added [R.ckey] as [R.get_rank_label()]."))
			else
				to_chat(usr, SPAN_WARNING("Unable to add that mentor (invalid ckey, invalid rank, or already active)."))
			update_mentor_ui()
			return TRUE
		if("set_rank")
			if(!has_mentor_perm(C, MENTOR_PERM_MANAGE_ROSTER))
				return TRUE
			var/target_ckey = params["ckey"]
			var/rank = params["rank"]
			if(set_mentor_rank(target_ckey, rank, C.ckey))
				to_chat(usr, SPAN_NOTICE("Updated [target_ckey] to [mentor_rank_label(parse_mentor_rank(rank))]."))
			else
				to_chat(usr, SPAN_WARNING("Unable to change that rank (missing record or last Head Mentor protection)."))
			update_mentor_ui()
			return TRUE
		if("remove_mentor")
			if(!has_mentor_perm(C, MENTOR_PERM_MANAGE_ROSTER))
				return TRUE
			var/target_ckey = params["ckey"]
			if(tgui_alert(usr, "Remove [target_ckey] from the mentor roster?", "Mentor Roster", list("Remove", "Cancel")) != "Remove")
				return TRUE
			if(remove_mentor(target_ckey, C.ckey))
				to_chat(usr, SPAN_NOTICE("Removed [target_ckey] from the mentor roster."))
			else
				to_chat(usr, SPAN_WARNING("Unable to remove that mentor (missing record or last Head Mentor protection)."))
			update_mentor_ui()
			return TRUE
		if("add_note")
			if(!has_mentor_perm(C, MENTOR_PERM_ADD_NOTES))
				return TRUE
			var/target_ckey = params["ckey"]
			var/text = tgui_input_text(usr, "Mentor note for [target_ckey]:", "Mentor Note", "", 500)
			if(!text)
				return TRUE
			if(add_mentor_note(target_ckey, C.ckey, text))
				to_chat(usr, SPAN_NOTICE("Note added for [target_ckey]."))
			update_mentor_ui()
			return TRUE
		if("toggle_trial_flag")
			if(!has_mentor_perm(C, MENTOR_PERM_REVIEW_TRIAL))
				return TRUE
			var/target_ckey = params["ckey"]
			if(toggle_trial_flag(target_ckey, C.ckey))
				to_chat(usr, SPAN_NOTICE("Trial review flag toggled for [target_ckey]."))
			update_mentor_ui()
			return TRUE
		if("toggle_mute")
			if(!has_mentor_perm(C, MENTOR_PERM_MANAGE_MUTE))
				return TRUE
			var/target_ckey = params["ckey"]
			var/muted = toggle_member_mute(target_ckey, C.ckey)
			if(isnull(muted))
				to_chat(usr, SPAN_WARNING("Target must be online to toggle mentorhelp mute."))
			else
				to_chat(usr, SPAN_NOTICE("[target_ckey] is now [muted ? "muted" : "unmuted"] from mentorhelp."))
			update_mentor_ui()
			return TRUE
		if("write_memo")
			if(!has_mentor_perm(C, MENTOR_PERM_EDIT_MEMO))
				return TRUE
			var/text = tgui_input_text(usr, "Write mentor memo (blank deletes yours):", "Mentor Memo", "", 1000)
			if(isnull(text))
				return TRUE
			if(write_memo(C, text))
				to_chat(usr, SPAN_NOTICE("Mentor memo updated."))
			update_mentor_ui()
			return TRUE
		if("delete_memo")
			if(!has_mentor_perm(C, MENTOR_PERM_EDIT_MEMO))
				return TRUE
			var/memo_ckey = params["ckey"]
			if(delete_memo(memo_ckey))
				audit(C.ckey, "deleted mentor memo", memo_ckey, "")
				to_chat(usr, SPAN_NOTICE("Removed memo created by [memo_ckey]."))
				save_all()
			update_mentor_ui()
			return TRUE
	return FALSE

/datum/controller/subsystem/mentor/proc/get_num_param(list/params, key, default_value = 0)
	var/value = params[key]
	if(isnull(value))
		return default_value
	if(isnum(value))
		return value
	var/parsed = text2num("[value]")
	return isnull(parsed) ? default_value : parsed

/client/proc/mentor_panel()
	set name = "Mentor Panel"
	set category = "Staff Help"
	set desc = "Open the mentor program roster and help panel."
	if(!check_rights(R_ADMIN, FALSE, src) && !is_mentor(src))
		return
	if(!SSmentor)
		to_chat(src, SPAN_WARNING("Mentor subsystem is unavailable."))
		return
	SSmentor.tgui_interact(mob)

GLOBAL_DATUM_INIT(mentor_help_tgui_state, /datum/tgui_state/mentor_help_state, new)

/datum/tgui_state/mentor_help_state/can_use_tgui_topic(src_object, mob/user)
	if(user.client)
		return UI_INTERACTIVE
	return UI_CLOSE

/client/var/datum/mentor_help_panel/mentor_help_panel

/datum/mentor_help_panel/tgui_state(mob/user)
	return GLOB.mentor_help_tgui_state

/datum/mentor_help_panel/tgui_interact(mob/user, datum/tgui/ui)
	if(!user || !user.client)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MentorHelp", "Mentor Help")
		ui.open()

/datum/mentor_help_panel/tgui_data(mob/user)
	var/list/data = list()
	var/client/C = user ? user.client : null
	if(!C)
		return data
	data["muted"] = (C.prefs && (C.prefs.muted & MUTE_MENTOR)) ? TRUE : FALSE
	var/list/requests = list()
	if(SSmentor)
		for(var/datum/mentor_request/R in SSmentor.get_requests_for_owner(C.ckey))
			if(R)
				requests += list(R.get_ui_data())
	data["requests"] = requests
	return data

/datum/mentor_help_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/client/C = usr ? usr.client : null
	if(!C)
		return TRUE
	switch(action)
		if("refresh")
			SStgui.update_uis(src)
			return TRUE
		if("send_message")
			if(C.prefs && (C.prefs.muted & MUTE_MENTOR))
				to_chat(usr, SPAN_WARNING("You are unable to mentorhelp (muted)."))
				return TRUE
			var/text = tgui_input_text(usr, "Message to mentors:", "Mentor Help", "", MAX_MESSAGE_LEN)
			if(!text)
				return TRUE
			C.mentorhelp(text)
			SStgui.update_uis(src)
			return TRUE
		if("reply_request")
			if(C.prefs && (C.prefs.muted & MUTE_MENTOR))
				to_chat(usr, SPAN_WARNING("You are unable to mentorhelp (muted)."))
				return TRUE
			var/request_id = text2num("[params["id"]]")
			if(isnull(request_id))
				return TRUE
			var/datum/mentor_request/R = null
			if(SSmentor)
				for(var/datum/mentor_request/candidate in SSmentor.active_requests)
					if(candidate && candidate.id == request_id && candidate.owner_ckey == mentor_normalize_ckey(C.ckey))
						R = candidate
						break
			if(!R || R.status == "closed")
				return TRUE
			var/text = tgui_input_text(usr, "Reply to mentors on request #[R.id]:", "Mentor Help", "", MAX_MESSAGE_LEN)
			if(!text)
				return TRUE
			C.mentorhelp(text)
			SStgui.update_uis(src)
			return TRUE
	return FALSE

/client/verb/mentor_help_inbox()
	set name = "Mentor Help Inbox"
	set category = "Staff Help"
	set desc = "View your mentor help requests and responses."
	if(!mob)
		return
	if(!mentor_help_panel || QDELETED(mentor_help_panel))
		mentor_help_panel = new()
	mentor_help_panel.tgui_interact(mob)
