// SCP additions: narrative story arcs and journals (D15).

#define STORY_ARC_BREACH "breach"
#define STORY_ARC_RIOT "riot"
#define STORY_ARC_CASCADE "cascade"
#define STORY_ARC_GOI_RAID "goi_raid"
#define STORY_ARC_OUTBREAK "outbreak"
#define STORY_ARC_CORRUPTION "corruption"
#define STORY_ARC_TAKEOVER "takeover"

#define STORY_BREACH_DETECTED "detected"
#define STORY_BREACH_RESPONSE "response_deployed"
#define STORY_BREACH_ENGAGED "engaged"
#define STORY_BREACH_RECONTAINED "recontained"
#define STORY_BREACH_FAILED "failed"

#define STORY_RIOT_UNREST "unrest"
#define STORY_RIOT_PROTEST "protest"
#define STORY_RIOT_RIOT "riot"
#define STORY_RIOT_ARMED "armed_uprising"
#define STORY_RIOT_RESOLVED "resolved"

#define STORY_GOI_INSERTION "insertion"
#define STORY_GOI_INFILTRATION "infiltration"
#define STORY_GOI_ASSAULT "assault"
#define STORY_GOI_REPELLED "repelled"
#define STORY_GOI_BREACHED "breached"

#define STORY_OUTBREAK_DETECTED "detected"
#define STORY_OUTBREAK_QUARANTINE "quarantine"
#define STORY_OUTBREAK_CRITICAL "critical"
#define STORY_OUTBREAK_CONTAINED "contained"

#define STORY_CORRUPTION_EXPOSED "exposed"
#define STORY_CORRUPTION_SPREADING "spreading"
#define STORY_CORRUPTION_RESISTED "resisted"
#define STORY_CORRUPTION_CONSUMED "consumed"

#define STORY_TAKEOVER_INTRUSION "intrusion"
#define STORY_TAKEOVER_EXPANDING "expanding"
#define STORY_TAKEOVER_CONFRONTED "confronted"
#define STORY_TAKEOVER_PURGED "purged"
#define STORY_TAKEOVER_DOMINATED "dominated"

#define STORY_TIMELINE_BREACH "breach"
#define STORY_TIMELINE_RECONTAINMENT "recontainment"
#define STORY_TIMELINE_COMBAT "combat"
#define STORY_TIMELINE_RESEARCH "research"
#define STORY_TIMELINE_RIOT "riot"
#define STORY_TIMELINE_GOI_RAID "goi_raid"
#define STORY_TIMELINE_OUTBREAK "outbreak"
#define STORY_TIMELINE_DEATH "death"
#define STORY_TIMELINE_LOCKDOWN "lockdown"
#define STORY_TIMELINE_CORRUPTION "corruption"
#define STORY_TIMELINE_TAKEOVER "takeover"

#define STORY_ARC_STALE_TIME 30 MINUTES
#define STORY_JOURNAL_MAX_LENGTH 500
#define STORY_JOURNAL_COOLDOWN 60 SECONDS
#define STORY_TIMELINE_MAX 500

SUBSYSTEM_DEF(story_arcs)
	name = "Story Arcs"
	wait = 10 SECONDS
	flags = SS_BACKGROUND
	var/datum/story_arc_manager/manager

/datum/controller/subsystem/story_arcs/Initialize()
	manager = new /datum/story_arc_manager
	return ..()

/datum/controller/subsystem/story_arcs/fire()
	if(manager)
		manager.process_arcs()

/datum/story_arc_manager
	var/list/active_arcs = list()
	var/list/completed_arcs = list()
	var/list/timeline = list()
	var/list/journal_entries = list()
	var/list/journal_cooldowns = list()
	var/total_arcs_created = 0
	var/stale_check_counter = 0

/datum/story_arc_manager/proc/process_arcs()
	stale_check_counter++
	for(var/arc_id in active_arcs.Copy())
		var/datum/story_arc/arc = active_arcs[arc_id]
		if(!arc || QDELETED(arc))
			active_arcs -= arc_id
			continue
		if(arc.completed)
			continue
		arc.check_stage()
		if(!arc.completed && stale_check_counter >= 5 && arc.is_stale())
			arc.complete("stale")
	if(stale_check_counter >= 5)
		stale_check_counter = 0

/datum/story_arc_manager/proc/create_arc(arc_type, scp_id)
	if(!arc_type)
		return null
	var/arc_id = "[arc_type]_[world.time]_[rand(1000, 9999)]"
	var/datum/story_arc/arc = new
	arc.init_arc(arc_id, arc_type, scp_id)
	active_arcs[arc_id] = arc
	total_arcs_created++
	log_game("Story Arc created: [arc.arc_title] ([arc_type])")
	log_timeline(arc.get_timeline_event_type(), arc.arc_title, null)
	return arc

/datum/story_arc_manager/proc/find_arc_by_scp(scp_id, arc_type = null)
	if(isnull(scp_id))
		return null
	for(var/arc_id in active_arcs)
		var/datum/story_arc/arc = active_arcs[arc_id]
		if(!arc || QDELETED(arc))
			continue
		if("[arc.scp_id]" == "[scp_id]" && (arc_type == null || arc.arc_type == arc_type))
			return arc
	return null

/datum/story_arc_manager/proc/find_arc_by_type(arc_type)
	var/list/results = list()
	for(var/arc_id in active_arcs)
		var/datum/story_arc/arc = active_arcs[arc_id]
		if(!arc || QDELETED(arc))
			continue
		if(arc.arc_type == arc_type)
			results += arc
	return results

/datum/story_arc_manager/proc/complete_arc(arc_id, outcome)
	var/datum/story_arc/arc = active_arcs[arc_id]
	if(!arc)
		return FALSE
	return arc.complete(outcome)

/datum/story_arc_manager/proc/finalize_arc(arc_id, outcome)
	var/datum/story_arc/arc = active_arcs[arc_id]
	if(!arc)
		return
	active_arcs -= arc_id
	completed_arcs[arc_id] = arc

/datum/story_arc_manager/proc/log_timeline(event_type, event_text, ckey)
	var/list/entry = list(
		"time" = world.time,
		"time_string" = time2text(world.time, "hh:mm:ss"),
		"type" = event_type,
		"text" = event_text,
		"ckey" = ckey,
	)
	timeline += list(entry)
	if(length(timeline) > STORY_TIMELINE_MAX)
		timeline.Cut(1, length(timeline) - STORY_TIMELINE_MAX + 1)

/datum/story_arc_manager/proc/write_journal(mob/living/carbon/human/author, entry_text)
	if(!istype(author) || !author.ckey)
		return FALSE
	if(!entry_text)
		return FALSE
	entry_text = trim(entry_text)
	if(!length(entry_text) || length(entry_text) > STORY_JOURNAL_MAX_LENGTH)
		return FALSE
	var/last_time = journal_cooldowns[author.ckey]
	if(last_time && (world.time - last_time < STORY_JOURNAL_COOLDOWN))
		return FALSE
	journal_cooldowns[author.ckey] = world.time
	var/job_title = "Unknown"
	if(author.mind && author.mind.assigned_job)
		job_title = author.mind.assigned_job.title || "Unknown"
	else if(author.job)
		job_title = author.job
	var/list/entry = list(
		"time" = world.time,
		"time_string" = time2text(world.time, "hh:mm:ss"),
		"ckey" = author.ckey,
		"name" = author.name,
		"job" = job_title,
		"text" = entry_text,
	)
	journal_entries += list(entry)
	log_game("Story Arc Journal entry by [author.ckey]")
	return TRUE

/datum/story_arc_manager/proc/get_journal_for(ckey)
	var/list/result = list()
	if(!ckey)
		return result
	for(var/list/entry in journal_entries)
		if(entry["ckey"] == ckey)
			result += list(entry)
	return result

/datum/story_arc_manager/proc/get_round_summary()
	var/list/summary = list()
	summary["round_duration"] = (SSticker && SSticker.round_start_time) ? world.time - SSticker.round_start_time : 0
	summary["total_arcs"] = total_arcs_created
	summary["active_arcs"] = length(active_arcs)
	summary["completed_arcs"] = length(completed_arcs)
	summary["timeline_entries"] = length(timeline)
	summary["journal_entries"] = length(journal_entries)
	var/list/arc_summaries = list()
	for(var/arc_id in completed_arcs)
		var/datum/story_arc/arc = completed_arcs[arc_id]
		if(!arc)
			continue
		arc_summaries += list(list(
			"title" = arc.arc_title,
			"type" = arc.arc_type,
			"outcome" = arc.outcome,
			"duration" = arc.completion_time ? arc.completion_time - arc.creation_time : 0,
		))
	for(var/arc_id in active_arcs)
		var/datum/story_arc/arc = active_arcs[arc_id]
		if(!arc)
			continue
		arc_summaries += list(list(
			"title" = arc.arc_title,
			"type" = arc.arc_type,
			"stage" = arc.stage,
			"outcome" = "ongoing",
			"duration" = world.time - arc.creation_time,
		))
	summary["arcs"] = arc_summaries
	return summary

/datum/story_arc_manager/proc/get_chronicle_lines()
	var/list/lines = list()
	lines += "Narrative arcs created: [total_arcs_created]"
	var/completed_shown = 0
	for(var/arc_id in completed_arcs)
		var/datum/story_arc/arc = completed_arcs[arc_id]
		if(!arc)
			continue
		if(completed_shown >= 12)
			lines += "...and [length(completed_arcs) - completed_shown] more completed arcs."
			break
		lines += "[arc.arc_title] - [arc.outcome]"
		completed_shown++
	for(var/arc_id in active_arcs)
		var/datum/story_arc/arc = active_arcs[arc_id]
		if(!arc)
			continue
		lines += "[arc.arc_title] - ongoing ([arc.stage])"
	lines += "Timeline entries: [length(timeline)]; journal entries: [length(journal_entries)]"
	return lines

/datum/story_arc
	var/arc_id = ""
	var/arc_type = ""
	var/arc_title = ""
	var/scp_id = ""
	var/stage = ""
	var/outcome = ""
	var/creation_time = 0
	var/completion_time = 0
	var/last_progress_time = 0
	var/list/participants = list()
	var/list/stages = list()
	var/xp_reward = 0
	var/completed = FALSE

/datum/story_arc/proc/init_arc(arc_id, arc_type, scp_id)
	src.arc_id = arc_id
	src.arc_type = arc_type
	src.scp_id = scp_id
	creation_time = world.time
	last_progress_time = world.time
	setup_arc()

/datum/story_arc/proc/setup_arc()
	var/scp_label = scp_id ? "SCP-[scp_id]" : "Unknown anomaly"
	switch(arc_type)
		if(STORY_ARC_BREACH)
			arc_title = "Containment Breach: [scp_label]"
			stages = list(STORY_BREACH_DETECTED, STORY_BREACH_RESPONSE, STORY_BREACH_ENGAGED, STORY_BREACH_RECONTAINED)
			stage = STORY_BREACH_DETECTED
			xp_reward = 75
		if(STORY_ARC_RIOT)
			arc_title = "D-Class Uprising"
			stages = list(STORY_RIOT_UNREST, STORY_RIOT_PROTEST, STORY_RIOT_RIOT, STORY_RIOT_ARMED)
			stage = STORY_RIOT_UNREST
			xp_reward = 50
		if(STORY_ARC_CASCADE)
			arc_title = "Cascade Failure"
			stages = list(STORY_BREACH_DETECTED, STORY_BREACH_RESPONSE, STORY_BREACH_FAILED)
			stage = STORY_BREACH_DETECTED
			xp_reward = 150
		if(STORY_ARC_GOI_RAID)
			arc_title = "Group of Interest Incursion"
			stages = list(STORY_GOI_INSERTION, STORY_GOI_INFILTRATION, STORY_GOI_ASSAULT, STORY_GOI_REPELLED)
			stage = STORY_GOI_INSERTION
			xp_reward = 100
		if(STORY_ARC_OUTBREAK)
			arc_title = "Outbreak Protocol"
			stages = list(STORY_OUTBREAK_DETECTED, STORY_OUTBREAK_QUARANTINE, STORY_OUTBREAK_CRITICAL, STORY_OUTBREAK_CONTAINED)
			stage = STORY_OUTBREAK_DETECTED
			xp_reward = 60
		if(STORY_ARC_CORRUPTION)
			arc_title = "Anomalous Corruption: [scp_label]"
			stages = list(STORY_CORRUPTION_EXPOSED, STORY_CORRUPTION_SPREADING, STORY_CORRUPTION_RESISTED)
			stage = STORY_CORRUPTION_EXPOSED
			xp_reward = 80
		if(STORY_ARC_TAKEOVER)
			arc_title = "AI Takeover: [scp_label]"
			stages = list(STORY_TAKEOVER_INTRUSION, STORY_TAKEOVER_EXPANDING, STORY_TAKEOVER_CONFRONTED, STORY_TAKEOVER_PURGED)
			stage = STORY_TAKEOVER_INTRUSION
			xp_reward = 120

/datum/story_arc/proc/get_timeline_event_type()
	switch(arc_type)
		if(STORY_ARC_RIOT)
			return STORY_TIMELINE_RIOT
		if(STORY_ARC_GOI_RAID)
			return STORY_TIMELINE_GOI_RAID
		if(STORY_ARC_OUTBREAK)
			return STORY_TIMELINE_OUTBREAK
		if(STORY_ARC_CORRUPTION)
			return STORY_TIMELINE_CORRUPTION
		if(STORY_ARC_TAKEOVER)
			return STORY_TIMELINE_TAKEOVER
	return STORY_TIMELINE_BREACH

/datum/story_arc/proc/check_stage()
	if(completed)
		return
	switch(arc_type)
		if(STORY_ARC_BREACH, STORY_ARC_CASCADE)
			check_breach_stage()
		if(STORY_ARC_RIOT)
			check_riot_stage()
		if(STORY_ARC_GOI_RAID)
			check_goi_stage()
		if(STORY_ARC_OUTBREAK)
			check_outbreak_stage()
		if(STORY_ARC_CORRUPTION)
			check_corruption_stage()
		if(STORY_ARC_TAKEOVER)
			check_takeover_stage()

/datum/story_arc/proc/is_stale()
	return (world.time - last_progress_time) > STORY_ARC_STALE_TIME

/datum/story_arc/proc/advance_stage(new_stage)
	if(completed || stage == new_stage)
		return FALSE
	stage = new_stage
	last_progress_time = world.time
	if(SSstory_arcs && SSstory_arcs.manager)
		SSstory_arcs.manager.log_timeline(get_timeline_event_type(), "[arc_title] - Stage: [new_stage]", null)
	log_game("Story Arc [arc_title] advanced to [new_stage].")
	return TRUE

/datum/story_arc/proc/complete(outcome)
	if(completed)
		return FALSE
	completed = TRUE
	src.outcome = outcome
	completion_time = world.time
	award_completion_reward()
	if(SSstory_arcs && SSstory_arcs.manager)
		SSstory_arcs.manager.log_timeline(get_timeline_event_type(), "[arc_title] - Completed: [outcome]", null)
		SSstory_arcs.manager.finalize_arc(arc_id, outcome)
	log_game("Story Arc completed: [arc_title] ([outcome]).")
	return TRUE

/datum/story_arc/proc/award_completion_reward()
	if(!length(participants) || !xp_reward)
		return
	if(!SSengagement)
		return
	for(var/ckey in participants)
		var/datum/engagement_data/E = SSengagement.get_player(ckey)
		if(E)
			E.award_xp(xp_reward, "story_arc_completion")
	SSengagement.save_data()

/datum/story_arc/proc/add_participant(ckey)
	if(!ckey || (ckey in participants))
		return
	participants += ckey

/datum/story_arc/proc/is_responder(mob/living/carbon/human/H)
	if(!istype(H) || H.stat == DEAD)
		return FALSE
	var/datum/job/J = H.mind?.assigned_job
	if(J && (J.department_flag & SEC))
		return TRUE
	var/role = ""
	if(H.mind && H.mind.assigned_role)
		role = H.mind.assigned_role
	else if(H.job)
		role = H.job
	if(findtext("[role]", "MTF"))
		return TRUE
	var/obj/item/card/id/id = H.GetIdCard()
	if(id)
		for(var/access in id.access)
			if(findtext("[access]", "ACCESS_SECURITY"))
				return TRUE
	return FALSE

/datum/story_arc/proc/is_mtf(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	var/role = ""
	if(H.mind && H.mind.assigned_job)
		role = H.mind.assigned_job.title || ""
	if(H.mind && H.mind.assigned_role)
		role = "[H.mind.assigned_role] [role]"
	if(H.job)
		role = "[role] [H.job]"
	return findtext(role, "MTF")

/datum/story_arc/proc/is_goi_operative(mob/living/carbon/human/H)
	if(!istype(H) || H.stat == DEAD)
		return FALSE
	var/role = ""
	if(H.mind && H.mind.special_role)
		role = H.mind.special_role
	if(H.mind && H.mind.assigned_role)
		role = "[role] [H.mind.assigned_role]"
	if(findtext(role, "Chaos Insurgency") || findtext(role, "GOC") || findtext(role, "UIU") || findtext(role, "Serpent"))
		return TRUE
	return FALSE

/datum/story_arc/proc/check_breach_stage()
	switch(stage)
		if(STORY_BREACH_DETECTED)
			if(check_scp_contained(scp_id))
				complete(STORY_BREACH_RECONTAINED)
			else if(check_security_responded())
				advance_stage(STORY_BREACH_RESPONSE)
		if(STORY_BREACH_RESPONSE)
			if(check_response_wiped())
				complete(STORY_BREACH_FAILED)
			else if(check_combat_engaged())
				advance_stage(STORY_BREACH_ENGAGED)
		if(STORY_BREACH_ENGAGED)
			if(check_scp_contained(scp_id))
				complete(STORY_BREACH_RECONTAINED)
			else if(check_response_wiped())
				complete(STORY_BREACH_FAILED)

/datum/story_arc/proc/check_security_responded()
	var/atom/scp_atom = story_arc_find_scp_atom(scp_id)
	var/turf/scp_turf = scp_atom ? get_turf(scp_atom) : null
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD)
			continue
		if(!is_responder(H))
			continue
		if(!scp_turf)
			return TRUE
		if(get_dist(get_turf(H), scp_turf) <= 30)
			return TRUE
	return FALSE

/datum/story_arc/proc/check_combat_engaged()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD)
			continue
		if(!is_responder(H))
			continue
		if(H.a_intent == I_HURT)
			return TRUE
	return FALSE

/datum/story_arc/proc/check_response_wiped()
	var/response_total = 0
	var/response_alive = 0
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H))
			continue
		if(!is_mtf(H))
			continue
		response_total++
		if(H.stat != DEAD)
			response_alive++
	return response_total > 0 && response_alive == 0

/datum/story_arc/proc/check_scp_contained(scp_check_id)
	if(isnull(scp_check_id))
		return FALSE
	return story_arc_scp_is_contained(scp_check_id)

/datum/story_arc/proc/check_riot_stage()
	var/datum/dclass_riot/riot = SSdclass_riot?.current_riot
	if(!riot || !riot.riot_active)
		if(stage != STORY_RIOT_RESOLVED)
			complete(STORY_RIOT_RESOLVED)
		return
	if(stage == STORY_RIOT_UNREST && riot.stage >= 2)
		advance_stage(STORY_RIOT_PROTEST)
	if(stage == STORY_RIOT_PROTEST && riot.stage >= 3)
		advance_stage(STORY_RIOT_RIOT)
	if(stage == STORY_RIOT_RIOT && riot.stage >= 4)
		advance_stage(STORY_RIOT_ARMED)

/datum/story_arc/proc/check_goi_stage()
	var/list/operatives = list()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H))
			continue
		if(is_goi_operative(H))
			operatives += H
	var/alive = length(operatives)
	switch(stage)
		if(STORY_GOI_INSERTION)
			if(alive > 0)
				advance_stage(STORY_GOI_INFILTRATION)
		if(STORY_GOI_INFILTRATION)
			if(alive == 0)
				complete(STORY_GOI_REPELLED)
			else if(check_goi_near_containment(operatives))
				advance_stage(STORY_GOI_ASSAULT)
		if(STORY_GOI_ASSAULT)
			if(alive == 0)
				complete(STORY_GOI_REPELLED)
			else if(story_arc_active_breach_count() > 0)
				complete(STORY_GOI_BREACHED)

/datum/story_arc/proc/check_goi_near_containment(list/operatives)
	for(var/mob/living/carbon/human/H in operatives)
		if(QDELETED(H))
			continue
		var/zone = scp_zone_of(get_area(H))
		if(zone in list(SCP_ZONE_LCZ, SCP_ZONE_HCZ))
			return TRUE
	return FALSE

/datum/story_arc/proc/check_outbreak_stage()
	switch(stage)
		if(STORY_OUTBREAK_DETECTED)
			if(check_quarantine_active())
				advance_stage(STORY_OUTBREAK_QUARANTINE)
		if(STORY_OUTBREAK_QUARANTINE)
			if(check_outbreak_resolved())
				complete(STORY_OUTBREAK_CONTAINED)
			else if(check_outbreak_critical())
				advance_stage(STORY_OUTBREAK_CRITICAL)
		if(STORY_OUTBREAK_CRITICAL)
			if(check_outbreak_resolved())
				complete(STORY_OUTBREAK_CONTAINED)

/datum/story_arc/proc/check_quarantine_active()
	if(contagion_tracker && length(contagion_tracker.quarantine_zones))
		return TRUE
	return count_bsl4_infections() > 0

/datum/story_arc/proc/count_bsl4_infections()
	var/count = 0
	if(SSdisease)
		for(var/datum/thing in SSdisease.active_diseases)
			if(istype(thing, /datum/disease/advance/bsl4))
				count++
	return count

/datum/story_arc/proc/check_outbreak_resolved()
	return count_bsl4_infections() == 0

/datum/story_arc/proc/check_outbreak_critical()
	return count_bsl4_infections() >= 3

/datum/story_arc/proc/check_corruption_stage()
	switch(stage)
		if(STORY_CORRUPTION_EXPOSED)
			if(count_corruption_affected() >= 3)
				advance_stage(STORY_CORRUPTION_SPREADING)
		if(STORY_CORRUPTION_SPREADING)
			if(check_scp_contained(scp_id))
				complete(STORY_CORRUPTION_RESISTED)
			else if(count_corruption_affected() >= 8)
				complete(STORY_CORRUPTION_CONSUMED)

/datum/story_arc/proc/count_corruption_affected()
	if(isnull(scp_id) || !story_arc_scp_is_breached(scp_id))
		return 0
	var/atom/scp_atom = story_arc_find_scp_atom(scp_id)
	var/turf/scp_turf = scp_atom ? get_turf(scp_atom) : null
	var/affected = 0
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD)
			continue
		if(scp_turf)
			if(get_dist(get_turf(H), scp_turf) <= 25)
				affected++
		else
			var/zone = scp_zone_of(get_area(H))
			if(zone in list(SCP_ZONE_LCZ, SCP_ZONE_HCZ))
				affected++
	return affected

/datum/story_arc/proc/check_takeover_stage()
	switch(stage)
		if(STORY_TAKEOVER_INTRUSION)
			if(check_takeover_expanding())
				advance_stage(STORY_TAKEOVER_EXPANDING)
		if(STORY_TAKEOVER_EXPANDING)
			if(check_takeover_confronted())
				advance_stage(STORY_TAKEOVER_CONFRONTED)
		if(STORY_TAKEOVER_CONFRONTED)
			if(check_takeover_purged())
				complete(STORY_TAKEOVER_PURGED)
			else if(check_takeover_dominated())
				complete(STORY_TAKEOVER_DOMINATED)

/datum/story_arc/proc/count_unpowered_apcs()
	var/count = 0
	for(var/obj/machinery/apc/APC in SSmachines.machinery)
		if(QDELETED(APC))
			continue
		if(!scp_zone_of(get_area(APC)))
			continue
		if(APC.stat & NOPOWER)
			count++
	return count

/datum/story_arc/proc/check_takeover_expanding()
	return count_unpowered_apcs() >= 5

/datum/story_arc/proc/check_takeover_confronted()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD)
			continue
		var/datum/job/J = H.mind?.assigned_job
		if(!J || !(J.department_flag & (ENG|COM|SEC)))
			continue
		var/zone = scp_zone_of(get_area(H))
		if(zone in list(SCP_ZONE_LCZ, SCP_ZONE_HCZ))
			return TRUE
	return FALSE

/datum/story_arc/proc/check_takeover_purged()
	if(!isnull(scp_id))
		return story_arc_scp_is_contained(scp_id)
	return count_unpowered_apcs() <= 1

/datum/story_arc/proc/check_takeover_dominated()
	return count_unpowered_apcs() >= 15

/proc/story_arc_find_scp_atom(scp_id)
	if(isnull(scp_id))
		return null
	for(var/atom/A in GLOB.SCP_list)
		if(QDELETED(A) || !A.SCP)
			continue
		if("[A.SCP.designation]" == "[scp_id]")
			return A
	return null

/proc/story_arc_scp_is_breached(scp_id)
	if(isnull(scp_id))
		return FALSE
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.scp_instances[scp_id]
		if(instance && instance.containment_status == "breached")
			return TRUE
	var/atom/A = story_arc_find_scp_atom(scp_id)
	if(A && A.SCP && A.SCP.research && A.SCP.research.containment_status == SCP_BREACHED)
		return TRUE
	return FALSE

/proc/story_arc_scp_is_contained(scp_id)
	if(isnull(scp_id))
		return FALSE
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.scp_instances[scp_id]
		if(instance)
			return instance.containment_status == "contained"
	var/atom/A = story_arc_find_scp_atom(scp_id)
	if(A && A.SCP && A.SCP.research)
		return A.SCP.research.containment_status == SCP_CONTAINED
	return FALSE

/proc/story_arc_active_breach_count()
	var/breaches = 0
	if(SSscp_persistence && SSscp_persistence.manager)
		breaches = SSscp_persistence.manager.active_breaches || 0
	if(!breaches && GLOB.scp_research_tracker)
		breaches = length(GLOB.scp_research_tracker.get_active_breaches())
	return breaches

/proc/hook_story_arc_breach(scp_id, atom/scp_atom)
	if(!SSstory_arcs || !SSstory_arcs.manager || isnull(scp_id))
		return null
	if("[scp_id]" == "079")
		hook_story_arc_takeover(scp_id)
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/datum/story_arc/existing = manager.find_arc_by_scp(scp_id, STORY_ARC_BREACH)
	if(existing)
		return existing
	existing = manager.find_arc_by_scp(scp_id, STORY_ARC_CASCADE)
	if(existing)
		return existing
	var/breach_count = length(manager.find_arc_by_type(STORY_ARC_BREACH)) + length(manager.find_arc_by_type(STORY_ARC_CASCADE))
	var/arc_type = breach_count >= 2 ? STORY_ARC_CASCADE : STORY_ARC_BREACH
	var/datum/story_arc/arc = manager.create_arc(arc_type, scp_id)
	if(!arc)
		return null
	var/zone_text = "unknown"
	if(scp_atom)
		var/area/A = get_area(scp_atom)
		if(A)
			zone_text = A.name
	manager.log_timeline(STORY_TIMELINE_BREACH, "Containment breach: SCP-[scp_id] in [zone_text]", null)
	if(arc_type == STORY_ARC_CASCADE)
		manager.log_timeline(STORY_TIMELINE_BREACH, "CASCADE FAILURE: Multiple simultaneous breaches detected.", null)
	return arc

/proc/hook_story_arc_recontained(scp_id, atom/scp_atom = null, list/participants = null)
	if(!SSstory_arcs || !SSstory_arcs.manager || isnull(scp_id))
		return
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/datum/story_arc/arc = manager.find_arc_by_scp(scp_id, STORY_ARC_BREACH)
	if(!arc)
		arc = manager.find_arc_by_scp(scp_id, STORY_ARC_CASCADE)
	if(!arc)
		return
	manager.log_timeline(STORY_TIMELINE_RECONTAINMENT, "SCP-[scp_id] recontained", null)
	if(participants)
		for(var/mob/living/carbon/human/H in participants)
			if(H && H.ckey)
				arc.add_participant(H.ckey)
	else if(scp_atom)
		var/turf/scp_turf = get_turf(scp_atom)
		if(scp_turf)
			for(var/mob/living/carbon/human/H in range(30, scp_turf))
				if(H && H.ckey && H.stat != DEAD)
					arc.add_participant(H.ckey)
	if(arc.stage == STORY_BREACH_DETECTED)
		arc.advance_stage(STORY_BREACH_RESPONSE)
	if(arc.stage == STORY_BREACH_RESPONSE)
		arc.advance_stage(STORY_BREACH_ENGAGED)
	arc.complete(STORY_BREACH_RECONTAINED)

/proc/hook_story_arc_combat(mob/living/carbon/human/fighter, scp_id, damage_dealt = 0, damage_taken = 0)
	if(!SSstory_arcs || !SSstory_arcs.manager || isnull(scp_id))
		return
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	manager.log_timeline(STORY_TIMELINE_COMBAT, "Combat with SCP-[scp_id] - Dealt: [damage_dealt], Taken: [damage_taken]", fighter?.ckey)
	var/datum/story_arc/arc = manager.find_arc_by_scp(scp_id)
	if(arc && fighter && fighter.ckey)
		arc.add_participant(fighter.ckey)

/proc/hook_story_arc_research(researcher_ckey, experiment_name, scp_id, points = 0)
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	manager.log_timeline(STORY_TIMELINE_RESEARCH, "Research: [experiment_name] ([scp_id]) - [points] pts", researcher_ckey)
	if(researcher_ckey && !isnull(scp_id))
		var/datum/story_arc/arc = manager.find_arc_by_scp(scp_id)
		if(arc)
			arc.add_participant(researcher_ckey)

/proc/hook_story_arc_riot(stage)
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return null
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/list/riots = manager.find_arc_by_type(STORY_ARC_RIOT)
	var/datum/story_arc/arc
	if(length(riots))
		arc = riots[1]
	if(!arc)
		arc = manager.create_arc(STORY_ARC_RIOT, "D-Class Riot")
	if(!arc)
		return null
	var/new_stage = STORY_RIOT_UNREST
	switch(stage)
		if(2)
			new_stage = STORY_RIOT_PROTEST
		if(3)
			new_stage = STORY_RIOT_RIOT
		if(4)
			new_stage = STORY_RIOT_ARMED
	arc.advance_stage(new_stage)
	manager.log_timeline(STORY_TIMELINE_RIOT, "D-Class uprising - Stage: [new_stage]", null)
	return arc

/proc/hook_story_arc_riot_end(outcome = STORY_RIOT_RESOLVED)
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/list/riots = manager.find_arc_by_type(STORY_ARC_RIOT)
	if(!length(riots))
		return
	var/datum/story_arc/arc = riots[1]
	manager.log_timeline(STORY_TIMELINE_RIOT, "D-Class uprising ended: [outcome]", null)
	arc.complete(outcome)

/proc/hook_story_arc_goi_raid()
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return null
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/list/raids = manager.find_arc_by_type(STORY_ARC_GOI_RAID)
	var/datum/story_arc/arc
	if(length(raids))
		arc = raids[1]
	if(!arc)
		arc = manager.create_arc(STORY_ARC_GOI_RAID, "Group of Interest")
	if(!arc)
		return null
	manager.log_timeline(STORY_TIMELINE_GOI_RAID, "Group of Interest incursion detected.", null)
	return arc

/proc/hook_story_arc_outbreak()
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return null
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/list/outbreaks = manager.find_arc_by_type(STORY_ARC_OUTBREAK)
	var/datum/story_arc/arc
	if(length(outbreaks))
		arc = outbreaks[1]
	if(!arc)
		arc = manager.create_arc(STORY_ARC_OUTBREAK, "Outbreak")
	if(!arc)
		return null
	manager.log_timeline(STORY_TIMELINE_OUTBREAK, "Outbreak protocol activated.", null)
	return arc

/proc/hook_story_arc_corruption(scp_id)
	if(!SSstory_arcs || !SSstory_arcs.manager || isnull(scp_id))
		return null
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/datum/story_arc/existing = manager.find_arc_by_scp(scp_id, STORY_ARC_CORRUPTION)
	if(existing)
		return existing
	var/datum/story_arc/arc = manager.create_arc(STORY_ARC_CORRUPTION, scp_id)
	if(!arc)
		return null
	manager.log_timeline(STORY_TIMELINE_CORRUPTION, "Anomalous corruption spreading from SCP-[scp_id].", null)
	return arc

/proc/hook_story_arc_takeover(scp_id)
	if(!SSstory_arcs || !SSstory_arcs.manager || isnull(scp_id))
		return null
	var/datum/story_arc_manager/manager = SSstory_arcs.manager
	var/datum/story_arc/existing = manager.find_arc_by_scp(scp_id, STORY_ARC_TAKEOVER)
	if(existing)
		return existing
	var/datum/story_arc/arc = manager.create_arc(STORY_ARC_TAKEOVER, scp_id)
	if(!arc)
		return null
	manager.log_timeline(STORY_TIMELINE_TAKEOVER, "AI takeover attempt from SCP-[scp_id].", null)
	return arc

/proc/hook_story_arc_death(victim_name, cause, zone)
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return
	SSstory_arcs.manager.log_timeline(STORY_TIMELINE_DEATH, "Casualty: [victim_name] - [cause] in [zone]", null)

/proc/hook_story_arc_lockdown(reason, duration)
	if(!SSstory_arcs || !SSstory_arcs.manager)
		return
	SSstory_arcs.manager.log_timeline(STORY_TIMELINE_LOCKDOWN, "Lockdown: [reason] ([duration])", null)

/mob/living/carbon/human/verb/write_journal_entry()
	set name = "Write Journal Entry"
	set category = "IC"
	set desc = "Record a personal journal entry for this shift."
	if(!SSstory_arcs || !SSstory_arcs.manager)
		to_chat(src, SPAN_WARNING("The narrative journal system is unavailable."))
		return
	var/entry_text = input(src, "Journal entry (max [STORY_JOURNAL_MAX_LENGTH] characters):", "Personal Journal", "") as text|null
	if(isnull(entry_text))
		return
	if(!SSstory_arcs.manager.write_journal(src, entry_text))
		to_chat(src, SPAN_WARNING("Unable to record that entry. It may be empty, too long, or you are on cooldown."))
		return
	to_chat(src, SPAN_NOTICE("Journal entry recorded."))

/mob/living/carbon/human/verb/view_journal_entries()
	set name = "View Journal Entries"
	set category = "IC"
	set desc = "Read your recorded journal entries from this shift."
	if(!SSstory_arcs || !SSstory_arcs.manager)
		to_chat(src, SPAN_WARNING("The narrative journal system is unavailable."))
		return
	var/list/entries = SSstory_arcs.manager.get_journal_for(ckey)
	if(!length(entries))
		to_chat(src, SPAN_NOTICE("You have not recorded any journal entries this shift."))
		return
	for(var/list/entry in entries)
		to_chat(src, SPAN_NOTICE("[entry["time_string"]] - [entry["text"]]"))
