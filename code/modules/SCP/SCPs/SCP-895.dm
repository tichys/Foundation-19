/obj/structure/closet/coffin/scp895
	name = "oak coffin"
	desc = "an ornate oak coffin"
	var/exposure_time = 0
	var/static_radius = 5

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

/obj/structure/closet/coffin/scp895/Process()
	if(opened)
		exposure_time += 1
	else
		exposure_time = max(0, exposure_time - 1)

/obj/structure/closet/coffin/scp895/proc/effect(mob/living/carbon/human/target)
	if(!target)
		return
	target.do_unique_hallucination(list(/datum/hallucination/mirage/carnage))
	switch(exposure_time)
		if(0 to 50)
			if(prob(15))
				to_chat(target, SPAN_WARNING("The camera feed of the coffin flickers. Something shifts in the dark inside it."))
				target.adjust_hallucination(15, 20)
		if(51 to 150)
			target.adjustBrainLoss(1)
			if(prob(20))
				to_chat(target, SPAN_WARNING("You feel a sense of dread washing over you as you watch the coffin..."))
				playsound(target, 'sounds/hallucinations/growl1.ogg', 25, TRUE)
				target.adjust_sanity(-3, "scp895_viewing")
		if(151 to 300)
			target.adjustBrainLoss(3)
			target.adjust_hallucination(25, 35)
			if(prob(30))
				target.adjust_drowsiness(5 SECONDS)
			if(prob(20))
				to_chat(target, SPAN_DANGER("The images in the feed become vivid - a body inside the coffin turns its head to look at you."))
				playsound(target, 'sounds/hallucinations/growl2.ogg', 30, TRUE)
				apply_damage_type(target, 2, DAMAGE_ABSTRACT_COGNITOHAZARD)
				target.adjust_sanity(-5, "scp895_viewing")
		if(301 to INFINITY)
			target.adjust_hallucination(30, 50)
			if(prob(50))
				var/obj/item/organ/internal/heart/H = target.internal_organs_by_name[BP_HEART]
				if(H)
					H.take_internal_damage(5)
				apply_damage_type(target, 5, DAMAGE_ABSTRACT_COGNITOHAZARD)
			if(prob(40))
				to_chat(target, SPAN_USERDANGER("The images burn into your mind! Every face in the feed is a corpse - yours among them!"))
				playsound(target, 'sounds/hallucinations/wail.ogg', 50, TRUE)
				target.adjust_sanity(-12, "scp895_terror")
				if(prob(20))
					target.Weaken(15)
			if(prob(10))
				hook_scp_combat(target, "895", 5, 0)
