/datum/scp
	var/name
	var/designation
	var/classification

	var/metaFlags

	var/min_playercount = 0
	var/min_time = 0

	var/possessed = FALSE
	/// Set TRUE on SCPs that roll their own possession announcement
	/// (flavored lines, custom sounds) so the generic one doesn't double up.
	var/custom_possession_announce = FALSE

	var/atom/parent
	var/manages_containment = FALSE

	//Components

	var/datum/component/memetic/meme_comp

	//Memetic Comp Vars

	///Proc called as an effect from memetic scps
	var/memetic_proc
	///Flags that determine how a memetic scp is detected
	var/memeticFlags
	///Sounds that are considered memetic
	var/list/memetic_sounds

	/// If this SCP can still be examined as normal
	var/regular_examine = FALSE

	/// Research datum tracking this SCP's research progress
	var/datum/scp_research/research
	/// Containment zone datum tracking this SCP's containment status
	var/datum/containment_zone/containment_zone

/datum/scp/New(atom/creation, vName, vClass = SCP_SAFE, vDesg, vMetaFlags)
	GLOB.SCP_list += creation

	name = vName //names are now usually captalized improper descriptors to fit the theme of SCP since people dont just know the scp desg off the bat. As such we need to improper it. TODO: add mental mechanic for foundation workers to see desg instead of name.
	designation = vDesg
	classification = vClass
	metaFlags = vMetaFlags

	parent = creation
	parent.SCP = src

	if(LAZYLEN(name))
		parent.SetName(name)

	if(classification == SCP_SAFE)
		set_faction(parent, MOB_FACTION_NEUTRAL)
	else
		set_faction(parent, FACTION_SCPS)

	if(ismob(parent))
		var/mob/pMob = parent
		if(LAZYLEN(name))
			pMob.fully_replace_character_name(name)
		pMob.status_flags |= NO_ANTAG // Not +=: most SCPs already have NO_ANTAG, and adding it twice cleared it and set NOTARGET.
		pMob.verbs |= /mob/proc/scp_objective_status

	if(metaFlags & SCP_DISABLED)
		log_and_message_staff("Disabled SCP-[designation] spawned and subsequently deleted! Do not spawn disabled SCPs!", location = get_turf(parent))
		qdel(parent)
		return

	RegisterSignal(parent, COMSIG_ATOM_EXAMINED, PROC_REF(OnExamine))
	research = GLOB.scp_research_tracker.register_scp(src)
	// Containment activity system: living entities get a chamber-upkeep
	// datum (resources, integrity, interactions).
	if(ismob(parent) && (metaFlags & SCP_PLAYABLE))
		var/mob/living/pMob2 = parent
		pMob2.setup_containment_system()
		// Forensic holder: SCPs leave anomalous evidence traces for
		// scanner-wielding researchers.
		pMob2.add_forensic_anomaly("scp_" + (LAZYLEN(designation) ? "[designation]" : "unknown"), 50, "[designation]")
	if(LAZYLEN(designation))
		for(var/datum/containment_zone/CZ in GLOB.containment_zones)
			if(!CZ.linked_scp && CZ.scp_designation == designation)
				CZ.link_scp(src)
				break
	onGain()

/datum/scp/Destroy()
	. = ..()
	if(parent)
		GLOB.SCP_list -= parent
		UnregisterSignal(parent, COMSIG_ATOM_EXAMINED)
		if(ismob(parent))
			var/mob/pMob = parent
			pMob.verbs -= /mob/proc/scp_objective_status
	if(research)
		QDEL_NULL(research)
	if(containment_zone)
		containment_zone.linked_scp = null
		containment_zone = null
	parent = null

///Run only after adding appropriate flags for components.
/datum/scp/proc/compInit() //if more comps are added for SCPs, they can be put here
	if(metaFlags & SCP_DISABLED)
		return
	if(metaFlags & SCP_MEMETIC)
		meme_comp = parent.AddComponent(/datum/component/memetic, memeticFlags, memetic_proc, memetic_sounds)

/datum/scp/proc/isCompatible(atom/A)
	return 1

/// Whether movement/containment changes for this SCP should trigger site-wide
/// breach or recontainment alerts. Safe-class subjects, immobile entities,
/// and non-sentient simple animals are handled quietly.
/datum/scp/proc/is_alertable_containment()
	if(classification == SCP_SAFE)
		return FALSE
	if(!parent || QDELETED(parent))
		return FALSE
	if(!istype(parent, /mob/living))
		return FALSE
	var/mob/living/L = parent
	if(L.anchored)
		return FALSE
	if(istype(L, /mob/living/simple_animal) && !(metaFlags & SCP_PLAYABLE))
		return FALSE
	return TRUE

/datum/scp/proc/Remove()
	if(parent)
		onLose()
		parent.TakeComponent(meme_comp)
		parent.SCP = null
		qdel(src)

	else
		qdel(src)

///For when an SCP object is examined, we send the examinee a message about the SCP's designation if they should know what SCP it is.
/datum/scp/proc/OnExamine(datum/source, mob/examinee)
	SIGNAL_HANDLER
	if(!ishuman(examinee))
		return
	var/mob/living/carbon/human/H = examinee
	// Anomalies are immune to each other: an SCP examining itself (or
	// any SCP examining an SCP) must not take exposure sanity damage.
	if(H.SCP)
		return
	// Gazing upon an anomaly is stressful. Keter SCPs are worse.
	if(H.sanity)
		var/exposure_sev = (classification == SCP_KETER) ? 8 : 4
		H.sanity.on_scp_observed(designation, exposure_sev)
	// Codex: record the first observation.
	codex_on_first_examine(H, designation)
	var/datum/job/job = SSjobs.get_by_title(H.job)
	if(job && (job.department_flag & (COM|SCI|SEC)))
		to_chat(examinee, SPAN_CLASS("scp", "You know this is SCP-[designation]!"))

/datum/scp/proc/has_minimum_players()
	// Count players who have actually JOINED the round this round --
	// not lobby connections. Lobby sitters shouldn't satisfy the
	// population requirement for spawning SCPs.
	return length(GLOB.round_player_list) >= min_playercount

/proc/get_scp_population_count()
	return length(GLOB.round_player_list)

/proc/get_scp_active_security_count()
	var/datum/controller/subsystem/foundation_events/foundation = SSfoundation_events
	if(foundation)
		return foundation.get_alive_security_count()
	var/count = 0
	for(var/mob/M in GLOB.player_list)
		if(QDELETED(M) || !M.client || istype(M, /mob/new_player))
			continue
		if(M.stat == DEAD || !ishuman(M))
			continue
		var/mob/living/carbon/human/H = M
		var/datum/job/J = H.mind?.assigned_job
		if(J && (J.department_flag & SEC))
			count++
	return count

/proc/scp_lowpop_override_active()
	var/datum/controller/subsystem/foundation_events/foundation = SSfoundation_events
	return foundation ? foundation.scp_lowpop_override : FALSE

/proc/scp_lowpop_suppression_active()
	if(scp_lowpop_override_active())
		return FALSE
	return get_scp_population_count() < SCP_LOWPOP_THRESHOLD

/proc/scp_autonomous_containment_scale()
	if(scp_lowpop_suppression_active())
		return 0
	return 1

/proc/get_scp_autonomous_threat_cap()
	if(scp_lowpop_override_active())
		return SCP_AUTONOMOUS_THREAT_CAP_MAX
	if(scp_lowpop_suppression_active())
		return 0
	var/pop = get_scp_population_count()
	var/pop_cap = max(1, ceil(pop / 8))
	var/sec_cap = max(1, get_scp_active_security_count())
	return clamp(min(sec_cap, pop_cap), 1, SCP_AUTONOMOUS_THREAT_CAP_MAX)

/proc/scp_is_breached(atom/A)
	if(!A || !A.SCP)
		return FALSE
	if(istype(A, /mob/living/scp))
		var/mob/living/scp/S = A
		return S.breached
	var/datum/scp_research/research = A.SCP.research
	if(!research && GLOB.scp_research_tracker)
		research = GLOB.scp_research_tracker.get_research(A.SCP.designation)
	return research && research.containment_status == SCP_BREACHED

/proc/scp_has_nearby_reacting_player(mob/living/scp_mob, react_range = 15)
	if(!scp_mob)
		return FALSE
	for(var/mob/living/carbon/human/H in range(react_range, scp_mob))
		if(H == scp_mob || !H.client || H.stat == DEAD || H.SCP)
			continue
		return TRUE
	return FALSE

/proc/scp_can_run_autonomous_ai(mob/living/M)
	if(!istype(M) || !M.SCP)
		return TRUE
	if(M.client)
		return FALSE
	if(scp_lowpop_override_active())
		return TRUE
	if(M.SCP.classification == SCP_SAFE)
		return M.SCP.has_minimum_players()
	if(scp_lowpop_suppression_active())
		return scp_has_nearby_reacting_player(M)
	if(!M.SCP.has_minimum_players())
		return scp_has_nearby_reacting_player(M)
	var/datum/storyteller_policy/policy = SSintensity_director ? SSintensity_director.policy : null
	if(policy && !policy.allow_automatic_containment_threats)
		return FALSE
	var/cap = get_scp_autonomous_threat_cap()
	if(cap <= 0)
		return FALSE
	var/used = 0
	var/seen_self = FALSE
	for(var/atom/A in GLOB.SCP_list)
		if(!isliving(A))
			continue
		var/mob/living/L = A
		if(!L.SCP || L.SCP.classification == SCP_SAFE || L.stat == DEAD)
			continue
		if(L.client)
			used++
			continue
		if(!L.SCP.has_minimum_players())
			continue
		if(!L.ai_controller && !L.ai_holder)
			continue
		if(A == M)
			seen_self = TRUE
			continue
		if(!seen_self)
			used++
	if(!seen_self)
		return FALSE
	return used < cap

/proc/scp_can_autonomously_breach(atom/A, forced = FALSE)
	if(!A || !A.SCP)
		return FALSE
	if(forced)
		return TRUE
	if(A.SCP.classification == SCP_SAFE)
		return FALSE
	var/mob/living/M = A
	if(M && M.client)
		return TRUE
	if(scp_lowpop_override_active())
		return TRUE
	if(scp_lowpop_suppression_active())
		return FALSE
	if(!A.SCP.has_minimum_players())
		return FALSE
	var/datum/storyteller_policy/policy = SSintensity_director ? SSintensity_director.policy : null
	if(policy && !policy.allow_automatic_containment_threats)
		return FALSE
	if(scp_autonomous_containment_scale() <= 0)
		return FALSE
	if(!scp_is_breached(A))
		var/cap = get_scp_autonomous_threat_cap()
		if(cap <= 0)
			return FALSE
		var/used = 0
		for(var/atom/Other in GLOB.SCP_list)
			if(Other == A || !isliving(Other))
				continue
			var/mob/living/L = Other
			if(!L.SCP || L.SCP.classification == SCP_SAFE || L.stat == DEAD)
				continue
			if(L.client || scp_is_breached(Other))
				used++
			else if((L.ai_controller || L.ai_holder) && L.SCP.has_minimum_players())
				used++
			if(used >= cap)
				return FALSE
	return TRUE

/datum/scp/proc/record_possession_join(mob/observer/ghost/possessor)
	// A ghost possessing an SCP becomes a round participant.
	if(!possessor?.ckey)
		return
	if(!(possessor in GLOB.round_player_list))
		GLOB.round_player_list += possessor

/// Generic takeover announcement, fired by every possession flow once the
/// ckey transfer succeeds. Facility staff learn the anomaly just woke up.
/datum/scp/proc/announce_possession()
	if(custom_possession_announce || !(metaFlags & SCP_PLAYABLE))
		return
	// Keter/Euclid get a real alarm; Safe/roleplay oddities get a passive
	// containment-system note instead of a full alert.
	var/class_line
	switch(classification)
		if(SCP_KETER)
			class_line = "PERIMETER ALERT"
		if(SCP_EUCLID)
			class_line = "Containment Advisory"
		else
			class_line = "Containment System"
	priority_announcement.Announce(
		"Automated containment system ([class_line]): anomalous activity signature detected in the SCP-[designation] containment zone. On-site personnel are advised to verify containment status.",
		"SCP-[designation] Activity",
		(classification == SCP_KETER) ? 'sounds/effects/siren.ogg' : null
	)
	log_game("SCP-[designation] was taken over by a player; announcement sent.")

/datum/scp/proc/onGain()

/datum/scp/proc/onLose()

/atom/proc/canBeSCP(datum/scp/SCP_)
	return SCP_.isCompatible(src)

/atom/proc/scp_possession_occupied()
	if(ismob(src))
		var/mob/M = src
		return (M.client || M.key) ? TRUE : FALSE
	return TRUE

/datum/scp/proc/is_held()
	if(!possessed || !parent)
		return FALSE
	return parent.scp_possession_occupied()

// Chat for SCP
/client/verb/scp_say(message as text)
	set category = "OOC"
	set name = "SCP say"
	if(src.mob in GLOB.SCP_list)
		for(var/mob/A in GLOB.SCP_list)
			if(A.client)
				to_chat(A, SPAN_DANGER("<B><strong>[src.mob]:</strong></B> <span class='message linkify'>[message]</span>"))
	else
		to_chat(src, SPAN_WARNING("You must be SCP!"))
		return

/atom/proc/do_possession(mob/observer/ghost/possessor)
	return 0
