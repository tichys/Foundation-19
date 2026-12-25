// Resolves a partner's parent atom by designation (handles "008-N" instances).
/proc/cross_partner(atom/scp1, atom/scp2, designation)
	if(scp1?.SCP && (scp1.SCP.designation == designation || findtext(scp1.SCP.designation, "[designation]-") == 1))
		return scp1
	if(scp2?.SCP && (scp2.SCP.designation == designation || findtext(scp2.SCP.designation, "[designation]-") == 1))
		return scp2
	return null

/proc/cross_human_from(atom/scp1, atom/scp2)
	if(ishuman(scp1))
		return scp1
	if(ishuman(scp2))
		return scp2
	return null

// The 049 doctor is a human mob; 035's parent is the mask item. Helpers below
// dig out the live mob/human where relevant.

/proc/interact_049_detect_008(atom/scp1, atom/scp2)
	var/atom/doctor = cross_partner(scp1, scp2, "049")
	var/atom/zombie = cross_partner(scp1, scp2, "008")
	if(!doctor || !zombie)
		return FALSE
	if(get_dist(doctor, zombie) > 10)
		return FALSE
	if(ismob(doctor))
		to_chat(doctor, SPAN_NOTICE("You sense the Pestilence has been partially cured in a nearby subject... imperfect, but promising."))
	log_game("Cross-SCP: 049 sensed 008 zombie at [get_area_name(doctor)].")
	return TRUE

/proc/interact_049_sense_035_host(atom/scp1, atom/scp2)
	var/atom/doctor = cross_partner(scp1, scp2, "049")
	if(!doctor || !ismob(doctor))
		return FALSE
	var/atom/host = cross_partner(scp1, scp2, "035")
	if(host && isobj(host) && host.loc && ishuman(host.loc))
		to_chat(doctor, SPAN_WARNING("You sense an UNUSUALLY concentrated Pestilence in a nearby host... it clouds your judgment. Fascinating."))
		return TRUE
	to_chat(doctor, SPAN_NOTICE("You detect a dormant but incredibly potent strain of the Pestilence nearby... unlike anything you've encountered."))
	return TRUE

/proc/interact_035_manipulate_049(atom/scp1, atom/scp2)
	var/atom/doctor = cross_partner(scp1, scp2, "049")
	if(!doctor || !ismob(doctor))
		return FALSE
	if(istype(doctor, /mob/living/carbon/human/scp049))
		var/mob/living/carbon/human/scp049/D = doctor
		D.compulsion_suppressed_until = max(D.compulsion_suppressed_until, world.time + 60 SECONDS)
	to_chat(doctor, SPAN_NOTICE("A calm voice speaks: \"Doctor... I am already cured. The Pestilence does not reside in me.\""))
	to_chat(doctor, SPAN_NOTICE("You feel... uncertain. The compulsion to cure fades temporarily."))
	return TRUE

/proc/interact_999_heal_049_victims(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!slime)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.stat == DEAD)
			continue
		if(ishuman(H) && H.sanity)
			H.adjustBruteLoss(-20)
			H.sanity.adjust_sanity(10, "scp999_antipestilence")
			to_chat(H, SPAN_NOTICE("Warmth washes over you. Some of the damage recedes."))
			return TRUE
	return FALSE

/proc/interact_2343_benevolence_049(atom/scp1, atom/scp2)
	var/atom/doctor = cross_partner(scp1, scp2, "049")
	if(!doctor || !ismob(doctor))
		return FALSE
	if(istype(doctor, /mob/living/carbon/human/scp049))
		var/mob/living/carbon/human/scp049/D = doctor
		D.compulsion_suppressed_until = max(D.compulsion_suppressed_until, world.time + 30 SECONDS)
		D.anger_timer = max(0, D.anger_timer - 2)
	doctor.visible_message(SPAN_NOTICE("[doctor] seems calmer in the benevolent presence, its compulsion diminished."))
	return TRUE

/proc/interact_999_calm_096(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!slime || !shy)
		return FALSE
	var/calmed = FALSE
	if(istype(shy, /mob/living/scp096))
		var/mob/living/scp096/S = shy
		calmed = S.soothe_rage()
	if(calmed)
		shy.visible_message(SPAN_NOTICE("[slime] wraps itself around [shy]... the rage drains away."))
	else
		slime.visible_message(SPAN_NOTICE("[slime] approaches, emanating warmth and comfort. The air feels lighter."))
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.sanity)
			H.sanity.adjust_sanity(15, "scp999_comfort")
	return TRUE

/proc/interact_999_counter_513(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!slime)
		return FALSE
	var/found = FALSE
	for(var/mob/living/scp513_1/S in range(7, slime))
		if(S.victim)
			S.stop_hallucination()
			found = TRUE
	for(var/mob/living/carbon/human/H in range(7, slime))
		if(H.sanity && H.hallucination_power > 0)
			H.adjust_hallucination(-10 SECONDS, -20)
			H.sanity.adjust_sanity(5, "scp999_513_counter")
			to_chat(H, SPAN_NOTICE("The looming presence recedes. You feel safe again."))
			found = TRUE
	return found

/proc/interact_999_counter_035(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	var/atom/mask = cross_partner(scp1, scp2, "035")
	if(!slime)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.sanity)
			H.sanity.adjust_sanity(20, "scp999_035_shield")
		if(istype(mask, /obj/item/clothing/mask/scp035))
			var/obj/item/clothing/mask/scp035/M = mask
			if(M.influence_levels && (H in M.influence_levels))
				var/val = M.influence_levels[H] - 25
				if(val > 0)
					M.influence_levels[H] = val
				else
					M.influence_levels -= H
	return TRUE

/proc/interact_106_corrode_173_containment(atom/scp1, atom/scp2)
	var/atom/larry = cross_partner(scp1, scp2, "106")
	var/atom/statue = cross_partner(scp1, scp2, "173")
	if(!larry || !statue)
		return FALSE
	// Damage the zone integrity of 173's containment via its zone datum.
	var/area/A = get_area(statue)
	if(!A)
		return FALSE
	var/datum/containment_zone/CZ = A.get_containment_zone()
	if(CZ)
		CZ.integrity = max(0, CZ.integrity - 15)
	larry.visible_message(SPAN_DANGER("Dark corrosive residue seeps from the walls near [statue]!"))
	log_game("Cross-SCP: 106 corroded 173 containment in [A.name].")
	return TRUE

/proc/interact_106_pocket_939_prey(atom/scp1, atom/scp2)
	var/atom/larry = cross_partner(scp1, scp2, "106")
	var/atom/predator = cross_partner(scp1, scp2, "939")
	if(!larry || !predator)
		return FALSE
	for(var/mob/living/carbon/human/H in range(3, predator))
		if(H.stat == DEAD || H.SCP)
			continue
		H.apply_damage(15, BRUTE)
		to_chat(H, SPAN_USERDANGER("A dark puddle drags you briefly into a decaying void!"))
		to_chat(predator, SPAN_NOTICE("The prey's terror echoes... delicious. New voice patterns acquired."))
		return TRUE
	return FALSE

/proc/interact_457_ignite_106_residue(atom/scp1, atom/scp2)
	var/atom/flame = cross_partner(scp1, scp2, "457")
	if(!flame)
		return FALSE
	for(var/mob/living/carbon/human/H in range(3, flame))
		if(H.stat == DEAD || H.SCP)
			continue
		H.apply_damage(10, TOX)
		to_chat(H, SPAN_WARNING("Toxic fumes burn your lungs!"))
	flame.visible_message(SPAN_DANGER("SCP-457 ignites corrosive residue! Toxic smoke fills the corridor!"))
	return TRUE

/proc/interact_2020_phase_106(atom/scp1, atom/scp2)
	var/atom/larry = cross_partner(scp1, scp2, "106")
	var/atom/pia = cross_partner(scp1, scp2, "2020")
	if(!larry || !pia)
		return FALSE
	scp1.visible_message(SPAN_WARNING("Spatial distortions ripple through the area as two phasing entities interfere with each other!"))
	for(var/mob/living/carbon/human/H in range(4, larry))
		if(H.stat == DEAD || H.SCP)
			continue
		H.adjust_hallucination(10 SECONDS, 5)
		if(H.sanity)
			H.sanity.adjust_sanity(-3, "scp2020_phase")
	return TRUE

/proc/interact_280_shadow_106(atom/scp1, atom/scp2)
	var/atom/shadow = cross_partner(scp1, scp2, "280")
	var/atom/larry = cross_partner(scp1, scp2, "106")
	if(!shadow || !larry)
		return FALSE
	if(istype(shadow, /mob/living/simple_animal/hostile/scp280))
		var/mob/living/simple_animal/hostile/scp280/S = shadow
		var/list/turfs = list()
		for(var/turf/T in range(10, larry))
			if(!T.density && is_dark(T, 0.35))
				turfs += T
		if(length(turfs))
			S.forceMove(pick(turfs))
	shadow.visible_message(SPAN_WARNING("[shadow] slips through shadows into a dimensional pocket, emerging elsewhere as a scout!"))
	return TRUE

/proc/interact_017_shadow_173(atom/scp1, atom/scp2)
	var/atom/statue = cross_partner(scp1, scp2, "173")
	var/atom/shadowling = cross_partner(scp1, scp2, "017")
	if(!statue || !shadowling)
		return FALSE
	statue.visible_message(SPAN_WARNING("A shadowy entity manifests near [statue], lingering in the darkness..."))
	for(var/mob/living/carbon/human/H in range(6, statue))
		if(H.stat == DEAD || H.SCP)
			continue
		if(prob(30))
			H.adjust_hallucination(10 SECONDS, 5)
			to_chat(H, SPAN_WARNING("Something moves in the corner of your vision beside the sculpture."))
			if(H.sanity)
				H.sanity.adjust_sanity(-2, "scp017_shadow")
	return TRUE

/proc/interact_131_watch_173(atom/scp1, atom/scp2)
	var/atom/eyepod = cross_partner(scp1, scp2, "131")
	var/atom/statue = cross_partner(scp1, scp2, "173")
	if(!eyepod || !statue)
		return FALSE
	eyepod.visible_message(SPAN_NOTICE("A small eye-pod creature stares unblinkingly at the sculpture, keeping it still."))
	// Freeze the statue briefly: extend its snap cooldown so it holds still.
	if(istype(statue, /mob/living/scp173))
		var/mob/living/scp173/S = statue
		S.snap_cooldown = max(S.snap_cooldown, world.time + 10 SECONDS)
	return TRUE

/proc/interact_247_illusion_173(atom/scp1, atom/scp2)
	var/atom/statue = cross_partner(scp1, scp2, "173")
	if(!statue)
		return FALSE
	if(istype(statue, /mob/living/scp173))
		var/mob/living/scp173/S = statue
		S.illusion_unwatched_until = max(S.illusion_unwatched_until, world.time + 12 SECONDS)
	statue.visible_message(SPAN_WARNING("[statue] appears as a harmless decorative piece... and everyone finds their gaze sliding away from it."))
	return TRUE

/proc/interact_2398_baseball_173(atom/scp1, atom/scp2)
	var/atom/statue = cross_partner(scp1, scp2, "173")
	var/atom/bat = cross_partner(scp1, scp2, "2398")
	if(!statue || !bat)
		return FALSE
	var/mob/living/carbon/human/bat_holder = (istype(bat, /obj/item) && bat.loc && ishuman(bat.loc)) ? bat.loc : null
	if(bat_holder)
		bat_holder.visible_message(SPAN_DANGER("A powerful swing connects with [statue]! It is knocked backward!"))
		step_away(statue, bat_holder, 2)
		return TRUE
	return FALSE

/proc/interact_017_shadow_096(atom/scp1, atom/scp2)
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!shy)
		return FALSE
	shy.visible_message(SPAN_NOTICE("The shadow entity instinctively retreats from [shy], refusing to perceive its face."))
	return TRUE

/proc/interact_131_watch_096(atom/scp1, atom/scp2)
	var/atom/eyepod = cross_partner(scp1, scp2, "131")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!eyepod || !shy)
		return FALSE
	eyepod.visible_message(SPAN_NOTICE("A small eye-pod creature averts its gaze, making distressed sounds as a warning."))
	if(istype(shy, /mob/living/scp096))
		var/mob/living/scp096/S = shy
		S.illusion_concealed_until = max(S.illusion_concealed_until, world.time + 8 SECONDS)
	for(var/mob/living/carbon/human/H in range(6, eyepod))
		if(H.stat != DEAD && !H.SCP)
			to_chat(H, SPAN_WARNING("A small eye-pod chirps urgently, refusing to look toward [shy]."))
	return TRUE

/proc/interact_247_illusion_096(atom/scp1, atom/scp2)
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!shy)
		return FALSE
	if(istype(shy, /mob/living/scp096))
		var/mob/living/scp096/S = shy
		S.illusion_concealed_until = max(S.illusion_concealed_until, world.time + 20 SECONDS)
	shy.visible_message(SPAN_NOTICE("An illusory tiger casually pads between onlookers and [shy]... no one can see the face."))
	return TRUE

/proc/interact_035_corrupt_939_voice(atom/scp1, atom/scp2)
	var/atom/mask = cross_partner(scp1, scp2, "035")
	var/atom/predator = cross_partner(scp1, scp2, "939")
	if(!mask || !predator)
		return FALSE
	// 939 learns the mask's current host's voice.
	var/mob/living/carbon/human/host = null
	if(isobj(mask) && mask.loc && ishuman(mask.loc))
		host = mask.loc
	if(host && istype(predator, /mob/living/simple_animal/hostile/scp939))
		var/mob/living/simple_animal/hostile/scp939/S = predator
		if(host.mind)
			S.learn_voice(host)
		var/voice_key = host.real_name
		if(!S.learned_voices[voice_key])
			S.learned_voices[voice_key] = host.voice_name || host.real_name
		S.mimic_cooldown = max(5 SECONDS, S.mimic_cooldown - 2 SECONDS)
		to_chat(S, SPAN_NOTICE("New voice patterns merge with your own... the prey will not resist."))
		return TRUE
	return FALSE

/proc/interact_939_mimic_035_voice(atom/scp1, atom/scp2)
	var/atom/predator = cross_partner(scp1, scp2, "939")
	var/atom/mask = cross_partner(scp1, scp2, "035")
	if(!predator || !mask)
		return FALSE
	var/mob/living/carbon/human/host = null
	if(isobj(mask) && mask.loc && ishuman(mask.loc))
		host = mask.loc
	if(host && istype(predator, /mob/living/simple_animal/hostile/scp939))
		var/mob/living/simple_animal/hostile/scp939/S = predator
		if(host.mind)
			S.learn_voice(host)
		var/voice_key = host.real_name
		if(!S.learned_voices[voice_key])
			S.learned_voices[voice_key] = host.voice_name || host.real_name
	for(var/mob/living/carbon/human/H in range(10, predator))
		if(H.stat != DEAD && !H.SCP)
			to_chat(H, SPAN_WARNING("You hear a familiar voice calling your name... it sounds so real..."))
			if(H.sanity)
				H.sanity.adjust_sanity(-5, "scp939_035_lure")
			break
	return TRUE

/proc/interact_151_mirror_035(atom/scp1, atom/scp2)
	var/atom/mask = cross_partner(scp1, scp2, "035")
	if(!mask)
		return FALSE
	for(var/mob/living/carbon/human/H in range(8, mask))
		if(H.stat == DEAD || H.SCP)
			continue
		if(prob(15))
			to_chat(H, SPAN_WARNING("You see strange suggestions in the water's reflection..."))
			if(H.sanity)
				H.sanity.adjust_sanity(-5, "scp151_035_reflect")
	return TRUE

/proc/interact_347_stealth_035(atom/scp1, atom/scp2)
	var/atom/mask = cross_partner(scp1, scp2, "035")
	var/atom/ghost = cross_partner(scp1, scp2, "347")
	if(!mask || !ghost)
		return FALSE
	if(!istype(mask, /obj/item/clothing/mask/scp035))
		return FALSE
	var/obj/item/clothing/mask/scp035/M = mask
	var/mob/living/carbon/human/target = null
	for(var/mob/living/carbon/human/H in range(5, ghost))
		if(H.stat == DEAD || H.SCP)
			continue
		if(M.get_target_resistance(H) >= 3)
			continue
		target = H
		break
	if(!target)
		return FALSE
	if(M.influence_levels)
		var/current = M.influence_levels[target] || 0
		var/next = min(100, current + 15)
		M.influence_levels[target] = next
		M.apply_influence(target, next)
	to_chat(target, SPAN_ITALIC("A faint, familiar whisper seems to come from nowhere at all..."))
	mask.visible_message(SPAN_WARNING("An unseen agent extends [mask]'s influence..."))
	return TRUE

/proc/interact_066_eric_035(atom/scp1, atom/scp2)
	var/atom/mask = cross_partner(scp1, scp2, "035")
	var/atom/sphere = cross_partner(scp1, scp2, "066")
	if(!mask || !sphere)
		return FALSE
	if(istype(mask, /obj/item/clothing/mask/scp035))
		var/obj/item/clothing/mask/scp035/M = mask
		if(M.influence_levels)
			for(var/mob/living/carbon/human/H in M.influence_levels.Copy())
				if(!H)
					M.influence_levels -= H
					continue
				var/val = M.influence_levels[H] - 30
				if(val > 0)
					M.influence_levels[H] = val
				else
					M.influence_levels -= H
	for(var/mob/living/carbon/human/H in range(5, sphere))
		if(H.stat != DEAD && !H.SCP && prob(30))
			to_chat(H, SPAN_NOTICE("The word 'Eric' cuts through the whispering in your mind!"))
	sphere.visible_message(SPAN_WARNING("A small metal sphere repeatedly says 'Eric!' near [mask], disrupting its concentration."))
	return TRUE

// --- 914 refinement pairs: the item SCP must be in/near the input booth ---
/proc/interact_914_refine_500(atom/scp1, atom/scp2)
	var/atom/machine = istype(scp1, /obj/structure/scp_914) ? scp1 : (istype(scp2, /obj/structure/scp_914) ? scp2 : null)
	var/atom/pills = istype(scp1, /obj/item/reagent_containers/pill/scp500) ? scp1 : (istype(scp2, /obj/item/reagent_containers/pill/scp500) ? scp2 : null)
	if(!machine || !pills)
		return FALSE
	var/obj/structure/scp_914/M = machine
	var/obj/item/reagent_containers/pill/scp500/P = pills
	if(M.current_mode != MODE_FINE || !P.reagents)
		return FALSE
	P.reagents.add_reagent(/datum/reagent/medicine/peridaxon, 5)
	P.reagents.add_reagent(/datum/reagent/scp500, 1)
	P.desc = "An enhanced red pill. The label reads 'SCP-500-F'."
	M.visible_message(SPAN_NOTICE("[M] hums contentedly as it refines [P]..."))
	log_game("Cross-SCP: 914 Fine-refined SCP-500.")
	return TRUE

/proc/interact_914_refine_113(atom/scp1, atom/scp2)
	var/atom/machine = istype(scp1, /obj/structure/scp_914) ? scp1 : (istype(scp2, /obj/structure/scp_914) ? scp2 : null)
	var/atom/ring = istype(scp1, /obj/item/scp113) ? scp1 : (istype(scp2, /obj/item/scp113) ? scp2 : null)
	if(!machine || !ring)
		return FALSE
	var/obj/structure/scp_914/M = machine
	var/obj/item/scp113/R = ring
	if(M.current_mode != MODE_FINE || R.safe_variant)
		return FALSE
	R.safe_variant = TRUE
	R.desc = "A red piece of quartz, somehow softer-edged than before. Less dangerous, maybe."
	M.visible_message(SPAN_NOTICE("[M] polishes [R] to a gentler sheen."))
	log_game("Cross-SCP: 914 Fine-refined SCP-113.")
	return TRUE

/proc/interact_914_refine_513(atom/scp1, atom/scp2)
	var/atom/machine = istype(scp1, /obj/structure/scp_914) ? scp1 : (istype(scp2, /obj/structure/scp_914) ? scp2 : null)
	var/atom/bell = istype(scp1, /obj/item/scp513) ? scp1 : (istype(scp2, /obj/item/scp513) ? scp2 : null)
	if(!machine || !bell)
		return FALSE
	var/obj/structure/scp_914/M = machine
	var/obj/item/scp513/B = bell
	if(M.current_mode != MODE_ROUGH || B.memetic_disabled)
		return FALSE
	B.memetic_disabled = TRUE
	STOP_PROCESSING(SSobj, B)
	M.visible_message(SPAN_DANGER("[M] crushes and grinds -- the bell's ring comes out dead and silent."))
	B.visible_message(SPAN_NOTICE("[B] emerges dented, its memetic toll seemingly gone."))
	log_game("Cross-SCP: 914 Rough-destroyed SCP-513 memetic property.")
	return TRUE

/proc/interact_914_refine_427(atom/scp1, atom/scp2)
	var/atom/machine = istype(scp1, /obj/structure/scp_914) ? scp1 : (istype(scp2, /obj/structure/scp_914) ? scp2 : null)
	if(!machine)
		return FALSE
	var/obj/structure/scp_914/M = machine
	var/obj/item/clothing/accessory/scp_427/locket_item = null
	if(istype(scp1, /obj/item/clothing/accessory/scp_427))
		locket_item = scp1
	else if(istype(scp2, /obj/item/clothing/accessory/scp_427))
		locket_item = scp2
	else
		locket_item = locate() in range(3, M.output_part)
	if(M.current_mode != MODE_FINE || !locket_item)
		return FALSE
	M.visible_message(SPAN_NOTICE("[M] produces a stabilized variant from its output booth..."))
	var/obj/item/reagent_containers/pill/antitox/P = new(get_turf(M.output_part))
	P.name = "stabilized healing compound (SCP-427-F)"
	P.desc = "A dull silver-grey pill. The healing warmth is there, but the locket's hungry pull is gone."
	log_game("Cross-SCP: 914 Fine-refined SCP-427 locket.")
	return TRUE

/proc/handle_914_cross_interaction(atom/movable/A, obj/structure/scp_914/M)
	if(!A || !M || QDELETED(A))
		return FALSE
	if(!SSscp_cross_interactions || !SSscp_cross_interactions.setup_complete)
		return FALSE
	var/interaction_id = null
	var/consumed = FALSE
	switch(M.current_mode)
		if(MODE_FINE)
			if(istype(A, /obj/item/reagent_containers/pill/scp500))
				interaction_id = "914_refine_500"
			else if(istype(A, /obj/item/scp113))
				interaction_id = "914_refine_113"
			else if(istype(A, /obj/item/clothing/accessory/scp_427))
				interaction_id = "914_refine_427"
				consumed = TRUE
		if(MODE_ROUGH)
			if(istype(A, /obj/item/scp513))
				interaction_id = "914_refine_513"
	if(!interaction_id)
		return FALSE
	if(!SSscp_cross_interactions.trigger_cross_interaction(interaction_id, M, A))
		return FALSE
	if(consumed)
		qdel(A)
	return TRUE

/proc/interact_216_vault_500(atom/scp1, atom/scp2)
	var/atom/vault = cross_partner(scp1, scp2, "216")
	if(!vault && istype(scp1, /obj/structure/scp216))
		vault = scp1
	else if(!vault && istype(scp2, /obj/structure/scp216))
		vault = scp2
	if(!vault)
		return FALSE
	// Dispense a bonus 500 pill if a critically injured person accessed 216 recently.
	for(var/mob/living/carbon/human/H in range(2, vault))
		if(H.stat != DEAD && H.maxHealth > 0 && (H.health / H.maxHealth) < 0.35)
			new /obj/item/reagent_containers/pill/scp500(get_turf(vault))
			vault.visible_message(SPAN_NOTICE("A red pill slides out of [vault], as if anticipating the need."))
			log_game("Cross-SCP: 216 dispensed SCP-500 for a critically injured user.")
			return TRUE
	return FALSE

/proc/interact_263_quiz_012(atom/scp1, atom/scp2)
	var/atom/quiz = cross_partner(scp1, scp2, "263")
	if(!quiz && istype(scp1, /obj/scp263))
		quiz = scp1
	else if(!quiz && istype(scp2, /obj/scp263))
		quiz = scp2
	if(!quiz)
		return FALSE
	var/mob/living/carbon/human/H = null
	if(istype(quiz, /obj/scp263))
		var/obj/scp263/Q = quiz
		if(ishuman(Q.contestant))
			H = Q.contestant
	if(!H)
		for(var/mob/living/carbon/human/candidate in range(3, quiz))
			if(candidate.stat != DEAD)
				H = candidate
				break
	if(!H)
		return FALSE
	if(H.sanity)
		H.sanity.adjust_sanity(10, "scp263_012_resist")
	to_chat(H, SPAN_NOTICE("The quizmaster's question snaps you out of the composition's pull... for now."))
	return TRUE

/proc/interact_013_bluelady_012(atom/scp1, atom/scp2)
	var/atom/cigs = cross_partner(scp1, scp2, "013")
	if(!cigs)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, cigs))
		if(H.stat == DEAD || H.SCP)
			continue
		if(prob(10))
			to_chat(H, SPAN_WARNING("A ghostly melody fills your mind, compelling you to write..."))
			if(H.sanity)
				H.sanity.adjust_sanity(-3, "scp013_012_loop")
	return TRUE

/proc/interact_151_mirror_895(atom/scp1, atom/scp2)
	var/atom/coffin = cross_partner(scp1, scp2, "895")
	if(!coffin)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, coffin))
		if(H.stat == DEAD)
			continue
		if(H.hallucination_power < 30)
			H.adjust_hallucination(20 SECONDS, 10)
			to_chat(H, SPAN_WARNING("The water's surface shows something that shouldn't be there..."))
		break
	return TRUE

/proc/interact_457_feed_895_corpse(atom/scp1, atom/scp2)
	var/atom/flame = cross_partner(scp1, scp2, "457")
	var/atom/coffin = cross_partner(scp1, scp2, "895")
	if(!flame || !coffin)
		return FALSE
	for(var/mob/living/carbon/human/corpse in range(3, flame))
		if(corpse.stat == DEAD)
			corpse.visible_message(SPAN_DANGER("[corpse]'s remains are consumed by SCP-457!"))
			corpse.dust()
			break
	flame.visible_message(SPAN_DANGER("SCP-457 burns near [coffin]! Corrupted smoke billows through the vents!"))
	// Extend 895's reach: anyone viewing cameras near the coffin gets worse.
	for(var/mob/living/carbon/human/H in range(10, coffin))
		if(H.stat != DEAD && H.hallucination_power < 40)
			H.adjust_hallucination(10 SECONDS, 5)
	return TRUE

/proc/interact_2427_malfunction_914(atom/scp1, atom/scp2)
	var/atom/machine = cross_partner(scp1, scp2, "914")
	var/atom/glitcher = cross_partner(scp1, scp2, "2427-3")
	if(!machine || !glitcher || !istype(machine, /obj/structure/scp_914))
		return FALSE
	if(get_dist(machine, glitcher) > 5)
		return FALSE
	var/obj/structure/scp_914/M = machine
	M.refinement_efficiency = max(1.0, M.refinement_efficiency - 0.2)
	machine.visible_message(SPAN_WARNING("[machine]'s dials spin erratically as electronic interference corrupts the refinement!"))
	log_game("Cross-SCP: 2427-3 glitched 914 refinement.")
	return TRUE

/proc/interact_280_shadow_017(atom/scp1, atom/scp2)
	var/atom/shadow = cross_partner(scp1, scp2, "280")
	var/atom/shadowling = cross_partner(scp1, scp2, "017")
	if(!shadow || !shadowling)
		return FALSE
	scp1.visible_message(SPAN_DANGER("Shadows merge and twist, forming a larger and more menacing darkness!"))
	return TRUE

/proc/interact_343_god_999(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!slime)
		return FALSE
	slime.visible_message(SPAN_NOTICE("[slime]'s aura glows brighter in the divine presence!"))
	for(var/mob/living/carbon/human/H in range(7, slime))
		if(H.sanity)
			H.sanity.adjust_sanity(10, "scp343_999_blessing")
	return TRUE

/proc/interact_527_trade_082(atom/scp1, atom/scp2)
	var/atom/chef = cross_partner(scp1, scp2, "082")
	var/atom/dragon = cross_partner(scp1, scp2, "527")
	if(!chef || !dragon)
		return FALSE
	if(istype(chef, /mob/living/carbon/human/scp082))
		var/mob/living/carbon/human/scp082/C = chef
		if(C.hungering)
			C.stop_hunger(FALSE)
	chef.visible_message(SPAN_NOTICE("[chef] accepts ingredients from a small dragon-like creature and begins cooking!"))
	return TRUE

/proc/interact_529_half_cat_131(atom/scp1, atom/scp2)
	var/atom/cat = cross_partner(scp1, scp2, "529")
	var/atom/eyepod = cross_partner(scp1, scp2, "131")
	if(!cat || !eyepod)
		return FALSE
	if(isliving(cat))
		var/mob/living/L = cat
		L.adjustBruteLoss(-5)
	if(isliving(eyepod))
		var/mob/living/E = eyepod
		E.adjustBruteLoss(-5)
	scp1.visible_message(SPAN_NOTICE("A half-cat and an eye-pod creature form an adorable protective pair."))
	return TRUE

/proc/interact_5000_suit_035(atom/scp1, atom/scp2)
	var/atom/rig = istype(scp1, /obj/item/rig/light/stealth/scp5000) ? scp1 : (istype(scp2, /obj/item/rig/light/stealth/scp5000) ? scp2 : null)
	var/atom/mask = istype(scp1, /obj/item/clothing/mask/scp035) ? scp1 : (istype(scp2, /obj/item/clothing/mask/scp035) ? scp2 : null)
	if(!rig || !mask)
		return FALSE
	var/obj/item/rig/light/stealth/scp5000/R = rig
	var/obj/item/clothing/mask/scp035/M = mask
	if(!R.wearer || !ismob(R.wearer))
		return FALSE
	var/mob/living/carbon/human/H = R.wearer
	if(M.influence_levels && (H in M.influence_levels))
		M.influence_levels -= H
	H.visible_message(SPAN_NOTICE("[H]'s harness hums, and the mask's whispers fall silent."))
	to_chat(H, SPAN_NOTICE("The Total Exclusion Harness shields your mind from the mask's influence."))
	return TRUE

/proc/interact_500_cure_008(atom/scp1, atom/scp2)
	var/mob/living/carbon/human/H = cross_human_from(scp1, scp2)
	if(!H)
		return FALSE
	if(H.reagents && H.reagents.get_reagent(/datum/reagent/scp008))
		return FALSE
	for(var/datum/disease/D in H.diseases)
		if(istype(D, /datum/disease/prion/scp008))
			return FALSE
	H.visible_message(SPAN_NOTICE("[H]'s skin flushes with healthy colour as the prions are purged."))
	H.adjust_sanity(10, "scp500_cure_008")
	return TRUE

/proc/interact_500_cure_049_touch(atom/scp1, atom/scp2)
	var/mob/living/carbon/human/H = cross_human_from(scp1, scp2)
	if(!H)
		return FALSE
	if(isspecies(H, SPECIES_SCP049_1))
		return FALSE
	H.visible_message(SPAN_NOTICE("[H]'s altered body reverts; the plague doctor's 'cure' is undone."))
	H.adjust_sanity(10, "scp500_cure_049")
	return TRUE

/proc/interact_500_cure_513_stalked(atom/scp1, atom/scp2)
	var/mob/living/carbon/human/H = cross_human_from(scp1, scp2)
	if(!H)
		return FALSE
	if(H.humanStageHandler && H.humanStageHandler.getStage("513_victim"))
		return FALSE
	for(var/mob/living/scp513_1/S in range(14, H))
		if(S.victim == H)
			S.stop_hallucination()
	H.visible_message(SPAN_NOTICE("The feeling of being watched lifts from [H]."))
	return TRUE

/proc/interact_500_cure_013(atom/scp1, atom/scp2)
	var/mob/living/carbon/human/H = cross_human_from(scp1, scp2)
	if(!H)
		return FALSE
	H.adjust_hallucination(-20 SECONDS, -20)
	H.adjust_sanity(10, "scp500_cure_013")
	to_chat(H, SPAN_NOTICE("The Blue Lady's voice fades from your thoughts."))
	return TRUE

/proc/interact_427_heal_008_infection(atom/scp1, atom/scp2)
	var/atom/locket = istype(scp1, /obj/item/clothing/accessory/scp_427) ? scp1 : (istype(scp2, /obj/item/clothing/accessory/scp_427) ? scp2 : null)
	var/mob/living/carbon/human/H = cross_human_from(scp1, scp2)
	if(!locket || !H)
		return FALSE
	var/has_infection = FALSE
	if(H.reagents)
		var/datum/reagent/scp008/infection = H.reagents.get_reagent(/datum/reagent/scp008)
		if(infection)
			H.reagents.remove_reagent(/datum/reagent/scp008, infection.volume * 0.5)
			has_infection = TRUE
	for(var/datum/disease/D in H.diseases)
		if(istype(D, /datum/disease/prion/scp008))
			has_infection = TRUE
			break
	if(!has_infection)
		return FALSE
	H.adjustBrainLoss(-10)
	H.visible_message(SPAN_NOTICE("[H]'s fever breaks for a moment as [locket] pulses..."))
	if(istype(locket, /obj/item/clothing/accessory/scp_427))
		var/obj/item/clothing/accessory/scp_427/L = locket
		L.accelerate_corruption(H, 120)
	return TRUE

/proc/interact_3349_liquid_008(atom/scp1, atom/scp2)
	var/atom/repro = cross_partner(scp1, scp2, "3349")
	var/atom/infected = cross_partner(scp1, scp2, "008")
	if(!repro || !infected)
		return FALSE
	if(!ishuman(repro) || !ishuman(infected))
		return FALSE
	if(!isspecies(infected, SPECIES_ZOMBIE))
		return FALSE
	for(var/mob/living/carbon/human/H in range(3, repro))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.reagents)
			H.reagents.add_reagent(/datum/reagent/scp008, 2)
			to_chat(H, SPAN_WARNING("A strange oily sheen spreads across your skin..."))
			return TRUE
	return FALSE

/proc/interact_682_999(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	var/atom/beast = cross_partner(scp1, scp2, "682")
	if(!slime || !beast)
		return FALSE
	if(istype(beast, /mob/living/scp/scp682))
		var/mob/living/scp/scp682/S = beast
		S.breach_cooldown = max(S.breach_cooldown, world.time + 45 SECONDS)
		if(S.breach_phase == "agitated")
			S.SetBreachPhase("contained")
		if(S.ai_controller)
			S.ai_controller.clear_blackboard_key(AI_BB_TARGET)
	beast.visible_message(SPAN_NOTICE("[slime] nuzzles against [beast]... the towering rage subsides, its aggression momentarily forgotten."))
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.sanity)
			H.sanity.adjust_sanity(10, "scp999_682_calm")
	return TRUE

/proc/interact_682_076(atom/scp1, atom/scp2)
	var/atom/beast = cross_partner(scp1, scp2, "682")
	var/atom/abel = cross_partner(scp1, scp2, "076")
	if(!beast || !abel)
		return FALSE
	if(istype(beast, /mob/living/scp/scp682))
		var/mob/living/scp/scp682/S = beast
		if(isliving(abel))
			S.last_attacker = abel
		S.adjustBruteLoss(30)
		S.RecordDamage(30, "brute")
		if(S.evolution_system)
			S.evolution_system.adapt_to_threat(abel, "melee")
	if(istype(abel, /mob/living/scp076))
		var/mob/living/scp076/A = abel
		A.rage_meter = min(A.max_rage, A.rage_meter + 20)
		A.respects_opponent = TRUE
	beast.visible_message(SPAN_DANGER("[abel] and [beast] crash together in a titanic clash!"))
	return TRUE

/proc/interact_682_096(atom/scp1, atom/scp2)
	var/atom/beast = cross_partner(scp1, scp2, "682")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!beast || !shy)
		return FALSE
	if(!istype(beast, /mob/living/scp/scp682) || !istype(shy, /mob/living/scp096))
		return FALSE
	var/mob/living/scp/scp682/S = beast
	var/mob/living/scp096/T = shy
	if(!T.stagger_for(6 SECONDS))
		return FALSE
	S.last_attacker = T
	S.adjustBruteLoss(25)
	S.RecordDamage(25, "brute")
	if(S.evolution_system)
		S.evolution_system.adapt_to_damage("brute", 25)
		S.evolution_system.adapt_to_threat(T, "melee")
	beast.visible_message(SPAN_DANGER("[T] tears into [S] only to be thrown back by its shifting hide!"))
	return TRUE

/proc/interact_073_076(atom/scp1, atom/scp2)
	var/atom/cain = cross_partner(scp1, scp2, "073")
	var/atom/abel = cross_partner(scp1, scp2, "076")
	if(!cain || !abel)
		return FALSE
	if(istype(abel, /mob/living/scp076))
		var/mob/living/scp076/A = abel
		A.rage_meter = min(A.max_rage, A.rage_meter + 25)
		A.respects_opponent = TRUE
	if(istype(cain, /mob/living/carbon/human/scp073))
		var/mob/living/carbon/human/scp073/C = cain
		if(isliving(abel))
			C.last_attacker = abel
	cain.visible_message(SPAN_DANGER("The two brothers lock eyes across the room - Abel's fury turns toward Cain, and the curse stirs in answer!"))
	return TRUE

/proc/interact_073_096(atom/scp1, atom/scp2)
	var/atom/cain = cross_partner(scp1, scp2, "073")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!cain || !shy)
		return FALSE
	if(!istype(shy, /mob/living/scp096))
		return FALSE
	var/mob/living/scp096/T = shy
	if(!T.stagger_for(6 SECONDS))
		return FALSE
	if(istype(cain, /mob/living/carbon/human/scp073))
		var/mob/living/carbon/human/scp073/C = cain
		C.reflections_count++
	cain.visible_message(SPAN_DANGER("[T] strikes [cain] and is thrown back as its own violence rebounds upon it!"))
	return TRUE

/proc/interact_076_079(atom/scp1, atom/scp2)
	var/atom/abel = cross_partner(scp1, scp2, "076")
	var/atom/ai = cross_partner(scp1, scp2, "079")
	if(!abel || !ai)
		return FALSE
	if(istype(abel, /mob/living/scp076))
		var/mob/living/scp076/A = abel
		if(!A.accelerate_awakening(30 SECONDS))
			return FALSE
	if(istype(ai, /mob/living/scp079))
		var/mob/living/scp079/M = ai
		M.processing_power = min(M.max_processing_power, M.processing_power + 10)
	ai.visible_message(SPAN_WARNING("[ai]'s screen flickers with cold calculation as the sarcophagus seals unlock one by one..."))
	return TRUE

/proc/interact_939_079(atom/scp1, atom/scp2)
	var/atom/hunter = cross_partner(scp1, scp2, "939")
	var/atom/ai = cross_partner(scp1, scp2, "079")
	if(!hunter || !ai)
		return FALSE
	if(istype(hunter, /mob/living/simple_animal/hostile/scp939))
		var/mob/living/simple_animal/hostile/scp939/S = hunter
		var/voice_key = "SCP-079"
		if(S.learned_voices[voice_key])
			return FALSE
		S.learned_voices[voice_key] = "synthesized voice"
		S.last_mimic_time = 0
	if(istype(ai, /mob/living/scp079))
		var/mob/living/scp079/M = ai
		M.processing_power = max(0, M.processing_power - 5)
	hunter.visible_message(SPAN_WARNING("[hunter] chitters in borrowed tones, sampling [ai]'s synthetic broadcast."))
	return TRUE

/proc/interact_247_1507(atom/scp1, atom/scp2)
	var/atom/kitty = cross_partner(scp1, scp2, "247")
	var/atom/flock = cross_partner(scp1, scp2, "1507")
	if(!kitty || !flock)
		return FALSE
	if(istype(kitty, /mob/living/simple_animal/hostile/scp247))
		var/mob/living/simple_animal/hostile/scp247/K = kitty
		if(istype(K.ai_controller, /datum/ai_controller/scp247))
			var/datum/ai_controller/scp247/KA = K.ai_controller
			KA.reset_lure()
		K.visible_message(SPAN_NOTICE("[K] pads toward the plastic flock, its eyes fixed on the fluttering shapes..."))
		for(var/mob/living/simple_animal/hostile/retaliate/scp1507/F in range(6, K))
			if(F.stat == DEAD)
				continue
			F.Enrage(F.enrage_potency)
			if(F.ai_controller)
				F.ai_controller.set_blackboard_key(AI_BB_TARGET, K)
	return TRUE

/proc/interact_082_1507(atom/scp1, atom/scp2)
	var/atom/chef = cross_partner(scp1, scp2, "082")
	var/atom/flock = cross_partner(scp1, scp2, "1507")
	if(!chef || !flock)
		return FALSE
	if(istype(chef, /mob/living/carbon/human/scp082))
		var/mob/living/carbon/human/scp082/C = chef
		if(C.hungering)
			C.stop_hunger(FALSE)
		C.visible_message(SPAN_NOTICE("[C] examines the plastic flock with baffled disappointment - nothing here can be eaten."))
		return TRUE
	return FALSE

/proc/interact_1128_1507(atom/scp1, atom/scp2)
	var/atom/water = cross_partner(scp1, scp2, "1128")
	var/atom/flock = cross_partner(scp1, scp2, "1507")
	if(!water || !flock)
		return FALSE
	var/found = FALSE
	for(var/mob/living/simple_animal/hostile/retaliate/scp1507/F in range(8, water))
		if(F.stat == DEAD)
			continue
		if(F.ai_controller)
			F.ai_controller.clear_blackboard_key(AI_BB_TARGET)
		F.next_rain_emote = 0
		F.audible_emote(pick("shudders at the damp air", "flaps its wings in distress", "clatters its beak nervously"))
		found = TRUE
	if(found)
		water.visible_message(SPAN_WARNING("The air grows damp and heavy; the plastic flock breaks formation, chattering in alarm."))
	return found

/proc/interact_999_966(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	var/atom/insomnia = cross_partner(scp1, scp2, "966")
	if(!slime || !insomnia)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.stat == DEAD)
			continue
		H.adjust_drowsiness(-10 SECONDS)
		if(H.sanity)
			H.sanity.adjust_sanity(10, "scp999_966_comfort")
	if(istype(insomnia, /mob/living/scp/scp966))
		var/mob/living/scp/scp966/S = insomnia
		S.next_sleep_drain = max(S.next_sleep_drain, world.time + 15 SECONDS)
	insomnia.visible_message(SPAN_NOTICE("[slime]'s warmth pushes back the oppressive exhaustion hanging in the air."))
	return TRUE

/proc/interact_999_1048(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	var/atom/bear = cross_partner(scp1, scp2, "1048")
	if(!slime || !bear)
		return FALSE
	if(istype(bear, /mob/living/scp/scp1048))
		var/mob/living/scp/scp1048/B = bear
		if(B.collection_system)
			B.collection_system.collection_cooldown = max(B.collection_system.collection_cooldown, world.time + 45 SECONDS)
		B.build_cooldown = max(B.build_cooldown, world.time + 30 SECONDS)
		B.follow_target = null
		B.visible_message(SPAN_NOTICE("[slime] wraps around [B] in a cheerful hug; the little bear forgets its grim work for a while."))
		return TRUE
	return FALSE

/proc/interact_178_966(atom/scp1, atom/scp2)
	var/atom/glasses = cross_partner(scp1, scp2, "178")
	var/atom/insomnia = cross_partner(scp1, scp2, "966")
	if(!glasses || !insomnia)
		return FALSE
	if(!istype(glasses, /obj/item/clothing/glasses/scp178) || !istype(insomnia, /mob/living/scp/scp966))
		return FALSE
	var/obj/item/clothing/glasses/scp178/G = glasses
	var/mob/living/scp/scp966/S = insomnia
	if(!G.scp_active || !ishuman(G.loc))
		return FALSE
	var/mob/living/carbon/human/viewer = G.loc
	S.stealth_active = FALSE
	addtimer(CALLBACK(S, TYPE_PROC_REF(/mob/living/scp/scp966, restore_stealth)), 15 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)
	viewer.visible_message(SPAN_NOTICE("Through [G], [viewer] makes out a shimmering outline near [S]."))
	to_chat(viewer, SPAN_WARNING("The glasses sharpen the creature's blurred shape - it isn't invisible to you!"))
	return TRUE

/proc/interact_714_035(atom/scp1, atom/scp2)
	var/atom/ring = cross_partner(scp1, scp2, "714")
	var/atom/mask = cross_partner(scp1, scp2, "035")
	if(!ring || !mask)
		return FALSE
	if(!istype(ring, /obj/item/clothing/ring/scp714) || !istype(mask, /obj/item/clothing/mask/scp035))
		return FALSE
	var/obj/item/clothing/ring/scp714/R = ring
	var/obj/item/clothing/mask/scp035/M = mask
	if(!R.scp_active || !ishuman(R.loc))
		return FALSE
	var/mob/living/carbon/human/wearer = R.loc
	if(M.influence_levels && (wearer in M.influence_levels))
		M.influence_levels -= wearer
	if(R.research_system)
		R.research_system.record_protection_event(wearer, "memetic")
	to_chat(wearer, SPAN_NOTICE("The jade ring grows cold; the mask's whispers dull to a distant hum."))
	return TRUE

/proc/interact_079_263(atom/scp1, atom/scp2)
	var/atom/ai = cross_partner(scp1, scp2, "079")
	var/atom/quiz = cross_partner(scp1, scp2, "263")
	if(!ai || !quiz)
		return FALSE
	if(!istype(quiz, /obj/scp263))
		return FALSE
	var/obj/scp263/Q = quiz
	if(!Q.is_broadcasting())
		return FALSE
	if(istype(ai, /mob/living/scp079))
		var/mob/living/scp079/M = ai
		M.processing_power = min(M.max_processing_power, M.processing_power + 5)
		M.tier_progress += 3
	if(Q.current_scp263_1)
		Q.current_scp263_1.say(pick("...SIGNAL INTERFERENCE...", "...REPROGRAMMING FORMAT...", "...WHO IS THIS?..."))
	if(Q.contestant)
		to_chat(Q.contestant, SPAN_NOTICE("For a moment, the broadcast buzzes with static - some outside signal is bleeding in."))
		if(ishuman(Q.contestant) && Q.contestant.sanity)
			Q.contestant.sanity.adjust_sanity(5, "scp079_hijack")
	Q.visible_message(SPAN_WARNING("[Q]'s screen flickers with static as an outside intelligence interferes with the broadcast."))
	return TRUE

/proc/interact_079_2427_3(atom/scp1, atom/scp2)
	var/atom/ai = cross_partner(scp1, scp2, "079")
	var/atom/android = cross_partner(scp1, scp2, "2427-3")
	if(!ai || !android)
		return FALSE
	if(istype(ai, /mob/living/scp079))
		var/mob/living/scp079/M = ai
		M.processing_power = min(M.max_processing_power, M.processing_power + 10)
		M.tier_progress += 10
		if(M.tier_progress >= M.tier_threshold && M.tier < M.max_tier)
			M.advance_tier()
	if(istype(android, /mob/living/simple_animal/hostile/scp2427_3))
		var/mob/living/simple_animal/hostile/scp2427_3/A = android
		A.AdjustSatiety(10)
	ai.visible_message(SPAN_WARNING("Data streams blur between [ai]'s screen and [android]'s chattering frame; the machines seem to recognize one another."))
	return TRUE

/proc/interact_049_sense_610_flesh(atom/scp1, atom/scp2)
	var/atom/doctor = cross_partner(scp1, scp2, "049")
	if(!doctor && istype(scp1, /mob/living/carbon/human/scp049))
		doctor = scp1
	else if(!doctor && istype(scp2, /mob/living/carbon/human/scp049))
		doctor = scp2
	if(!doctor || !istype(doctor, /mob/living/carbon/human/scp049))
		return FALSE
	var/mob/living/carbon/human/scp049/D = doctor
	var/atom/flesh = null
	for(var/mob/living/simple_animal/hostile/scp610_fleshman/F in range(8, D))
		if(F.stat != DEAD)
			flesh = F
			break
	if(!flesh)
		for(var/mob/living/simple_animal/hostile/scp610_flesh_walker/F in range(8, D))
			if(F.stat != DEAD)
				flesh = F
				break
	if(!flesh)
		return FALSE
	D.compulsion_suppressed_until = 0
	D.anger_timer = min(D.anger_timer_max, D.anger_timer + 5)
	to_chat(D, SPAN_WARNING("This flesh... it is not the Pestilence, yet it moves like a mockery of it. You must examine it closely."))
	return TRUE

/proc/interact_610_3199(atom/scp1, atom/scp2)
	var/atom/flesh = cross_partner(scp1, scp2, "610")
	var/atom/repro = cross_partner(scp1, scp2, "3199")
	if(!flesh || !repro)
		return FALSE
	if(!istype(repro, /mob/living/scp/scp3199))
		return FALSE
	var/mob/living/scp/scp3199/R = repro
	R.egg_cooldown = max(0, R.egg_cooldown - 300)
	R.visible_message(SPAN_DANGER("[R]'s brood swells unnaturally, spurred on by the creeping flesh nearby!"))
	return TRUE

/proc/interact_294_500(atom/scp1, atom/scp2)
	var/atom/machine = istype(scp1, /obj/machinery/scp294) ? scp1 : (istype(scp2, /obj/machinery/scp294) ? scp2 : null)
	var/atom/panacea = cross_partner(scp1, scp2, "500")
	if(!machine || !panacea)
		return FALSE
	var/obj/machinery/scp294/M = machine
	if(!(/datum/reagent/scp500 in M.blacklist))
		return FALSE
	M.blacklist -= /datum/reagent/scp500
	M.visible_message(SPAN_NOTICE("[M]'s screen glows softly: the panacea is now within range..."))
	return TRUE

/proc/interact_105_966(atom/scp1, atom/scp2)
	var/atom/iris = cross_partner(scp1, scp2, "105")
	var/atom/insomnia = cross_partner(scp1, scp2, "966")
	if(!iris || !insomnia)
		return FALSE
	if(!istype(iris, /mob/living/carbon/human/scp105) || !istype(insomnia, /mob/living/scp/scp966))
		return FALSE
	var/mob/living/scp/scp966/S = insomnia
	S.stealth_active = FALSE
	addtimer(CALLBACK(S, TYPE_PROC_REF(/mob/living/scp/scp966, restore_stealth)), 15 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)
	iris.visible_message(SPAN_NOTICE("[iris]'s latest photograph develops with a shimmering outline in the frame - SCP-966 is visible!"))
	return TRUE

/proc/interact_408_173(atom/scp1, atom/scp2)
	var/atom/swarm = cross_partner(scp1, scp2, "408")
	var/atom/statue = cross_partner(scp1, scp2, "173")
	if(!swarm || !statue)
		return FALSE
	if(istype(statue, /mob/living/scp173))
		var/mob/living/scp173/S = statue
		S.illusion_unwatched_until = max(S.illusion_unwatched_until, world.time + 8 SECONDS)
	swarm.visible_message(SPAN_WARNING("A cloud of iridescent butterflies swirls between onlookers and [statue], hiding it from sight!"))
	return TRUE

/proc/interact_458_082(atom/scp1, atom/scp2)
	var/atom/box = cross_partner(scp1, scp2, "458")
	var/atom/chef = cross_partner(scp1, scp2, "082")
	if(!box || !chef)
		return FALSE
	if(!istype(chef, /mob/living/carbon/human/scp082))
		return FALSE
	var/mob/living/carbon/human/scp082/C = chef
	if(C.hungering)
		C.stop_hunger(FALSE)
	C.visible_message(SPAN_NOTICE("[C] opens [box] and a fresh pizza appears, perfectly attuned to [C.p_their()] appetite. The hunger quiets."))
	return TRUE

/proc/interact_458_999(atom/scp1, atom/scp2)
	var/atom/box = cross_partner(scp1, scp2, "458")
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!box || !slime)
		return FALSE
	if(istype(slime, /mob/living/scp999))
		var/mob/living/scp999/S = slime
		S.last_morale_buff = 0
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.stat == DEAD)
			continue
		H.adjustBruteLoss(-3)
		H.adjustFireLoss(-3)
		if(H.sanity)
			H.sanity.adjust_sanity(10, "scp458_999_pizza")
	slime.visible_message(SPAN_NOTICE("A box of hot pizza appears beside [slime], and the whole room shares a moment of comfort."))
	return TRUE

/proc/interact_420_J_999(atom/scp1, atom/scp2)
	var/atom/blunt = cross_partner(scp1, scp2, "420-J")
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!blunt || !slime)
		return FALSE
	if(istype(slime, /mob/living/scp999))
		var/mob/living/scp999/S = slime
		S.sugar_rush_until = max(S.sugar_rush_until, world.time + 30 SECONDS)
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.stat == DEAD)
			continue
		H.adjust_drugginess(5 SECONDS)
		if(H.sanity)
			H.sanity.adjust_sanity(8, "scp420j_999_high")
			H.sanity.hallucination_level = max(0, H.sanity.hallucination_level - 5)
	blunt.visible_message(SPAN_WARNING("The radical blunt's fragrant smoke curls around [slime], and the slime wobbles in delight!"))
	return TRUE

/proc/interact_079_1981(atom/scp1, atom/scp2)
	var/atom/ai = cross_partner(scp1, scp2, "079")
	var/atom/video = cross_partner(scp1, scp2, "1981")
	if(!ai || !video)
		return FALSE
	if(istype(ai, /mob/living/scp079))
		var/mob/living/scp079/M = ai
		M.processing_power = min(M.max_processing_power, M.processing_power + 10)
		M.tier_progress += 5
		if(M.tier_progress >= M.tier_threshold && M.tier < M.max_tier)
			M.advance_tier()
	if(istype(video, /obj/item/scp1981))
		var/obj/item/scp1981/V = video
		V.activation_events++
	for(var/mob/living/carbon/human/H in range(5, video))
		if(H.stat == DEAD)
			continue
		H.adjust_hallucination(5 SECONDS, 5)
		if(H.sanity)
			H.sanity.adjust_sanity(-5, "scp079_1981_override")
	video.visible_message(SPAN_WARNING("[video]'s tape stutters as an outside intelligence forces its way into the broadcast!"))
	return TRUE

/proc/interact_106_1499(atom/scp1, atom/scp2)
	var/atom/larry = cross_partner(scp1, scp2, "106")
	var/atom/mask = cross_partner(scp1, scp2, "1499")
	if(!larry || !mask)
		return FALSE
	if(!istype(mask, /obj/item/clothing/mask/gas/scp1499))
		return FALSE
	var/obj/item/clothing/mask/gas/scp1499/M = mask
	if(!M.dimension_active || !ishuman(M.loc))
		return FALSE
	var/mob/living/carbon/human/wearer = M.loc
	if(istype(larry, /mob/living/carbon/human/scp106))
		var/mob/living/carbon/human/scp106/L = larry
		if(L.ai_controller)
			L.ai_controller.clear_blackboard_key(AI_BB_TARGET)
	if(wearer.sanity)
		wearer.sanity.adjust_sanity(10, "scp1499_escape")
	to_chat(wearer, SPAN_NOTICE("The alien landscape swallows the old man's grasping shadows; for now, he cannot follow."))
	return TRUE

/proc/interact_399_914(atom/scp1, atom/scp2)
	var/atom/ring = cross_partner(scp1, scp2, "399")
	var/atom/machine = cross_partner(scp1, scp2, "914")
	if(!ring || !machine)
		return FALSE
	if(!istype(ring, /obj/item/clothing/ring/scp399) || !istype(machine, /obj/structure/scp_914))
		return FALSE
	var/obj/item/clothing/ring/scp399/R = ring
	var/obj/structure/scp_914/S = machine
	if(!R.scp_active)
		return FALSE
	S.refinement_efficiency = min(S.max_efficiency, S.refinement_efficiency + 0.1)
	R.manipulations_performed++
	ring.visible_message(SPAN_NOTICE("The ring's purple segments pulse in time with [machine], and its clockwork purrs a little smoother."))
	log_game("Cross-SCP: 399 improved 914 refinement efficiency.")
	return TRUE

/proc/interact_078_999(atom/scp1, atom/scp2)
	var/atom/sign = cross_partner(scp1, scp2, "078")
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!sign || !slime)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, sign))
		if(H.stat == DEAD || H.SCP)
			continue
		H.adjust_confusion(-3 SECONDS)
		H.adjust_drugginess(-2 SECONDS)
		if(H.sanity)
			H.sanity.adjust_sanity(5, "scp999_078_calm")
		if(prob(25))
			to_chat(H, SPAN_NOTICE("The neon sign's taunting feels distant and silly next to the orange slime's warmth."))
	slime.visible_message(SPAN_NOTICE("[slime] wobbles near [sign], and the sign's flickering taunts lose their bite."))
	return TRUE

/proc/interact_912_076(atom/scp1, atom/scp2)
	var/atom/armor = cross_partner(scp1, scp2, "912")
	var/atom/abel = cross_partner(scp1, scp2, "076")
	if(!armor || !abel)
		return FALSE
	if(istype(abel, /mob/living/scp076))
		var/mob/living/scp076/A = abel
		A.respects_opponent = TRUE
		A.rage_meter = min(A.max_rage, A.rage_meter + 10)
	armor.visible_message(SPAN_DANGER("[abel] sizes up [armor] and gives a slow, approving nod. A worthy opponent!"))
	return TRUE

/proc/interact_912_035(atom/scp1, atom/scp2)
	var/atom/mask = cross_partner(scp1, scp2, "035")
	var/atom/armor = cross_partner(scp1, scp2, "912")
	if(!mask || !armor)
		return FALSE
	if(!istype(mask, /obj/item/clothing/mask/scp035))
		return FALSE
	var/obj/item/clothing/mask/scp035/M = mask
	if(M.influence_levels && (armor in M.influence_levels))
		M.influence_levels -= armor
	armor.visible_message(SPAN_NOTICE("[armor]'s helmet tilts slightly, the mask's whispers failing to find purchase in its disciplined mind."))
	return TRUE

/proc/interact_1102_079(atom/scp1, atom/scp2)
	var/atom/case = cross_partner(scp1, scp2, "1102")
	var/atom/ai = cross_partner(scp1, scp2, "079")
	if(!case || !ai)
		return FALSE
	if(istype(ai, /mob/living/scp079))
		var/mob/living/scp079/M = ai
		M.processing_power = min(M.max_processing_power, M.processing_power + 10)
		M.tier_progress += 5
		if(M.tier_progress >= M.tier_threshold && M.tier < M.max_tier)
			M.advance_tier()
	case.visible_message(SPAN_WARNING("Strings of data crawl along [case]'s seams as [ai]'s signal bleeds through the impossible passage."))
	return TRUE

// ---------------- Phase 3 interaction batch ----------------

/proc/interact_013_999_comfort(atom/scp1, atom/scp2)
	var/atom/slime = cross_partner(scp1, scp2, "999")
	if(!slime)
		return FALSE
	var/found = FALSE
	for(var/mob/living/carbon/human/H in range(5, slime))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.humanStageHandler && H.humanStageHandler.getStage("BlueLady"))
			H.humanStageHandler.adjustStage("BlueLady", -1)
			found = TRUE
		if(H.sanity)
			H.sanity.adjust_sanity(5, "scp999_013_comfort")
	if(found)
		slime.visible_message(SPAN_NOTICE("[slime]'s warmth dulls the strange blue compulsion nearby..."))
	return found

/proc/interact_458_294_lunch_special(atom/scp1, atom/scp2)
	var/atom/pizza = cross_partner(scp1, scp2, "458")
	var/atom/coffee = cross_partner(scp1, scp2, "294")
	if(!pizza || !coffee)
		return FALSE
	var/found = FALSE
	for(var/mob/living/carbon/human/H in range(5, pizza))
		if(H.stat == DEAD || H.SCP)
			continue
		H.adjustBruteLoss(-5)
		if(H.sanity)
			H.sanity.adjust_sanity(5, "scp458_294_lunch")
		to_chat(H, SPAN_NOTICE("You feel refreshed by a perfectly paired slice and drink."))
		found = TRUE
	return found

/proc/interact_078_012_compulsion_resonance(atom/scp1, atom/scp2)
	var/atom/sign = cross_partner(scp1, scp2, "078")
	var/atom/score = cross_partner(scp1, scp2, "012")
	if(!sign || !score)
		return FALSE
	for(var/mob/living/carbon/human/H in range(6, sign))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.sanity)
			H.sanity.adjust_sanity(-5, "scp078_012_resonance")
		H.adjust_hallucination(10 SECONDS, 5)
	to_chat(sign, SPAN_WARNING("The sign's glow seems to hum in time with distant music..."))
	scp_research_adjust_containment_stress(score, 5)
	return TRUE

/proc/interact_087_966_night_terrors(atom/scp1, atom/scp2)
	var/atom/stairs = cross_partner(scp1, scp2, "087")
	var/atom/killer = cross_partner(scp1, scp2, "966")
	if(!stairs || !killer)
		return FALSE
	for(var/mob/living/carbon/human/H in range(6, stairs))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.sanity)
			H.sanity.adjust_sanity(-5, "scp087_966_night_terrors")
		H.adjust_hallucination(10 SECONDS, 5)
		to_chat(H, SPAN_WARNING("Distant footfalls on metal stairs bleed into a bone-deep exhaustion..."))
	return TRUE

/proc/interact_105_178_double_exposure(atom/scp1, atom/scp2)
	var/atom/camera = cross_partner(scp1, scp2, "105")
	var/atom/glasses = cross_partner(scp1, scp2, "178")
	if(!camera || !glasses)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, camera))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.sanity)
			H.sanity.adjust_sanity(-4, "scp105_178_exposure")
		H.adjust_hallucination(8 SECONDS, 4)
		to_chat(H, SPAN_WARNING("The photograph resolves into shapes that shouldn't be there."))
	return TRUE

/proc/interact_1048_458_picnic(atom/scp1, atom/scp2)
	var/atom/bear = cross_partner(scp1, scp2, "1048")
	var/atom/pizza = cross_partner(scp1, scp2, "458")
	if(!bear || !pizza)
		return FALSE
	var/found = FALSE
	for(var/mob/living/carbon/human/H in range(5, pizza))
		if(H.stat == DEAD || H.SCP)
			continue
		H.adjustBruteLoss(-4)
		if(H.sanity)
			H.sanity.adjust_sanity(4, "scp1048_458_picnic")
		to_chat(H, SPAN_NOTICE("A warm slice and the quiet padding of small paws put you at ease."))
		found = TRUE
	if(found)
		bear.visible_message(SPAN_NOTICE("[bear] pauses its work to investigate the pizza box."))
	return found

// ---------------- Phase 3 content batch ----------------

/proc/interact_013_714_bluelady_ward(atom/scp1, atom/scp2)
	var/atom/ring = cross_partner(scp1, scp2, "714")
	var/atom/cigs = cross_partner(scp1, scp2, "013")
	if(!ring || !cigs)
		return FALSE
	var/mob/living/carbon/human/wearer = null
	if(istype(ring, /obj/item) && ring.loc && ishuman(ring.loc))
		wearer = ring.loc
	if(wearer)
		if(wearer.humanStageHandler && wearer.humanStageHandler.getStage("BlueLady"))
			wearer.humanStageHandler.adjustStage("BlueLady", -1)
		if(wearer.sanity)
			wearer.sanity.adjust_sanity(10, "scp714_013_ward")
		to_chat(wearer, SPAN_NOTICE("The jade ring's clarity pushes the blue vision away."))
		return TRUE
	ring.visible_message(SPAN_NOTICE("[ring] glows faintly against the blue haze."))
	return TRUE

/proc/interact_073_682_cains_curse(atom/scp1, atom/scp2)
	var/atom/cain = cross_partner(scp1, scp2, "073")
	var/atom/reptile = cross_partner(scp1, scp2, "682")
	if(!cain || !reptile)
		return FALSE
	if(istype(reptile, /mob/living/scp/scp682))
		var/mob/living/scp/scp682/R = reptile
		R.adjust_scp_health(-20)
		reptile.visible_message(SPAN_DANGER("SCP-682's assault rebounds violently, tearing into its own hide!"))
		return TRUE
	return FALSE

/proc/interact_076_096_abel_blade(atom/scp1, atom/scp2)
	var/atom/abel = cross_partner(scp1, scp2, "076")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!abel || !shy)
		return FALSE
	if(istype(shy, /mob/living/scp096))
		var/mob/living/scp096/S = shy
		S.stagger_for(10 SECONDS)
	shy.visible_message(SPAN_WARNING("[shy] is driven back by a relentless assault from [abel]!"))
	return TRUE

/proc/interact_1048_714_bear_ward(atom/scp1, atom/scp2)
	var/atom/bear = cross_partner(scp1, scp2, "1048")
	var/atom/ring = cross_partner(scp1, scp2, "714")
	if(!bear || !ring)
		return FALSE
	var/found = FALSE
	for(var/mob/living/carbon/human/H in range(5, bear))
		if(H.stat == DEAD || H.SCP)
			continue
		H.adjustBruteLoss(-3)
		if(H.sanity)
			H.sanity.adjust_sanity(5, "scp1048_714_ward")
		to_chat(H, SPAN_NOTICE("A quiet clarity settles over the eerie workshop."))
		found = TRUE
	return found

/proc/interact_1128_3199_brood_tide(atom/scp1, atom/scp2)
	var/atom/water = cross_partner(scp1, scp2, "1128")
	var/atom/brood = cross_partner(scp1, scp2, "3199")
	if(!water || !brood)
		return FALSE
	for(var/mob/living/carbon/human/H in range(6, brood))
		if(H.stat == DEAD || H.SCP)
			continue
		H.apply_damage(8, TOX)
		if(H.sanity)
			H.sanity.adjust_sanity(-5, "scp1128_3199_brood")
		to_chat(H, SPAN_WARNING("The air grows damp and reeks of brine and rot..."))
	scp_research_adjust_containment_stress(brood, 5)
	return TRUE

/proc/interact_2020_1499_rift(atom/scp1, atom/scp2)
	var/atom/phase = cross_partner(scp1, scp2, "2020")
	var/atom/mask = cross_partner(scp1, scp2, "1499")
	if(!phase || !mask)
		return FALSE
	for(var/mob/living/carbon/human/H in range(5, phase))
		if(H.stat == DEAD || H.SCP)
			continue
		if(H.sanity)
			H.sanity.adjust_sanity(-4, "scp2020_1499_rift")
		H.adjust_hallucination(10 SECONDS, 5)
		to_chat(H, SPAN_WARNING("Reality buckles around you like a badly fitted mask."))
	return TRUE

/proc/interact_280_096_shadow_face(atom/scp1, atom/scp2)
	var/atom/shadow = cross_partner(scp1, scp2, "280")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!shadow || !shy)
		return FALSE
	if(istype(shy, /mob/living/scp096))
		var/mob/living/scp096/S = shy
		S.illusion_concealed_until = max(S.illusion_concealed_until, world.time + 10 SECONDS)
	shy.visible_message(SPAN_NOTICE("A veil of living shadow obscures [shy]'s face from every angle."))
	return TRUE

/proc/interact_408_096_butterfly_veil(atom/scp1, atom/scp2)
	var/atom/swarm = cross_partner(scp1, scp2, "408")
	var/atom/shy = cross_partner(scp1, scp2, "096")
	if(!swarm || !shy)
		return FALSE
	if(istype(shy, /mob/living/scp096))
		var/mob/living/scp096/S = shy
		S.illusion_concealed_until = max(S.illusion_concealed_until, world.time + 12 SECONDS)
	shy.visible_message(SPAN_NOTICE("A swirling cloud of butterflies settles over [shy]'s face, hiding it completely."))
	return TRUE

/proc/interact_529_966_half_cat_sense(atom/scp1, atom/scp2)
	var/atom/cat = cross_partner(scp1, scp2, "529")
	var/atom/killer = cross_partner(scp1, scp2, "966")
	if(!cat || !killer)
		return FALSE
	cat.visible_message(SPAN_NOTICE("[cat] stares intently at empty air and hisses softly."))
	for(var/mob/living/carbon/human/H in range(5, cat))
		if(H.stat != DEAD && !H.SCP && H.sanity)
			H.sanity.adjust_sanity(2, "scp529_966_sense")
	return TRUE

/proc/interact_079_113_data_analysis(atom/scp1, atom/scp2)
	var/atom/ai = cross_partner(scp1, scp2, "079")
	var/atom/quartz = cross_partner(scp1, scp2, "113")
	if(!ai || !quartz)
		return FALSE
	ai.visible_message(SPAN_NOTICE("[ai]'s speakers crackle as it processes a dense stream of transmutation data."))
	if(GLOB.scp_research_tracker)
		for(var/desg in list("079", "113"))
			var/datum/scp_research/R = GLOB.scp_research_tracker.get_research(desg)
			if(R)
				R.add_research_points(10, "cross_interaction_079_113")
	return TRUE
