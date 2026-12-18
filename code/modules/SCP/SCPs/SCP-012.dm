/obj/item/paper/scp012
	name = "On Mount Golgotha"
	icon = 'icons/SCP/scp-012.dmi'
	desc = "An old paper of handwritten sheet music, titled \"On Mount Golgotha\". The writing is in a conspicuous blood red."

	w_class = ITEM_SIZE_NO_CONTAINER
	show_title = FALSE

	var/contained = FALSE
	var/obj/structure/scp_containment_safe/containing_safe

	//Config

	///How long for an effect to happen
	var/effect_cooldown = 5 SECONDS

	//Mechanical

	///Keeps track of the cooldown
	var/effect_cooldown_counter

	/* Looping sound related stuff, stolen from egor */
	var/looping_sound = 'sounds/scp/012/012.ogg'
	var/looping_sound_volume = 50
	var/sound_id
	var/datum/sound_token/sound_token

/obj/item/paper/scp012/Initialize()
	START_PROCESSING(SSobj, src)

	SCP = new /datum/scp(
		src,
		"On Mount Golgotha",
		SCP_EUCLID,
		"012",
		SCP_MEMETIC
	)

	SCP.memeticFlags = MVISUAL|MAUDIBLE|MSYNCED
	SCP.memetic_proc = TYPE_PROC_REF(/obj/item/paper/scp012, memetic_effect)
	SCP.memetic_sounds = list('sounds/scp/012/012.ogg')
	SCP.compInit()

	sound_id = "[type]_[sequential_id(type)]"
	if(!sound_token)
		sound_token = GLOB.sound_player.PlayLoopingSound(src, sound_id, looping_sound, looping_sound_volume, 24, 3)

	return ..()

/obj/item/paper/scp012/Destroy()
	STOP_PROCESSING(SSobj, src)
	QDEL_NULL(SCP)
	if(containing_safe)
		containing_safe.stored_item = null
		containing_safe = null
	return ..()

/obj/item/paper/scp012/forceMove(atom/dest)
	. = ..()
	check_containment()

/obj/item/paper/scp012/proc/check_containment()
	if(istype(loc, /obj/structure/scp_containment_safe))
		if(!contained)
			contained = TRUE
			containing_safe = loc
			if(sound_token)
				sound_token.Stop()
			if(SCP && SCP.research)
				SCP.research.set_containment_status(SCP_CONTAINED)
	else
		if(contained)
			contained = FALSE
			containing_safe = null
			if(sound_token)
				sound_token = GLOB.sound_player.PlayLoopingSound(src, sound_id, looping_sound, looping_sound_volume, 24, 3)
			if(SCP && SCP.research)
				SCP.research.set_containment_status(SCP_BREACHED)
			if(SCP && SCP.is_alertable_containment())
				for(var/mob/living/carbon/human/H in viewers(7, src))
					var/datum/job/job = SSjobs.get_by_title(H.job)
					if(job && (job.department_flag & (COM|SCI|SEC)))
						to_chat(H, SPAN_DANGER("<b>CONTAINMENT ALERT:</b> SCP-012 has been removed from containment!"))

//Mechanics
/obj/item/paper/scp012/proc/memetic_effect(mob/living/carbon/human/H)
	if(contained)
		return
	if(!H || H.stat == UNCONSCIOUS || !H.can_see(src))
		return

	if(get_dist(H, src) > 1)
		step_to(H, src)
		H.Stun(2)
	else if(((world.time - effect_cooldown_counter) > effect_cooldown) || abs((world.time - effect_cooldown_counter) - effect_cooldown) < 0.1 SECONDS)
		H.Stun(60)
		if(prob(60) && H.getBruteLoss())
			H.visible_message(SPAN_WARNING("[H] smears [H.p_their()] blood on \"[name]\", writing musical notes..."))
		else if(prob(50))
			H.visible_message(SPAN_DANGER("[H] rips into [H.p_their()] own flesh and covers [H.p_their()] hands in blood!"))
			H.emote("scream")
			H.apply_damage(25, BRUTE, prob(50) ? BP_L_ARM : BP_R_ARM)
			H.drip(50)
		else if(prob(30))
			if(prob(50))
				H.visible_message(SPAN_NOTICE("[H] looks at the \"[name]\" and sighs dejectedly."))
				playsound(H, "sounds/voice/emotes/sigh_[gender2text(H.gender)].ogg", 100)
			else
				H.visible_message(SPAN_NOTICE("[H] looks at the \"[name]\" and cries."))
				playsound(H, "sounds/voice/emotes/[gender2text(H.gender)]_cry[pick(list("1","2"))].ogg", 100)
		effect_cooldown_counter = world.time
	if(!H || H.stat == UNCONSCIOUS)
		return
	if(get_dist(H, src) > 1)
		step_to(H, src)
		H.Stun(2)
	else if(((world.time - effect_cooldown_counter) > effect_cooldown) || abs((world.time - effect_cooldown_counter) - effect_cooldown) < 0.1 SECONDS)
		H.Stun(60)
		if(prob(60) && H.getBruteLoss())
			H.visible_message(SPAN_WARNING("[H] smears [H.p_their()] blood on \"[name]\", writing musical notes..."))
		else if(prob(50))
			H.visible_message(SPAN_DANGER("[H] rips into [H.p_their()] own flesh and covers [H.p_their()] hands in blood!"))
			H.emote("scream")
			H.apply_damage(25, BRUTE, prob(50) ? BP_L_ARM : BP_R_ARM)
			H.drip(50)
		else if(prob(30))
			if(prob(50))
				H.visible_message(SPAN_NOTICE("[H] looks at the \"[name]\" and sighs dejectedly."))
				playsound(H, "sounds/voice/emotes/sigh_[gender2text(H.gender)].ogg", 100)
			else
				H.visible_message(SPAN_NOTICE("[H] looks at the \"[name]\" and cries."))
				playsound(H, "sounds/voice/emotes/[gender2text(H.gender)]_cry[pick(list("1","2"))].ogg", 100)
		effect_cooldown_counter = world.time

// Overrides

/obj/item/paper/scp012/Process()
	if(contained)
		return
	SCP.meme_comp.check_viewers()
	SCP.meme_comp.activate_memetic_effects()

// Very Fine - Deletes itself and forces every mob on z level to bleed temporarily while playing the silly music
/obj/item/paper/scp012/Conversion914(mode = MODE_ONE_TO_ONE, mob/user = usr)
	switch(mode)
		if(MODE_VERY_FINE)
			log_and_message_admins("put [src] through SCP-914 on \"Very Fine\" mode.", user, src)
			for(var/mob/living/carbon/human/H in GLOB.human_mob_list)
				if(H.z != z)
					continue
				H.playsound_local(get_turf(H), looping_sound, 50, FALSE)
				to_chat(H, SPAN_USERDANGER("The music is bleeding into your body!"))
				flash_color(H, flash_color = "#ff4444", flash_time = 200)
				for(var/i = 1 to 50)
					addtimer(CALLBACK(H, TYPE_PROC_REF(/mob/living/carbon/human, drip), 2), i * rand(2 SECONDS, 10 SECONDS))
			return null
	return ..()

