

SUBSYSTEM_DEF(scp_persistence)
	name = "SCP Persistence"
	wait = 300
	flags = SS_BACKGROUND
	var/datum/scp_persistence_manager/manager
	var/list/cached_scp_atoms = list()
	var/cache_dirty = TRUE

/datum/controller/subsystem/scp_persistence/Initialize()
	manager = new
	manager.load_scp_data()
	if(manager)
		manager.reset_round_state()
	log_game("SCP Persistence Subsystem: Initialized")
	return ..()

/datum/controller/subsystem/scp_persistence/fire()
	if(!manager)
		return
	if(cache_dirty)
		rebuild_scp_cache()
	manager.process_round(cached_scp_atoms)

/datum/controller/subsystem/scp_persistence/proc/rebuild_scp_cache()
	cached_scp_atoms = list()
	for(var/atom/A in GLOB.SCP_list)
		if(A.SCP && A.SCP.designation)
			cached_scp_atoms[A.SCP.designation] = A
	cache_dirty = FALSE

/datum/controller/subsystem/scp_persistence/proc/mark_cache_dirty()
	cache_dirty = TRUE

// ---------------------------------------------------------------------------

/datum/scp_persistence_manager
	var/list/datum/scp_instance/scp_instances = list()
	var/global_containment_stability = 100
	var/active_breaches = 0
	var/last_auto_save = 0

	// Round management
	var/list/enabled_scps = list()
	var/list/disabled_scps = list()
	var/global_scp_management_mode = "standard" // standard, lockdown, research, emergency
	var/management_override = FALSE

/datum/scp_persistence_manager/proc/reset_round_state()
	for(var/desg in scp_instances)
		var/datum/scp_instance/I = scp_instances[desg]
		if(!I)
			continue
		I.containment_status = "contained"
		I.containment_health = 100
		I.current_state = "normal"
		I.last_breach = 0
	active_breaches = 0
	global_containment_stability = 100

/datum/scp_persistence_manager/proc/process_round(list/cached_atoms)
	update_scp_instances(cached_atoms)
	calculate_global_metrics()
	if(world.time - last_auto_save >= 6000)
		save_scp_data()
		last_auto_save = world.time

/datum/scp_persistence_manager/proc/update_scp_instances(list/cached_atoms)
	for(var/desg in cached_atoms)
		var/atom/A = cached_atoms[desg]
		var/datum/scp_instance/instance = scp_instances[desg]
		if(!instance)
			instance = new /datum/scp_instance(desg, A)
			scp_instances[desg] = instance
		else
			instance.update_status(A)

// ---------------------------------------------------------------------------

/datum/scp_instance
	var/scp_id
	var/containment_status = "contained"   // contained | breached | terminated | unknown
	var/containment_health = 100
	var/current_state = "normal"
	var/list/breach_history = list()        // list of list(time, zone, recontained)
	var/list/interaction_history = list()   // list of list(time, actor, summary)
	var/list/containment_protocols = list() // freeform notes/tiers unlocked
	var/last_breach = 0
	var/containment_class = "safe"
	var/containment_effectiveness = 1.0
	var/research_value = 100
	var/threat_level = 1
	var/times_breached_total = 0            // cross-round counter
	var/total_recontained = 0

/datum/scp_instance/New(id, atom/O)
	scp_id = id
	if(O)
		update_status(O)

/datum/scp_instance/proc/update_status(atom/O)
	if(!O)
		return
	if(istype(O, /mob/living))
		var/mob/living/L = O
		if(L.SCP)
			containment_class = L.SCP.classification
		containment_health = round((L.health / L.maxHealth) * 100)
		if(L.stat == DEAD)
			containment_status = "terminated"
			current_state = "dead"
			return
		if(istype(L, /mob/living/scp))
			var/mob/living/scp/S = L
			if(S.containment_status == SCP_STATUS_BREACHED)
				containment_status = "breached"
				current_state = "breached"
				return
	var/area/A = get_area(O)
	var/in_containment = FALSE
	if(A)
		// reuse F19 zone sub-area matching when a zone exists
		var/datum/containment_zone/CZ = A.get_containment_zone()
		if(CZ && CZ.linked_scp && CZ.linked_scp.parent == O)
			in_containment = TRUE
		else
			var/area_name = lowertext(A.name)
			if(findtext(area_name, "contain") || findtext(area_name, "scp") || findtext(area_name, "chamber"))
				in_containment = TRUE
	if(in_containment)
		if(containment_status == "breached")
			total_recontained++
		containment_status = "contained"
		current_state = "normal"

/datum/scp_instance/proc/add_breach_record(zone = "unknown")
	breach_history += list(list(
		"time" = world.time,
		"zone" = zone,
		"recontained" = FALSE
	))
	if(breach_history.len > 50)
		breach_history.Cut(1, 2)

/datum/scp_instance/proc/add_interaction_record(actor, summary)
	interaction_history += list(list(
		"time" = world.time,
		"actor" = actor,
		"summary" = summary
	))
	if(interaction_history.len > 100)
		interaction_history.Cut(1, 2)

/datum/scp_instance/proc/mark_recontained()
	if(containment_status == "breached")
		for(var/i = breach_history.len; i >= 1; i--)
			if(!breach_history[i]["recontained"])
				breach_history[i]["recontained"] = TRUE
				break
		containment_status = "contained"
		current_state = "normal"

/datum/scp_instance/proc/serialize()
	return list(
		"scp_id" = scp_id,
		"containment_status" = containment_status,
		"containment_health" = containment_health,
		"containment_class" = containment_class,
		"times_breached_total" = times_breached_total,
		"total_recontained" = total_recontained,
		"last_breach" = last_breach,
		"breach_history" = breach_history,
		"interaction_history" = interaction_history,
		"containment_protocols" = containment_protocols
	)

/datum/scp_instance/proc/deserialize(list/data)
	containment_status = data["containment_status"] || "contained"
	containment_health = data["containment_health"] || 100
	containment_class = data["containment_class"] || "safe"
	times_breached_total = data["times_breached_total"] || 0
	total_recontained = data["total_recontained"] || 0
	last_breach = data["last_breach"] || 0
	if(istype(data["breach_history"], /list))
		breach_history = data["breach_history"]
	if(istype(data["interaction_history"], /list))
		interaction_history = data["interaction_history"]
	if(istype(data["containment_protocols"], /list))
		containment_protocols = data["containment_protocols"]

// ---------------------------------------------------------------------------

/datum/scp_persistence_manager/proc/calculate_global_metrics()
	active_breaches = 0
	var/stability = 100
	for(var/desg in scp_instances)
		var/datum/scp_instance/instance = scp_instances[desg]
		if(instance.containment_status == "breached")
			active_breaches++
			stability -= 10
		else if(instance.containment_status == "terminated")
			stability -= 5
	global_containment_stability = clamp(stability, 0, 100)

/datum/scp_persistence_manager/proc/save_scp_data()
	if(SSdbcore.Connect() && save_scp_data_sql())
		return
	save_scp_data_json()

/datum/scp_persistence_manager/proc/save_scp_data_sql()
	for(var/desg in scp_instances)
		var/datum/scp_instance/I = scp_instances[desg]
		var/datum/db_query/Q = SSdbcore.NewQuery("INSERT INTO erro_scp_instances (designation, containment_status, containment_health, containment_class, times_breached_total, total_recontained, last_breach, breach_history, interaction_history, containment_protocols) VALUES (:d, :cs, :ch, :cc, :tb, :tr, :lb, :bh, :ih, :cp) ON DUPLICATE KEY UPDATE containment_status=VALUES(containment_status), containment_health=VALUES(containment_health), containment_class=VALUES(containment_class), times_breached_total=VALUES(times_breached_total), total_recontained=VALUES(total_recontained), last_breach=VALUES(last_breach), breach_history=VALUES(breach_history), interaction_history=VALUES(interaction_history), containment_protocols=VALUES(containment_protocols)", list(
			"d" = desg,
			"cs" = I.containment_status,
			"ch" = I.containment_health,
			"cc" = I.containment_class,
			"tb" = I.times_breached_total,
			"tr" = I.total_recontained,
			"lb" = I.last_breach,
			"bh" = json_encode(I.breach_history),
			"ih" = json_encode(I.interaction_history),
			"cp" = json_encode(I.containment_protocols)
		))
		var/ok = Q.Execute()
		qdel(Q)
		if(!ok)
			return FALSE
	var/datum/db_query/M = SSdbcore.NewQuery("INSERT INTO erro_scp_persistence_meta (id, global_containment_stability, active_breaches, enabled_scps, disabled_scps, global_scp_management_mode) VALUES (1, :gs, :ab, :en, :dis, :mode) ON DUPLICATE KEY UPDATE global_containment_stability=VALUES(global_containment_stability), active_breaches=VALUES(active_breaches), enabled_scps=VALUES(enabled_scps), disabled_scps=VALUES(disabled_scps), global_scp_management_mode=VALUES(global_scp_management_mode)", list(
		"gs" = global_containment_stability,
		"ab" = active_breaches,
		"en" = json_encode(enabled_scps),
		"dis" = json_encode(disabled_scps),
		"mode" = global_scp_management_mode
	))
	var/mok = M.Execute()
	qdel(M)
	return mok

/datum/scp_persistence_manager/proc/save_scp_data_json()
	var/list/data = list()
	var/list/serializable = list()
	for(var/desg in scp_instances)
		serializable[desg] = scp_instances[desg].serialize()
	data["scp_instances"] = serializable
	data["global_containment_stability"] = global_containment_stability
	data["active_breaches"] = active_breaches
	data["enabled_scps"] = enabled_scps
	data["disabled_scps"] = disabled_scps
	data["global_scp_management_mode"] = global_scp_management_mode
	var/f = file("data/scp_persistence.json")
	fdel(f)
	f << json_encode(data)

/datum/scp_persistence_manager/proc/load_scp_data()
	if(SSdbcore.Connect() && load_scp_data_sql() && length(scp_instances))
		log_game("SCP Persistence: loaded [length(scp_instances)] records (SQL)")
		return TRUE
	load_scp_data_json()
	log_game("SCP Persistence: loaded [length(scp_instances)] records (JSON)")
	return TRUE

/datum/scp_persistence_manager/proc/load_scp_data_sql()
	var/datum/db_query/Q = SSdbcore.NewQuery("SELECT designation, containment_status, containment_health, containment_class, times_breached_total, total_recontained, last_breach, breach_history, interaction_history, containment_protocols FROM erro_scp_instances")
	if(!Q.Execute())
		qdel(Q)
		return FALSE
	while(Q.NextRow())
		var/desg = Q.item[1]
		if(!scp_instances[desg])
			scp_instances[desg] = new /datum/scp_instance(desg)
		var/list/raw = list(
			"containment_status" = Q.item[2],
			"containment_health" = text2num(Q.item[3]) || 100,
			"containment_class" = Q.item[4],
			"times_breached_total" = text2num(Q.item[5]) || 0,
			"total_recontained" = text2num(Q.item[6]) || 0,
			"last_breach" = text2num(Q.item[7]) || 0
		)
		var/list/bh = Q.item[8] ? json_decode(Q.item[8]) : null
		if(islist(bh))
			raw["breach_history"] = bh
		var/list/ih = Q.item[9] ? json_decode(Q.item[9]) : null
		if(islist(ih))
			raw["interaction_history"] = ih
		var/list/cp = Q.item[10] ? json_decode(Q.item[10]) : null
		if(islist(cp))
			raw["containment_protocols"] = cp
		scp_instances[desg].deserialize(raw)
	qdel(Q)
	var/datum/db_query/M = SSdbcore.NewQuery("SELECT global_containment_stability, active_breaches, enabled_scps, disabled_scps, global_scp_management_mode FROM erro_scp_persistence_meta WHERE id = 1")
	if(M.Execute() && M.NextRow())
		global_containment_stability = text2num(M.item[1]) || 100
		active_breaches = text2num(M.item[2]) || 0
		var/list/en = M.item[3] ? json_decode(M.item[3]) : null
		if(islist(en))
			enabled_scps = en
		var/list/dis = M.item[4] ? json_decode(M.item[4]) : null
		if(islist(dis))
			disabled_scps = dis
		global_scp_management_mode = M.item[5] || "standard"
	qdel(M)
	return TRUE

/datum/scp_persistence_manager/proc/load_scp_data_json()
	if(!fexists("data/scp_persistence.json"))
		return
	var/legacy = file2text("data/scp_persistence.json")
	if(!rustg_json_is_valid(legacy))
		return
	var/list/ldata = json_decode(legacy)
	if(!ldata)
		return
	var/list/raw_instances = ldata["scp_instances"] || list()
	for(var/mdesg in raw_instances)
		if(!scp_instances[mdesg])
			scp_instances[mdesg] = new /datum/scp_instance(mdesg)
		scp_instances[mdesg].deserialize(raw_instances[mdesg])
	global_containment_stability = ldata["global_containment_stability"] || 100
	enabled_scps = ldata["enabled_scps"] || list()
	disabled_scps = ldata["disabled_scps"] || list()
	global_scp_management_mode = ldata["global_scp_management_mode"] || "standard"

/datum/scp_persistence_manager/proc/get_instance(designation)
	return scp_instances[designation]
