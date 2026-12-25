/obj/item/anomalous
	name = "anomalous object"
	desc = "An object that does not obey conventional physics. Research can study it."
	icon = 'icons/obj/xenoarchaeology.dmi'
	icon_state = "ano30"
	w_class = ITEM_SIZE_SMALL
	var/studied = FALSE
	var/research_points = 25
	var/activation_cooldown = 0
	var/cooldown_time = 5 SECONDS

/obj/item/anomalous/attack_self(mob/user)
	if(world.time < activation_cooldown)
		to_chat(user, SPAN_WARNING("\The [src] is still settling from its last activation."))
		return
	activation_cooldown = world.time + cooldown_time
	activate(user)
	if(!studied)
		studied = TRUE
		scp_systems_award_research(research_points, "anomalous_item", null)
		to_chat(user, SPAN_NOTICE("You record your observations of \the [src] for the Research Division."))

/obj/item/anomalous/proc/activate(mob/user)
	return

/obj/item/anomalous/idol
	name = "whispering idol"
	desc = "A carved statuette that seems to whisper whenever you aren't looking directly at it."
	icon_state = "statuette"
	research_points = 30

/obj/item/anomalous/idol/activate(mob/user)
	to_chat(user, SPAN_WARNING("The idol whispers a name you almost recognise."))
	playsound(src, 'sounds/hallucinations/im_here1.ogg', 50, TRUE)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-15, "whispering_idol")
		H.adjust_drowsiness(20 SECONDS)

/obj/item/anomalous/fragment
	name = "reality fragment"
	desc = "A sliver of something that fell out of the space between spaces. It shimmers at angles that aren't there."
	icon_state = "sliver1"
	research_points = 35

/obj/item/anomalous/fragment/activate(mob/user)
	var/turf/T = get_turf(user)
	if(!T)
		return
	var/list/candidates = list()
	for(var/dir in GLOB.alldirs)
		var/turf/step_turf = get_step(T, dir)
		if(step_turf && !step_turf.density)
			candidates += step_turf
	if(!length(candidates))
		to_chat(user, SPAN_WARNING("\The [src] flickers but nothing happens."))
		return
	user.forceMove(pick(candidates))
	to_chat(user, SPAN_WARNING("Space folds inward and spits you out a few steps away."))

/obj/item/anomalous/relic
	name = "cognitohazardous relic"
	desc = "A tablet covered in markings that refuse to stay in the same place when you blink."
	icon_state = "ano90"
	research_points = 45

/obj/item/anomalous/relic/activate(mob/user)
	to_chat(user, SPAN_DANGER("The markings rearrange into something your mind refuses to parse."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-30, "cognitohazard_relic")
		H.hallucination_power = max(H.hallucination_power, 80)
		H.hallucination_duration = max(H.hallucination_duration, 30 SECONDS)
		if(prob(40))
			H.adjustBrainLoss(10)

/obj/item/anomalous/gravitic_core
	name = "gravitic core"
	desc = "A heavy crystal that tugs at everything around it, as if it remembers being much, much larger."
	icon_state = "ano70"
	research_points = 40

/obj/item/anomalous/gravitic_core/activate(mob/user)
	to_chat(user, SPAN_WARNING("A pulse of gravity ripples outward from the core."))
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/atom/movable/M in range(3, T))
		if(M == src || M == user || M.anchored)
			continue
		if(ismob(M))
			var/mob/living/L = M
			if(L.stat == DEAD)
				continue
		step_towards(M, T)

/obj/item/anomalous/mirror
	name = "strange mirror"
	desc = "A small hand mirror that doesn't reflect your face properly."
	icon_state = "unknown1"
	research_points = 30

/obj/item/anomalous/mirror/activate(mob/user)
	to_chat(user, SPAN_WARNING("You gaze into the mirror... and see someone else staring back."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-10, "strange_mirror")
		H.hallucination(15 SECONDS, 15)

/obj/item/anomalous/pen
	name = "humming pen"
	desc = "A pen that emits a faint, melodic hum when held and writes in a hand you don't recognise."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "pen"
	research_points = 20

/obj/item/anomalous/pen/activate(mob/user)
	to_chat(user, SPAN_NOTICE("The pen's hum grows louder. For a moment your hand moves on its own."))

/obj/item/anomalous/coin
	name = "cold coin"
	desc = "A silver coin that is always ice-cold to the touch."
	icon = 'icons/obj/economy.dmi'
	icon_state = "coin"
	research_points = 20

/obj/item/anomalous/coin/activate(mob/user)
	to_chat(user, SPAN_WARNING("The coin burns with cold and your fingers go numb."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjustFireLoss(4)

/obj/item/anomalous/map
	name = "shifting map"
	desc = "A map of the facility that seems to change when you aren't looking."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper_words"
	research_points = 25

/obj/item/anomalous/map/activate(mob/user)
	to_chat(user, SPAN_WARNING("The corridors on the map shift and rearrange before your eyes."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-5, "shifting_map")
		H.hallucination(10 SECONDS, 15)

/obj/item/anomalous/radio
	name = "whispering radio"
	desc = "A small radio that picks up transmissions from nowhere."
	icon = 'icons/obj/radio.dmi'
	icon_state = "walkietalkie"
	research_points = 30

/obj/item/anomalous/radio/activate(mob/user)
	playsound(src, 'sounds/hallucinations/im_here1.ogg', 50, TRUE)
	to_chat(user, SPAN_WARNING("The radio whispers something you can't quite make out."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-8, "whispering_radio")
		H.hallucination(15 SECONDS, 25)

/obj/item/anomalous/stone
	name = "warm stone"
	desc = "A smooth river stone that is always pleasantly warm."
	icon_state = "urn"
	research_points = 20

/obj/item/anomalous/stone/activate(mob/user)
	to_chat(user, SPAN_NOTICE("The stone radiates a comforting warmth. You feel slightly better."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(5, "warm_stone")
		H.adjustBruteLoss(-5)

/obj/item/anomalous/compass
	name = "blood-stained compass"
	desc = "A compass whose needle always points toward the nearest injured person."
	icon = 'icons/obj/device.dmi'
	icon_state = "locator"
	research_points = 25

/obj/item/anomalous/compass/activate(mob/user)
	var/mob/living/carbon/human/closest
	var/closest_dist = INFINITY
	for(var/mob/living/carbon/human/H in oviewers(20, user))
		if(H == user || H.stat == DEAD)
			continue
		if(H.health < H.maxHealth * 0.8)
			var/dist = get_dist(user, H)
			if(dist < closest_dist)
				closest = H
				closest_dist = dist
	if(closest)
		to_chat(user, SPAN_WARNING("The compass needle swings toward [closest.real_name || closest.name]..."))
	else
		to_chat(user, SPAN_NOTICE("The compass needle spins aimlessly."))

/obj/item/anomalous/watch
	name = "flickering watch"
	desc = "A watch whose hands sometimes move backward."
	icon_state = "ano40"
	research_points = 25

/obj/item/anomalous/watch/activate(mob/user)
	to_chat(user, SPAN_WARNING("The watch's hands suddenly spin backward, then stop at a different time."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(prob(30))
			H.adjustBruteLoss(-10)
			to_chat(H, SPAN_NOTICE("You feel slightly rejuvenated, as if time itself reversed a wound."))
		else if(prob(20))
			H.adjustBruteLoss(5)
			to_chat(H, SPAN_WARNING("A sharp pain hits you - time has a cost."))

/obj/item/anomalous/photo
	name = "weeping photograph"
	desc = "A photograph of an empty room. Sometimes, a figure appears in it."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "photo"
	research_points = 30

/obj/item/anomalous/photo/activate(mob/user)
	if(prob(40))
		to_chat(user, SPAN_WARNING("A dark figure is visible in the photograph, staring directly at you."))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			H.adjust_sanity(-15, "weeping_photo")
	else
		to_chat(user, SPAN_NOTICE("The photograph shows an empty room. Nothing unusual."))

/obj/item/anomalous/phone
	name = "static phone"
	desc = "An old rotary phone that only produces static when answered."
	icon = 'icons/obj/radio.dmi'
	icon_state = "radio"
	research_points = 30

/obj/item/anomalous/phone/activate(mob/user)
	to_chat(user, SPAN_WARNING("You lift the receiver... static fills your ears. Then, a voice: '[pick("They are watching.", "Don't go to HCZ.", "Check the lights.", "It remembers you.", "Trust no one.")]'"))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-12, "static_phone")
		H.hallucination(15 SECONDS, 25)

/obj/item/anomalous/die
	name = "heavy die"
	desc = "A 20-sided die that always lands on a number reflecting the holder's luck."
	icon_state = "ano20"
	research_points = 20

/obj/item/anomalous/die/activate(mob/user)
	var/result = rand(1, 20)
	if(result <= 5)
		to_chat(user, SPAN_WARNING("The die lands on [result]. Something feels wrong..."))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			H.adjustBruteLoss(3)
	else if(result >= 16)
		to_chat(user, SPAN_NOTICE("The die lands on [result]. You feel fortunate."))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			H.adjust_sanity(5, "heavy_die")
	else
		to_chat(user, SPAN_NOTICE("The die lands on [result]. Nothing happens."))

/obj/item/anomalous/eye
	name = "glass eye"
	desc = "A realistic glass eye that occasionally moves on its own."
	icon_state = "ano30"
	research_points = 25

/obj/item/anomalous/eye/activate(mob/user)
	if(prob(50))
		to_chat(user, SPAN_WARNING("The glass eye rotates to look at you."))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			H.adjust_sanity(-8, "glass_eye")
	else
		to_chat(user, SPAN_NOTICE("The glass eye remains still."))

/obj/item/anomalous/music_box
	name = "shattered music box"
	desc = "A broken music box. When wound, it plays a melody that isn't from this world."
	icon_state = "instrument"
	research_points = 35

/obj/item/anomalous/music_box/activate(mob/user)
	playsound(src, 'sounds/hallucinations/im_here1.ogg', 45, TRUE)
	to_chat(user, SPAN_WARNING("The music box plays an unearthly melody."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(-6, "shattered_music_box")
		for(var/mob/living/carbon/human/nearby in oview(3, user))
			if(nearby == H)
				continue
			nearby.adjust_sanity(-3, "distant_music_box")

/obj/item/anomalous/candle
	name = "infinite candle"
	desc = "A candle that never burns down. Its flame flickers in colors that don't exist."
	icon = 'icons/obj/candle.dmi'
	icon_state = "candle1"
	research_points = 25

/obj/item/anomalous/candle/activate(mob/user)
	to_chat(user, SPAN_NOTICE("The candle's flame shifts through impossible colors."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.adjust_sanity(3, "infinite_candle")
		if(prob(10))
			to_chat(H, SPAN_WARNING("You notice something moving in the candle's light..."))

/obj/item/anomalous/note
	name = "sticky note"
	desc = "A sticky note that always reads something different each time you look at it."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper"
	research_points = 15

/obj/item/anomalous/note/activate(mob/user)
	var/list/messages = list(
		"Remember: don't look at it.",
		"The lights flicker when IT is near.",
		"Trust the one who doesn't blink.",
		"They replaced Dr. [pick("Harper", "Voss", "Chen", "Mirov", "Abebe")].",
		"You have been here before.",
		"Check under the desk.",
		"It was never contained.",
		"Don't trust the coffee.",
	)
	to_chat(user, SPAN_NOTICE("The note reads: '[pick(messages)]'"))

/obj/item/anomalous/helmet
	name = "vocal helmet"
	desc = "A helmet that whispers warnings about nearby threats."
	icon = 'icons/obj/clothing/hats.dmi'
	icon_state = "helmetglass"
	research_points = 30

/obj/item/anomalous/helmet/activate(mob/user)
	var/mob/living/threat
	for(var/mob/living/L in oview(7, user))
		if(L == user)
			continue
		if(istype(L, /mob/living/scp) || istype(L, /mob/living/simple_animal/hostile))
			threat = L
			break
	if(threat)
		to_chat(user, SPAN_WARNING("The helmet whispers: '[pick("It is close.", "Do not turn your back.", "Run.", "It already knows.")]'"))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			H.adjust_sanity(-5, "vocal_helmet")
	else
		to_chat(user, SPAN_NOTICE("The helmet stays silent."))

/proc/spawn_anomalous_item(turf/destination)
	if(!destination)
		return FALSE
	var/list/item_types = list(
		/obj/item/anomalous/idol = 2,
		/obj/item/anomalous/fragment = 2,
		/obj/item/anomalous/relic = 1,
		/obj/item/anomalous/gravitic_core = 1,
		/obj/item/anomalous/mirror = 2,
		/obj/item/anomalous/pen = 2,
		/obj/item/anomalous/coin = 2,
		/obj/item/anomalous/map = 2,
		/obj/item/anomalous/radio = 2,
		/obj/item/anomalous/stone = 2,
		/obj/item/anomalous/compass = 2,
		/obj/item/anomalous/watch = 2,
		/obj/item/anomalous/photo = 2,
		/obj/item/anomalous/phone = 2,
		/obj/item/anomalous/die = 2,
		/obj/item/anomalous/eye = 2,
		/obj/item/anomalous/music_box = 1,
		/obj/item/anomalous/candle = 2,
		/obj/item/anomalous/note = 2,
		/obj/item/anomalous/helmet = 1,
	)
	var/item_type = pickweight(item_types)
	new item_type(destination)
	return TRUE
