// Command directives: a single RP directive is chosen at world init and
// announced at roundstart to steer Site Command's priorities for the shift.
// Displayed on modular computers via the "Facility Directives" program.

/datum/directive
	var/name = "Standard Operations"
	var/description = "Continue standard site operations in accordance with Foundation protocol."
	var/list/objectives = list()

/datum/directive/containment
	name = "Containment Priority"
	description = "This shift has been flagged for heightened containment vigilance under orders of the Board's Directive. Security and containment personnel are to prioritize the integrity of all containment cells and the safety of Foundation personnel over non-critical tasks."
	objectives = list(
		"Maintain the containment of all anomalous entities.",
		"Verify blast doors and run containment-cell integrity checks.",
		"Report any breach, anomaly, or D-class irregularity to Site Command at once.",
	)

/datum/directive/research
	name = "Anomalous Research Priority"
	description = "The O5 Council has authorized an emphasis on scientific advancement this shift. Anomalous research is permitted within Foundation ethics guidelines, with D-class testing coordinated through Security. Do not permit cross-contamination between projects."
	objectives = list(
		"Advance active anomalous-research projects and document all findings.",
		"Coordinate D-class testing with Security to maintain control.",
		"Submit a progress summary to Site Command before shift end.",
	)

/datum/directive/security
	name = "MTF Readiness"
	description = "Site Command has raised the security posture for this shift. Mobile Task Force assets are to stand ready, checkpoints are to be enforced, and unexplained movement is to be treated as hostile until positively cleared."
	objectives = list(
		"Verify the credentials of all personnel in restricted sectors.",
		"Maintain armory and MTF deployment readiness.",
		"Escalate credible threats to Site Command immediately.",
	)

/datum/directive/cognitohazard
	name = "Cognitohazard Vigilance"
	description = "Recent memetic and cognitohazardous activity has been detected at this site. Personnel are to screen for anomalous influence, restrict access to infohazardous materials, and treat unusual behavior as a potential containment concern."
	objectives = list(
		"Screen personnel for memetic or cognitohazardous influence.",
		"Restrict access to infohazardous and memetic materials.",
		"Report any behavioral anomalies to Site Command and Medical.",
	)

/datum/directive/engineering
	name = "Containment Grid Integrity"
	description = "Site Command has flagged degraded containment infrastructure. Engineering is to prioritize reactor stability, redundant power, and atmospheric integrity in containment sectors, as any grid failure risks a cascade of containment breaches."
	objectives = list(
		"Repair containment-grid damage and restore redundant power.",
		"Ensure atmospheric and life-support integrity in containment sectors.",
		"Report any risk of containment-grid failure to Site Command.",
	)

/datum/directive/medical
	name = "Personnel Psychological Wellness"
	description = "Elevated psychological stress has been detected among site personnel. Medical and psychological staff are to conduct screenings, maintain medical supplies, and watch for signs of anomalous or cognitohazardous influence."
	objectives = list(
		"Conduct routine personnel psychological and medical screenings.",
		"Maintain adequate medical supplies and on-call staffing.",
		"Report public-health and psychological concerns to Site Command.",
	)

/datum/directive/logistics
	name = "Anomalous Logistics"
	description = "Site Command has directed that supply and logistics be streamlined this shift. Coordinate requisitions, anomalous-material exports, and containment resupply to keep the site operating at peak efficiency."
	objectives = list(
		"Process requisitions and export bounties promptly.",
		"Keep containment and security supplies well stocked.",
		"Report logistics shortfalls to Site Command.",
	)

SUBSYSTEM_DEF(directives)
	name = "Directives"
	flags = SS_NO_FIRE

	/// The directive selected for this shift.
	var/datum/directive/current
	/// Pool of directive types to choose from.
	var/list/directive_types = list(
		/datum/directive/containment,
		/datum/directive/research,
		/datum/directive/security,
		/datum/directive/cognitohazard,
		/datum/directive/engineering,
		/datum/directive/medical,
		/datum/directive/logistics,
	)

/datum/controller/subsystem/directives/Initialize()
	. = ..()
	select_directive()
	if(SSticker)
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(announce_directive)))

/datum/controller/subsystem/directives/proc/select_directive()
	var/directive_type = pick(directive_types)
	current = new directive_type()

/datum/controller/subsystem/directives/proc/announce_directive()
	if(!current)
		return
	// priority_announce() html-encodes the body and renders the title header
	// itself, so pass plain text with newlines (the chat panel is pre-wrap).
	var/list/lines = list()
	lines += current.description
	for(var/objective in current.objectives)
		lines += "- [objective]"
	if(SSstation_goals)
		SSstation_goals.ensure_goal()
		var/objective_line = SSstation_goals.get_objective_line()
		if(objective_line)
			lines += "Site Objective - [objective_line]"
	lines += "Secure. Contain. Protect."
	priority_announce(jointext(lines, "\n"), "Site Command Directive - [current.name]", ANNOUNCER_DEFAULT, do_not_modify = TRUE)
