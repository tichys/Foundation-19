#define CONTAINMENT_INTEGRITY_CRITICAL 25
#define CONTAINMENT_INTEGRITY_LOW 50
#define CONTAINMENT_INTEGRITY_MODERATE 75
#define CONTAINMENT_INTEGRITY_OPTIMAL 100

#define MAINT_NONE 0
#define MAINT_SCHEDULED 1
#define MAINT_IN_PROGRESS 2
#define MAINT_COMPLETE 3
#define MAINT_OVERDUE 4

SUBSYSTEM_DEF(containment_integrity)
	name = "SCP Containment Integrity"
	wait = 30 SECONDS

	var/list/scp_state = list()
	var/list/maintenance_tasks = list()
	var/list/integrity_log = list()
	var/overall_integrity = 100
	var/total_breach_repairs = 0
	var/total_maintenance_done = 0
	var/overdue_tasks = 0
	var/base_decay_rate = 0.3

/datum/controller/subsystem/containment_integrity/proc/get_scp_mob(designation)
	if(!designation)
		return null
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /mob/living/scp) && A.SCP && A.SCP.designation == designation)
			return A
	return null

/datum/controller/subsystem/containment_integrity/proc/ensure_state(designation)
	if(!scp_state[designation])
		scp_state[designation] = list(
			"critical" = FALSE,
			"last_maintained" = world.time,
			"maintenance_status" = MAINT_NONE,
			"reinforced" = FALSE,
		)
	return scp_state[designation]

/datum/controller/subsystem/containment_integrity/proc/get_integrity(designation)
	var/mob/living/scp/S = get_scp_mob(designation)
	return S ? S.containment_integrity : CONTAINMENT_INTEGRITY_OPTIMAL

/datum/controller/subsystem/containment_integrity/fire(resumed = 0)
	var/total_integrity = 0
	var/scp_count = 0
	for(var/atom/A in GLOB.SCP_list)
		if(!istype(A, /mob/living/scp))
			continue
		var/mob/living/scp/S = A
		if(QDELETED(S) || !S.SCP || !S.SCP.designation)
			continue
		if(S.stat == DEAD)
			continue
		var/designation = S.SCP.designation
		var/list/ST = ensure_state(designation)
		if(S.breached)
			total_integrity += S.containment_integrity
			scp_count++
			continue
		if(S.containment_integrity <= CONTAINMENT_INTEGRITY_CRITICAL)
			if(!ST["critical"])
				ST["critical"] = TRUE
				priority_announcement.Announce("CONTAINMENT INTEGRITY CRITICAL: SCP-[designation] containment integrity at [round(S.containment_integrity)]%. Immediate maintenance required.", "CONTAINMENT ALERT")
			if(prob(10))
				generate_maintenance_task(designation, "low_integrity")
		else
			ST["critical"] = FALSE
			if(S.containment_integrity <= CONTAINMENT_INTEGRITY_LOW)
				if(prob(10))
					generate_maintenance_task(designation, "low_integrity")
			else if(S.containment_integrity < CONTAINMENT_INTEGRITY_OPTIMAL)
				if((world.time - ST["last_maintained"]) > 15 MINUTES && prob(5))
					generate_maintenance_task(designation, "scheduled")
		total_integrity += S.containment_integrity
		scp_count++
	if(scp_count > 0)
		overall_integrity = round(total_integrity / scp_count)
	check_overdue_tasks()

/datum/controller/subsystem/containment_integrity/proc/generate_maintenance_task(designation, reason)
	var/task_id = "maint_[world.time]_[rand(100,999)]"
	var/priority = reason == "low_integrity" ? 2 : 1
	maintenance_tasks += list(list(
		"task_id" = task_id,
		"target" = designation,
		"reason" = reason,
		"priority" = priority,
		"status" = MAINT_SCHEDULED,
		"assigned_engineer" = "",
		"time_created" = world.time,
		"time_deadline" = world.time + (priority == 2 ? 5 MINUTES : 15 MINUTES),
	))

/datum/controller/subsystem/containment_integrity/proc/assign_maintenance_task(task_id, mob/living/carbon/human/engineer)
	for(var/list/T in maintenance_tasks)
		if(T["task_id"] == task_id && T["status"] == MAINT_SCHEDULED)
			T["assigned_engineer"] = engineer.real_name
			T["status"] = MAINT_IN_PROGRESS
			var/task_detail = T["reason"] == "low_integrity" ? "Containment integrity critical, immediate repair required." : "Scheduled containment maintenance."
			var/target = T["target"]
			to_chat(engineer, SPAN_NOTICE("<b>MAINTENANCE TASK:</b> SCP-[target] - [task_detail]. Report to its containment cell with your tools."))
			return TRUE
	return FALSE

/datum/controller/subsystem/containment_integrity/proc/complete_maintenance_task(task_id, repair_amount)
	for(var/list/T in maintenance_tasks)
		if(T["task_id"] == task_id && T["status"] == MAINT_IN_PROGRESS)
			T["status"] = MAINT_COMPLETE
			total_maintenance_done++
			var/target = T["target"]
			if(repair_scp(target, repair_amount))
				log_integrity_event("Maintenance complete: SCP-[target] +[repair_amount]% integrity", T["assigned_engineer"])
				return TRUE
			return FALSE
	return FALSE

/datum/controller/subsystem/containment_integrity/proc/repair_scp(designation, amount)
	var/mob/living/scp/S = get_scp_mob(designation)
	if(!S)
		return FALSE
	S.containment_integrity = clamp(S.containment_integrity + amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
	var/list/ST = ensure_state(designation)
	ST["last_maintained"] = world.time
	ST["reinforced"] = amount >= 30
	ST["critical"] = (S.containment_integrity <= CONTAINMENT_INTEGRITY_CRITICAL)
	total_breach_repairs++
	log_integrity_event("Emergency repair: SCP-[designation] +[amount]% integrity", "Engineering")
	return TRUE

/datum/controller/subsystem/containment_integrity/proc/damage_scp(designation, amount)
	var/mob/living/scp/S = get_scp_mob(designation)
	if(!S)
		return FALSE
	S.containment_integrity = clamp(S.containment_integrity - amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
	log_integrity_event("Damage: SCP-[designation] -[amount]% integrity", "System")
	return TRUE

/datum/controller/subsystem/containment_integrity/proc/damage_random_scp(amount)
	var/list/candidates = list()
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /mob/living/scp) && A.SCP && A.SCP.designation)
			candidates += A.SCP.designation
	if(!length(candidates))
		return FALSE
	return damage_scp(pick(candidates), amount)

/datum/controller/subsystem/containment_integrity/proc/repair_all_scps(amount)
	var/repaired = FALSE
	for(var/atom/A in GLOB.SCP_list)
		if(istype(A, /mob/living/scp) && A.SCP && A.SCP.designation)
			var/mob/living/scp/S = A
			S.containment_integrity = clamp(S.containment_integrity + amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
			var/list/ST = ensure_state(A.SCP.designation)
			ST["last_maintained"] = world.time
			ST["critical"] = FALSE
			repaired = TRUE
	if(repaired)
		total_breach_repairs++
		log_integrity_event("Site-wide containment integrity surge: +[amount]% to all SCPs", "System")
	return repaired

/datum/controller/subsystem/containment_integrity/proc/check_overdue_tasks()
	overdue_tasks = 0
	for(var/list/T in maintenance_tasks)
		if(T["status"] == MAINT_SCHEDULED && world.time > T["time_deadline"])
			T["status"] = MAINT_OVERDUE
			overdue_tasks++
		if(T["status"] == MAINT_OVERDUE)
			overdue_tasks++

/datum/controller/subsystem/containment_integrity/proc/log_integrity_event(event_text, source)
	integrity_log += list(list("event" = event_text, "source" = source, "time" = world.time))
	if(length(integrity_log) > 100)
		integrity_log.Cut(1, 2)
