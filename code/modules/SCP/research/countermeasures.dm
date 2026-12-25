// SCP research tier countermeasures - reward items unlocked by advancing an SCP's research tier.
// Dispensed from the SCP research console once the linked SCP reaches the required tier.

GLOBAL_LIST_INIT(scp_countermeasure_registry, list(
	"513" = list(
		"type" = /obj/item/clothing/ears/scp_acoustic_dampener,
		"name" = "Acoustic Dampener Earpiece",
		"tier" = 3
	),
	"017" = list(
		"type" = /obj/item/scp_photonic_grenade,
		"name" = "Photonic Grenade",
		"tier" = 3
	),
	"280" = list(
		"type" = /obj/item/scp_photonic_grenade,
		"name" = "Photonic Grenade",
		"tier" = 3
	),
	"012" = list(
		"type" = /obj/item/device/scp_memetic_scrubber,
		"name" = "Memetic Scrubber",
		"tier" = 3
	),
	"895" = list(
		"type" = /obj/item/device/scp_memetic_scrubber,
		"name" = "Memetic Scrubber",
		"tier" = 3
	),
	"151" = list(
		"type" = /obj/item/device/scp_memetic_scrubber,
		"name" = "Memetic Scrubber",
		"tier" = 3
	),
	"066" = list(
		"type" = /obj/item/scp_harmonic_stabilizer,
		"name" = "Harmonic Stabilizer",
		"tier" = 3
	),
	"106" = list(
		"type" = /obj/item/clothing/suit/bio_suit/scp_corrosion_coating,
		"name" = "Corrosion-Resistant Containment Suit",
		"tier" = 4
	),
	"049" = list(
		"type" = /obj/item/clothing/mask/gas/scp_plague_filter,
		"name" = "Plague-Doctor Filter Mask",
		"tier" = 2
	),
	"682" = list(
		"type" = /obj/item/scp_regeneration_inhibitor,
		"name" = "Regeneration Inhibitor",
		"tier" = 3
	),
	"113" = list(
		"type" = /obj/item/clothing/gloves/scp_insulated,
		"name" = "Insulated Containment Gloves",
		"tier" = 2
	),
	"347" = list(
		"type" = /obj/item/clothing/glasses/scp_thermal,
		"name" = "Thermal Imaging Goggles",
		"tier" = 2
	),
	"939" = list(
		"type" = /obj/item/clothing/ears/scp_mimic_scrambler,
		"name" = "Mimic Scrambler Earpiece",
		"tier" = 4
	),
	"013" = list(
		"type" = /obj/item/device/scp_amnestic_nebulizer,
		"name" = "Amnestic Nebulizer",
		"tier" = 2
	),
	"096" = list(
		"type" = /obj/item/clothing/glasses/hud/scramble/experimental,
		"name" = "SCRAMBLE Goggles",
		"tier" = 3
	),
	"035" = list(
		"type" = /obj/item/device/scp_memetic_scrubber,
		"name" = "Memetic Scrubber",
		"tier" = 3
	),
	"966" = list(
		"type" = /obj/item/clothing/glasses/scp_thermal,
		"name" = "Thermal Imaging Goggles",
		"tier" = 2
	)
))

/proc/scp_countermeasure_node_for_designation(designation)
	var/static/list/designation_to_node = list(
		"513" = "cm_513_dampener",
		"017" = "cm_017_280_grenade",
		"280" = "cm_017_280_grenade",
		"012" = "cm_012_895_151_scrubber",
		"895" = "cm_012_895_151_scrubber",
		"151" = "cm_012_895_151_scrubber",
		"066" = "cm_066_stabilizer",
		"113" = "cm_113_insulated_gloves",
		"347" = "cm_347_thermal_goggles",
		"939" = "cm_939_mimic_scrambler",
		"049" = "cm_049_filter_mask",
		"682" = "cm_682_regen_inhibitor",
		"106" = "cm_106_corrosion_coating",
		"013" = "cm_013_nebulizer",
		"096" = "cm_096_scramble_goggles",
		"035" = "cm_035_memetic_scrubber",
		"966" = "cm_966_thermal_optics",
	)
	return designation_to_node[designation]

/proc/get_countermeasure_data(designation, mob/user = null)
	// Research web migration: countermeasure entries now resolve through the
	// tech tree's COUNTERMEASURE nodes. The registry maps SCP designation ->
	// node id. Falls back to the legacy tier data if no node exists.
	var/list/entry = GLOB.scp_countermeasure_registry[designation]
	if(!entry)
		return null
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null
	var/current_tier = research ? research.research_level : 0
	var/node_id = scp_countermeasure_node_for_designation(designation)
	var/datum/scp_tech_node/node = GLOB.scp_research_director && node_id ? GLOB.scp_research_director.tech_tree.get_node(node_id) : null
	var/list/fab = GLOB.scp_research_director ? GLOB.scp_research_director.get_fabrication_data("countermeasure", "[entry["type"]]", user) : list("cost" = 0, "cooldown_left" = 0, "pool" = 0)
	return list(
		"name" = entry["name"],
		"type" = "[entry["type"]]",
		"required_tier" = entry["tier"],
		"current_tier" = current_tier,
		"unlocked" = current_tier >= entry["tier"] && (!node || node.unlocked),
		"node_id" = node ? node.node_id : null,
		"node_unlocked" = node ? node.unlocked : FALSE,
		"cost" = fab["cost"],
		"cooldown_left" = fab["cooldown_left"],
		"pool" = fab["pool"],
	)

// ---------------- Acoustic Dampener Earpiece (SCP-513 T3) ----------------

/obj/item/clothing/ears/scp_acoustic_dampener
	name = "acoustic dampener earpiece"
	desc = "A Foundation-engineered earpiece that actively cancels anomalous auditory patterns. Renders the wearer immune to SCP-513's influence."
	icon_state = "secgear"
	item_state = "secgear"
	w_class = ITEM_SIZE_TINY

/proc/wearing_scp_acoustic_dampener(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	var/obj/item/clothing/ears/E = H.get_equipped_item(slot_l_ear_str)
	if(istype(E, /obj/item/clothing/ears/scp_acoustic_dampener))
		return TRUE
	E = H.get_equipped_item(slot_r_ear_str)
	return istype(E, /obj/item/clothing/ears/scp_acoustic_dampener)

// ---------------- Photonic Grenade (SCP-017 / SCP-280 T3) ----------------

/obj/item/scp_photonic_grenade
	name = "photonic grenade"
	desc = "A white-phosphor photonic emitter. Detonates in a blinding pulse of pure light, severe damage to photophobic anomalies. Single use."
	icon = 'icons/obj/grenade.dmi'
	icon_state = "flashbang"
	w_class = ITEM_SIZE_SMALL
	var/primed = FALSE

/obj/item/scp_photonic_grenade/attack_self(mob/user)
	if(primed)
		return
	primed = TRUE
	to_chat(user, SPAN_WARNING("You arm \the [src] - three seconds!"))
	playsound(src, 'sounds/weapons/armbomb.ogg', 60, TRUE)
	icon_state = "flashbang_active"
	addtimer(CALLBACK(src, PROC_REF(detonate)), 3 SECONDS)

/obj/item/scp_photonic_grenade/proc/detonate()
	var/turf/T = get_turf(src)
	if(!T)
		return
	visible_message(SPAN_DANGER("\The [src] erupts in a searing white light!"))
	playsound(T, 'sounds/weapons/flash.ogg', 80, TRUE)
	// blinding pulse for everyone nearby
	for(var/mob/living/carbon/human/H in viewers(T))
		H.flash_eyes()
	// direct damage to photophobic anomalies
	for(var/atom/A in range(7, T))
		if(!A.SCP)
			continue
		var/desg = A.SCP.designation
		if(desg == "017" || desg == "280")
			var/mob/living/M = A
			if(istype(M))
				M.adjustBruteLoss(100)
				M.visible_message(SPAN_DANGER("\The [M] recoils in agony as the light scorches it!"))
				if(A.SCP && A.SCP.research)
					A.SCP.research.add_research_points(25, "countermeasure_deployment")
	qdel(src)

// ---------------- Memetic Scrubber (SCP-012 / SCP-895 / SCP-151 T3) ----------------

/obj/item/device/scp_memetic_scrubber
	name = "memetic scrubber"
	desc = "An active-cancellation device that purges memetic contamination from affected personnel within its radius. Reloads a new cognitohazard scrub pattern after each use."
	icon = 'icons/obj/machines/scp_anomaly_scanner.dmi'
	icon_state = "scanner"
	w_class = ITEM_SIZE_SMALL
	var/next_scrub = 0
	var/scrub_cooldown = 60 SECONDS

/obj/item/device/scp_memetic_scrubber/attack_self(mob/user)
	if(world.time < next_scrub)
		to_chat(user, SPAN_WARNING("Scrub pattern recompiling. [round((next_scrub - world.time) / 10, 1)] seconds remaining."))
		return
	next_scrub = world.time + scrub_cooldown
	var/turf/T = get_turf(src)
	var/scrubbed = 0
	var/purged_viewers = 0
	for(var/atom/A in range(7, T))
		if(A.SCP && A.SCP.meme_comp)
			var/datum/component/memetic/MC = A.SCP.meme_comp
			var/before = length(MC.affected_mobs_weakref)
			MC.affected_mobs_weakref.Cut()
			purged_viewers += before
			if(before > 0)
				scrubbed++
	if(scrubbed)
		user.visible_message(SPAN_NOTICE("\The [src] whirs, emitting a soft pulse of scrambled light."))
		to_chat(user, SPAN_NOTICE("Scrub complete: [purged_viewers] affected personnel purged from [scrubbed] memetic anomalies."))
		playsound(T, 'sounds/machines/ping.ogg', 50, TRUE)
	else
		to_chat(user, SPAN_NOTICE("Scrub complete: no active memetic influence detected in radius."))

// ---------------- Harmonic Stabilizer (SCP-066 T3) ----------------

/obj/item/scp_harmonic_stabilizer
	name = "harmonic stabilizer"
	desc = "A tuning-fork array emitting a counter-harmonic field. SCP-066 cannot escalate to deafening noise events while within its field."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_NORMAL
	var/field_range = 7

/obj/item/scp_harmonic_stabilizer/afterattack(atom/target, mob/user, proximity)
	if(istype(target, /turf) && proximity)
		user.unEquip(src, TRUE)
		src.forceMove(target)
		to_chat(user, SPAN_NOTICE("You deploy \the [src]. It hums steadily."))
		return TRUE
	return ..()

/proc/scp066_in_stabilizer_field(atom/scp066_atom)
	for(var/obj/item/scp_harmonic_stabilizer/S in range(7, get_turf(scp066_atom)))
		if(S.loc == get_turf(S))
			return TRUE
	return FALSE

// ---------------- Insulated Containment Gloves (SCP-113 T2) ----------------

/obj/item/clothing/gloves/scp_insulated
	name = "insulated containment gloves"
	desc = "Heavy Foundation gloves lined with layered insulating polymers. Their palms are rated to handle dimensional transmutation vectors - SCP-113 can be handled safely while wearing them."
	icon_state = "yellow"
	item_state = "ygloves"
	permeability_coefficient = 0.5
	w_class = ITEM_SIZE_NORMAL

// ---------------- Thermal Imaging Goggles (SCP-347 / SCP-939 T2) ----------------

/obj/item/clothing/glasses/scp_thermal
	name = "thermal imaging goggles"
	desc = "Prototype long-wave infrared optics tuned to body-heat signatures. Reveals thermal traces invisible to the naked eye."
	origin_tech = list(TECH_MAGNET = 3, TECH_ESOTERIC = 2)
	w_class = ITEM_SIZE_NORMAL

// ---------------- Amnestic Nebulizer (SCP-013 T2) ----------------

/obj/item/device/scp_amnestic_nebulizer
	name = "amnestic nebulizer"
	desc = "A field-grade inhalation device loaded with tailored amnestic aerosols. Calms the viewer-side symptoms of blue-light contamination without requiring pills."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL
	var/next_use = 0
	var/use_cooldown = 30 SECONDS
	var/static/list/nebulized_subjects = list()

/obj/item/device/scp_amnestic_nebulizer/attack_self(mob/user)
	if(world.time < next_use)
		to_chat(user, SPAN_WARNING("Aerosol canister pressurizing. [round((next_use - world.time) / 10, 1)] seconds remaining."))
		return
	next_use = world.time + use_cooldown
	var/target = user
	var/choice = alert(user, "Who should inhale the amnestic mist?", "Amnestic Nebulizer", "Myself", "Someone nearby", "Cancel")
	switch(choice)
		if("Myself")
			target = user
		if("Someone nearby")
			var/list/candidates = list()
			for(var/mob/living/carbon/human/H in view(1, user))
				if(H != user && H.client)
					candidates += H
			target = input(user, "Select subject:", "Amnestic Nebulizer") as null|mob in candidates
		else
			return
	if(!target || !istype(target, /mob/living/carbon/human))
		return
	var/mob/living/carbon/human/H = target
	// nebulizer halves the blue-lady stage progression, equivalent to a fast Class-E amnestic
	if(H.humanStageHandler && H.humanStageHandler.getStage("BlueLady"))
		H.humanStageHandler.adjustStage("BlueLady", -2)
		user.visible_message(SPAN_NOTICE("\The [user] holds \the [src] to [H]'s face and releases a hiss of vapor."))
		to_chat(H, SPAN_NOTICE("The amnestic mist dulls the strange blue compulsion."))
		playsound(get_turf(src), 'sounds/effects/bamf.ogg', 30, TRUE)
		// Research web: repeated nebulizer treatments map neural pathways.
		if(GLOB.scp_research_director)
			nebulized_subjects[H.ckey] = TRUE
			GLOB.scp_research_director.observe_progress("o013_neural_mapping", length(nebulized_subjects), 3, "013", user)
	else
		to_chat(user, SPAN_NOTICE("No blue-light contamination detected in the subject."))

// ---------------- Corrosion-Resistant Containment Suit (SCP-106 T4) ----------------

/obj/item/clothing/suit/bio_suit/scp_corrosion_coating
	name = "corrosion-resistant containment suit"
	desc = "A sealed containment suit treated with a self-healing polymer barrier. SCP-106's corrosive touch cannot warp a wearer protected by it."

/proc/wearing_scp_corrosion_coating(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	var/obj/item/clothing/suit/E = H.get_equipped_item(slot_wear_suit_str)
	return istype(E, /obj/item/clothing/suit/bio_suit/scp_corrosion_coating)

// ---------------- Mimic Scrambler Earpiece (SCP-939 T4) ----------------

/obj/item/clothing/ears/scp_mimic_scrambler
	name = "mimic scrambler earpiece"
	desc = "A throat- and ear-worn acoustic jammer that warps the wearer's vocal and movement signatures, hiding them from SCP-939's sound-based perception."
	icon_state = "secgear"
	item_state = "secgear"
	w_class = ITEM_SIZE_TINY

/proc/wearing_scp_mimic_scrambler(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	var/obj/item/clothing/ears/E = H.get_equipped_item(slot_l_ear_str)
	if(istype(E, /obj/item/clothing/ears/scp_mimic_scrambler))
		return TRUE
	E = H.get_equipped_item(slot_r_ear_str)
	return istype(E, /obj/item/clothing/ears/scp_mimic_scrambler)

// ---------------- Plague-Doctor Filter Mask (SCP-049 T2) ----------------

/obj/item/clothing/mask/gas/scp_plague_filter
	name = "plague-doctor filter mask"
	desc = "A sealed filter mask with a broad-spectrum particulate cartridge. It covers the face and head completely, denying SCP-049 the bare-skin contact required for its cure."

// ---------------- Regeneration Inhibitor (SCP-682 T3) ----------------

/obj/item/scp_regeneration_inhibitor
	name = "regeneration inhibitor"
	desc = "A pressurized trauma-autojector filled with a cellular regeneration inhibitor. Applying it to SCP-682 suppresses its regeneration for a short period."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL
	var/suppress_duration = 45 SECONDS
	var/uses_left = 3

/obj/item/scp_regeneration_inhibitor/attack_self(mob/user)
	to_chat(user, SPAN_NOTICE("Hold or strike SCP-682 with \the [src] to administer a dose."))
