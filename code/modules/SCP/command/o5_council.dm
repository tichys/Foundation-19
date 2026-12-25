GLOBAL_DATUM_INIT(o5_council, /datum/o5_council, new)

/datum/o5_council
	var/next_announcement = 0
	var/announcement_cooldown = 60 SECONDS

/datum/o5_council/proc/is_o5(mob/living/user)
	if(!user)
		return FALSE
	if(check_rights(R_ADMIN, FALSE, user.client))
		return TRUE
	var/title = user.job
	if(title)
		if(findtext(lowertext(title), "o5"))
			return TRUE
		var/datum/job/job = SSjobs.get_by_title(title)
		if(job)
			if(job.department_flag & COM)
				return TRUE
	return FALSE

/datum/o5_council/proc/emergency_announcement(mob/living/user, message)
	if(!is_o5(user) || !message)
		return FALSE
	if(world.time < next_announcement)
		to_chat(user, SPAN_WARNING("The O5 transmission channel is still recharging."))
		return FALSE
	next_announcement = world.time + announcement_cooldown
	priority_announcement.Announce(message, "O5 COUNCIL TRANSMISSION")
	log_game("[key_name(user)] issued an O5 emergency announcement: [message]")
	message_admins("[key_name_admin(user)] issued an O5 emergency announcement.")
	return TRUE

/datum/o5_council/proc/authorize_lockdown(mob/living/user, reason)
	if(!is_o5(user))
		return FALSE
	if(SSfacility_lockdown.lockdown_state != "none")
		to_chat(user, SPAN_WARNING("A facility lockdown is already active."))
		return FALSE
	SSfacility_lockdown.initiate_lockdown("full", reason || "Ordered by site command.", user)
	log_game("[key_name(user)] authorized a facility-wide lockdown.")
	return TRUE

/datum/o5_council/proc/lift_lockdown(mob/living/user)
	if(!is_o5(user))
		return FALSE
	if(!SSfacility_lockdown.lift_lockdown(user))
		to_chat(user, SPAN_WARNING("No facility lockdown is currently active."))
		return FALSE
	return TRUE

/datum/o5_council/proc/emergency_redeployment(mob/living/user)
	if(!is_o5(user))
		return FALSE
	SSfacility_lockdown.lift_lockdown(user)
	scp_set_security_level(SEC_LEVEL_GREEN)
	priority_announcement.Announce("EMERGENCY REDEPLOYMENT ORDERED. ALL PERSONNEL STAND DOWN AND RETURN TO ASSIGNED POSTS. CONTAINMENT TEAMS REPORT STATUS.", "O5 COUNCIL TRANSMISSION")
	log_game("[key_name(user)] ordered an emergency redeployment.")
	message_admins("[key_name_admin(user)] ordered an emergency redeployment.")
	return TRUE

/client/proc/o5_emergency_announcement()
	set name = "O5: Emergency Announcement"
	set category = "O5 Command"
	set desc = "Broadcast a site-wide message under O5 authority."
	if(!check_rights(R_ADMIN))
		return
	if(!GLOB.o5_council || !GLOB.o5_council.is_o5(mob))
		to_chat(mob, SPAN_WARNING("You do not hold O5 command authority."))
		return
	var/message = tgui_input_text(mob, "Message to broadcast site-wide:", "O5 Emergency Announcement", "", 500)
	if(!message)
		return
	GLOB.o5_council.emergency_announcement(mob, message)

/client/proc/o5_authorize_lockdown()
	set name = "O5: Initiate Lockdown"
	set category = "O5 Command"
	set desc = "Authorize a facility-wide lockdown."
	if(!check_rights(R_ADMIN))
		return
	if(!GLOB.o5_council || !GLOB.o5_council.is_o5(mob))
		to_chat(mob, SPAN_WARNING("You do not hold O5 command authority."))
		return
	var/confirm = tgui_alert(mob, "Initiate a facility-wide lockdown?", "O5 Authorization", list("Authorize", "Cancel"))
	if(confirm != "Authorize")
		return
	var/reason = tgui_input_text(mob, "Reason for lockdown:", "O5 Authorization", "Site command directive.", 120)
	GLOB.o5_council.authorize_lockdown(mob, reason)

/client/proc/o5_lift_lockdown()
	set name = "O5: Lift Lockdown"
	set category = "O5 Command"
	set desc = "Rescind a facility-wide lockdown."
	if(!check_rights(R_ADMIN))
		return
	if(!GLOB.o5_council || !GLOB.o5_council.is_o5(mob))
		to_chat(mob, SPAN_WARNING("You do not hold O5 command authority."))
		return
	var/confirm = tgui_alert(mob, "Lift the current facility lockdown?", "O5 Authorization", list("Lift", "Cancel"))
	if(confirm != "Lift")
		return
	GLOB.o5_council.lift_lockdown(mob)

/client/proc/o5_emergency_redeployment()
	set name = "O5: Emergency Redeployment"
	set category = "O5 Command"
	set desc = "Lift lockdown, stand down to green alert, and recall all personnel."
	if(!check_rights(R_ADMIN))
		return
	if(!GLOB.o5_council || !GLOB.o5_council.is_o5(mob))
		to_chat(mob, SPAN_WARNING("You do not hold O5 command authority."))
		return
	var/confirm = tgui_alert(mob, "Order an emergency redeployment? This lifts lockdown and returns the site to green alert.", "O5 Authorization", list("Order", "Cancel"))
	if(confirm != "Order")
		return
	GLOB.o5_council.emergency_redeployment(mob)

/client/proc/sync_o5_verbs()
	var/static/list/o5_verbs = list(
		/client/proc/o5_emergency_announcement,
		/client/proc/o5_authorize_lockdown,
		/client/proc/o5_lift_lockdown,
		/client/proc/o5_emergency_redeployment,
	)
	if(mob && check_rights(R_ADMIN, FALSE, src) && GLOB.o5_council && GLOB.o5_council.is_o5(mob))
		add_verb(src, o5_verbs)
	else
		remove_verb(src, o5_verbs)
