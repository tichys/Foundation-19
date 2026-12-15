SUBSYSTEM_DEF(afk_protection)
	name = "AFK Protection"
	wait = 60 SECONDS
	priority = SS_PRIORITY_INACTIVITY
	flags = SS_BACKGROUND
	var/afk_threshold = 10 MINUTES
	var/warning_interval = 5 MINUTES
	var/list/afk_warnings = list()

/datum/controller/subsystem/afk_protection/Initialize()
	log_game("AFK Protection: initialized with threshold [afk_threshold / (1 MINUTES)] minutes")
	return ..()

/datum/controller/subsystem/afk_protection/fire()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || !H.client || !H.ckey)
			continue
		if(H.stat == DEAD)
			continue
		if(!isnull(GLOB.admin_datums[H.ckey]))
			continue
		if(H.client.inactivity < afk_threshold)
			afk_warnings -= H.ckey
			continue
		var/warning_count = afk_warnings[H.ckey] || 0
		if(warning_count == 0)
			afk_warnings[H.ckey] = 1
			to_chat(H, SPAN_WARNING("You have been inactive for [round(H.client.inactivity / (1 MINUTES))] minutes. You will be moved to cryosleep in [round(warning_interval / (1 MINUTES))] minutes if you remain AFK."))
			log_game("AFK Protection: warning sent to [H.ckey] (inactive [round(H.client.inactivity / (1 MINUTES))] min)")
		else if(H.client.inactivity >= afk_threshold + (warning_interval * warning_count))
			cryosleep_player(H)

/datum/controller/subsystem/afk_protection/proc/cryosleep_player(mob/living/carbon/human/H)
	if(!H || !H.client)
		return
	to_chat(H, SPAN_NOTICE("<b>You have been moved to cryosleep due to inactivity.</b>"))
	log_game("AFK Protection: [H.ckey] moved to cryosleep after [round(H.client.inactivity / (1 MINUTES))] minutes AFK")
	message_admins("[key_name(H)] was auto-cryoslept for AFK ([round(H.client.inactivity / (1 MINUTES))] minutes).")
	afk_warnings -= H.ckey
	if(H.mind && H.mind.assigned_job)
		var/datum/job/job = H.mind.assigned_job
		job.clear_slot()
	H.ghostize(FALSE)
	if(!QDELETED(H))
		qdel(H)

/datum/controller/subsystem/afk_protection/proc/get_status()
	return list(
		"afk_threshold" = afk_threshold,
		"warning_count" = length(afk_warnings),
		"afk_players" = afk_warnings.Copy(),
	)
