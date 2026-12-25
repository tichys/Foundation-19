#define CONTAINMENT_INTEGRITY_CRITICAL 25
#define CONTAINMENT_INTEGRITY_LOW 50
#define CONTAINMENT_INTEGRITY_MODERATE 75
#define CONTAINMENT_INTEGRITY_OPTIMAL 100

#define MAINT_NONE 0
#define MAINT_SCHEDULED 1
#define MAINT_IN_PROGRESS 2
#define MAINT_COMPLETE 3
#define MAINT_OVERDUE 4

GLOBAL_LIST_INIT(scp_self_managed_designations, list(
	"012", "013", "017", "035", "049", "076", "078", "079", "082",
	"113", "131", "151", "173", "216", "247", "263", "280", "343", "347", "420-J",
	"457", "5000", "513", "527", "610", "912", "939", "1102", "2020", "2343",
))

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
	var/base_regen_rate = 0.3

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
	var/drain = base_decay_rate * scp_alert_containment_drain_mult() * scp_autonomous_containment_scale()
	var/total_integrity = 0
	var/scp_count = 0
	for(var/atom/A in GLOB.SCP_list)
		if(QDELETED(A) || !A.SCP || !A.SCP.designation)
			continue
		if(A.SCP.classification == SCP_SAFE)
			continue
		var/designation = A.SCP.designation
		var/list/ST = ensure_state(designation)
		if(istype(A, /mob/living/scp))
			var/mob/living/scp/S = A
			if(S.stat == DEAD)
				continue
			if(S.breached)
				total_integrity += S.containment_integrity
				scp_count++
				continue
			S.restore_containment_integrity(base_regen_rate)
			if(drain > 0)
				S.reduce_containment_integrity(get_upgrade_reduced_damage(designation, drain))
			if(S.containment_integrity <= 0)
				if(scp_can_autonomously_breach(S))
					S.breach_containment()
				else
					S.containment_integrity = 1
			else if(S.containment_integrity <= CONTAINMENT_INTEGRITY_CRITICAL)
				if(!ST["critical"])
					ST["critical"] = TRUE
					priority_announcement.Announce("CONTAINMENT INTEGRITY CRITICAL: SCP-[designation] containment integrity at [round(S.containment_integrity)]%. Immediate maintenance required.", "CONTAINMENT ALERT")
				if(prob(10))
					generate_maintenance_task(designation, "low_integrity")
				if(scp_can_autonomously_breach(S))
					S.attempt_containment_breach()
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
		else if(isliving(A) && (A.SCP.classification == SCP_KETER || A.SCP.classification == SCP_EUCLID))
			if(A.SCP.manages_containment || (A.SCP.designation in GLOB.scp_self_managed_designations))
				continue
			if(isnull(ST["generic_integrity"]))
				ST["generic_integrity"] = CONTAINMENT_INTEGRITY_OPTIMAL
			if(ST["generic_breached"])
				total_integrity += ST["generic_integrity"]
				scp_count++
				continue
			ST["generic_integrity"] = min(CONTAINMENT_INTEGRITY_OPTIMAL, ST["generic_integrity"] + base_regen_rate)
			if(drain > 0)
				ST["generic_integrity"] = max(0, ST["generic_integrity"] - get_upgrade_reduced_damage(designation, drain))
			var/generic_integrity = ST["generic_integrity"]
			if(generic_integrity <= CONTAINMENT_INTEGRITY_CRITICAL)
				if(!ST["critical"])
					ST["critical"] = TRUE
					priority_announcement.Announce("CONTAINMENT INTEGRITY CRITICAL: SCP-[designation] containment integrity at [round(generic_integrity)]%. Immediate maintenance required.", "CONTAINMENT ALERT")
				if((generic_integrity <= 0 || prob(5 * scp_alert_breach_chance_mult())) && scp_can_autonomously_breach(A))
					ST["generic_breached"] = TRUE
					hook_scp_breach(designation, A)
					if(isliving(A))
						var/mob/living/human_scp = A
						human_scp.scp_set_agitated(2 MINUTES)
				else if(generic_integrity <= 0)
					ST["generic_integrity"] = 1
					generic_integrity = 1
			else
				ST["critical"] = FALSE
			total_integrity += generic_integrity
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
		if(T["task_id"] == task_id && (T["status"] == MAINT_SCHEDULED || T["status"] == MAINT_OVERDUE))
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
	var/list/ST = ensure_state(designation)
	var/mob/living/scp/S = get_scp_mob(designation)
	if(!S)
		if(isnull(ST["generic_integrity"]))
			return FALSE
		ST["generic_integrity"] = clamp(ST["generic_integrity"] + amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
		ST["last_maintained"] = world.time
		ST["critical"] = (ST["generic_integrity"] <= CONTAINMENT_INTEGRITY_CRITICAL)
		total_breach_repairs++
		log_integrity_event("Emergency repair: SCP-[designation] +[amount]% integrity", "Engineering")
		return TRUE
	S.containment_integrity = clamp(S.containment_integrity + amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
	ST["last_maintained"] = world.time
	ST["reinforced"] = amount >= 30
	ST["critical"] = (S.containment_integrity <= CONTAINMENT_INTEGRITY_CRITICAL)
	total_breach_repairs++
	log_integrity_event("Emergency repair: SCP-[designation] +[amount]% integrity", "Engineering")
	return TRUE

/datum/controller/subsystem/containment_integrity/proc/reset_generic_pressure(designation)
	var/list/ST = scp_state[designation]
	if(!ST)
		return
	ST["generic_integrity"] = CONTAINMENT_INTEGRITY_OPTIMAL
	ST["generic_breached"] = FALSE
	ST["critical"] = FALSE

/datum/controller/subsystem/containment_integrity/proc/find_generic_scp(designation)
	for(var/atom/A in GLOB.SCP_list)
		if(!QDELETED(A) && A.SCP && A.SCP.designation == designation && !istype(A, /mob/living/scp))
			return A
	return null

/datum/controller/subsystem/containment_integrity/proc/get_upgrade_reduced_damage(designation, amount)
	if(SScontainment_upgrades && designation)
		var/bonus = SScontainment_upgrades.get_integrity_bonus(designation)
		if(bonus > 0)
			amount = max(0, round(amount * max(0, 1 - bonus / 100)))
	return amount

/datum/controller/subsystem/containment_integrity/proc/damage_scp(designation, amount)
	amount = get_upgrade_reduced_damage(designation, amount)
	var/mob/living/scp/S = get_scp_mob(designation)
	if(S)
		S.containment_integrity = clamp(S.containment_integrity - amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
		log_integrity_event("Damage: SCP-[designation] -[amount]% integrity", "System")
		return TRUE
	if(!find_generic_scp(designation))
		return FALSE
	var/list/ST = ensure_state(designation)
	if(isnull(ST["generic_integrity"]))
		ST["generic_integrity"] = CONTAINMENT_INTEGRITY_OPTIMAL
	ST["generic_integrity"] = clamp(ST["generic_integrity"] - amount, 0, CONTAINMENT_INTEGRITY_OPTIMAL)
	log_integrity_event("Damage: SCP-[designation] -[amount]% integrity", "System")
	return TRUE

/datum/controller/subsystem/containment_integrity/proc/damage_random_scp(amount)
	var/list/candidates = list()
	for(var/atom/A in GLOB.SCP_list)
		if(QDELETED(A) || !A.SCP || !A.SCP.designation)
			continue
		if(!A.SCP.is_alertable_containment())
			continue
		if(isliving(A))
			var/mob/living/L = A
			if(L.stat == DEAD)
				continue
		candidates |= A.SCP.designation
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

/obj/machinery/containment_maintenance_console
	name = "containment maintenance console"
	desc = "Dispatches and signs off SCP containment-integrity maintenance tasks."
	icon = 'icons/obj/computer.dmi'
	icon_state = "aiupload"
	density = TRUE
	anchored = TRUE

/obj/machinery/containment_maintenance_console/attack_hand(mob/user)
	use_console(user)
	return TRUE

/obj/machinery/containment_maintenance_console/interface_interact(mob/user)
	use_console(user)
	return TRUE

/obj/machinery/containment_maintenance_console/proc/use_console(mob/living/carbon/human/user)
	if(!istype(user))
		return
	var/list/open_tasks = list()
	var/list/labels = list()
	for(var/list/task in SScontainment_integrity.maintenance_tasks)
		if(task["status"] == MAINT_COMPLETE)
			continue
		open_tasks[task["task_id"]] = task
		var/label = "SCP-[task["target"]] - [task["reason"]]"
		if(labels[label])
			label = "[label] ([task["task_id"]])"
		labels[label] = task["task_id"]
	if(!length(open_tasks))
		to_chat(user, SPAN_NOTICE("No containment maintenance tasks are outstanding."))
		return
	var/choice = tgui_input_list(user, "Select a maintenance task:", "Containment Maintenance", labels)
	if(!choice)
		return
	var/task_id = labels[choice]
	var/list/task = open_tasks[task_id]
	if(!task)
		return
	if(task["status"] == MAINT_SCHEDULED || task["status"] == MAINT_OVERDUE)
		if(SScontainment_integrity.assign_maintenance_task(task_id, user))
			to_chat(user, SPAN_NOTICE("Task assigned to you. Use the console again once you are ready to carry out the repair."))
		return
	if(task["status"] == MAINT_IN_PROGRESS)
		if(task["assigned_engineer"] != user.real_name)
			to_chat(user, SPAN_WARNING("That task is assigned to [task["assigned_engineer"]], not you."))
			return
		to_chat(user, SPAN_NOTICE("You begin servicing SCP-[task["target"]] containment..."))
		if(do_after(user, 10 SECONDS, src))
			if(SScontainment_integrity.complete_maintenance_task(task_id, 25))
				to_chat(user, SPAN_NOTICE("Maintenance complete: SCP-[task["target"]] containment integrity restored."))

/obj/item/stock_parts/circuitboard/containment_maintenance_console
	name = T_BOARD("containment maintenance console")
	build_path = /obj/machinery/containment_maintenance_console
	board_type = "machine"
	origin_tech = list(TECH_DATA = 2, TECH_ENGINEERING = 2)
	req_components = list(
		/obj/item/stock_parts/manipulator = 1
	)
