
/// Consciousness drain per possession tick
#define SCP035_CONSCIOUSNESS_DRAIN	0.5
/// Corruption damage rate per tick while worn
#define SCP035_CORROSION_RATE		0.75
/// Degradation timer at which the mask is forced off
#define SCP035_ABANDON_THRESHOLD	400
/// Telepathy defaults
#define SCP035_TELEPATHY_RANGE		6
#define SCP035_TELEPATHY_MAX		12

/obj/item/clothing/mask/scp035
	name = "porcelain mask"
	desc = "A white porcelain mask with a somber tragedy expression. It seems to be weeping a black, corrosive substance."
	icon = 'icons/SCP/scp-035.dmi'
	icon_state = "scp035"
	body_parts_covered = FACE
	w_class = ITEM_SIZE_NORMAL
	slot_flags = SLOT_MASK

	//Config
	///Possession cooldown after leaving a host
	var/possession_cooldown_time = 30 SECONDS
	///Compulsion whisper radius when unpossessed
	var/compulsion_range = 7
	///Chance per tick of a compulsion whisper when unpossessed
	var/compulsion_prob = 5
	///How long a host struggles to remove us
	var/removal_resist_time = 8 SECONDS
	///Passive persuasion radius while worn
	var/persuasion_range = 5
	///Telepathic influence scan radius
	var/telepathy_range = SCP035_TELEPATHY_RANGE

	//Mechanical
	///The body currently wearing us
	var/mob/living/carbon/human/host_body
	///The player controlling us
	var/mob/living/observer/scp035_controller/controller
	///Seconds the current host has been worn (drives degradation)
	var/host_degradation_timer = 0
	///Host mind integrity 100..0
	var/consciousness_level = 100
	///Accumulated corrosion damage on the current host
	var/corrosion_damage = 0
	///When we may possess again after leaving a host
	var/possession_cooldown = 0
	///Comedy or tragedy -- changes whisper tone
	var/mask_expression = "tragedy"
	///True while we're force-removing ourselves (prevents dropped() loops)
	var/forcing_removal = FALSE

	//Per-target telepathic influence: mob -> 0..100
	var/list/influence_levels = list()

	//Lifetime stats
	var/possessions_performed = 0
	var/hosts_corrupted = 0
	var/previous_hosts = list()

// ---------------------------------------------------------------------------
// Core systems

/// Memetic compulsion hook (called on examine via SCP.compInit).
/obj/item/clothing/mask/scp035/proc/compulsion_effect(mob/living/carbon/human/H)
	if(!H || H.wear_mask == src)
		return
	to_chat(H, SPAN_ITALIC("Something about the mask draws your attention... You feel a desire to put it on."))

/obj/item/clothing/mask/scp035/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"porcelain mask",
		SCP_KETER,
		"035",
		SCP_PLAYABLE|SCP_ROLEPLAY|SCP_MEMETIC
	)
	SCP.min_playercount = 15
	SCP.min_time = 20 MINUTES
	SCP.memeticFlags = MINSPECT
	SCP.memetic_proc = TYPE_PROC_REF(/obj/item/clothing/mask/scp035, compulsion_effect)
	SCP.compInit()
	START_PROCESSING(SSobj, src)

/obj/item/clothing/mask/scp035/Destroy()
	STOP_PROCESSING(SSobj, src)
	if(host_body)
		host_body = null
	QDEL_NULL(SCP)
	influence_levels = null
	previous_hosts = null
	if(controller)
		var/mob/living/observer/scp035_controller/C = controller
		controller = null
		C.mask_ref = null
		INVOKE_ASYNC(C, TYPE_PROC_REF(/mob/living/observer/scp035_controller, destroy_cleanup))
	INVOKE_ASYNC(SScomms_integrity, TYPE_PROC_REF(/datum/controller/subsystem/comms_integrity, end_035_hazard))
	return ..()

/obj/item/clothing/mask/scp035/Process()
	// Clean dead/absent entries from the influence table.
	for(var/mob/living/carbon/human/H in influence_levels)
		if(QDELETED(H) || H.stat == DEAD)
			influence_levels -= H

	if(host_body)
		if(host_body.wear_mask != src || host_body.stat == DEAD)
			release_host()
			return
		process_possession()
		persuade_nearby()
	else
		process_unpossessed()
		if(prob(compulsion_prob))
			for(var/mob/living/carbon/human/H in viewers(compulsion_range, src))
				if(H.SCP)
					continue
				if(prob(15))
					to_chat(H, SPAN_ITALIC("You feel a strange urge to pick up the mask..."))
	if(controller)
		controller.forceMove(get_turf(host_body || src))

/// Unpossessed mask: telepathic whispers bait nearby humans.
/obj/item/clothing/mask/scp035/proc/process_unpossessed()
	if(prob(15))
		var/list/nearby = list()
		for(var/mob/living/carbon/human/H in view(compulsion_range, src))
			if(H.stat != DEAD && !H.SCP)
				nearby += H
		if(length(nearby))
			var/mob/living/carbon/human/target = pick(nearby)
			var/list/whispers = list(
				"Pick me up...",
				"I can help you...",
				"Don't you want to know what I know?",
				"Your colleagues are lying to you...",
				"I see what they plan for you...",
				"You need me...",
			)
			to_chat(target, SPAN_WARNING("A faint whisper echoes in your mind: <i>\"[pick(whispers)]\"</i>"))
			target.sanity?.adjust_sanity(-2, "scp035_whisper")

/// Possessed: consciousness drain + degradation + corrosion.
/obj/item/clothing/mask/scp035/proc/process_possession()
	host_degradation_timer++

	// Consciousness erodes; the host's mind is being consumed.
	consciousness_level = max(0, consciousness_level - SCP035_CONSCIOUSNESS_DRAIN)

	// Degradation ladder: the longer worn, the worse it gets.
	var/host_max = host_body.maxHealth
	if(host_degradation_timer >= 100 && host_degradation_timer < 200)
		if(prob(10))
			to_chat(host_body, SPAN_WARNING("Your body aches. The mask's influence is taking a toll."))
	else if(host_degradation_timer >= 200 && host_degradation_timer < 300)
		host_body.apply_damage(1, TOX)
		if(prob(15))
			to_chat(host_body, SPAN_WARNING("Your skin feels like it's decaying..."))
	else if(host_degradation_timer >= 300 && host_degradation_timer < SCP035_ABANDON_THRESHOLD)
		host_body.apply_damage(3, TOX)
		if(prob(10))
			to_chat(host_body, SPAN_USERDANGER("The corrosion is spreading! You can feel it eating away at you!"))
	else if(host_degradation_timer >= SCP035_ABANDON_THRESHOLD)
		// Body failing: the mask abandons ship. Corruption complete.
		complete_corruption()

	// Corrosion: continuous clone/tox burn on the host.
	host_body.adjustCloneLoss(SCP035_CORROSION_RATE)
	host_body.adjustToxLoss(SCP035_CORROSION_RATE * 0.5)
	corrosion_damage += SCP035_CORROSION_RATE
	if(prob(5))
		to_chat(host_body, SPAN_WARNING(pick(
			"Your skin burns where the mask touches your face...",
			"You feel the mask's corruption spreading through you...",
			"Dark liquid drips from beneath the mask...",
		)))
	// Body death by corrosion: dust and release.
	if(host_body.getCloneLoss() >= host_max * 0.8)
		host_body.visible_message(SPAN_DANGER("[host_body]'s body finally gives way under the mask's corruption!"))
		if(controller)
			to_chat(controller, SPAN_DANGER("Your host's body has decayed beyond use. You are released."))
		release_host()
		host_body.dust()

	// Host sanity withers while possessed.
	host_body.sanity?.adjust_sanity(-0.1, "scp035_wearing")
	if(consciousness_level <= 20 && consciousness_level > 0 && prob(10))
		to_chat(host_body, SPAN_DANGER("Your consciousness is fading! The mask is consuming your mind!"))
		host_body.sanity?.adjust_sanity(-1, "scp035_consuming")
	if(consciousness_level <= 0)
		complete_corruption()

/// Corruption finished: host mind consumed, mask moves on.
/obj/item/clothing/mask/scp035/proc/complete_corruption()
	if(!host_body)
		return
	hosts_corrupted++
	host_body.visible_message(SPAN_DANGER("[host_body] has been completely corrupted by SCP-035!"))
	to_chat(host_body, SPAN_DANGER("You have been completely corrupted! Your consciousness is fading..."))
	host_body.sanity?.add_trauma(TRAUMA_PSYCHOLOGICAL, 50)
	host_body.sanity?.adjust_sanity(-30, "scp035_corrupted")
	host_body.apply_damage(50, TOX)
	// Mask tears itself free and looks for a new host.
	release_host(TRUE)
	attempt_auto_possession()

/// Passive search for the next victim after corruption.
/obj/item/clothing/mask/scp035/proc/attempt_auto_possession()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in view(7, src))
		if(H.stat == DEAD || H.SCP)
			continue
		candidates += H
	if(length(candidates))
		var/mob/living/carbon/human/new_host = pick(candidates)
		if(possess(new_host))
			visible_message(SPAN_DANGER("The mask tears itself free and latches onto [new_host]!"))
			to_chat(new_host, SPAN_USERDANGER("The mask leaps onto your face! You feel its consciousness merge with yours!"))

// ---------------------------------------------------------------------------
// Persuasion & telepathy

/obj/item/clothing/mask/scp035/proc/persuade_nearby()
	if(prob(12))
		for(var/mob/living/carbon/human/target in range(persuasion_range, host_body))
			if(target == host_body || target.SCP || target.stat)
				continue
			if(target.SCP?.designation == "049")
				if(prob(20))
					to_chat(target, SPAN_ITALIC("A voice whispers in your mind... 'Doctor, we have much to discuss about the Pestilence...'"))
				continue
			if(prob(20))
				to_chat(target, SPAN_ITALIC(pick(
					"You feel compelled to trust [host_body]...",
					"Something about [host_body] seems very reasonable...",
					"You find yourself wanting to help [host_body]...",
				)))

	// Telepathic influence scan: build/carry per-target levels.
	for(var/mob/living/carbon/human/target in view(telepathy_range, host_body))
		if(target == host_body || target.SCP || target.stat == DEAD)
			continue
		var/current = influence_levels[target] || 0
		var/dist = get_dist(src, target)
		var/gain = 0
		switch(dist)
			if(0 to 1)
				gain = 2
			if(2 to 3)
				gain = 1
			if(4 to 6)
				gain = 0.5
			else
				gain = 0.1
		var/resist = get_target_resistance(target)
		var/next = min(100, current + gain - resist)
		if(next > 0)
			influence_levels[target] = next
		else
			influence_levels -= target
		apply_influence(target, next)

/// Telepathic resistance: SCRAMBLE-class face protection, job hardening,
/// and the Cognitive tech-tree sanity resist all stack.
/obj/item/clothing/mask/scp035/proc/get_target_resistance(mob/living/carbon/human/target)
	var/resistance = 0
	// SCRAMBLE goggles (or any perfect-visual-insulation headwear over the face)
	// starve the mask's memetic vector.
	var/obj/item/clothing/glasses/goggles = target.glasses
	if(istype(goggles) && goggles.visual_insulation >= V_INSL_PERFECT)
		resistance += 1.5
	if(istype(target, /mob/living/carbon/human/scp912))
		resistance += 1.5
	// Job hardening mirrors the sanity-system resistances.
	var/role = target.mind?.assigned_role
	if(role && (role in list("Guard Commander", "HCZ Guard", "HCZ Sergeant", "HCZ Zone Senior Lieutenant", "LCZ Guard", "LCZ Sergeant", "EZ Agent", "EZ Senior Agent", "RAISA Agent", "Mobile Task Force Operative")))
		resistance += 0.5
	else if(role && (role in list("Medical Doctor", "Surgeon", "Medical Director", "Psychiatrist", "Counselor", "Chemist")))
		resistance += 0.3
	else if(role && (role in list("Researcher", "Senior Researcher", "Psychotronics Researcher", "Research Director")))
		resistance += 0.2
	// Site tech tree: Cognitive branch reduces memetic pressure site-wide.
	// Same access pattern as the sanity system (GLOB datum, set in New).
	var/datum/scp_research_director/director = GLOB.scp_research_director
	if(director?.tech_tree)
		resistance += director.get_sanity_resist_total() * 3
	var/obj/item/rig/harness = target.back
	if(istype(harness, /obj/item/rig/light/stealth/scp5000) && harness.wearer == target)
		resistance += 5
		if(SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
			SSscp_cross_interactions.trigger_cross_interaction("5000_suit_035", harness, src)
	return resistance

/// Whisper effects scale with influence level.
/obj/item/clothing/mask/scp035/proc/apply_influence(mob/living/carbon/human/target, influence_level)
	if(influence_level < 20)
		return
	if(influence_level < 40)
		if(prob(10))
			to_chat(target, SPAN_WARNING("You hear whispers in your mind..."))
		return
	if(influence_level < 60)
		if(prob(10))
			to_chat(target, SPAN_DANGER("The whispers are getting louder! You feel drawn to the mask!"))
		target.adjust_stamina(-5)
		return
	if(influence_level < 80)
		if(prob(10))
			to_chat(target, SPAN_DANGER(get_expression_whisper("mid")))
		target.adjust_stamina(-10)
		target.apply_damage(1, TOX)
		return
	if(influence_level < 100)
		if(prob(10))
			to_chat(target, SPAN_DANGER(get_expression_whisper("high")))
		target.adjust_stamina(-15)
		target.apply_damage(2, TOX)
		return
	// Maxed: full compulsion pressure.
	if(prob(10))
		to_chat(target, SPAN_USERDANGER(get_expression_whisper("max")))
	target.adjust_stamina(-25)
	target.apply_damage(5, TOX)
	target.sanity?.adjust_sanity(-2, "scp035_compulsion")

/// Whisper tone changes with the mask's expression.
/obj/item/clothing/mask/scp035/proc/get_expression_whisper(intensity)
	var/comedy = (mask_expression == "comedy")
	switch(intensity)
		if("mid")
			return comedy ? "A jovial voice whispers: 'Come now, don't be shy...'" : "A mournful voice whispers: 'Please... I need your help...'"
		if("high")
			return comedy ? "A laughing voice echoes: 'Oh, do try it on! It'll be fun!'" : "A sorrowful voice pleads: 'I'm so alone... please help me...'"
		if("max")
			return comedy ? "A riotous voice bellows: 'PUT IT ON! YOU WON'T REGRET IT!'" : "A weeping voice sobs: 'Please... I can't bear this any longer... wear it... save me...'"
	return comedy ? "A voice chuckles in your mind." : "A voice sobs in your mind."

// ---------------------------------------------------------------------------
// Expression toggle

/obj/item/clothing/mask/scp035/proc/toggle_expression()
	mask_expression = (mask_expression == "comedy") ? "tragedy" : "comedy"
	if(mask_expression == "comedy")
		desc = "A white porcelain mask with a grinning comedy expression. Its grin seems almost knowing. It weeps a black, corrosive substance."
	else
		desc = "A white porcelain mask with a somber tragedy expression. It seems to be weeping a black, corrosive substance."
	to_chat(controller, SPAN_NOTICE("Your expression settles into [mask_expression]. The whispers change tone."))
	if(host_body)
		host_body.visible_message(SPAN_NOTICE("[host_body]'s mask subtly shifts its expression."))

/mob/living/observer/scp035_controller/verb/toggle_mask_expression()
	set name = "Toggle Expression"
	set category = "SCP"
	if(mask_ref)
		mask_ref.toggle_expression()

// ---------------------------------------------------------------------------
// Possession flow

/obj/item/clothing/mask/scp035/equipped(mob/user, slot)
	. = ..()
	if(slot == slot_wear_mask && ishuman(user))
		possess(user)

/obj/item/clothing/mask/scp035/proc/possess(mob/living/carbon/human/H)
	if(!istype(H) || H.wear_mask != src)
		return FALSE
	if(host_body == H)
		return TRUE
	if(world.time < possession_cooldown)
		if(controller)
			to_chat(controller, SPAN_WARNING("You cannot possess again so soon."))
		return FALSE
	// SCPs cannot be hosts.
	if(H.SCP)
		return FALSE

	// Record the previous host.
	if(host_body)
		previous_hosts |= host_body.real_name
	host_body = H
	possessions_performed++
	possession_cooldown = world.time + possession_cooldown_time

	// Reset host-scoped state for the new host.
	host_degradation_timer = 0
	consciousness_level = 100
	corrosion_damage = 0

	H.visible_message(SPAN_DANGER("[H]'s posture shifts as they put on the mask, their eyes glazing over with an alien intelligence!"))
	to_chat(H, SPAN_DANGER("Another will surges through your mind, pushing you aside! You can only watch as the mask takes control..."))
	if(controller && controller.client)
		controller.client.eye = H
		controller.client.perspective = EYE_PERSPECTIVE
	if(SCP && SCP.research)
		SCP.research.set_containment_status(SCP_BREACHED)
	announce_possession(H)
	// The mask bleeds its influence into the Command channel: whispers ride
	// the site comms until the Communications Officer cuts the relay.
	SScomms_integrity.begin_035_hazard(src)
	// Possession trauma on the new host.
	H.sanity?.add_trauma(TRAUMA_PSYCHOLOGICAL, 15)
	H.sanity?.adjust_sanity(-5, "scp035_possessed")
	return TRUE

/obj/item/clothing/mask/scp035/proc/release_host(forced = FALSE)
	if(!host_body)
		return
	var/mob/living/carbon/human/old_host = host_body
	host_body = null
	if(controller && controller.client)
		controller.client.eye = controller
		controller.client.perspective = MOB_PERSPECTIVE
	if(old_host)
		old_host.visible_message(SPAN_WARNING("[old_host] gasps as the mask's influence recedes!"))
		if(old_host.stat != DEAD)
			to_chat(old_host, SPAN_WARNING("Your mind is your own again... but the memories of what the mask did linger."))
		if(forced)
			// Forceful removal hurts: the corruption lingers as damage.
			INVOKE_ASYNC(src, PROC_REF(apply_forced_removal), old_host)
			to_chat(old_host, SPAN_DANGER("The mask's influence is ripped away! You feel weakened!"))
	if(!forcing_removal && SCP && SCP.research && SCP.research.containment_status == SCP_BREACHED)
		SCP.research.set_containment_status(SCP_CONTAINED)
	SScomms_integrity.end_035_hazard()

/obj/item/clothing/mask/scp035/proc/apply_forced_removal(mob/living/carbon/human/old_host)
	old_host.apply_damage(5, TOX)
	old_host.adjust_stamina(-25)

/obj/item/clothing/mask/scp035/proc/announce_possession(mob/living/carbon/human/H)
	var/area/A = get_area(H)
	priority_announcement.Announce(
		"ALERT: SCP-035 has found a new host. Last detected in [A ? A.name : "unknown location"]. All personnel are advised to avoid contact.",
		"SCP-035 Containment Breach",
		'sounds/effects/siren.ogg'
	)

/obj/item/clothing/mask/scp035/dropped(mob/user)
	. = ..()
	if(host_body)
		release_host()

/obj/item/clothing/mask/scp035/attack_hand(mob/user)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.wear_mask == src)
			to_chat(H, SPAN_DANGER("The mask resists being removed! You struggle against its grip..."))
			if(do_after(H, removal_resist_time, src))
				forcing_removal = TRUE
				H.drop_from_inventory(src)
				release_host(TRUE)
				forcing_removal = FALSE
			return
	. = ..()

// Melee: slapping someone with the mask makes them a host (daedalus behavior).
/obj/item/clothing/mask/scp035/attack(mob/living/carbon/human/M as mob, mob/living/user as mob)
	if(istype(M) && !M.SCP && M.stat != DEAD && M.wear_mask == null)
		// Force the mask onto the target.
		user.drop_from_inventory(src)
		if(M.equip_to_slot_if_possible(src, slot_wear_mask))
			possess(M)
		return TRUE
	return ..()

/obj/item/clothing/mask/scp035/do_possession(mob/observer/ghost/possessor)
	if(!(istype(possessor) && possessor.ckey))
		return 0

	if(controller)
		if(controller.client)
			to_chat(possessor, SPAN_WARNING("\The [src] already has a player."))
			return 0
		if(SCP)
			SCP.possessed = FALSE
		controller.mask_ref = null
		QDEL_NULL(controller)

	var/agreement = tgui_alert(possessor, "Warning! SCP-035 is a roleplay oriented SCP. You are expected to behave like SCP-035 would in lore - highly intelligent, manipulative, and persuasive. Failing to do so would result in ban from playing roleplay SCPs. Additionally, you need a host to interact with the physical world.", "Are you sure?", list("Yes","No"))
	if(!LAZYLEN(agreement) || (agreement == "No"))
		return 0

	if(SCP)
		SCP.possessed = FALSE
	controller = new(get_turf(src))
	controller.mask_ref = src
	controller.ckey = possessor.ckey
	qdel(possessor)

	if(SCP)
		SCP.possessed = TRUE
		SCP.announce_possession()

	to_chat(controller, "<b>You are now SCP-035!</b>")
	to_chat(controller, SPAN_NOTICE("You are a sentient, highly intelligent mask. You need a living host to interact with the physical world. Your presence corrodes any host you wear -- use your persuasion and cunning to survive. Watch your host's degradation; a consumed body releases you."))
	to_chat(controller, SPAN_NOTICE("Your expression can be toggled (Verbs > SCP > Toggle Expression) -- comedy and tragedy whisper differently."))

	if(host_body && controller.client)
		controller.client.eye = host_body
		controller.client.perspective = EYE_PERSPECTIVE

	return 1

/obj/item/clothing/mask/scp035/scp_possession_occupied()
	return (controller && controller.client) ? TRUE : FALSE

// ---------------------------------------------------------------------------
// Controller observer

/mob/living/observer/scp035_controller
	name = "SCP-035 Controller"
	desc = "You shouldn't see this."
	invisibility = INVISIBILITY_ABSTRACT
	density = FALSE
	see_in_dark = 7
	see_invisible = SEE_INVISIBLE_LIVING
	universal_speak = TRUE
	universal_understand = TRUE
	var/obj/item/clothing/mask/scp035/mask_ref

/mob/living/observer/scp035_controller/Destroy()
	if(mask_ref)
		if(mask_ref.SCP)
			mask_ref.SCP.possessed = FALSE
		mask_ref.controller = null
		mask_ref = null
	return ..()

/mob/living/observer/scp035_controller/proc/release_control()
	if(mask_ref)
		if(mask_ref.SCP)
			mask_ref.SCP.possessed = FALSE
		mask_ref.controller = null
		mask_ref = null

/mob/living/observer/scp035_controller/proc/destroy_cleanup()
	release_control()
	ghostize()
	qdel(src)

/mob/living/observer/scp035_controller/ghostize(can_reenter_corpse = CORPSE_CAN_REENTER)
	release_control()
	return ..()

/mob/living/observer/scp035_controller/Logout()
	release_control()
	return ..()

/mob/living/observer/scp035_controller/Life()
	. = ..()
	if(!mask_ref)
		ghostize()
		qdel(src)
		return
	if(mask_ref.host_body)
		if(mask_ref.host_body.wear_mask != mask_ref)
			mask_ref.release_host()
			return
		if(mask_ref.host_body.stat == DEAD)
			to_chat(src, SPAN_DANGER("Your host has died. You are released."))
			mask_ref.release_host()
			return
		if(client)
			client.eye = mask_ref.host_body
			client.perspective = EYE_PERSPECTIVE

/mob/living/observer/scp035_controller/get_status_tab_items()
	. = ..()
	if(!mask_ref)
		return
	if(mask_ref.host_body)
		. += "Host: [mask_ref.host_body.real_name]"
		. += "Consciousness: [round(mask_ref.consciousness_level)]%"
		. += "Corrosion: [round(mask_ref.corrosion_damage)]"
		. += "Degradation: [mask_ref.host_degradation_timer]s worn"
		var/eta = SCP035_ABANDON_THRESHOLD - mask_ref.host_degradation_timer
		. += "Forced release in: [eta > 0 ? round(eta/10) : 0]s (or corruption)"
	else
		. += "Host: none"
		. += "Possession ready: [world.time >= mask_ref.possession_cooldown ? "yes" : "[round((mask_ref.possession_cooldown - world.time)/10)]s"]"
	. += "Expression: [mask_ref.mask_expression]"
	. += "Possessions: [mask_ref.possessions_performed] | Corrupted: [mask_ref.hosts_corrupted]"
	. += "Influenced: [length(mask_ref.influence_levels)]"
	for(var/mob/living/carbon/human/H in mask_ref.influence_levels)
		. += "  [H.real_name]: [round(mask_ref.influence_levels[H])]"

/mob/living/observer/scp035_controller/say(message)
	if(!mask_ref || !mask_ref.host_body)
		to_chat(src, SPAN_WARNING("You need a host to speak. Whisper into the minds of those near your mask instead."))
		return
	if(!message || !length(trim(message)))
		return
	// Forward through the host's full say pipeline (language parsing,
	// radio prefixes, emote prefixes all behave as if the host typed it).
	mask_ref.host_body.say(message)

/mob/living/observer/scp035_controller/custom_emote(type, message)
	if(!mask_ref || !mask_ref.host_body)
		to_chat(src, SPAN_WARNING("You need a host to emote."))
		return
	mask_ref.host_body.custom_emote(type, message)

/mob/living/observer/scp035_controller/emote(act, m_type, message)
	if(!mask_ref || !mask_ref.host_body)
		to_chat(src, SPAN_WARNING("You need a host to emote."))
		return
	// Usable-emote table lives on living mobs; run the chosen emote as
	// the host so pose/custom emotes render from the body.
	mask_ref.host_body.emote(act, m_type, message)

/mob/living/observer/scp035_controller/relaymove(mob/user, direction)
	if(mask_ref && mask_ref.host_body)
		mask_ref.host_body.relaymove(user, direction)

#undef SCP035_CONSCIOUSNESS_DRAIN
#undef SCP035_CORROSION_RATE
#undef SCP035_ABANDON_THRESHOLD
#undef SCP035_TELEPATHY_RANGE
#undef SCP035_TELEPATHY_MAX
