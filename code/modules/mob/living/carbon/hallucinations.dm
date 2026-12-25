// Hallucination special flags (adapted from Aurora.3's hallucination subsystem).
// HAL_HEARING_DEPENDENT: won't manifest for a holder who cannot hear.
// HAL_NO_EMOTE: the holder won't visibly emote in reaction.
// HAL_NO_THOUGHT: the datum won't send its thought/to_chat line.
#define HAL_HEARING_DEPENDENT (1<<0)
#define HAL_NO_EMOTE (1<<1)
#define HAL_NO_THOUGHT (1<<2)

/mob/living/carbon/var/hallucination_power = 0
/mob/living/carbon/var/hallucination_duration = 0
/mob/living/carbon/var/tmp/last_hallucination_tick = 0
/mob/living/carbon/var/next_hallucination
/mob/living/carbon/var/list/hallucinations = list()

/mob/living/carbon/proc/hallucination(duration, power)
	hallucination_duration = max(hallucination_duration, duration)
	hallucination_power = max(hallucination_power, power)
	if(hallucination_power > 0)
		last_hallucination_tick = 0

/mob/living/carbon/proc/adjust_hallucination(duration, power)
	var/was_inactive = !hallucination_power
	hallucination_duration = max(0, hallucination_duration + duration)
	hallucination_power = max(0, hallucination_power + power)
	if(was_inactive && hallucination_power > 0)
		last_hallucination_tick = 0

/mob/living/carbon/proc/handle_hallucinations()
	//Tick down the duration by elapsed deciseconds
	var/tick_delta = SSmobs.wait
	if(last_hallucination_tick && world.time > last_hallucination_tick)
		tick_delta = min(world.time - last_hallucination_tick, 10 SECONDS)
	last_hallucination_tick = world.time
	hallucination_duration = max(0, hallucination_duration - tick_delta)
	if(chem_effects[CE_HALLUCINATION] > 0)
		hallucination_duration = max(0, hallucination_duration - tick_delta)

	//Adjust power if we have some chems that affect it
	if(chem_effects[CE_HALLUCINATION] < 0)
		hallucination_power = min(hallucination_power++, 50)
	if(chem_effects[CE_HALLUCINATION] < -1)
		hallucination_power = hallucination_power++
	if(chem_effects[CE_HALLUCINATION] > 0)
		hallucination_power = max(hallucination_power - chem_effects[CE_HALLUCINATION], 0)

	//See if hallucination is gone
	if(!hallucination_power)
		hallucination_duration = 0
		last_hallucination_tick = 0
		return
	if(!hallucination_duration)
		hallucination_power = 0
		last_hallucination_tick = 0
		return

	if(!client || stat || world.time < next_hallucination)
		return
	if(chem_effects[CE_HALLUCINATION] > 0 && prob(chem_effects[CE_HALLUCINATION]*40)) //antipsychotics help
		return
	var/hall_delay = rand(10,20) SECONDS

	if(hallucination_power < 50)
		hall_delay *= 2
	next_hallucination = world.time + hall_delay
	var/list/candidates = list()
	for(var/T in subtypesof(/datum/hallucination/))
		var/datum/hallucination/H = new T
		if(H.can_affect(src))
			candidates += H
	if(candidates.len)
		var/datum/hallucination/H = pick(candidates)
		H.holder = src
		H.activate()

///This allows us to run specific hallucination effects rather than it being random, pass a list containing the hallucination type paths
/mob/living/carbon/proc/do_unique_hallucination(hallucination_list)
	if(!islist(hallucination_list))
		return
	for(var/H in hallucination_list)
		if(!ispath(H, /datum/hallucination))
			continue
		var/datum/hallucination/newHallucination = new H
		if(!newHallucination.allow_duplicates && (locate(newHallucination) in hallucinations))
			continue
		newHallucination.holder = src
		newHallucination.activate()

/mob/living/carbon/proc/end_hallucination(hallucination_list)
	if(!islist(hallucination_list))
		return
	for(var/datum/hallucination/H in hallucinations)
		if(is_type_in_list(H, hallucination_list))
			H.end()

//////////////////////////////////////////////////////////////////////////////////////////////////////
//Hallucination effects datums
//////////////////////////////////////////////////////////////////////////////////////////////////////

/datum/hallucination
	var/mob/living/carbon/holder
	var/allow_duplicates = 1
	var/duration = 0
	var/min_power = 0 //at what levels of hallucination power mobs should get it
	var/max_power = INFINITY
	var/special_flags = 0 // HAL_* flags controlling hearing/emote/thought behaviour

/datum/hallucination/proc/start()

/datum/hallucination/proc/end()

/datum/hallucination/proc/can_affect(mob/living/carbon/C)
	if(!C.client)
		return 0
	if((special_flags & HAL_HEARING_DEPENDENT) && ishuman(C))
		var/mob/living/carbon/human/H = C
		if(!H.can_hear())
			return 0
	if(min_power > C.hallucination_power)
		return 0
	if(max_power < C.hallucination_power)
		return 0
	if(!allow_duplicates && (locate(type) in C.hallucinations))
		return 0
	return 1

// True if the holder is currently unable to hear (so sound-based effects should be skipped).
/datum/hallucination/proc/holder_is_deaf()
	if(ishuman(holder))
		var/mob/living/carbon/human/H = holder
		return !H.can_hear()
	return FALSE

// Make the holder visibly emote in reaction, unless this hallucination is flagged silent.
/datum/hallucination/proc/hal_emote(emote_type)
	if(!holder || (special_flags & HAL_NO_EMOTE))
		return
	holder.emote(emote_type)

// Send the holder a thought/chat line, unless this hallucination is flagged thoughtless.
/datum/hallucination/proc/hal_think(message)
	if(!holder || (special_flags & HAL_NO_THOUGHT))
		return
	to_chat(holder, message)

// Play a local sound to the holder, skipping if they cannot hear.
/datum/hallucination/proc/hal_playsound(atom/origin, soundin, volume)
	if(!holder || holder_is_deaf())
		return
	holder.playsound_local(origin, soundin, volume)

/datum/hallucination/Destroy()
	. = ..()
	holder = null

/datum/hallucination/proc/activate()
	if(!holder || !holder.client)
		return
	holder.hallucinations += src
	start()
	spawn(duration)
		if(holder)
			end()
			holder.hallucinations -= src
		qdel(src)


//Playing a random sound
/datum/hallucination/sound
	special_flags = HAL_HEARING_DEPENDENT
	var/list/sounds = list('sounds/machines/airlock.ogg','sounds/effects/explosionfar.ogg','sounds/machines/windowdoor.ogg','sounds/machines/twobeep.ogg')

/datum/hallucination/sound/start()
	var/turf/T = locate(holder.x + rand(6,11), holder.y + rand(6,11), holder.z)
	hal_playsound(T, pick(sounds), 70)

/datum/hallucination/sound/tools
	sounds = list('sounds/items/Ratchet.ogg','sounds/items/Welder.ogg','sounds/items/Crowbar.ogg','sounds/items/Screwdriver.ogg')

/datum/hallucination/sound/danger
	min_power = 30
	sounds = list('sounds/effects/Explosion1.ogg','sounds/effects/Explosion2.ogg','sounds/effects/Glassbr1.ogg','sounds/effects/Glassbr2.ogg','sounds/effects/Glassbr3.ogg','sounds/weapons/smash.ogg')

/datum/hallucination/sound/spooky
	min_power = 50
	sounds = list('sounds/effects/ghost.ogg', 'sounds/effects/ghost2.ogg', 'sounds/effects/Heart Beat.ogg', 'sounds/effects/screech.ogg',\
	'sounds/hallucinations/behind_you1.ogg', 'sounds/hallucinations/behind_you2.ogg', 'sounds/hallucinations/far_noise.ogg', 'sounds/hallucinations/growl1.ogg', 'sounds/hallucinations/growl2.ogg',\
	'sounds/hallucinations/growl3.ogg', 'sounds/hallucinations/im_here1.ogg', 'sounds/hallucinations/im_here2.ogg', 'sounds/hallucinations/i_see_you1.ogg', 'sounds/hallucinations/i_see_you2.ogg',\
	'sounds/hallucinations/look_up1.ogg', 'sounds/hallucinations/look_up2.ogg', 'sounds/hallucinations/over_here1.ogg', 'sounds/hallucinations/over_here2.ogg', 'sounds/hallucinations/over_here3.ogg',\
	'sounds/hallucinations/turn_around1.ogg', 'sounds/hallucinations/turn_around2.ogg', 'sounds/hallucinations/veryfar_noise.ogg', 'sounds/hallucinations/wail.ogg')

//Hearing someone being shot twice
/datum/hallucination/gunfire
	special_flags = HAL_HEARING_DEPENDENT
	var/gunshot
	var/turf/origin
	duration = 15
	min_power = 30

/datum/hallucination/gunfire/start()
	gunshot = pick('sounds/weapons/gunshot/gunshot_strong.ogg', 'sounds/weapons/gunshot/gunshot2.ogg', 'sounds/weapons/gunshot/shotgun.ogg', 'sounds/weapons/gunshot/gunshot.ogg','sounds/weapons/Taser.ogg')
	origin = locate(holder.x + rand(4,8), holder.y + rand(4,8), holder.z)
	hal_playsound(origin, gunshot, 50)

/datum/hallucination/gunfire/end()
	hal_playsound(origin, gunshot, 50)

//Hearing someone talking to/about you.
/datum/hallucination/talking
	special_flags = HAL_HEARING_DEPENDENT

/datum/hallucination/talking/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	for(var/mob/living/M in oview(C))
		return TRUE

/datum/hallucination/talking/start()
	var/sanity = 5 //even insanity needs some sanity
	for(var/mob/living/talker in oview(holder))
		if(talker.stat)
			continue
		var/message
		if(prob(80))
			var/list/names = list()
			var/lastname = copytext(holder.real_name, findtext(holder.real_name, " ")+1)
			var/firstname = copytext(holder.real_name, 1, findtext(holder.real_name, " "))
			if(lastname) names += lastname
			if(firstname) names += firstname
			if(!names.len)
				names += holder.real_name
			var/add = prob(20) ? ", [pick(names)]" : ""
			var/list/phrases = list("[prob(50) ? "Hey, " : ""][pick(names)]!","[prob(50) ? "Hey, " : ""][pick(names)]?","Get out[add]!","Go away[add].","What are you doing[add]?","Where's your ID[add]?")
			if(holder.hallucination_power > 50)
				phrases += list("What did you come here for[add]?","Don't touch me[add].","You're not getting out of here[add].", "You are a failure, [pick(names)].","Just kill yourself already, [pick(names)]")
			message = pick(phrases)
			to_chat(holder,SPAN_CLASS("game say","<span class='name'>[talker.name]</span> [holder.say_quote(message)], <span class='message'><span class='body'>\"[message]\"</span></span>"))
		else
			to_chat(holder,"<B>[talker.name]</B> points at [holder.name]")
			to_chat(holder,SPAN_CLASS("game say","<span class='name'>[talker.name]</span> says something softly."))
		var/image/speech_bubble = image('icons/mob/talk.dmi',talker,"h[holder.say_test(message)]")
		spawn(30) qdel(speech_bubble)
		image_to(holder,speech_bubble)
		sanity-- //don't spam them in very populated rooms.
		if(!sanity)
			return

//Spiderling skitters
/datum/hallucination/skitter
	special_flags = HAL_HEARING_DEPENDENT

/datum/hallucination/skitter/start()
	to_chat(holder,SPAN_NOTICE("The spiderling skitters[pick(" away"," around","")]."))

//Spiders in your body
/datum/hallucination/spiderbabies
	min_power = 40

/datum/hallucination/spiderbabies/start()
	if(istype(holder,/mob/living/carbon/human))
		var/mob/living/carbon/human/H = holder
		var/obj/O = pick(H.organs)
		to_chat(H,SPAN_WARNING("You feel something [pick("moving","squirming","skittering")] inside of your [O.name]!"))

//Seeing stuff
/datum/hallucination/mirage
	duration = 30 SECONDS
	max_power = 30
	var/number = 1
	var/list/things = list() //list of images to display

/datum/hallucination/mirage/Destroy()
	end()
	. = ..()

/datum/hallucination/mirage/proc/generate_mirage()
	var/icon/T = new('icons/obj/trash.dmi')
	return image(T, pick(T.IconStates()), layer = BELOW_TABLE_LAYER)

/datum/hallucination/mirage/start()
	var/list/possible_points = list()
	for(var/turf/simulated/floor/F in view(holder.client.eye, world.view+1))
		possible_points += F
	if(possible_points.len)
		for(var/i = 1 to number)
			var/image/thing = generate_mirage()
			things += thing
			thing.loc = pick(possible_points)
		holder.client.images += things

/datum/hallucination/mirage/end()
	if(holder && holder.client)
		holder.client.images -= things

//LOADSEMONEY
/datum/hallucination/mirage/money
	min_power = 20
	max_power = 45
	number = 2

/datum/hallucination/mirage/money/generate_mirage()
	return image('icons/obj/items.dmi', "cash[pick(1000,500,200,100,50)]", layer = BELOW_TABLE_LAYER)

//Blood and aftermath of firefight
/datum/hallucination/mirage/carnage
	min_power = 50
	number = 10

/datum/hallucination/mirage/carnage/generate_mirage()
	if(prob(50))
		var/image/I = image('icons/effects/blood.dmi', pick("mfloor1", "mfloor2", "mfloor3", "mfloor4", "mfloor5", "mfloor6", "mfloor7"), layer = BELOW_TABLE_LAYER)
		I.color = COLOR_BLOOD_HUMAN
		return I
	else
		var/image/I = image('icons/effects/blood.dmi', "gib[pick("arm", "leg", "torso")]_flesh", layer = BELOW_TABLE_LAYER, dir = pick(GLOB.alldirs), pixel_x = rand(-10,10), pixel_y = rand(-10,10))
		I.color = WOOD_COLOR_PALE
		return I

//Fake attack
/datum/hallucination/fakeattack
	min_power = 30

/datum/hallucination/fakeattack/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	for(var/mob/living/M in oview(C,1))
		return TRUE

/datum/hallucination/fakeattack/start()
	for(var/mob/living/M in oview(holder,1))
		to_chat(holder, SPAN_DANGER("[M] has punched [holder]!"))
		holder.playsound_local(get_turf(holder),SFX_PUNCH,50)

//Fake injection
/datum/hallucination/fakeattack/hypo
	min_power = 30

/datum/hallucination/fakeattack/hypo/start()
	holder.custom_pain(SPAN_WARNING("You feel a tiny prick!"), 1, TRUE)

//////////////////////////////////////////////////////////////////////////////////////////////////////
// Additional hallucination types (adapted from Aurora.3, reimplemented on our datum base)
//////////////////////////////////////////////////////////////////////////////////////////////////////

// A disembodied voice whispers directly into your mind.
/datum/hallucination/whisper
	min_power = 20
	var/list/voices = list("A familiar voice", "A distant voice", "A child's voice", "Something inside your head", "Your own voice", "A ghastly voice")
	var/list/messages = list("You are not alone.", "It is right behind you.", "Run.", "Do you hear it too?", "They know what you did.", "It's in your blood.", "Look behind you.", "You should not have come here.", "It can see you.", "We are always watching.")

/datum/hallucination/whisper/start()
	to_chat(holder, SPAN_WARNING("<b>[pick(voices)]</b> whispers directly into your mind, <i>\"[pick(messages)]\"</i>"))
	hal_playsound(get_turf(holder), pick('sounds/hallucinations/behind_you1.ogg', 'sounds/hallucinations/behind_you2.ogg', 'sounds/hallucinations/i_see_you1.ogg', 'sounds/hallucinations/i_see_you2.ogg', 'sounds/hallucinations/turn_around1.ogg', 'sounds/hallucinations/turn_around2.ogg'), 50)
	hal_emote("shiver")

// Imagining a nearby person acting against you.
/datum/hallucination/paranoia
	min_power = 15
	allow_duplicates = 0
	var/list/actions = list("glances at you suspiciously.", "reaches for something at their belt.", "mutters something under their breath.", "clenches their fists.", "watches you a little too closely.", "smiles at you without any warmth.")

/datum/hallucination/paranoia/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	for(var/mob/living/M in oview(C))
		if(!M.stat)
			return 1
	return 0

/datum/hallucination/paranoia/start()
	var/list/nearby = list()
	for(var/mob/living/M in oview(holder))
		if(!M.stat)
			nearby += M
	if(!length(nearby))
		return
	to_chat(holder, SPAN_WARNING("<b>[pick(nearby)]</b> [pick(actions)]"))

// A phantom needle.
/datum/hallucination/prick
	min_power = 15
	max_power = 40

/datum/hallucination/prick/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	for(var/mob/living/M in oview(C, 1))
		if(!M.stat)
			return 1
	return 0

/datum/hallucination/prick/start()
	holder.custom_pain(SPAN_WARNING("You feel a tiny prick!"), 1, TRUE)

// Something moving inside you.
/datum/hallucination/insides
	min_power = 35
	max_power = 75

/datum/hallucination/insides/start()
	var/verb_word = pick("moving", "squirming", "skittering", "writhing", "burrowing", "crawling")
	if(ishuman(holder))
		var/mob/living/carbon/human/H = holder
		if(length(H.organs))
			var/obj/O = pick(H.organs)
			to_chat(holder, SPAN_DANGER("You feel something [verb_word] inside your [O.name]!"))
			return
	to_chat(holder, SPAN_DANGER("You feel something [verb_word] inside of you!"))

// Phantom pain.
/datum/hallucination/pain
	min_power = 10

/datum/hallucination/pain/start()
	var/pain_word = pick("a sharp pain in your chest", "a throbbing ache behind your eyes", "a dull pain in your limbs", "a burning sensation across your skin", "a stabbing pain in your side", "your joints aching")
	to_chat(holder, SPAN_DANGER("You feel [pain_word]!"))

// A nearby person suddenly seems trustworthy.
/datum/hallucination/friendly
	min_power = 5
	max_power = 45

/datum/hallucination/friendly/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	for(var/mob/living/M in oview(C))
		if(!M.stat)
			return 1
	return 0

/datum/hallucination/friendly/start()
	var/list/nearby = list()
	for(var/mob/living/M in oview(holder))
		if(!M.stat)
			nearby += M
	if(!length(nearby))
		return
	var/mob/living/pal = pick(nearby)
	var/list/thoughts = list("[pal] looks trustworthy.", "You feel as if [pal] is a relatively friendly individual.", "You feel yourself paying more attention to what [pal] is saying.", "[pal] has your best interests at heart, you can feel it.", "A quiet voice tells you that [pal] should be considered a friend.", "[pal] will keep you safe.", "You feel captivated by [pal]'s charisma.")
	to_chat(holder, SPAN_NOTICE("<i>[pick(thoughts)]</i>"))

// Temporary hallucinated pacifism.
/datum/hallucination/passive
	min_power = 25
	allow_duplicates = 0
	duration = 45 SECONDS

/datum/hallucination/passive/can_affect(mob/living/carbon/C)
	if(HAS_TRAIT(C, TRAIT_PACIFISM))
		return 0
	return ..()

/datum/hallucination/passive/start()
	var/message = pick("You hurt so many people before... You have to stop.", "You won't hurt anyone ever again.", "Violence has caused so many problems. It's time to stop.", "The idea of conflict is terrifying!", "You realize that violence isn't the answer. Ever.", "You're struck by an overwhelming sense of guilt for your past acts of violence!")
	to_chat(holder, SPAN_DANGER("A sudden realization surges to the forefront of your mind. [message]"))
	ADD_TRAIT(holder, TRAIT_PACIFISM, "hallucination_passive")

/datum/hallucination/passive/end()
	if(holder)
		REMOVE_TRAIT(holder, TRAIT_PACIFISM, "hallucination_passive")
		to_chat(holder, SPAN_NOTICE("You no longer feel passive."))

// Hallucinated blood pooling around you.
/datum/hallucination/mirage/bleeding
	min_power = 30
	duration = 20 SECONDS
	allow_duplicates = 0
	number = 4

/datum/hallucination/mirage/bleeding/start()
	to_chat(holder, SPAN_DANGER("The flesh on your body splits open. It doesn't hurt, but the blood won't stop coming..."))
	..()

/datum/hallucination/mirage/bleeding/generate_mirage()
	var/image/I = image('icons/effects/blood.dmi', pick("mfloor1", "mfloor2", "mfloor3", "mfloor4", "mfloor5", "mfloor6", "mfloor7"), layer = BELOW_TABLE_LAYER)
	I.color = COLOR_BLOOD_HUMAN
	return I

// A phantom cinematic message briefly flashes onto the screen. This is the
// automatic, in-play caller for the screen_alerts system.
/datum/hallucination/screen_text
	min_power = 25
	allow_duplicates = 0
	var/list/screen_messages = list(
		"YOU ARE NOT ALONE",
		"IT SEES YOU",
		"THE WALLS ARE BREATHING",
		"RUN.",
		"CONTAINMENT FAILURE",
		"LOOK BEHIND YOU",
	)

/datum/hallucination/screen_text/start()
	if(!holder || !holder.client)
		return
	holder.play_screen_text(pick(screen_messages))

// A dark humanoid silhouette glimpsed at the edge of vision that drifts and
// then vanishes. Client-only image; no mob is created.
/datum/hallucination/peripheral_figure
	min_power = 25
	duration = 7 SECONDS
	allow_duplicates = 0
	var/image/figure
	var/variant = "shadow"

/datum/hallucination/peripheral_figure/can_affect(mob/living/carbon/C)
	if(!..())
		return 0
	for(var/turf/T in view(7, C))
		if(get_dist(C, T) >= 6)
			return 1
	return 0

/datum/hallucination/peripheral_figure/start()
	if(!holder || !holder.client)
		return
	var/turf/owner_turf = get_turf(holder)
	if(!owner_turf)
		return
	var/list/candidates = list()
	var/list/preferred = list()
	for(var/turf/T in view(7, owner_turf))
		if(T.density)
			continue
		var/dist = get_dist(owner_turf, T)
		if(dist < 3 || dist > 7)
			continue
		candidates += T
		if(peripheral_to_side(T, owner_turf))
			preferred += T
	if(!length(candidates))
		return
	var/turf/spot
	if(length(preferred) && prob(60))
		spot = pick(preferred)
	else
		spot = pick(candidates)
	variant = get_variant()
	figure = image(icon = 'icons/mob/human.dmi', loc = spot, icon_state = "body_m_s", layer = MOB_LAYER + 0.1)
	figure.color = "#0b0b0d"
	apply_variant()
	holder.client.images += figure
	if(prob(50))
		hal_playsound(owner_turf, pick('sounds/hallucinations/far_noise.ogg', 'sounds/hallucinations/veryfar_noise.ogg', 'sounds/hallucinations/look_up1.ogg'), 35)
	addtimer(CALLBACK(src, PROC_REF(drift)), 2 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(proximity_check)), 1 SECONDS)

/datum/hallucination/peripheral_figure/proc/peripheral_to_side(turf/T, turf/owner_turf)
	var/rel_x = T.x - owner_turf.x
	var/rel_y = T.y - owner_turf.y
	switch(holder.dir)
		if(NORTH, SOUTH)
			return abs(rel_x) > 1
		if(EAST, WEST)
			return abs(rel_y) > 1
	return FALSE

/datum/hallucination/peripheral_figure/proc/get_variant()
	if(holder && holder.hallucination_power >= 70)
		return "watcher"
	if(holder && holder.hallucination_power >= 45)
		return "crawler"
	return "shadow"

/datum/hallucination/peripheral_figure/proc/apply_variant()
	if(!figure)
		return
	var/matrix/M = matrix()
	figure.alpha = 220
	figure.pixel_y = rand(-4, 4)
	switch(variant)
		if("watcher")
			figure.alpha = 235
			figure.pixel_y = rand(6, 12)
			M.Scale(1, 1.35)
		if("crawler")
			figure.alpha = 200
			figure.pixel_y = rand(-10, -4)
			M.Scale(1.2, 0.6)
	figure.transform = M
	figure.pixel_x = rand(-8, 8)

/datum/hallucination/peripheral_figure/proc/drift()
	if(!figure || !holder || !holder.client)
		return
	figure.pixel_x += rand(-24, 24)
	figure.pixel_y += rand(-16, 16)

/datum/hallucination/peripheral_figure/proc/proximity_check()
	if(!figure || !holder)
		return
	var/turf/figure_turf = figure.loc
	if(figure_turf && get_dist(figure_turf, holder) <= 2)
		vanish()
		return
	if(figure)
		addtimer(CALLBACK(src, PROC_REF(proximity_check)), 1 SECONDS)

/datum/hallucination/peripheral_figure/proc/vanish()
	if(figure && holder && holder.client)
		holder.client.images -= figure
	qdel(figure)
	figure = null

/datum/hallucination/peripheral_figure/end()
	vanish()

/datum/hallucination/apparition
	min_power = 35
	duration = 16 SECONDS
	allow_duplicates = 0
	var/image/ghost
	var/borrowed_name
	var/turf/ghost_turf

/datum/hallucination/apparition/start()
	if(!holder || !holder.client)
		return
	var/list/source = pick_source()
	var/turf/spot = pick_spawn_turf()
	if(!spot)
		return
	ghost_turf = spot
	if(source && source["icon"])
		borrowed_name = source["name"]
		ghost = image(icon = source["icon"], loc = spot, layer = MOB_LAYER + 0.1)
		to_chat(holder, SPAN_WARNING("[borrowed_name] is standing there, watching you. They should not be here."))
		hal_playsound(get_turf(holder), pick('sounds/hallucinations/i_see_you1.ogg', 'sounds/hallucinations/i_see_you2.ogg', 'sounds/hallucinations/behind_you1.ogg'), 45)
	else
		ghost = image(icon = 'icons/mob/human.dmi', icon_state = "body_m_s", loc = spot, layer = MOB_LAYER + 0.1)
		ghost.color = "#0b0b0d"
		ghost.alpha = 220
		to_chat(holder, SPAN_WARNING("A featureless figure stands at the edge of your vision."))
	holder.client.images += ghost
	run_actor()

/datum/hallucination/apparition/proc/pick_source()
	var/mob/living/carbon/human/H = holder
	if(!istype(H))
		return null
	var/list/nearby = list()
	for(var/mob/living/carbon/human/other in GLOB.human_mob_list)
		if(other == H || other.stat == DEAD || QDELETED(other))
			continue
		if(get_dist(H, other) <= 12)
			nearby += other
	if(length(nearby))
		var/mob/living/carbon/human/borrowed = pick(nearby)
		return list("icon" = getFlatIcon(borrowed), "name" = borrowed.real_name || borrowed.name)
	if(H.sanity && length(H.sanity.seen_creatures))
		return H.sanity.seen_creatures[pick(H.sanity.seen_creatures)]
	return null

/datum/hallucination/apparition/proc/pick_spawn_turf()
	var/list/candidates = list()
	for(var/turf/T in view(7, holder))
		if(get_dist(holder, T) >= 5 && !T.density)
			candidates += T
	return length(candidates) ? pick(candidates) : null

/datum/hallucination/apparition/proc/remove_ghost()
	if(ghost)
		if(holder && holder.client)
			holder.client.images -= ghost
		QDEL_NULL(ghost)

/datum/hallucination/apparition/proc/run_actor()
	set waitfor = FALSE
	var/list/path = get_path_to(holder, ghost_turf, 12, min_target_dist = 1)
	if(length(path) > 1)
		reverseRange(path)
	var/path_index = 2
	for(var/i in 1 to 14)
		if(!ghost || !holder || !holder.client)
			return
		var/turf/holder_turf = get_turf(holder)
		if(!holder_turf)
			break
		var/turf/dest
		if(length(path) && path_index <= length(path))
			dest = path[path_index]
			path_index++
		else
			dest = get_step_towards(ghost_turf, holder_turf)
		if(!dest || dest == ghost_turf || dest.density)
			break
		ghost_turf = dest
		ghost.loc = ghost_turf
		if(i >= 2 && is_observed())
			break
		if((i == 3 || i == 6) && prob(75) && !holder_is_deaf())
			speak_line()
			sleep(12)
			if(!ghost)
				return
		if(get_dist(ghost_turf, holder_turf) <= 1)
			break
		sleep(7)
	if(!ghost)
		return
	var/ghost_name = borrowed_name ? borrowed_name : "The figure"
	if(holder && holder.client)
		to_chat(holder, SPAN_USERDANGER("[ghost_name] is gone the instant you look straight at it."))
	remove_ghost()

/datum/hallucination/apparition/proc/is_observed()
	if(!holder || !ghost_turf)
		return FALSE
	var/turf/holder_turf = get_turf(holder)
	if(!holder_turf || get_dist(holder_turf, ghost_turf) > 4)
		return FALSE
	return get_dir(holder_turf, ghost_turf) == holder.dir

/datum/hallucination/apparition/proc/speak_line()
	if(!holder || !holder.client || !ghost_turf)
		return
	var/image/typing = image('icons/mob/talk.dmi', ghost_turf, "typing")
	holder.client.images += typing
	sleep(8)
	if(holder && holder.client)
		holder.client.images -= typing
	qdel(typing)
	var/speaker = borrowed_name ? borrowed_name : "A faceless figure"
	var/list/lines = list(
		"Can you see me?",
		"You should not have come here.",
		"You left me behind.",
		"Help me.",
		"Don't look away.",
		"It is already too late.",
		"I am still here.",
		"Why didn't you save me?",
	)
	var/message = pick(lines)
	to_chat(holder, SPAN_CLASS("game say", "<span class='name'>[speaker]</span> [holder.say_quote(message)], <span class='message'><span class='body'>\"[message]\"</span></span>"))
	var/image/bubble = image('icons/mob/talk.dmi', ghost_turf, "h[holder.say_test(message)]")
	holder.client.images += bubble
	spawn(12)
		if(holder && holder.client)
			holder.client.images -= bubble
		qdel(bubble)

/datum/hallucination/apparition/end()
	remove_ghost()
