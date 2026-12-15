/obj/item/organ/internal/brain
	name = "brain"
	desc = "A piece of juicy meat found in a person's head."
	organ_tag = BP_BRAIN
	parent_organ = BP_HEAD
	vital = 1
	icon_state = "brain2"
	force = 1.0
	w_class = ITEM_SIZE_SMALL
	throwforce = 1.0
	throw_speed = 3
	throw_range = 5
	origin_tech = list(TECH_BIO = 3)
	attack_verb = list("attacked", "slapped", "whacked")
	relative_size = 85
	damage_reduction = 0.25
	can_be_printed = FALSE

	var/can_use_mmi = TRUE
	var/mob/living/carbon/brain/brainmob = null
	var/const/damage_threshold_count = 10
	var/damage_threshold_value
	// When TRUE - next Life() tick will trigger severe damage effects. Basically exists as a sort of a cooldown.
	var/healed_threshold = TRUE
	/// Basically, how many Process() calls we have until hardcrit if we run out of oxygen. Maximum value is equal to its starting value.
	var/oxygen_reserve = 6
	var/insanity = 0 // higher = bad
	/// rot a dead brain has gathered; an MMI refuses the brain once this reaches max_damage~
	var/rot = 0
	/// How long a dead brain takes to rot past MMI use when nothing preserves it.
	var/rot_time = 15 MINUTES

/obj/item/organ/internal/brain/Initialize()
	. = ..()
	if(species)
		set_max_damage(species.total_health)
	else
		set_max_damage(200)

	spawn(5)
		if(brainmob && brainmob.client)
			brainmob.client.screen.len = null //clear the hud

/obj/item/organ/internal/brain/Destroy()
	QDEL_NULL(brainmob)
	return ..()

/obj/item/organ/internal/brain/Process(wait)
	if(status & ORGAN_DEAD)
		if(loc != owner)
			owner = null
		if(rot >= max_damage)
			return PROCESS_KILL
		// An MMI, a freezer or a morgue tray keeps the brain fresh.
		if(is_preserved() || istype(owner ? owner.loc : loc, /obj/structure/morgue))
			return
		// stasis on the corpse skips rot ticks the same way it skips Life(); i.e; a stasis bag at 20x lets one tick in 20 through~
		if(owner?.InStasis())
			return
		rot = min(max_damage, rot + max_damage * (wait || SSobj.wait) / rot_time)
		return

	// A living owner's Life() already runs this, so drop the extra SSobj run left over from death
	if(wait && owner && loc == owner)
		return PROCESS_KILL

	if(owner)
		if(damage > max_damage / 2 && healed_threshold)
			handle_severe_brain_damage()

		if(damage < (max_damage / 4))
			healed_threshold = TRUE

		handle_disabilities()
		handle_damage_effects()
		handle_sanity_effects()

		// Brain damage from low oxygenation or lack of blood.
		if(owner.should_have_organ(BP_HEART))

			// No heart? You are going to have a very bad time. Not 100% lethal because heart transplants should be a thing.
			var/blood_volume = owner.get_blood_oxygenation()
			if(blood_volume < BLOOD_VOLUME_SURVIVE)
				if(!owner.chem_effects[CE_STABLE] || prob(60))
					oxygen_reserve = max(0, oxygen_reserve - 1)
			else
				oxygen_reserve = min(initial(oxygen_reserve), oxygen_reserve+1)

			if(!oxygen_reserve) //(hardcrit)
				owner.Paralyse(3)

			var/can_heal = damage && damage < max_damage && (!past_damage_threshold(6) || owner.chem_effects[CE_BRAIN_REGEN])
			var/damprob

			//Effects of bloodloss
			switch(blood_volume)
				if(BLOOD_VOLUME_SAFE to INFINITY)
					if(can_heal)
						heal_damage(1)
				if(BLOOD_VOLUME_OKAY to BLOOD_VOLUME_SAFE)
					if(prob(1))
						to_chat(owner, SPAN_WARNING("You feel [pick("dizzy", "woozy", "faint")]..."))
					damprob = owner.chem_effects[CE_STABLE] ? 15 : 60
					if(!past_damage_threshold(2) && prob(damprob))
						take_internal_damage(0.25)
				if(BLOOD_VOLUME_BAD to BLOOD_VOLUME_OKAY)
					owner.set_eye_blur_if_lower(6 SECONDS)
					damprob = owner.chem_effects[CE_STABLE] ? 20 : 80
					if(!past_damage_threshold(4) && prob(damprob))
						take_internal_damage(0.5)
					if(!owner.paralysis && prob(10))
						owner.Paralyse(rand(1,3))
						to_chat(owner, SPAN_WARNING("You feel extremely [pick("dizzy", "woozy", "faint")]..."))
				if(BLOOD_VOLUME_SURVIVE to BLOOD_VOLUME_BAD)
					owner.set_eye_blur_if_lower(6 SECONDS)
					damprob = owner.chem_effects[CE_STABLE] ? 22 : 90
					if(!past_damage_threshold(6) && prob(damprob))
						take_internal_damage(1)
					if(!owner.paralysis && prob(15))
						owner.Paralyse(3, 5)
						to_chat(owner, SPAN_DANGER("You feel extremely [pick("dizzy", "woozy", "faint")]..."))
				if(-(INFINITY) to BLOOD_VOLUME_SURVIVE) // Also see heart.dm, being below this point puts you into cardiac arrest.
					owner.set_eye_blur_if_lower(6 SECONDS)
					damprob = owner.chem_effects[CE_STABLE] ? 25 : 100
					if(prob(damprob))
						take_internal_damage(2)

		// Alkysine and the like passively heal brain damage below certain threshold
		var/brain_heal_effect = owner.chem_effects[CE_BRAIN_REGEN]
		if(brain_heal_effect && !past_damage_threshold(7 + brain_heal_effect))
			heal_damage(brain_heal_effect)

	return ..()

/obj/item/organ/internal/brain/show_decay_status(mob/user)
	// A brain in a head or an MMI has no decay worth reporting.
	if(owner || is_preserved())
		return
	// the same rules mmi/attackby() checks; nothing to bond means no MMI will take it~
	if(!brainmob || !can_use_mmi)
		to_chat(user, SPAN_WARNING("There's nothing left in \the [src] for an MMI to bond with."))
		return
	if(!(status & ORGAN_DEAD))
		if(germ_level >= INFECTION_LEVEL_TWO)
			to_chat(user, SPAN_NOTICE("\The [src] is starting to spoil, but an MMI would still take it."))
		else
			to_chat(user, SPAN_NOTICE("\The [src] is still fresh enough for an MMI."))
		return
	if(rot >= max_damage)
		to_chat(user, SPAN_WARNING("\The [src] has rotted too far for any MMI to take it."))
	else if(rot >= max_damage / 2)
		to_chat(user, SPAN_NOTICE("The decay is spreading through \the [src]; it won't stay fit for an MMI much longer."))
	else
		to_chat(user, SPAN_NOTICE("The decay has set into \the [src], but it is still fresh enough for an MMI."))

/obj/item/organ/internal/brain/die()
	// rot only starts counting on the first death; a second die() call must not reset it~
	if(!(status & ORGAN_DEAD))
		rot = 0
	..()
	// Keep processing so the dead brain rots toward the MMI cutoff.
	START_PROCESSING(SSobj, src)

/obj/item/organ/internal/brain/removed(mob/living/user)
	if(!istype(owner))
		return ..()

	if(name == initial(name))
		name = "\the [owner.real_name]'s [initial(name)]"

	var/mob/living/simple_animal/borer/borer = owner.has_brain_worms()
	if(borer)
		borer.detatch() //Should remove borer if the brain is removed - RR

	transfer_identity(owner)
	return..()

/obj/item/organ/internal/brain/replaced(mob/living/target)
	if(!..())
		return FALSE

	if(target.key)
		target.ghostize()

	if(brainmob)
		if(brainmob.mind)
			brainmob.mind.transfer_to(target)
		else
			target.key = brainmob.key

	return TRUE

/obj/item/organ/internal/brain/surgical_fix(mob/user)
	var/blood_volume = owner.get_blood_oxygenation()
	if(blood_volume < BLOOD_VOLUME_SURVIVE)
		to_chat(user, SPAN_DANGER("Parts of [src] didn't survive the procedure due to lack of air supply!"))
		set_max_damage(Floor(max_damage - 0.25*damage))
	heal_damage(damage)

/obj/item/organ/internal/brain/get_scarring_level()
	. = (species.total_health - max_damage)/species.total_health

/obj/item/organ/internal/brain/get_mechanical_assisted_descriptor()
	return "machine-interface [name]"

/obj/item/organ/internal/brain/take_internal_damage(damage, silent = FALSE)
	set waitfor = FALSE
	..()
	if(!owner)
		return
	if(damage >= 10) // This probably won't be triggered by oxyloss or mercury. Probably.
		var/damage_secondary = damage * 0.20
		owner.flash_eyes()
		owner.adjust_eye_blur(damage_secondary SECONDS)
		owner.adjust_confusion(damage_secondary SECONDS)
		if(damage >= 25)
			owner.Weaken(round(damage_secondary * 0.5, 1))
		if(prob(30))
			addtimer(CALLBACK(src, PROC_REF(brain_damage_callback), damage), rand(6, 20) SECONDS, TIMER_UNIQUE)

/obj/item/organ/internal/brain/can_recover()
	return ~status & ORGAN_DEAD

/obj/item/organ/internal/brain/robotize()
	replace_self_with(/obj/item/organ/internal/posibrain)

/obj/item/organ/internal/brain/mechassist()
	replace_self_with(/obj/item/organ/internal/mmi_holder)

/obj/item/organ/internal/brain/getToxLoss()
	return FALSE

/obj/item/organ/internal/brain/set_max_damage(ndamage)
	..()
	// Never 0, past_damage_threshold() divides by it
	damage_threshold_value = max(1, round(max_damage / damage_threshold_count))

/obj/item/organ/internal/brain/proc/replace_self_with(replace_path)
	var/mob/living/carbon/human/tmp_owner = owner
	qdel(src)
	if(tmp_owner)
		tmp_owner.internal_organs_by_name[organ_tag] = new replace_path(tmp_owner, 1)
		tmp_owner = null

/obj/item/organ/internal/brain/proc/transfer_identity(mob/living/carbon/H)
	if(!brainmob)
		brainmob = new(src)
		brainmob.SetName(H.real_name)
		brainmob.real_name = H.real_name
		brainmob.dna = H.dna.Clone()
		brainmob.timeofhostdeath = H.timeofdeath

	if(H.mind)
		H.mind.transfer_to(brainmob)

	to_chat(brainmob, SPAN_NOTICE("You feel slightly disoriented. That's normal when you're just \a [initial(src.name)]."))
	callHook("debrain", list(brainmob))

/obj/item/organ/internal/brain/proc/get_current_damage_threshold()
	return round(damage / damage_threshold_value)

/obj/item/organ/internal/brain/proc/past_damage_threshold(threshold)
	return (get_current_damage_threshold() > threshold)

/obj/item/organ/internal/brain/proc/handle_severe_brain_damage()
	set waitfor = FALSE
	healed_threshold = FALSE
	to_chat(owner, "<span class = 'notice' font size='10'><B>Where am I...?</B></span>")
	sleep(5 SECONDS)
	if(!owner)
		return
	to_chat(owner, "<span class = 'notice' font size='10'><B>What's going on...?</B></span>")
	sleep(10 SECONDS)
	if(!owner)
		return
	to_chat(owner, "<span class = 'notice' font size='10'><B>What happened...?</B></span>")
	if(owner.psi)
		owner.psi.check_latency_trigger(40, "physical trauma")

/obj/item/organ/internal/brain/proc/brain_damage_callback(damage) //Confuse them as a somewhat uncommon aftershock. Side note: Only here so a spawn isn't used. Also, for the sake of a unique timer.
	if (!owner)
		return
	to_chat(owner, "<span class = 'notice' font size='10'><B>I can't remember which way is forward...</B></span>")
	owner.adjust_confusion(damage SECONDS)

/obj/item/organ/internal/brain/proc/handle_disabilities()
	if(owner.stat)
		return
	if((owner.disabilities & EPILEPSY) && prob(1))
		owner.seizure()
	else if((owner.disabilities & TOURETTES) && prob(10))
		switch(rand(1, 3))
			if(1)
				owner.emote("twitch")
			if(2 to 3)
				owner.say("[prob(50) ? ";" : ""][pick("SHIT", "PISS", "FUCK", "CUNT", "COCKSUCKER", "MOTHERFUCKER", "TITS")]")
		owner.adjust_jitter(10 SECONDS)
	else if((owner.disabilities & NERVOUS) && prob(10))
		owner.set_stutter_if_lower(10 SECONDS)

/obj/item/organ/internal/brain/proc/handle_damage_effects()
	if(owner.stat)
		return
	if(damage > 5 && prob(1))
		owner.custom_pain("Your head feels numb and painful.", 10)
	if(is_bruised() && prob(1) && !owner.has_status_effect(/datum/status_effect/eye_blur))
		to_chat(owner, SPAN_WARNING("It becomes hard to see for some reason."))
		owner.set_eye_blur_if_lower(5 SECONDS)
	if(damage >= 0.5 * max_damage && prob(1) && owner.get_active_hand())
		to_chat(owner, SPAN_DANGER("Your hand won't respond properly, and you drop what you are holding!"))
		owner.unequip_item()
	if(damage >= 0.75 * max_damage)
		owner.adjust_slurring(2 SECONDS)
	if(is_broken())
		if(!owner.lying)
			to_chat(owner, SPAN_DANGER("You black out!"))
		owner.Paralyse(10)

// Magic number;
// "designed" such that 120u of Citalopram are needed
// to go from full insanity to complete sanity.
// I forgot how I did the math for this, so trust me bro
#define CHEM_SANITY_MULTIPLIER (5/6)

/obj/item/organ/internal/brain/proc/get_sanity_level()
	switch(insanity)
		if(-INFINITY to 0.4*BRAIN_MAX_INSANITY)
			return SL_SANE
		if(0.4*BRAIN_MAX_INSANITY to 0.7*BRAIN_MAX_INSANITY) // Stressed.
			return SL_STRESSED
		if(0.7*BRAIN_MAX_INSANITY to 0.9*BRAIN_MAX_INSANITY) // Starting to go insane.
			return SL_DISTRESSED
		if(0.9*BRAIN_MAX_INSANITY to INFINITY) // Schizophrenic med student.
			return SL_INSANE
	return SL_SANE // something went wrong.

/obj/item/organ/internal/brain/proc/handle_sanity_effects()
	if(owner.stat) // Dead => Don't change sanity
		return
	// reagent effect
	var/dmg_amt = owner.chem_effects[CE_SANITY] * REM * CHEM_SANITY_MULTIPLIER
	if(dmg_amt) // A sanity check. Get it?
		take_sanity_damage(-dmg_amt, TRUE)

	switch(get_sanity_level())
	 // if(SL_SANE) // you're sane, don't do anything
		if(SL_STRESSED) // Stressed.
			// to be implemented
		if(SL_DISTRESSED) // Starting to go insane.
			if(prob(1))
				owner.hallucination(insanity * 1.2, insanity)
		if(SL_INSANE) // Schizophrenic med student.
			if(prob(3))
				owner.hallucination(insanity * 2, insanity)

/obj/item/organ/internal/brain/proc/take_sanity_damage(damage, silent)
	insanity = Clamp(insanity + damage, 0, BRAIN_MAX_INSANITY)


#undef CHEM_SANITY_MULTIPLIER
