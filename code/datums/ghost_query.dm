/datum/ghost_query
	var/list/candidates = list()
	var/finished = FALSE
	var/role_name = "a thing"
	var/question = "Would you like to play as a thing?"
	var/query_sound = null
	var/pref_check = null
	var/list/check_bans = list()
	var/wait_time = 60 SECONDS
	var/cutoff_number = 0

/datum/ghost_query/proc/query()
	for(var/mob/observer/ghost/D in GLOB.player_list)
		if(QDELETED(D) || !D.client)
			continue
		if(!D.MayRespawn())
			continue
		if(pref_check && !D.client.wishes_to_be_role(pref_check))
			continue
		if(islist(check_bans))
			var/banned = FALSE
			for(var/ban in check_bans)
				if(jobban_isbanned(D, "[ban]"))
					banned = TRUE
					break
			if(banned)
				continue
		ask_question(D.client)
	while(!finished)
		sleep(1 SECOND)
		wait_time -= 1 SECOND
		if(wait_time <= 0)
			finished = TRUE
	for(var/mob/observer/ghost/D in candidates)
		if(QDELETED(D) || !D.client || !D.key)
			candidates.Remove(D)
	finished = TRUE
	return candidates

/datum/ghost_query/proc/ask_question(client/C)
	spawn(0)
		if(!C)
			return
		if(query_sound)
			sound_to(C, sound(query_sound))
		var/response = alert(C, question, "[role_name] request", "Yes", "No", "Never for this round")
		if(response == "Yes")
			response = alert(C, "Are you sure you want to play as a [role_name]?", "[role_name] request", "Yes", "No")
		if(!C || !src)
			return
		if(response == "Yes")
			if(finished || (cutoff_number && candidates.len >= cutoff_number))
				to_chat(C.mob, SPAN_WARNING("Unfortunately, you were not fast enough, and there are no more available roles. Sorry."))
				return
			candidates.Add(C.mob)
			if(cutoff_number && candidates.len >= cutoff_number)
				finished = TRUE
		else if(response == "Never for this round")
			if(pref_check && C.prefs)
				C.prefs.be_special_role -= pref_check

/datum/ghost_query/stowaway
	role_name = "Stowaway"
	question = "A person suspended in cryosleep has awoken in their pod aboard the site. Would you like to play as the occupant?"
	query_sound = 'sounds/effects/ghost2.ogg'
	cutoff_number = 1

/datum/ghost_query/lost_passenger
	role_name = "Lost Passenger"
	question = "A person suspended in cryosleep has been discovered by a crewmember and they are attempting to open the cryopod. Would you like to play as the occupant?"
	query_sound = 'sounds/effects/ghost2.ogg'
	cutoff_number = 1

/datum/ghost_query/ghost_role
	role_name = "Ghost Role"
	question = "A ghost role is available. Would you like to play as it?"
	cutoff_number = 1


/obj/structure/ghost_pod
	name = "ghost pod"
	desc = "A pod containing something that might wake up."
	icon = 'icons/obj/structures.dmi'
	icon_state = "cryopod"
	var/ghost_query_type = null
	var/icon_state_opened = null
	var/used = FALSE
	var/busy = FALSE

/obj/structure/ghost_pod/proc/trigger(alert_message = null, admin_message = null)
	if(!ghost_query_type || busy || used)
		return FALSE
	if(alert_message)
		visible_message(alert_message)
	if(admin_message)
		log_and_message_admins("[admin_message]")
	busy = TRUE
	var/datum/ghost_query/Q = new ghost_query_type()
	var/list/winner = Q.query()
	busy = FALSE
	if(length(winner))
		create_occupant(winner[1])
		if(icon_state_opened)
			icon_state = icon_state_opened
		return TRUE
	return FALSE

/obj/structure/ghost_pod/proc/create_occupant(mob/M)
	used = TRUE
	return TRUE

/obj/structure/ghost_pod/manual
	var/confirm_before_open = FALSE

/obj/structure/ghost_pod/manual/attack_hand(mob/living/user)
	if(!used)
		if(confirm_before_open)
			if(alert(user, "Are you sure you want to touch \the [src]?", "Confirm", "No", "Yes") == "No")
				return
		trigger()

/obj/structure/ghost_pod/manual/attack_ai(mob/living/silicon/user)
	if(Adjacent(user))
		attack_hand(user)

/obj/structure/ghost_pod/automatic
	var/delay_to_self_open = 10 MINUTES
	var/delay_to_try_again = 20 MINUTES

/obj/structure/ghost_pod/automatic/Initialize()
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(trigger)), delay_to_self_open)

/obj/structure/ghost_pod/automatic/trigger(alert_message = null, admin_message = null)
	. = ..()
	if(. == FALSE)
		if(delay_to_try_again)
			addtimer(CALLBACK(src, PROC_REF(trigger)), delay_to_try_again)

/obj/structure/ghost_pod/ghost_activated
	desc = "A dormant pod that only the dead can see into."

/obj/structure/ghost_pod/ghost_activated/attack_ghost(mob/observer/ghost/user)
	if(used)
		to_chat(user, SPAN_WARNING("Another spirit appears to have gotten to \the [src] before you. Sorry."))
		return
	var/choice = input(user, "Are you certain you wish to activate this pod?", "Control Pod") as null|anything in list("Yes", "No")
	if(!choice || choice == "No")
		return
	if(used)
		to_chat(user, SPAN_WARNING("Another spirit appears to have gotten to \the [src] before you. Sorry."))
		return
	create_occupant(user)

/obj/structure/ghost_pod/ghost_activated/human
	name = "mysterious cryopod"
	desc = "A cryopod that appears to contain a body. Its external controls seem to be malfunctioning."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "sleeper_1"
	icon_state_opened = "sleeper_0"
	density = FALSE
	anchored = TRUE
	ghost_query_type = /datum/ghost_query/stowaway

	var/occupant_type = "stowaway"
	var/allow_name_change = TRUE
	var/make_antag = null
	var/start_injured = FALSE
	var/spawn_with_emag = FALSE

/obj/structure/ghost_pod/ghost_activated/human/create_occupant(mob/M)
	..()
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/mob/living/carbon/human/H = new(src)
	H.adjustCloneLoss(rand(1, 5))
	if(M.mind)
		M.mind.transfer_to(H)
	H.ckey = M.ckey
	to_chat(H, SPAN_NOTICE("You are a [occupant_type]!"))
	if(make_antag)
		to_chat(H, SPAN_WARNING("Your intent may not be completely beneficial."))
	visible_message(SPAN_WARNING("As \the [src] opens, the pipes on \the [src] surge, before it grows dark."))
	log_and_message_admins("successfully opened \a [src] and became a [occupant_type].", H)

	var/list/uniform_options = subtypesof(/obj/item/clothing/under/color)
	var/list/head_options = subtypesof(/obj/item/clothing/head/soft)
	if(length(uniform_options))
		var/newpath = pick(uniform_options)
		var/obj/item/clothing/C = new newpath(H)
		H.equip_to_appropriate_slot(C)
	var/obj/item/clothing/shoes/S = new /obj/item/clothing/shoes/black(H)
	H.equip_to_appropriate_slot(S)
	if(length(head_options))
		var/newpath = pick(head_options)
		var/obj/item/clothing/C = new newpath(H)
		H.equip_to_appropriate_slot(C)
	var/obj/item/device/radio/headset/R = new(H)
	H.equip_to_appropriate_slot(R)

	if(spawn_with_emag)
		var/obj/item/card/emag/E = new(H)
		E.name = "broken card"
		H.equip_to_appropriate_slot(E)

	if(allow_name_change && H.client)
		var/newname = sanitize(input(H, "Your mind feels foggy, and you recall your name might be [H.real_name]. Would you like to change your name?", "Name change") as null|text, MAX_NAME_LEN)
		if(newname)
			H.real_name = newname
			H.SetName(newname)
			if(H.dna)
				H.dna.real_name = newname

	icon_state = icon_state_opened
	H.forceMove(T)
	if(make_antag && H.mind)
		var/datum/antagonist/antag = get_antag_data(make_antag)
		if(antag)
			if(antag.add_antagonist(H.mind, 1, 1, 0, 1, 1))
				log_admin("\The [src] made [key_name(H)] into a [antag.role_text].")
	if(start_injured)
		H.adjustBruteLoss(rand(1, 20))
		H.adjustBruteLoss(rand(1, 20))
		H.adjustBruteLoss(rand(1, 20))
	if(!(H in GLOB.round_player_list))
		GLOB.round_player_list += H
	qdel(src)

/obj/structure/ghost_pod/ghost_activated/swarm_drone
	name = "drone shell"
	desc = "A heavy metallic ball."
	icon = 'icons/mob/swarmbot.dmi'
	icon_state = "swarmer_unactivated"
	density = FALSE
	anchored = FALSE
	var/drone_class = "general"
	var/drone_type = /mob/living/silicon/robot/drone/swarm

/obj/structure/ghost_pod/ghost_activated/swarm_drone/create_occupant(mob/M)
	..()
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/mob/living/silicon/robot/drone/swarm/R = new drone_type(T)
	if(M.mind)
		M.mind.transfer_to(R)
	R.ckey = M.ckey
	to_chat(R, SPAN_NOTICE("You are <b>[R]</b>, the remnant of some distant species, mechanical or flesh, living or dead."))
	if(length(R.spell_setup))
		for(var/spell_type in R.spell_setup)
			R.add_spell(new spell_type())
	visible_message(SPAN_NOTICE("As \the [src] shudders, it glows before lifting itself with three shimmering limbs!"))
	used = TRUE
	qdel(src)

/obj/structure/ghost_pod/ghost_activated/swarm_drone/event/Initialize()
	. = ..()
	var/area/A = get_area(src)
	if(A)
		for(var/mob/observer/ghost/G in GLOB.player_list)
			to_chat(G, SPAN_NOTICE("A <b>[drone_class] swarm drone</b> shell is now available in \the [A]."))

/obj/structure/ghost_pod/ghost_activated/swarm_drone/event/gunner
	name = "gunner shell"
	drone_class = "gunner"
	drone_type = /mob/living/silicon/robot/drone/swarm/gunner

/obj/structure/ghost_pod/ghost_activated/swarm_drone/event/melee
	name = "impaler shell"
	drone_class = "impaler"
	drone_type = /mob/living/silicon/robot/drone/swarm/melee