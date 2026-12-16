/mob/living/scp999
	name = "orange slime"
	desc = "A large, amorphous, gelatinous mass of translucent orange slime. It looks really happy."
	icon = 'icons/SCP/scp-999.dmi'

	icon_state = "SCP-999"
	alpha = 200

	maxHealth = 1500
	health = 1500

	hud_type = /datum/hud/slime
	see_invisible = SEE_INVISIBLE_NOLIGHTING
	see_in_dark = 7
	universal_speak = 1
	speak_emote = list("blubbers", "glubs")

	var/spawn_area
	var/morale_aura_range = 5
	var/morale_buff_cooldown = 30 SECONDS
	var/last_morale_buff = 0
	var/calm_aura_range = 4
	var/calm_cooldown = 60 SECONDS
	var/last_calm_attempt = 0
	/// World time until the candy sugar rush expires (wider aura, faster jiggle).
	var/sugar_rush_until = 0
	var/healing_sessions = 0
	var/mood_improvements = 0
	var/candy_consumed = 0
	var/next_babble = 0

/mob/living/scp999/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"orange slime",
		SCP_SAFE,
		"999",
		SCP_PLAYABLE|SCP_ROLEPLAY
	)

	SCP.min_time = 5 MINUTES
	spawn_area = get_area(src)

/mob/living/scp999/Life()
	. = ..()
	if(. && !stat)
		apply_morale_aura()
		try_calm_nearby_scp()
		auto_babble()

/mob/living/scp999/proc/apply_morale_aura()
	if(world.time < last_morale_buff + morale_buff_cooldown)
		return
	last_morale_buff = world.time
	// Sugar rush widens the aura for a while.
	var/range = morale_aura_range + (world.time < sugar_rush_until ? 4 : 0)
	for(var/mob/living/carbon/human/H in range(range, src))
		if(H.SCP)
			continue
		if(H.stat)
			continue
		H.adjust_hallucination(-5, 0)
		H.adjust_drugginess(-2 SECONDS)
		H.adjust_confusion(-2 SECONDS)
		H.adjust_dizzy_up_to(-5 SECONDS, 0)
		if(H.sanity)
			H.sanity.apply_medication("scp999_comfort", 15)
			H.sanity.hallucination_level = max(0, H.sanity.hallucination_level - 10)
		mood_improvements++
		if(H.health < H.maxHealth)
			H.adjustBruteLoss(-3)
			H.adjustFireLoss(-3)
			H.adjustToxLoss(-3)
			H.make_reagent(2, /datum/reagent/medicine/antidepressant/anomalous_happiness)
			healing_sessions++

/mob/living/scp999/proc/try_calm_nearby_scp()
	if(world.time < last_calm_attempt + calm_cooldown)
		return
	last_calm_attempt = world.time
	for(var/mob/living/M in range(calm_aura_range, src))
		if(!M.SCP || M == src)
			continue
		if(M.SCP.designation == "999")
			continue
		if(ismob(M) && M.SCP.research && M.SCP.research.containment_status == SCP_BREACHED)
			if(prob(10))
				visible_message(SPAN_NOTICE("[src] nuzzles against [M] soothingly!"))
				if(iscarbon(M))
					var/mob/living/carbon/LM = M
					LM.adjust_hallucination(-10, 0)
				if(isliving(M))
					var/mob/living/LL = M
					LL.Weaken(3)
					LL.visible_message(SPAN_NOTICE("[M] seems to calm down momentarily near [src]."))
				if(M.SCP.designation == "049" && ishuman(M))
					to_chat(M, SPAN_NOTICE("The Pestilence... it feels less pressing near this creature."))
				if(M.SCP.designation == "082")
					to_chat(M, SPAN_NOTICE("You feel... less hungry. For now."))
				if(M.SCP.designation == "096")
					to_chat(M, SPAN_NOTICE("The rage softens at the edges. The little creature's warmth is... soothing."))
				if(M.SCP.designation == "106")
					to_chat(M, SPAN_NOTICE("A flicker of something old and gentle stirs. The hunger recedes, briefly."))

/mob/living/scp999/proc/auto_babble()
	if(client || stat == DEAD)
		return
	if(world.time < next_babble)
		return
	next_babble = world.time + rand(12, 20) SECONDS
	say(pick("glee", "hehe", "yay", "hug", "wub"))
	playsound(src, 'sounds/effects/refill.ogg', 30, TRUE)

//Mechanics

// ---------------------------------------------------------------------------
// Feeding: anyone may offer SCP-999 food. Any snack gets gobbled up and
// heals it a little; sugary treats (candy, donuts, sweet fruit...) trigger a
// sugar rush - a bigger heal, a happy jiggle and a temporarily wider
// morale aura.
// ---------------------------------------------------------------------------

/mob/living/scp999/proc/eat_snack(obj/item/reagent_containers/food/snacks/S, mob/user)
	if(stat == DEAD)
		to_chat(user, SPAN_WARNING("[src] lies still, unresponsive."))
		return
	if(QDELETED(S))
		return
	user.visible_message(SPAN_NOTICE("[user] offers \the [S] to [src]..."))
	if(!do_after(user, 1 SECONDS, src, bonus_percentage = 50))
		return
	if(QDELETED(S) || QDELETED(src) || stat == DEAD)
		return

	var/sugary = S.reagents && (S.reagents.has_reagent(/datum/reagent/sugar) || S.reagents.has_reagent(/datum/reagent/nutriment/cherryjelly) || S.reagents.has_reagent(/datum/reagent/nutriment/honey))

	if(S.eat_sound)
		playsound(loc, pick(S.eat_sound), 50, TRUE)
	visible_message(SPAN_NOTICE("[src] gobbles up \the [S][sugary ? " - it wobbles with delight!" : " happily!"]"))
	qdel(S)

	adjustBruteLoss(-10)
	adjustFireLoss(-10)
	adjustToxLoss(-5)
	// Happy jiggle.
	animate(src, pixel_y = 8, time = 4, easing = SINE_EASING)
	animate(pixel_y = 0, time = 4, easing = SINE_EASING)

	if(sugary)
		candy_consumed++
		sugar_rush_until = world.time + 1 MINUTE
		adjustToxLoss(-15)
		adjustOxyLoss(-10)
		last_morale_buff = 0 // pulse the morale aura right away
		src.visible_message(SPAN_NOTICE("[src] jiggles excitedly - the whole room seems a little brighter!"))
		animate(src, pixel_x = 6, time = 3, easing = SINE_EASING)
		animate(pixel_x = -6, time = 3, easing = SINE_EASING)
		animate(pixel_x = 0, time = 3, easing = SINE_EASING)

	// Paper trail: feeding the anomaly is an interaction.
	hook_scp_interaction("999", user, sugary ? "fed SCP-999 candy" : "fed SCP-999 a snack")

/mob/living/scp999/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/reagent_containers/food/snacks))
		eat_snack(W, user)
		return
	return ..()

// Being patted: humans with help intent get a friendly ripple.
/mob/living/scp999/attack_hand(mob/living/L)
	if(ishuman(L) && L.a_intent == I_HELP && stat != DEAD)
		var/mob/living/carbon/human/H = L
		H.visible_message(\
			SPAN_NOTICE("[H] pats [src], which ripples happily around their hand!"),\
			SPAN_NOTICE("You pat [src]. It feels like touching a warm, wobbly pillow."))
		H.make_reagent(3, /datum/reagent/medicine/antidepressant/anomalous_happiness)
		H.adjust_sanity(2, "scp999")
		playsound(loc, 'sounds/effects/refill.ogg', 25, TRUE)
		animate(src, pixel_y = 4, time = 3, easing = SINE_EASING)
		animate(pixel_y = 0, time = 3, easing = SINE_EASING)
		return
	return ..()

/mob/living/scp999/proc/glubbify(match)
	. = "gl"
	for(var/i = (max(0, length(match) - 3)), i > 0, i--)
		. += "u"
	. += "b"

//Overrides

/mob/living/scp999/handle_autohiss(message, datum/language/speaking)

	var/regex/words = new(@"(\S+)", "ig")

	var/end_char = copytext(message, length(message), length(message) + 1)
	if(end_char in list(".", "?", "!", "-", "~", ":"))
		return words.Replace(copytext(message, 1, length(message)), TYPE_PROC_REF(/mob/living/scp999, glubbify)) + end_char
	else
		return words.Replace(message, TYPE_PROC_REF(/mob/living/scp999, glubbify))

/mob/living/scp999/update_icon()
	if(stat == DEAD)
		icon_state = "SCP-999_d"
	else if(resting || lying)
		icon_state = "SCP-999_rest"
	else
		icon_state = "SCP-999"

/mob/living/scp999/UnarmedAttack(atom/a)
	if(ishuman(a))
		var/mob/living/carbon/human/H = a
		switch(a_intent)
			if(I_HELP)
				H.visible_message(SPAN_NOTICE("[src] gives [a] a big hug!"), SPAN_NOTICE("[src] hugs you, filling you with happiness!"))
				H.make_reagent(6, /datum/reagent/medicine/antidepressant/anomalous_happiness)
				H.adjust_sanity(5, "scp999")
				H.emote(pick("laugh","giggle"))
			if(I_DISARM)
				H.visible_message(SPAN_WARNING("[src] begins to wrap around [a]'s legs!"), SPAN_WARNING("[src] begins wrapping around your legs!"))
				H.make_reagent(2, /datum/reagent/medicine/antidepressant/anomalous_happiness)
				H.emote(pick("laugh","giggle"))
				if(do_after(src, 1.5 SECONDS, H, bonus_percentage = 100))
					playsound(loc, 'sounds/misc/slip.ogg', 50, 1, -3)
					H.Weaken(6)
					H.Stun(3)
					visible_message(SPAN_WARNING("[src] wraps around [H]'s legs, tripping them!"))
			if(I_HURT)
				H.visible_message(SPAN_WARNING("[src] gives [a] a tickle attack!"), SPAN_WARNING("[src] gives you a tickle attack, filling you with happiness!"))
				H.make_reagent(10, /datum/reagent/medicine/antidepressant/anomalous_happiness)
				H.adjust_sanity(8, "scp999")
				H.emote("laugh")
				H.Weaken(6)
	else
		return ..()

/mob/living/scp999/get_status_tab_items()
	. = ..()
	. += "Healed: [healing_sessions]"
	. += "Comforted: [mood_improvements]"
	. += "Candy eaten: [candy_consumed]"
