

var/list/scp_breach_cooldown = list()

/proc/hook_scp_breach(designation, atom/scp_atom)
	if(!designation)
		return FALSE

	if(scp_atom && scp_atom.SCP && scp_atom.SCP.classification == SCP_SAFE)
		return FALSE
	if(scp_atom && scp_atom.SCP && !scp_atom.SCP.is_alertable_containment())
		return FALSE

	if(scp_breach_cooldown[designation] && world.time < scp_breach_cooldown[designation])
		return FALSE

	// Don't double-fire if persistence already knows about this breach
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.get_instance(designation)
		if(instance && instance.containment_status == "breached")
			return FALSE

	scp_breach_cooldown[designation] = world.time + 5 MINUTES

	var/breach_zone = "unknown"
	if(scp_atom)
		var/area/A = get_area(scp_atom)
		breach_zone = A ? A.name : "unknown"
		var/zone_tag = scp_zone_of(A)
		if(zone_tag)
			trigger_zone_breach_lighting(zone_tag)

	log_game("SCP Breach: [designation] at [scp_atom ? get_area_name(scp_atom) : "unknown"]")
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("breach_[designation]", -8, "all", 5 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Security", -2, "containment_breach")

	// Breach aftermath record (repair/decon/debrief loop)
	if(SSbreach_aftermath)
		SSbreach_aftermath.on_breach(designation, breach_zone, scp_atom)

	// Persistence bookkeeping
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.get_instance(designation)
		if(!instance)
			instance = new /datum/scp_instance(designation, scp_atom)
			SSscp_persistence.manager.scp_instances[designation] = instance
		instance.containment_status = "breached"
		instance.containment_health = 0
		instance.last_breach = world.time
		instance.times_breached_total++
		instance.add_breach_record(breach_zone)
		SSscp_persistence.manager.active_breaches++
		SSscp_persistence.manager.global_containment_stability = max(0, SSscp_persistence.manager.global_containment_stability - 10)

	// Site-wide announcement -- Safe-class containment drift is routine
	// business for the Foundation, so those get logged, not sirened.
	// Keter/Euclid still announce site-wide; Safe appears in research
	// records and on monitors only.
	var/is_keter = FALSE
	var/is_safe = FALSE
	if(scp_atom && scp_atom.SCP)
		is_keter = (scp_atom.SCP.classification == SCP_KETER)
		is_safe = (scp_atom.SCP.classification == SCP_SAFE)
	if(!is_safe)
		priority_announcement.Announce(
			"Containment breach detected in [breach_zone]. SCP-[designation][is_keter ? " (Keter-class)" : ""] is no longer in its designated containment zone. All personnel are advised to exercise caution.",
			"SCP-[designation] Containment Breach Alert",
			'sounds/effects/siren.ogg'
		)

	// Codex: anyone nearby records the breach observation.
	if(scp_atom)
		for(var/mob/living/carbon/human/H in range(9, scp_atom))
			if(H.ckey)
				codex_on_breach(designation, H)

	// NOTE: security escalation is owned by SSscp_security (containment/security_integration.dm)
	// which reacts to the same COMSIG_CONTAINMENT_BREACH signal -- no duplicate escalation here.

	// SCP behaviour: a loose anomaly becomes agitated and actively hunts.
	if(istype(scp_atom, /mob/living))
		var/mob/living/scp_mob = scp_atom
		scp_mob.scp_set_agitated(2 MINUTES)
	hook_story_arc_breach(designation, scp_atom)
	goi_notify("scp_breach", list("designation" = designation))
	return TRUE

/proc/hook_scp_recontained(designation, atom/scp_atom)
	if(!designation)
		return FALSE
	if(scp_atom && scp_atom.SCP && scp_atom.SCP.classification == SCP_SAFE)
		return FALSE
	if(scp_atom && scp_atom.SCP && !scp_atom.SCP.is_alertable_containment())
		return FALSE
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.get_instance(designation)
		if(instance)
			instance.mark_recontained()
			SSscp_persistence.manager.calculate_global_metrics()
			SSscp_persistence.manager.save_scp_data()
	log_game("SCP Recontained: [designation]")
	if(scp_atom)
		var/zone_tag = scp_zone_of(get_area(scp_atom))
		if(zone_tag)
			conditional_restore_zone_lighting(zone_tag)
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("recontained_[designation]", 10, "all", 3 MINUTES, 0)
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Security", 3, "recontainment")
		SSdepartment_reputation.adjust_reputation("Science", 2, "recontainment")
		SSdepartment_reputation.record_interaction("Security", "Science", "recontainment", TRUE)
	if(SSbreach_aftermath)
		SSbreach_aftermath.on_recontained(designation)
	priority_announcement.Announce(
		"SCP-[designation] has been successfully returned to containment. Site personnel stand down to standard alert posture.",
		"SCP-[designation] Recontainment Confirmed"
	)
	// SCP behaviour: calmed down and sent back toward its chamber.
	if(istype(scp_atom, /mob/living))
		var/mob/living/scp_mob = scp_atom
		scp_mob.scp_clear_agitation()
		if(scp_mob.ai_holder)
			scp_mob.ai_holder.go_home()
	if(istype(scp_atom, /mob/living/scp))
		var/mob/living/scp/base_scp = scp_atom
		base_scp.breached = FALSE
		base_scp.containment_status = "contained"
		if(base_scp.containment_integrity < 50)
			base_scp.containment_integrity = 50
	if(SScontainment_integrity)
		SScontainment_integrity.reset_generic_pressure(designation)
	hook_story_arc_recontained(designation, scp_atom)
	goi_notify("scp_recontained", list("designation" = designation))
	return TRUE

/proc/hook_scp_interaction(a, b, c, list/data = null)
	var/designation
	var/mob/actor
	var/summary
	if(istext(a))
		designation = a
		actor = ismob(b) ? b : null
		summary = c
	else if(ismob(a))
		actor = a
		designation = b
		summary = c
	if(!designation)
		return FALSE
	goi_notify("scp_interaction", list("designation" = designation, "actor" = actor, "summary" = summary))
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.get_instance(designation)
		if(instance && actor)
			instance.add_interaction_record(actor.ckey || actor.name, summary)
			return TRUE
	return FALSE

/proc/scp_award_research(scp_id, amount, source = "interaction")
	if(!scp_id || amount <= 0)
		return FALSE
	if(!GLOB.scp_research_tracker)
		return FALSE
	var/datum/scp_research/R = GLOB.scp_research_tracker.get_research(scp_id)
	if(!R)
		return FALSE
	R.add_research_points(amount, "hook_[source]")
	return TRUE

/proc/hook_scp_terminated(designation, atom/scp_atom)
	if(!designation)
		return FALSE
	if(SSscp_persistence && SSscp_persistence.manager)
		var/datum/scp_instance/instance = SSscp_persistence.manager.get_instance(designation)
		if(instance)
			instance.containment_status = "terminated"
			instance.current_state = "dead"
			SSscp_persistence.manager.calculate_global_metrics()
	log_game("SCP Terminated: [designation]")
	priority_announcement.Announce(
		"SCP-[designation] has been terminated. Site command has been notified for contingency review.",
		"SCP-[designation] Termination Report"
	)
	goi_notify("scp_terminated", list("designation" = designation))
	return TRUE

/proc/hook_scp_recontainment(scp_id, list/participants)
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, 15, "recontainment")
	if(SSfacility_morale)
		SSfacility_morale.add_morale_modifier("recontainment_[scp_id]", 8, "all", 3 MINUTES, 0)
	goi_notify("scp_recontainment", list("designation" = scp_id, "participants" = participants))
	return TRUE

/proc/hook_scp_combat(mob/living/carbon/human/fighter, scp_id, damage_dealt = 0, damage_taken = 0)
	if(!scp_id)
		return FALSE
	var/points = round((damage_dealt + damage_taken) / 10)
	scp_award_research(scp_id, max(1, points), "combat")
	hook_story_arc_combat(fighter, scp_id, damage_dealt, damage_taken)
	goi_notify("scp_combat", list("designation" = scp_id, "actor" = fighter, "damage" = damage_dealt + damage_taken))
	return TRUE

/proc/hook_scp_care(mob/living/carbon/human/caregiver, scp_id, care_type = "standard")
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, 5, "care")
	goi_notify("scp_care", list("designation" = scp_id, "actor" = caregiver))
	return TRUE

/proc/hook_scp_research(mob/living/carbon/human/researcher, scp_id, research_type = "general")
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, 10, "research")
	hook_story_arc_research(researcher?.ckey, research_type, scp_id, 10)
	goi_notify("scp_research", list("designation" = scp_id, "actor" = researcher))
	return TRUE

/proc/hook_scp_experiment(mob/living/carbon/human/researcher, scp_id, experiment_type)
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, 20, "experiment")
	goi_notify("scp_experiment", list("designation" = scp_id, "actor" = researcher))
	return TRUE

/proc/hook_scp_observation(mob/living/carbon/human/observer, scp_id)
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, 2, "observation")
	goi_notify("scp_observation", list("designation" = scp_id, "actor" = observer))
	return TRUE

/proc/hook_scp_communication(mob/living/carbon/human/speaker, scp_id, message = "")
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, 3, "communication")
	goi_notify("scp_communication", list("designation" = scp_id, "actor" = speaker))
	return TRUE

/proc/hook_scp_exploration(mob/living/carbon/human/explorer, scp_id, depth = 0, duration = 0)
	if(!scp_id)
		return FALSE
	scp_award_research(scp_id, max(1, round(depth)), "exploration")
	goi_notify("scp_exploration", list("designation" = scp_id, "actor" = explorer, "depth" = depth, "duration" = duration))
	return TRUE

/proc/hook_scp_damage(scp_id, damage_percent)
	if(!scp_id)
		return FALSE
	return TRUE
