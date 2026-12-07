// SCP-XXXX — "A taste of the divine"

#define SCPXXXX_ROLL_AMOUNT 3

/datum/reagent/scpXXXX
	name = "SCP-XXXX"
	description = "An oily golden-green residue. Smells faintly of incense and old churches."
	taste_description = "divinity"
	color = "#8a9a3c"
	reagent_state = LIQUID
	metabolism = REM * 0.05
	hidden_from_codex = TRUE
	should_admin_log = TRUE

/datum/reagent/scpXXXX/affect_ingest(mob/living/carbon/M, alien, removed)
	. = ..()
	expose(M, removed)

/datum/reagent/scpXXXX/affect_blood(mob/living/carbon/M, alien, removed)
	expose(M, removed)

/datum/reagent/scpXXXX/smoked

/datum/reagent/scpXXXX/smoked/expose(mob/living/carbon/M, dose)
	..(M, dose, /datum/status_effect/scpXXXX_divine/smoked)

/// First exposure applies the decade-long sermon; later doses refresh it.
/datum/reagent/scpXXXX/proc/expose(mob/living/carbon/M, dose, effect_type = /datum/status_effect/scpXXXX_divine)
	if(!istype(M) || M.SCP)
		return
	if(!M.has_status_effect(/datum/status_effect/scpXXXX_divine))
		M.apply_status_effect(effect_type)
		if(ishuman(M))
			var/mob/living/carbon/human/H = M
			H.adjust_sanity(-10, "scpXXXX")
			H.traumatize(TRAUMA_PSYCHOLOGICAL, 15)
		log_and_message_staff("[key_name(M)] ingested SCP-XXXX and has begun receiving the guidance of a Christian religious figure.")
	// Violent 5%: decided at first exposure only, matching PI-XXXX-02.
	if(!M.chem_doses["scpXXXX_violence_rolled"])
		M.chem_doses["scpXXXX_violence_rolled"] = TRUE
		if(prob(5))
			M.chem_doses["scpXXXX_violent"] = TRUE

/datum/status_effect/scpXXXX_divine
	id = "scpXXXX_divine"
	duration = 10 HOURS
	tick_interval = 8 SECONDS
	status_type = STATUS_EFFECT_REPLACE
	alert_type = /atom/movable/screen/alert/status_effect/scpXXXX_divine

	/// Is this subject in the violent 5%?
	var/violent = FALSE
	/// Which figure is guiding them this episode.
	var/guide = "the prophet Jesus"

	/// Forced proclamations (spoken aloud).
	var/static/list/proclamations = list(
		"I am a prophet!",
		"The Lord has spoken to me!",
		"Angels we have heard on high!",
		"Sweetly singing o'er the plains!",
		"Gloria! In excelsis Deo!",
		"How great is our God!",
		"Repent! The Kingdom of Heaven is at hand!",
		"Blessed are the poor in spirit!",
		"I have seen the face of God!",
		"Let me tell you about our Lord and savior!",
		"Play Jelly Roll! Play Jelly Roll!",
	)

	/// Whispered guidance from the figure (to the subject only).
	var/static/list/guidance = list(
		"A gentle voice tells you that you are loved.",
		"A gentle voice tells you that you are forgiven.",
		"A gentle voice tells you to spread the good news.",
		"A gentle voice hums the melody of a familiar hymn.",
		"A gentle voice tells you that your suffering has purpose.",
		"You feel an overwhelming, holy peace.",
	)

	/// Penitent emotes (forced).
	var/static/list/penitent_emotes = list("cry", "laugh", "bow", "sulk", "shiver", "drool")

	/// Figure roll table.
	var/static/list/guides = list(
		"the prophet Jesus",
		"the prophet Moses",
		"God the Father",
		"God the Son",
		"God the Holy Spirit",
		"The Godhead",
		"American rapper Jelly Roll",
	)

/datum/status_effect/scpXXXX_divine/on_creation(mob/living/new_owner, initial_dose = 0)
	. = ..()
	if(. == null || QDELETED(src))
		return
	var/mob/living/carbon/carbon_owner = owner
	violent = carbon_owner && carbon_owner.chem_doses["scpXXXX_violent"] ? TRUE : FALSE
	guide = pick(guides)
	to_chat(owner, SPAN_CLASS("antagdesc", "You feel the presence of [guide]. Everything is going to be okay. Everything is DIVINE."))
	// First-tick outburst.
	do_outburst()

/datum/status_effect/scpXXXX_divine/tick(seconds_per_tick, times_fired)
	if(QDELETED(owner) || owner.stat == DEAD)
		return
	var/still_dosed = owner.reagents.has_reagent(/datum/reagent/scpXXXX)
	if(!still_dosed && iscarbon(owner))
		var/mob/living/carbon/carbon_owner = owner
		var/datum/reagents/ingested = carbon_owner.get_ingested_reagents()
		still_dosed = ingested && ingested.has_reagent(/datum/reagent/scpXXXX)
	if(!still_dosed && prob(2))
		owner.remove_status_effect(src)
		return
	do_outburst()

/datum/status_effect/scpXXXX_divine/proc/do_outburst()
	if(owner.stat != CONSCIOUS)
		return
	if(violent)
		do_violent_outburst()
		return
	// 95% nonviolent table.
	switch(rand(1, 10))
		if(1 to 3)
			owner.say(pick(proclamations))
		if(4 to 5)
			owner.emote(pick(penitent_emotes))
		if(6 to 7)
			to_chat(owner, SPAN_NOTICE("[pick(guidance)]"))
		if(8)
			owner.say(pick(list("Gloria!", "Hosanna!", "Hallelujah!", "Amen!")))
		if(9)
			owner.visible_message(SPAN_NOTICE("[owner] drops to [p_their()] knees in penitence."), SPAN_NOTICE("You drop to your knees in penitence."))
			owner.emote("collapse")
		if(10)
			var/mob/living/carbon/hallucinating = owner
			if(istype(hallucinating))
				hallucinating.adjust_hallucination(1 MINUTE, 20)

/// PI-XXXX-02 behavior: wrestle weapons from armed personnel.
/datum/status_effect/scpXXXX_divine/proc/do_violent_outburst()
	// Find the nearest armed human.
	var/mob/living/carbon/human/H
	var/obj/item/gun/gun
	for(var/mob/living/carbon/human/candidate in view(7, owner))
		if(candidate == owner || candidate.stat == DEAD || candidate.SCP)
			continue
		var/obj/item/gun/candidate_gun = locate(/obj/item/gun) in candidate
		if(candidate_gun)
			H = candidate
			gun = candidate_gun
			break
	if(!H)
		to_chat(owner, SPAN_WARNING("You search for a weapon to take. [guide] has not yet shown you the way."))
		return
	if(!(gun in H) || get_dist(owner, H) > 1)
		to_chat(owner, SPAN_WARNING("[H] carries a weapon. [guide] commands you to take it."))
		return
	owner.visible_message(SPAN_DANGER("[owner] lunges at [H], trying to wrest [gun] away! \"Let go, in the name of God let go!\""), SPAN_USERDANGER("You must take the weapon. [guide] commands it."))
	owner.do_attack_animation(H)
	playsound(get_turf(owner), 'sounds/weapons/thudswoosh.ogg', 40, TRUE)
	// The struggle: 25% to knock the weapon loose, always a scuffle.
	if(prob(25))
		H.drop_from_inventory(gun)
		gun.forceMove(get_turf(H))
		owner.visible_message(SPAN_DANGER("[gun] is wrested from [H]'s grip!"))
		// Jameson dumped the weapons in trash bins afterwards.
		if(prob(50) && owner.put_in_hands(gun))
			addtimer(CALLBACK(src, PROC_REF(dump_weapon), gun), 10 SECONDS)
		else
			gun.throw_at(pick(orange(3, get_turf(H))), 3, 1)
	else
		H.Weaken(2)
		owner.Weaken(1)
	log_and_message_staff("[key_name(owner)] (SCP-XXXX violent episode) attempted to disarm [key_name(H)].")

/datum/status_effect/scpXXXX_divine/proc/dump_weapon(obj/item/gun/gun)
	if(QDELETED(gun) || !owner)
		return
	// Weapons end up "in various trash bins across the site".
	var/obj/machinery/disposal/bin = locate(/obj/machinery/disposal) in orange(7, owner)
	if(bin)
		gun.forceMove(bin)
		return
	gun.forceMove(get_turf(owner))

/datum/status_effect/scpXXXX_divine/on_remove()
	if(owner)
		to_chat(owner, SPAN_NOTICE("The presence of [guide] fades. Whatever you said or did while it was with you... you do not stand by it."))
	return ..()

/atom/movable/screen/alert/status_effect/scpXXXX_divine
	name = "The Divine"
	desc = "You feel the guidance of a Christian religious figure. Everything is holy. Everything is fine."

// -----------------------------
//        The bag itself
// -----------------------------

/obj/item/reagent_containers/food/snacks/scpXXXX
	name = "resealable plastic bag"
	desc = "A Ziploc brand resealable plastic bag. The words \"A taste of the divine\" are written on it in black marker. It contains a suspiciously golden-green herb."
	icon = 'icons/obj/trash.dmi'
	icon_state = "plasticbag"
	bitesize = 0.5
	food_reagents = list(/datum/reagent/scpXXXX = 12)
	var/initial_grams = 12

/obj/item/reagent_containers/food/snacks/scpXXXX/New()
	. = ..()
	SCP = new /datum/scp(
		src,
		"anomalous herb",
		SCP_SAFE,
		"XXXX",
	)
	if(SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)

/obj/item/reagent_containers/food/snacks/scpXXXX/forceMove(atom/dest)
	var/atom/old_loc = loc
	. = ..()
	if(old_loc && istype(old_loc, /obj/structure/scp_containment_safe) && !(istype(loc, /obj/structure/scp_containment_safe)))
		if(SCP && SCP.research)
			SCP.research.set_containment_status(SCP_BREACHED)
	else if(istype(loc, /obj/structure/scp_containment_safe) && SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)

/// Burning a pinch — the church censer mechanic. Lighters, welders and
/// incinerators all call attackby with their fire sources on the item.
/obj/item/reagent_containers/food/snacks/scpXXXX/attackby(obj/item/W, mob/user)
	if(isflamesource(W) && reagents && reagents.total_volume >= 1)
		user.visible_message(SPAN_WARNING("[user] burns a pinch of the herb from the bag. A sweet, acrid smoke rises."), SPAN_WARNING("You burn a pinch of the herb. A sweet, acrid smoke rises."))
		burn_pinch(get_turf(src))
		return
	if(istype(W, /obj/item/rolling_paper))
		roll_into(W, user)
		return
	return ..()

/obj/item/reagent_containers/food/snacks/scpXXXX/proc/roll_into(obj/item/rolling_paper/paper, mob/user)
	if(!istype(paper) || !user)
		return FALSE
	if(!istype(user, /mob/living) || user.incapacitated())
		return FALSE
	if(!Adjacent(user) || !paper.Adjacent(user))
		return FALSE
	if(!reagents || reagents.total_volume < SCPXXXX_ROLL_AMOUNT)
		to_chat(user, SPAN_WARNING("Not enough herb left in the bag to roll a cigarette."))
		return FALSE
	if(!user.unEquip(paper))
		to_chat(user, SPAN_WARNING("You can't take \the [paper] out of \the [paper.loc]."))
		return FALSE
	var/obj/item/clothing/mask/smokable/cigarette/rolled/R = new(get_turf(src))
	R.chem_volume = SCPXXXX_ROLL_AMOUNT
	R.reagents.add_reagent(/datum/reagent/scpXXXX/smoked, SCPXXXX_ROLL_AMOUNT)
	R.brand = "handrolled from \the [src]"
	to_chat(user, SPAN_NOTICE("You sprinkle a pinch of the herb into \the [paper] and roll it tight."))
	reagents.remove_reagent(/datum/reagent/scpXXXX, SCPXXXX_ROLL_AMOUNT)
	user.put_in_active_hand(R)
	qdel(paper)
	remaining_grams_check()
	return TRUE

/// Release a chem-smoke cloud carrying 1u of the reagent; anyone who
/// breathes it gets a much lighter exposure than eating it.
/obj/item/reagent_containers/food/snacks/scpXXXX/proc/burn_pinch(turf/T)
	if(!T || !reagents || reagents.total_volume < 1)
		return
	reagents.remove_reagent(/datum/reagent/scpXXXX, 1)
	var/datum/effect/effect/system/smoke_spread/chem/S = new /datum/effect/effect/system/smoke_spread/chem
	S.attach(T)
	S.set_up(reagents, 4, 0, T)
	S.start()
	playsound(T, 'sounds/effects/smoke.ogg', 50, TRUE, -3)
	remaining_grams_check()

/obj/item/reagent_containers/food/snacks/scpXXXX/On_Consume(mob/living/carbon/eater)
	remaining_grams_check()
	return ..()

/obj/item/reagent_containers/food/snacks/scpXXXX/proc/remaining_grams_check()
	var/left = reagents ? reagents.total_volume : 0
	if(left <= 0)
		visible_message(SPAN_NOTICE("The bag is empty."))
		if(SCP && SCP.research)
			log_and_message_staff("SCP-XXXX has been fully consumed ([initial_grams]g used).")
	else if(left <= 1)
		log_and_message_staff("SCP-XXXX supply is running low ([left]g remaining).")

/datum/status_effect/scpXXXX_divine/smoked
	duration = 2 HOURS

// 914: keep the anomaly out of the conversion table.
/obj/item/reagent_containers/food/snacks/scpXXXX/Conversion914(mode = MODE_ONE_TO_ONE, mob/user = usr)
	return src
