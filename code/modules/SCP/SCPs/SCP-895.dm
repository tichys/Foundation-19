/obj/structure/closet/coffin/scp895
	name = "oak coffin"
	desc = "an ornate oak coffin"
	var/exposure_time = 0
	var/static_radius = 5
	var/proximity_radius = 2
	var/next_proximity_event = 0
	var/list/affected_viewers = list()
	var/feeding_corpses = 0
	var/feed_bonus = 0

/obj/structure/closet/coffin/scp895/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src,
		"oak coffin",
		SCP_EUCLID,
		"895",
		SCP_MEMETIC
	)
	SCP.memeticFlags = MCAMERA
	SCP.memetic_proc = TYPE_PROC_REF(/obj/structure/closet/coffin/scp895, effect)
	SCP.compInit()
	START_PROCESSING(SSobj, src)

/obj/structure/closet/coffin/scp895/Destroy()
	affected_viewers = list()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/closet/coffin/scp895/Process()
	if(opened)
		exposure_time += 1
	else
		exposure_time = max(0, exposure_time - 1)
	for(var/viewer_ref in affected_viewers)
		var/new_level = max(0, affected_viewers[viewer_ref] - 1)
		if(new_level <= 0)
			affected_viewers -= viewer_ref
		else
			affected_viewers[viewer_ref] = new_level
	if(world.time >= next_proximity_event)
		next_proximity_event = world.time + 8 SECONDS
		proximity_dread()

/obj/structure/closet/coffin/scp895/proc/get_viewer_level(mob/living/carbon/human/H)
	if(!H)
		return 0
	return affected_viewers[REF(H)] || 0

/obj/structure/closet/coffin/scp895/proc/set_viewer_level(mob/living/carbon/human/H, level)
	if(!H)
		return
	affected_viewers[REF(H)] = level

/obj/structure/closet/coffin/scp895/proc/proximity_dread()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || H.SCP)
			continue
		if(!H.client || get_dist(H, src) > proximity_radius)
			continue
		if(!prob(25))
			continue
		proximity_effect(H, max(10, get_viewer_level(H)))

/obj/structure/closet/coffin/scp895/proc/effect(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD || target.SCP)
		return
	target.do_unique_hallucination(list(/datum/hallucination/mirage/carnage))
	var/gain = rand(4, 9) + feed_bonus + min(15, round(exposure_time / 10))
	var/level = min(100 + feed_bonus, get_viewer_level(target) + gain)
	set_viewer_level(target, level)
	viewer_effect(target, level)

/obj/structure/closet/coffin/scp895/proc/viewer_effect(mob/living/carbon/human/target, level)
	if(!target || level <= 0)
		return
	if(level >= 5 && prob(10))
		to_chat(target, SPAN_WARNING("The camera feed of the coffin flickers. Something shifts in the dark inside it."))
		target.adjust_hallucination(6 SECONDS, 3)
	if(level >= 10 && prob(15))
		to_chat(target, SPAN_WARNING("You feel uneasy looking at the camera feed."))
		playsound(target, 'sounds/hallucinations/growl1.ogg', 20, TRUE)
	if(level >= 20 && prob(15))
		to_chat(target, SPAN_DANGER("The camera feed shows a dark shape moving in the corner of the frame."))
		playsound(target, 'sounds/hallucinations/growl1.ogg', 25, TRUE)
		target.adjust_hallucination(6 SECONDS, 5)
	if(level >= 25 && prob(15))
		to_chat(target, SPAN_DANGER("You see something wrong in the camera feed - a shape that shouldn't be there."))
		playsound(target, 'sounds/hallucinations/growl2.ogg', 30, TRUE)
	if(level >= 35 && prob(15))
		to_chat(target, SPAN_DANGER("A face appears in the camera feed - pale, gaunt, and staring directly at you. It vanishes when you blink."))
		playsound(target, 'sounds/hallucinations/growl2.ogg', 35, TRUE)
		target.adjust_hallucination(8 SECONDS, 8)
	if(level >= 40 && prob(15))
		to_chat(target, SPAN_DANGER("A corpse stares back at you from the monitor. For a moment, it looks like someone you know."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 40, TRUE)
		apply_damage_type(target, 2, DAMAGE_ABSTRACT_COGNITOHAZARD)
	if(level >= 50 && prob(15))
		to_chat(target, SPAN_DANGER("The camera feed shows a body on the floor. As you watch, it turns its head to look at you."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 45, TRUE)
		apply_damage_type(target, 3, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_hallucination(10 SECONDS, 10)
	if(level >= 55 && prob(15))
		to_chat(target, SPAN_USERDANGER("DEATH. You see it everywhere in the feed. Every face is a skull. Every shadow holds a body."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 50, TRUE)
		apply_damage_type(target, 5, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_sanity(-15, "scp895_intense")
	if(level >= 65 && prob(15))
		to_chat(target, SPAN_USERDANGER("The bodies in the camera feed begin to move. They crawl toward the lens, reaching for YOU."))
		playsound(target, 'sounds/hallucinations/growl2.ogg', 55, TRUE)
		apply_damage_type(target, 7, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_hallucination(12 SECONDS, 15)
	if(level >= 70 && prob(20))
		to_chat(target, SPAN_USERDANGER("Your heart races as the imagery becomes unbearable. Corpses fill every frame. You cannot look away."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 60, TRUE)
		apply_damage_type(target, 10, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_sanity(-20, "scp895_severe")
	if(level >= 80 && prob(20))
		to_chat(target, SPAN_USERDANGER("You see YOURSELF dead in the camera feed. Your own corpse stares back with empty eyes."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 65, TRUE)
		apply_damage_type(target, 15, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_sanity(-25, "scp895_self_image")
	if(level >= 85 && prob(25))
		to_chat(target, SPAN_USERDANGER("The figure in the coffin knows your name. It shows you your corpse, over and over."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 70, TRUE)
		apply_damage_type(target, 20, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_sanity(-30, "scp895_terror")
		target.adjust_hallucination(15 SECONDS, 20)
	if(level >= 100 && prob(30))
		target.visible_message(SPAN_DANGER("[target] clutches their chest and collapses!"), SPAN_USERDANGER("YOUR HEART STOPS. THE COFFIN SHOWS YOU YOUR END."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 80, TRUE)
		apply_damage_type(target, 40, DAMAGE_ABSTRACT_COGNITOHAZARD)
		target.adjust_sanity(-50, "scp895_fatal")
		target.Weaken(15)
	if(level >= 50)
		hook_scp_combat(target, "895", 5 + feed_bonus, 0)
	if(level >= 30 && prob(8))
		camera_distortion_event(target, level)

/obj/structure/closet/coffin/scp895/proc/camera_distortion_event(mob/living/carbon/human/target, level)
	var/list/events = list(
		"The camera feed glitches - for a split second, every surface is covered in blood.",
		"Static fills the screen. When it clears, you see a figure standing where nothing was before.",
		"The camera shows the room empty. Then, slowly, a hand reaches up from the bottom of the frame.",
		"The feed inverts - white becomes black, and in the negative space you see human shapes. Dozens of them.",
		"A corpse is visible in the feed for exactly one frame. Then it's gone.",
	)
	if(level >= 70)
		events += "The camera shows YOU lying dead on the floor of this very room. You're smiling."
	to_chat(target, SPAN_DANGER("[pick(events)]"))
	target.adjust_hallucination(6 SECONDS, 5 + round(level * 0.1))

/obj/structure/closet/coffin/scp895/proc/proximity_effect(mob/living/carbon/human/target, level)
	if(level >= 5 && prob(10))
		to_chat(target, SPAN_WARNING("You feel a faint unease near the coffin."))
		playsound(target, 'sounds/hallucinations/growl1.ogg', 15, TRUE)
	if(level >= 15 && prob(10))
		to_chat(target, SPAN_WARNING("The air around the coffin feels heavy with dread."))
		playsound(target, 'sounds/hallucinations/growl2.ogg', 25, TRUE)
	if(level >= 25 && prob(10))
		to_chat(target, SPAN_DANGER("Something about the coffin fills you with a sense of impending doom."))
		playsound(target, 'sounds/hallucinations/wail.ogg', 30, TRUE)
		target.adjust_hallucination(6 SECONDS, 5)

/obj/structure/closet/coffin/scp895/attackby(obj/item/I, mob/user)
	if(ishuman(user) && (istype(I, /obj/item/reagent_containers/food/snacks/meat) || istype(I, /obj/item/organ)))
		var/mob/living/carbon/human/H = user
		feeding_corpses++
		feed_bonus = min(30, feeding_corpses * 3)
		qdel(I)
		to_chat(H, SPAN_WARNING("You place the remains into the coffin. The lid creaks shut on its own."))
		playsound(src, 'sounds/hallucinations/growl2.ogg', 50, TRUE)
		hook_scp_interaction(H, "895", "fed")
		if(feed_bonus >= 10)
			visible_message(SPAN_WARNING("The coffin's brass fittings gleam with an unnatural luster. The air grows colder."))
		if(feed_bonus >= 20)
			visible_message(SPAN_DANGER("The coffin seems to hum with satisfaction. Shadows in the room deepen."))
		if(feed_bonus >= 30)
			visible_message(SPAN_USERDANGER("The coffin SHUDDERS. Something inside it is very, very pleased."))
		return
	return ..()

/obj/structure/closet/coffin/scp895/attack_hand(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	to_chat(H, SPAN_WARNING("You touch the coffin's surface. A wave of dread passes through you."))
	playsound(H, 'sounds/hallucinations/growl1.ogg', 30, TRUE)
	hook_scp_interaction(H, "895", "touched")
	if(get_viewer_level(H) < 10)
		set_viewer_level(H, 10)

/obj/structure/closet/coffin/scp895/examine(mob/user, distance)
	. = ..()
	to_chat(user, SPAN_NOTICE("A large, dark wooden coffin with ornate brass fittings. Viewing it through camera feeds causes escalating hallucinations."))
	to_chat(user, SPAN_WARNING("Do NOT observe it through security cameras. Direct proximity is less dangerous, but still unsettling."))
	if(feed_bonus >= 20)
		to_chat(user, SPAN_USERDANGER("Something inside the coffin is awake and hungry."))
