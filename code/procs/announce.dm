/var/datum/announcement/priority/priority_announcement = new(do_log = 0)
/var/datum/announcement/priority/command/command_announcement = new(do_log = 0, do_newscast = 1)
/var/datum/announcement/minor/minor_announcement = new(new_sound = 'sounds/AI/commandreport.ogg',)

/datum/announcement
	var/title = "Attention"
	var/announcer = ""
	var/log = 0
	var/sound
	var/newscast = 0
	var/channel_name = "Announcements"
	var/announcement_type = "Announcement"

/datum/announcement/priority
	title = "Priority Announcement"
	announcement_type = "Priority Announcement"

/datum/announcement/priority/security
	title = "Security Announcement"
	announcement_type = "Security Announcement"

/datum/announcement/New(do_log = 0, new_sound = null, do_newscast = 0)
	sound = new_sound
	log = do_log
	newscast = do_newscast

/datum/announcement/priority/command/New(do_log = 1, new_sound = 'sounds/misc/notice2.ogg', do_newscast = 0)
	..(do_log, new_sound, do_newscast)
	title = "[GLOB.using_map.boss_name] Update"
	announcement_type = "[GLOB.using_map.boss_name] Update"

/datum/announcement/proc/Announce(message as text, new_title = "", new_sound = null, do_newscast = newscast, msg_sanitized = 0, zlevels = GLOB.using_map.contact_levels)
	if(!message)
		return
	var/message_title = new_title ? new_title : title
	var/message_sound = new_sound ? new_sound : sound

	if(!msg_sanitized)
		message = sanitize(message, extra = 0)
	message_title = sanitizeSafe(message_title)

	var/msg = FormMessage(message, message_title)
	for(var/mob/M in GLOB.player_list)
		if((get_z(M) in (zlevels | GLOB.using_map.admin_levels)) && !istype(M,/mob/new_player) && M.can_hear())
			to_chat(M, msg)
			if(message_sound && M.client && M.client.get_preference_value(/datum/client_preference/play_announcement_sfx) == GLOB.PREF_YES)
				sound_to(M, message_sound)

	if(do_newscast)
		NewsCast(message, message_title, zlevels)

	if(log)
		log_say("[key_name(usr)] has made \a [announcement_type]: [message_title] - [message] - [announcer]")
		message_staff("[key_name_admin(usr)] has made \a [announcement_type].", 1)

/datum/announcement/proc/FormMessage(message as text, message_title as text)
	. = "<h2 class='alert'>[message_title]</h2>"
	. += "<br><span class='alert'>[message]</span>"
	if (announcer)
		. += "<br><span class='alert'> -[html_encode(announcer)]</span>"

/datum/announcement/minor/FormMessage(message as text, message_title as text)
	. = "<b>[message]</b>"

/datum/announcement/priority/FormMessage(message as text, message_title as text)
	. = "<h1 class='alert'>[message_title]</h1>"
	. += "<br><span class='alert'>[message]</span>"
	if(announcer)
		. += "<br><span class='alert'> -[html_encode(announcer)]</span>"
	. += "<br>"

/datum/announcement/priority/command/FormMessage(message as text, message_title as text)
	. = "<h1 class='alert'>[GLOB.using_map.boss_name] Update</h1>"
	if (message_title)
		. += "<br><h2 class='alert'>[message_title]</h2>"

	. += "<br><span class='alert'>[message]</span><br>"
	. += "<br>"

/datum/announcement/priority/security/FormMessage(message as text, message_title as text)
	. = "<font size=4 color='red'>[message_title]</font>"
	. += "<br><font color='red'>[message]</font>"

/datum/announcement/proc/NewsCast(message as text, message_title as text, zlevels)
	if(!newscast)
		return

	var/datum/news_announcement/news = new
	news.channel_name = channel_name
	news.author = announcer
	news.message = message
	news.message_type = announcement_type
	news.can_be_redacted = 0
	announce_newscaster_news(news, zlevels)

/proc/GetNameAndAssignmentFromId(obj/item/card/id/I)
	// Format currently matches that of newscaster feeds: Registered Name (Assigned Rank)
	return I.assignment ? "[I.registered_name] ([I.assignment])" : I.registered_name

/proc/ion_storm_announcement(list/affecting_z)
	command_announcement.Announce("A period of anomalous activity has been detected near [station_name()].  Please monitor all electronic equipment for malfunctions.", "[station_name()] Sensor Array", zlevels = affecting_z)

/proc/AnnounceArrival(mob/living/carbon/human/character, datum/job/job, join_message)
	if(!istype(job) || !job.announced)
		return
	if (GAME_STATE != RUNLEVEL_GAME)
		return
	var/rank = job.title
	if(character.mind.role_alt_title)
		rank = character.mind.role_alt_title

	// TODO: broadcast emails as well
	AnnounceArrivalSimple(character.real_name, rank, join_message, get_announcement_frequency(job))

/proc/AnnounceArrivalSimple(name, rank = "visitor", join_message = "has arrived on the [station_name()]", frequency)
	GLOB.global_announcer.autosay("[name], [rank], [join_message].", "Arrivals Announcement Computer", frequency)

/proc/get_announcement_frequency(datum/job/job)
	// During a containment breach all jobs are announced on main frequency.
	var/decl/security_state/security_state = decls_repository.get_decl(GLOB.using_map.security_state)
	if (security_state.current_security_level_is_same_or_higher_than(security_state.high_security_level))
		return "Common"

	if(job.department_flag & (COM | CIV | MSC | REP))
		return "Common"
	if(job.department_flag & SUP)
		return "Supply"
	if(job.department_flag & SPT)
		return "Command"
	if(job.department_flag & SEC)
		return "Security"
	if(job.department_flag & ENG)
		return "Engineering"
	if(job.department_flag & MED)
		return "Medical"
	if(job.department_flag & SCI)
		return "Science"
	if(job.department_flag & SRV)
		return "Service"
	if(job.department_flag & EXP)
		return "Exploration"
	return "Common"

GLOBAL_DATUM_INIT(centcom_announcer, /datum/centcom_announcer, new /datum/centcom_announcer/default)

/**
 * Create a priority announcement sent to players on the contact levels.
 *
 * text - The body of the announcement
 * title - The header line of the announcement
 * sound_type - An ANNOUNCER_* key resolved through the announcer datum, or a
 *   raw sound file. ANNOUNCER_DEFAULT plays the announcer's command report sound.
 * do_not_modify - When TRUE the announcer's custom_alert_message (if any) is skipped.
 * send_to_newscaster - Also post the message to the newscaster feed.
 */
/proc/priority_announce(text = "", title = "", sound_type = ANNOUNCER_DEFAULT, do_not_modify = FALSE, send_to_newscaster = FALSE, list/zlevels)
	if(!text)
		return

	if(isnull(zlevels))
		zlevels = GLOB.using_map.contact_levels

	var/announcement = "<h1 class='alert'>[html_encode(title ? title : "Priority Announcement")]</h1>"

	// If the announcer overrides alert messages, use that message instead.
	if(GLOB.centcom_announcer.custom_alert_message && !do_not_modify)
		announcement += GLOB.centcom_announcer.custom_alert_message
	else
		announcement += "<br><span class='alert'>[html_encode(text)]</span>"
	announcement += "<br>"

	var/sound/sound2use
	if(istype(sound_type, /sound))
		sound2use = sound_type
	else if(istext(sound_type))
		sound2use = GLOB.centcom_announcer.event_sounds[sound_type]
		if(isnull(sound2use))
			switch(sound_type)
				if(ANNOUNCER_DEFAULT, ANNOUNCER_CENTCOM)
					sound2use = GLOB.centcom_announcer.get_rand_report_sound()
				if(ANNOUNCER_ATTENTION)
					sound2use = GLOB.centcom_announcer.get_rand_alert_sound()
				if(ANNOUNCER_ALERT)
					sound2use = 'sounds/misc/notice2.ogg'
				else
					sound2use = 'sounds/AI/daedalus/commandreport.ogg'

	for(var/mob/M in GLOB.player_list)
		if((get_z(M) in zlevels) && !istype(M, /mob/new_player) && M.can_hear())
			to_chat(M, announcement)
			if(sound2use && M.client && M.client.get_preference_value(/datum/client_preference/play_announcement_sfx) == GLOB.PREF_YES)
				sound_to(M, sound2use)

	if(send_to_newscaster)
		var/datum/news_announcement/news = new
		news.channel_name = "Foundation Command"
		news.author = command_name()
		news.message = text
		news.message_type = title ? title : "Priority Announcement"
		news.can_be_redacted = 0
		announce_newscaster_news(news, zlevels)

/**
 * Send a command report: prints it at all communications consoles and
 * optionally announces a notice that something arrived. The report body is
 * visible on the communications console.
 */
/proc/print_command_report(text = "", title = null, announce = TRUE)
	if(!title)
		title = "Classified [command_name()] Update"

	if(announce)
		priority_announce(
			"A report has been downloaded and printed out at all communication consoles.",
			"Incoming Classified Message",
			ANNOUNCER_CENTCOM,
			do_not_modify = TRUE
		)

	post_comm_message(title, text)
	log_say("Command report printed: [title] - [text]")

