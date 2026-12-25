// SCP-2343 - A Benevolent Entity (Trickster)
// A man who offers deals that always come with ironic prices.

/mob/living/carbon/human/scp343/scp2343
	name = "strange american man"
	desc = "A brusk and wiley man of american decent. Something about him feels... off."
	icon = 'icons/SCP/scp_2343.dmi'
	icon_state = "americangod"
	status_flags = NO_ANTAG
	var/spawn_area

	roundstart_traits = list(TRAIT_ADVANCED_TOOL_USER)

	var/trick_cooldown = 0
	var/trick_cooldown_time = 20 SECONDS
	var/deal_cooldown = 0
	var/deal_cooldown_time = 30 SECONDS
	var/disappear_cooldown = 0
	var/disappear_cooldown_time = 60 SECONDS
	var/list/active_deals = list()
	var/list/deal_victims = list()
	var/deals_made = 0
	var/tricks_pulled = 0
	var/ironic_backfires = 0
	var/next_benevolence_tick = 0
	var/benevolence_interval = 6 SECONDS
	var/benevolence_radius = 5
	var/next_research_tick = 0
	var/research_interval = 30 SECONDS

/mob/living/carbon/human/scp343/scp2343/Initialize(mapload, new_species = "SCP-2343")
	. = ..()
	icon = 'icons/SCP/scp_2343.dmi'
	icon_state = "americangod"
	transform = null
	update_icon()
	SCP = new /datum/scp(
		src,
		"strange american man",
		SCP_SAFE,
		"2343",
		SCP_PLAYABLE|SCP_ROLEPLAY
	)
	spawn_area = get_area(src)
	if(SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)
	add_verb(src, list(
		/mob/living/carbon/human/scp343/scp2343/proc/pull_small_trick,
		/mob/living/carbon/human/scp343/scp2343/proc/offer_deal,
		/mob/living/carbon/human/scp343/scp2343/proc/disappear_ability,
	))

/mob/living/carbon/human/scp343/scp2343/Life()
	. = ..()
	if(!.)
		return
	check_containment_status()
	if(stat == DEAD)
		return
	process_benevolence()
	process_research()
	process_active_deals()

/mob/living/carbon/human/scp343/scp2343/on_update_icon()
	transform = null
	return

/mob/living/carbon/human/scp343/scp2343/proc/check_containment_status()
	if(!SCP || !SCP.research)
		return
	var/area/current = get_area(src)
	var/in_containment = (current == spawn_area)
	if(in_containment && SCP.research.containment_status == SCP_BREACHED)
		SCP.research.set_containment_status(SCP_CONTAINED)
	else if(!in_containment && SCP.research.containment_status != SCP_BREACHED)
		SCP.research.set_containment_status(SCP_BREACHED)

/mob/living/carbon/human/scp343/scp2343/proc/process_benevolence()
	if(world.time < next_benevolence_tick)
		return
	next_benevolence_tick = world.time + benevolence_interval
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in view(benevolence_radius, src))
		if(H != src && H.stat != DEAD)
			targets += H
	if(!length(targets))
		return
	var/mob/living/carbon/human/target = pick(targets)
	switch(rand(1, 4))
		if(1)
			to_chat(target, SPAN_NOTICE("A calming warmth soothes you."))
			target.adjustBruteLoss(-5)
		if(2)
			to_chat(target, SPAN_NOTICE("A gentle light eases your mind."))
			if(target.sanity)
				target.sanity.adjust_sanity(1, "scp2343_benevolence")
		if(3)
			to_chat(target, SPAN_NOTICE("Ambient noise fades; you feel focused."))
		if(4)
			to_chat(target, SPAN_NOTICE("A refreshing coolness revitalizes you."))
			target.adjustToxLoss(-2)

/mob/living/carbon/human/scp343/scp2343/proc/process_research()
	if(world.time < next_research_tick)
		return
	next_research_tick = world.time + research_interval
	scp_award_research("2343", 6, "benevolent_reality")

/mob/living/carbon/human/scp343/scp2343/proc/process_active_deals()
	if(!length(active_deals))
		return
	for(var/deal_key in active_deals.Copy())
		var/list/deal = active_deals[deal_key]
		if(!islist(deal))
			active_deals.Remove(deal_key)
			continue
		var/mob/living/carbon/human/victim = deal["victim"]
		if(QDELETED(victim) || victim.stat == DEAD)
			active_deals.Remove(deal_key)
			continue
		if(world.time >= deal["timer"])
			trigger_deal_backfire(victim, deal)
			active_deals.Remove(deal_key)

/mob/living/carbon/human/scp343/scp2343/examine(mob/user)
	. = ..()
	if(ishuman(user))
		to_chat(user, SPAN_NOTICE("A man with a disarming smile. He seems to have reality-bending powers."))
		to_chat(user, SPAN_WARNING("His deals always come with a catch..."))

/mob/living/carbon/human/scp343/scp2343/get_status_tab_items()
	. = ..()
	. += "Deals Made: [deals_made]"
	. += "Tricks Pulled: [tricks_pulled]"
	. += "Ironic Backfires: [ironic_backfires]"
	. += "Active Deals: [length(active_deals)]"

/mob/living/carbon/human/scp343/scp2343/proc/pull_small_trick()
	set name = "Pull Small Trick"
	set category = "SCP-2343"

	if(stat == DEAD)
		return
	if(world.time < trick_cooldown)
		to_chat(src, SPAN_WARNING("You need to wait before pulling another trick."))
		return
	trick_cooldown = world.time + trick_cooldown_time
	tricks_pulled++
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in view(5, src))
		if(H != src && H.stat != DEAD)
			targets += H
	if(!length(targets))
		to_chat(src, SPAN_WARNING("No targets nearby."))
		return
	var/mob/living/carbon/human/target = pick(targets)
	switch(rand(1, 6))
		if(1)
			var/obj/item/W = target.get_active_hand()
			if(W)
				var/turf/T = get_step(target, pick(GLOB.alldirs))
				target.drop_from_inventory(W)
				if(T)
					W.forceMove(T)
				target.visible_message(SPAN_NOTICE("[target]'s [W.name] slips from their grasp and slides away!"), SPAN_WARNING("Your [W.name] slips from your hand!"))
			else
				target.adjust_drowsiness(5 SECONDS)
				target.visible_message(SPAN_NOTICE("[target] looks momentarily confused."), SPAN_WARNING("Your thoughts scatter briefly..."))
		if(2)
			var/old_dir = target.dir
			var/new_dir = pick(NORTH, SOUTH, EAST, WEST)
			if(new_dir != old_dir)
				target.setDir(new_dir)
				target.visible_message(SPAN_NOTICE("[target] suddenly turns to face a different direction!"), SPAN_WARNING("You feel disoriented - which way were you facing?"))
		if(3)
			var/list/items = target.get_equipped_items(TRUE)
			if(length(items))
				var/obj/item/I = pick(items)
				var/old_name = I.name
				var/old_desc = I.desc
				I.name = "suspicious [old_name]"
				I.desc = "Something seems... off about this [old_name]."
				addtimer(CALLBACK(src, PROC_REF(reset_item_identity), I, old_name, old_desc), 30 SECONDS)
				to_chat(target, SPAN_WARNING("Your [old_name] looks... different somehow."))
			else
				target.set_jitter_if_lower(20 SECONDS)
				to_chat(target, SPAN_WARNING("A strange shiver runs through you."))
		if(4)
			var/list/sounds = list('sounds/effects/ghost.ogg', 'sounds/effects/ghost2.ogg', 'sounds/effects/smoke.ogg')
			playsound(target, pick(sounds), 30, TRUE)
			to_chat(target, SPAN_WARNING("You hear a strange sound right next to you, but nothing is there."))
		if(5)
			target.set_jitter_if_lower(20 SECONDS)
			target.visible_message(SPAN_NOTICE("[target] stumbles slightly."), SPAN_WARNING("The ground shifts beneath your feet!"))
		if(6)
			var/list/whispers = list("Deal?", "I can help you...", "You want power? I know someone...", "That injury looks painful. I could fix it...", "You seem tired. I could give you energy...")
			to_chat(target, SPAN_WARNING("A whisper in your ear: \"[pick(whispers)]\""))
			if(target.sanity)
				target.sanity.adjust_sanity(-3, "scp2343_trick")
	hook_scp_interaction(target, "2343", "trick")
	return TRUE

/mob/living/carbon/human/scp343/scp2343/proc/offer_deal()
	set name = "Offer Deal"
	set category = "SCP-2343"

	if(stat == DEAD)
		return
	if(world.time < deal_cooldown)
		to_chat(src, SPAN_WARNING("You need to wait before offering another deal."))
		return
	var/list/targets = list()
	for(var/mob/living/carbon/human/H in view(3, src))
		if(H != src && H.stat != DEAD)
			targets += H
	if(!length(targets))
		to_chat(src, SPAN_WARNING("No targets nearby to offer a deal to."))
		return
	var/mob/living/carbon/human/target = input(src, "Choose who to offer a deal to:", "SCP-2343 Deal") as null|anything in targets
	if(!target || QDELETED(target))
		return
	deal_cooldown = world.time + deal_cooldown_time
	deals_made++
	var/deal_type = rand(1, 5)
	var/offer_text
	var/duration
	switch(deal_type)
		if(1)
			offer_text = "I can heal your wounds... for a price."
			duration = 60 SECONDS
		if(2)
			offer_text = "I can give you speed... for a price."
			duration = 45 SECONDS
		if(3)
			offer_text = "I can make you stronger... for a price."
			duration = 50 SECONDS
		if(4)
			offer_text = "I can restore your mind... for a price."
			duration = 40 SECONDS
		if(5)
			offer_text = "I can give you knowledge... for a price."
			duration = 55 SECONDS
	visible_message(SPAN_NOTICE("[src] leans in toward [target]."), SPAN_NOTICE("You offer a deal to [target]."))
	to_chat(target, SPAN_DANGER("[src] whispers: \"[offer_text]\""))
	to_chat(target, SPAN_WARNING("You can accept the deal by shaking [src]'s hand. Use the 'Accept SCP-2343 Deal' verb in the SCP-2343 tab."))
	var/victim_key = target.ckey || target.real_name
	if(!deal_victims[victim_key])
		deal_victims[victim_key] = list("deals" = 0, "backfires" = 0)
	deal_victims[victim_key]["deals"] += 1
	var/list/deal = list(
		"victim" = target,
		"type" = deal_type,
		"timer" = world.time + duration,
		"accepted" = FALSE,
	)
	active_deals[victim_key] = deal
	add_verb(target, /mob/living/carbon/human/proc/accept_scp2343_deal)
	addtimer(CALLBACK(src, PROC_REF(check_deal_expired), victim_key), duration + 1 SECONDS)
	hook_scp_interaction(target, "2343", "deal_offer")
	return TRUE

/mob/living/carbon/human/scp343/scp2343/proc/check_deal_expired(deal_key)
	var/list/deal = active_deals[deal_key]
	if(!deal)
		return
	if(!deal["accepted"])
		var/mob/living/carbon/human/victim = deal["victim"]
		if(victim)
			to_chat(victim, SPAN_NOTICE("The offer fades... [src] shrugs."))
		active_deals.Remove(deal_key)

/mob/living/carbon/human/scp343/scp2343/proc/accept_deal(mob/living/carbon/human/target)
	if(!target || !ishuman(target))
		return FALSE
	var/victim_key = target.ckey || target.real_name
	var/list/deal = active_deals[victim_key]
	if(!deal)
		to_chat(target, SPAN_WARNING("There is no deal to accept."))
		return FALSE
	if(deal["accepted"])
		to_chat(target, SPAN_WARNING("You already accepted a deal."))
		return FALSE
	if(get_dist(src, target) > 1)
		to_chat(target, SPAN_WARNING("You need to be closer to shake hands."))
		return FALSE
	deal["accepted"] = TRUE
	visible_message(SPAN_NOTICE("[target] shakes [src]'s hand!"), SPAN_NOTICE("[target] accepts your deal!"))
	to_chat(target, SPAN_NOTICE("The deal is struck. You feel a surge of power..."))
	switch(deal["type"])
		if(1)
			target.adjustBruteLoss(-50)
			target.adjustFireLoss(-50)
			target.adjustToxLoss(-20)
			to_chat(target, SPAN_NOTICE("Your wounds knit closed! You feel whole again."))
		if(2)
			target.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/scp2343_deal_speed, TRUE, -0.5)
			addtimer(CALLBACK(target, TYPE_PROC_REF(/mob/living/carbon/human, remove_scp2343_speed_buff)), 30 SECONDS)
			to_chat(target, SPAN_NOTICE("You feel incredibly fast! Your legs move like the wind!"))
		if(3)
			target.next_move_modifier = 0.5
			addtimer(CALLBACK(target, TYPE_PROC_REF(/mob/living/carbon/human, remove_scp2343_strength_buff)), 30 SECONDS)
			to_chat(target, SPAN_NOTICE("Your muscles surge with power! You feel unstoppable!"))
		if(4)
			if(target.sanity)
				target.sanity.hallucination_level = 0
				target.sanity.insanity_level = max(0, target.sanity.insanity_level - 20)
				target.sanity.apply_medication("scp2343_deal", 100)
				target.sanity.adjust_sanity(30, "scp2343_deal")
			target.adjustBrainLoss(-30)
			to_chat(target, SPAN_NOTICE("Your mind clears! Every trauma fades away!"))
		if(5)
			target.adjustBrainLoss(-20)
			if(target.sanity)
				target.sanity.adjust_sanity(15, "scp2343_deal")
			to_chat(target, SPAN_NOTICE("Knowledge floods your mind! You understand things you couldn't before!"))
	hook_scp_interaction(target, "2343", "deal_accepted")
	hook_scp_interaction(target, "2343", "experiment")
	return TRUE

/mob/living/carbon/human/scp343/scp2343/proc/trigger_deal_backfire(mob/living/carbon/human/victim, list/deal)
	if(QDELETED(victim) || victim.stat == DEAD)
		return
	ironic_backfires++
	var/victim_key = victim.ckey || victim.real_name
	if(deal_victims[victim_key])
		deal_victims[victim_key]["backfires"] += 1
	switch(deal["type"])
		if(1)
			victim.adjustBruteLoss(30)
			victim.adjustFireLoss(30)
			to_chat(victim, SPAN_DANGER("The healing reverses! Your wounds tear open again - worse than before!"))
			victim.emote("scream")
		if(2)
			victim.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/scp2343_deal_slowness, TRUE, 1)
			addtimer(CALLBACK(victim, TYPE_PROC_REF(/mob/living/carbon/human, remove_scp2343_slowness)), 30 SECONDS)
			to_chat(victim, SPAN_DANGER("Your legs give out! Every step is agony - you can barely move!"))
		if(3)
			victim.adjustBruteLoss(20)
			victim.Weaken(30)
			to_chat(victim, SPAN_DANGER("Your muscles seize up violently! The strength was borrowed, and now the debt comes due!"))
		if(4)
			victim.adjustBrainLoss(40)
			victim.adjust_hallucination(30 SECONDS, 8)
			if(victim.sanity)
				victim.sanity.adjust_sanity(-30, "scp2343_backfire")
			to_chat(victim, SPAN_DANGER("Your mind fractures! The clarity was a lie - your thoughts scatter into chaos!"))
		if(5)
			victim.adjustBrainLoss(30)
			victim.set_jitter_if_lower(30 SECONDS)
			to_chat(victim, SPAN_DANGER("The knowledge burns! Your mind rebels against what it learned!"))
	visible_message(SPAN_WARNING("[src] watches [victim] with a knowing smile."), SPAN_NOTICE("The deal comes due."))
	hook_scp_combat(victim, "2343", 30, 20)

/mob/living/carbon/human/scp343/scp2343/proc/disappear_ability()
	set name = "Disappear"
	set category = "SCP-2343"

	if(stat == DEAD)
		return
	if(world.time < disappear_cooldown)
		to_chat(src, SPAN_WARNING("You need to wait before disappearing again."))
		return
	disappear_cooldown = world.time + disappear_cooldown_time
	visible_message(SPAN_WARNING("[src] snaps their fingers and vanishes!"))
	playsound(src, 'sounds/effects/ghost.ogg', 50, TRUE)
	invisibility = INVISIBILITY_OBSERVER
	alpha = 0
	density = FALSE
	addtimer(CALLBACK(src, PROC_REF(reappear)), 15 SECONDS)

/mob/living/carbon/human/scp343/scp2343/proc/reappear()
	if(QDELETED(src))
		return
	invisibility = 0
	alpha = 255
	density = initial(density)
	visible_message(SPAN_WARNING("[src] reappears with a grin!"))
	playsound(src, 'sounds/effects/smoke.ogg', 50, TRUE)

/mob/living/carbon/human/scp343/scp2343/proc/reset_item_identity(obj/item/I, old_name, old_desc)
	if(QDELETED(I))
		return
	I.name = old_name
	I.desc = old_desc

/mob/living/carbon/human/proc/accept_scp2343_deal()
	set name = "Accept SCP-2343 Deal"
	set category = "SCP-2343"
	if(stat == DEAD)
		return
	for(var/mob/living/carbon/human/scp343/scp2343/candidate in range(1, src))
		if(candidate.accept_deal(src))
			return
	to_chat(src, SPAN_WARNING("There is no SCP-2343 nearby with a deal to accept."))

/mob/living/carbon/human/proc/remove_scp2343_speed_buff()
	remove_movespeed_modifier(/datum/movespeed_modifier/scp2343_deal_speed)

/mob/living/carbon/human/proc/remove_scp2343_strength_buff()
	next_move_modifier = initial(next_move_modifier)

/mob/living/carbon/human/proc/remove_scp2343_slowness()
	remove_movespeed_modifier(/datum/movespeed_modifier/scp2343_deal_slowness)

/datum/movespeed_modifier/scp2343_deal_speed
	variable = TRUE

/datum/movespeed_modifier/scp2343_deal_slowness
	variable = TRUE
