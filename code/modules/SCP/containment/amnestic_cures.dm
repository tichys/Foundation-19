// Foundation amnestic administration, implants, surgery, and gas release.
// Reuses the existing amnestic reagents/cure helpers in medicines_amnestics.dm.

#define AMNESTIC_CLASS_A "A"
#define AMNESTIC_CLASS_B "B"
#define AMNESTIC_CLASS_C "C"
#define AMNESTIC_CLASS_E "E"

/proc/apply_amnestic_effects(mob/living/carbon/human/target, amnestic_class)
	if(!istype(target))
		return
	apply_amnestic_cure(target, amnestic_class)
	switch(amnestic_class)
		if(AMNESTIC_CLASS_A)
			target.adjustBrainLoss(5)
			target.adjust_drowsiness(20 SECONDS)
			target.adjust_hallucination(20 SECONDS, 6)
			to_chat(target, SPAN_WARNING("Your mind feels foggy... recent memories become hazy."))
			if(target.sanity)
				target.sanity.apply_medication("amnestic_a", 50)
		if(AMNESTIC_CLASS_B)
			target.adjustBrainLoss(15)
			target.adjust_drowsiness(40 SECONDS)
			target.adjust_hallucination(30 SECONDS, 12)
			to_chat(target, SPAN_WARNING("A wave of disorientation washes over you! You can't remember what you were just doing..."))
			if(target.sanity)
				target.sanity.apply_medication("amnestic_b", 150)
		if(AMNESTIC_CLASS_C)
			target.adjustBrainLoss(30)
			target.adjust_drowsiness(80 SECONDS)
			target.adjust_hallucination(60 SECONDS, 20)
			target.Weaken(30)
			target.sleeping = max(target.sleeping, 30)
			to_chat(target, SPAN_DANGER("Your mind is RIPPED apart! Hours of memory dissolve like smoke!"))
			if(target.sanity)
				target.sanity.apply_medication("amnestic_c", 300)
		if(AMNESTIC_CLASS_E)
			target.adjustBrainLoss(50)
			target.adjust_drowsiness(120 SECONDS)
			target.adjust_hallucination(90 SECONDS, 30)
			target.Weaken(60)
			target.sleeping = max(target.sleeping, 60)
			to_chat(target, SPAN_DANGER("EVERYTHING IS GONE. Your mind is a blank void. You don't even remember your own name."))
			if(target.sanity)
				target.sanity.apply_medication("amnestic_e", 200)

/obj/machinery/amnestic_dispenser
	name = "Amnestic Dispenser"
	desc = "A Foundation medical device that administers targeted amnestics to subjects. Used for post-breach protocol compliance."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "mixer0"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 100

	var/selected_class = AMNESTIC_CLASS_A
	var/dispense_cooldown = 0
	var/dispense_cooldown_time = 30 SECONDS
	var/amnestic_stock_a = 10
	var/amnestic_stock_b = 5
	var/amnestic_stock_c = 3
	var/amnestic_stock_e = 1

/obj/machinery/amnestic_dispenser/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/amnestic_dispenser/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ScpAmnesticDispenser", "Amnestic Dispenser")
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/machinery/amnestic_dispenser/tgui_state(mob/user)
	return GLOB.physical_tgui_state

/obj/machinery/amnestic_dispenser/proc/has_medical_access(mob/user)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	return !!(id_card && (ACCESS_MEDICAL in id_card.access))

/obj/machinery/amnestic_dispenser/proc/get_stock(amnestic_class)
	switch(amnestic_class)
		if(AMNESTIC_CLASS_A)
			return amnestic_stock_a
		if(AMNESTIC_CLASS_B)
			return amnestic_stock_b
		if(AMNESTIC_CLASS_C)
			return amnestic_stock_c
		if(AMNESTIC_CLASS_E)
			return amnestic_stock_e
	return 0

/obj/machinery/amnestic_dispenser/proc/use_stock(amnestic_class)
	switch(amnestic_class)
		if(AMNESTIC_CLASS_A)
			amnestic_stock_a--
		if(AMNESTIC_CLASS_B)
			amnestic_stock_b--
		if(AMNESTIC_CLASS_C)
			amnestic_stock_c--
		if(AMNESTIC_CLASS_E)
			amnestic_stock_e--

/obj/machinery/amnestic_dispenser/tgui_data(mob/user)
	var/list/data = list()
	data["selected_class"] = selected_class
	data["stock_a"] = amnestic_stock_a
	data["stock_b"] = amnestic_stock_b
	data["stock_c"] = amnestic_stock_c
	data["stock_e"] = amnestic_stock_e
	data["cooldown_active"] = (dispense_cooldown > world.time)
	data["cooldown_remaining"] = max(0, dispense_cooldown - world.time)
	data["has_access"] = has_medical_access(user)
	return data

/obj/machinery/amnestic_dispenser/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if(!ishuman(user))
		return TRUE
	var/mob/living/carbon/human/H = user
	if(!has_medical_access(H))
		to_chat(H, SPAN_WARNING("Requires Medical access to operate the amnestic dispenser."))
		return TRUE
	switch(action)
		if("select_class")
			var/choice = params["class"]
			if(choice in list(AMNESTIC_CLASS_A, AMNESTIC_CLASS_B, AMNESTIC_CLASS_C, AMNESTIC_CLASS_E))
				selected_class = choice
			return TRUE
		if("administer")
			administer_amnestic(H, H)
			return TRUE
		if("dispense_injector")
			dispense_injector(H)
			return TRUE
	return TRUE

/obj/machinery/amnestic_dispenser/proc/administer_amnestic(mob/living/carbon/human/target, mob/user)
	if(!istype(target))
		return FALSE
	if(dispense_cooldown > world.time)
		to_chat(user, SPAN_WARNING("Amnestic dispenser recharging."))
		return FALSE
	if(get_stock(selected_class) <= 0)
		to_chat(user, SPAN_WARNING("No [selected_class] amnestics remaining."))
		return FALSE
	if(target.stat == DEAD)
		to_chat(user, SPAN_WARNING("Subject is deceased."))
		return FALSE
	dispense_cooldown = world.time + dispense_cooldown_time
	use_stock(selected_class)
	apply_amnestic_effects(target, selected_class)
	visible_message(SPAN_NOTICE("[user] administers [selected_class] amnestics to [target] from [src]."))
	playsound(src, 'sounds/machines/defib_zap.ogg', 50, TRUE)
	log_game("[key_name(user)] administered [selected_class] amnestics to [key_name(target)]")
	return TRUE

/obj/machinery/amnestic_dispenser/proc/dispense_injector(mob/user)
	if(dispense_cooldown > world.time)
		to_chat(user, SPAN_WARNING("Amnestic dispenser recharging."))
		return FALSE
	if(get_stock(selected_class) <= 0)
		to_chat(user, SPAN_WARNING("No [selected_class] amnestics remaining."))
		return FALSE
	dispense_cooldown = world.time + dispense_cooldown_time
	use_stock(selected_class)
	var/obj/item/reagent_containers/syringe/amnestic/S = new(get_turf(user))
	S.amnestic_class = selected_class
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.put_in_hands(S)
	to_chat(user, SPAN_NOTICE("You dispense a [selected_class] amnestic injector."))
	playsound(src, 'sounds/machines/click.ogg', 30, TRUE)
	log_game("[key_name(user)] dispensed a [selected_class] amnestic injector.")
	return TRUE

/obj/item/reagent_containers/syringe/amnestic
	name = "amnestic injector"
	desc = "A pre-loaded single-use syringe containing Foundation amnestic compounds."
	volume = 15
	mode = SYRINGE_INJECT
	var/amnestic_class = AMNESTIC_CLASS_A

/obj/item/reagent_containers/syringe/amnestic/attack_self(mob/user)
	to_chat(user, SPAN_NOTICE("The [src] is a single-use autoinjector. Use it on a subject to administer Class-[amnestic_class] amnestics."))

/obj/item/reagent_containers/syringe/amnestic/afterattack(obj/target, mob/user, proximity)
	if(!proximity)
		return
	if(!ishuman(target) || !ishuman(user))
		return ..()
	var/mob/living/carbon/human/H = target
	if(H.stat == DEAD)
		to_chat(user, SPAN_WARNING("[H] is deceased."))
		return
	user.visible_message(SPAN_WARNING("[user] injects [H] with Class-[amnestic_class] amnestics!"), SPAN_NOTICE("You administer Class-[amnestic_class] amnestics to [H]."))
	apply_amnestic_effects(H, amnestic_class)
	log_game("[key_name(user)] injected [key_name(H)] with Class-[amnestic_class] amnestics")
	qdel(src)

/obj/item/implant/amnestic
	name = "amnestic implant"
	desc = "A subdermal implant that releases amnestic compounds on remote trigger."
	implant_color = "b"
	var/amnestic_class = AMNESTIC_CLASS_A
	var/activation_emote = "twitch"
	var/activated = FALSE

/obj/item/implant/amnestic/implanted(mob/living/source)
	. = ..()
	if(. && ishuman(source))
		to_chat(source, SPAN_NOTICE("Your amnestic implant can be triggered with the *[activation_emote] emote."))
	return .

/obj/item/implant/amnestic/trigger(emote, source)
	if(emote == activation_emote)
		activate()

/obj/item/implant/amnestic/activate()
	if(activated || malfunction)
		return FALSE
	var/mob/living/carbon/human/H = imp_in
	if(!istype(H))
		return FALSE
	activated = TRUE
	H.visible_message(SPAN_NOTICE("[H] shudders as an implant triggers."), SPAN_NOTICE("Your amnestic implant triggers."))
	apply_amnestic_effects(H, amnestic_class)
	log_game("[key_name(H)] triggered an amnestic implant (Class-[amnestic_class])")
	qdel(src)
	return TRUE

/obj/item/implantcase/amnestic
	name = "amnestic implant case"
	desc = "A glass case containing an amnestic implant."
	imp = /obj/item/implant/amnestic

/obj/item/implanter/amnestic
	name = "implanter (amnestic)"
	imp = /obj/item/implant/amnestic

/obj/machinery/amnestic_gas_vent
	name = "Amnestic Gas Vent"
	desc = "A ventilation system that can release Class-A amnestic gas into the surrounding area for mass memory suppression."
	icon = 'icons/obj/atmos.dmi'
	icon_state = "vent"
	density = FALSE
	anchored = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 20

	var/vent_active = FALSE
	var/gas_duration = 30 SECONDS
	var/gas_range = 7
	var/cooldown = 0
	var/cooldown_time = 5 MINUTES

/obj/machinery/amnestic_gas_vent/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_MEDICAL in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Medical access."))
		return
	if(vent_active)
		to_chat(H, SPAN_WARNING("Gas vent already active."))
		return
	if(cooldown > world.time)
		to_chat(H, SPAN_WARNING("Vent recharging. Ready in [round((cooldown - world.time) / 10)] seconds."))
		return
	var/confirm = alert(H, "Release Class-A amnestic gas? This will affect all personnel in range.", "Amnestic Gas", "Release", "Cancel")
	if(confirm != "Release")
		return
	vent_active = TRUE
	cooldown = world.time + cooldown_time
	visible_message(SPAN_WARNING("[src] hisses as amnestic gas begins to fill the area!"))
	playsound(src, 'sounds/effects/smoke.ogg', 50, TRUE)
	var/area/affected_area = get_area(src)
	var/area_name = affected_area ? affected_area.name : "the area"
	SSfoundation_events.announce("NOTICE: Class-A amnestic gas release in [area_name]. Personnel may experience mild disorientation.", "AMNESTIC RELEASE")
	release_gas()
	addtimer(CALLBACK(src, PROC_REF(stop_gas)), gas_duration)

/obj/machinery/amnestic_gas_vent/proc/release_gas()
	for(var/mob/living/carbon/human/H in range(gas_range, src))
		if(H.stat == DEAD)
			continue
		var/obj/item/card/id/id_card = H.GetIdCard()
		if(id_card && (ACCESS_MEDICAL in id_card.access))
			continue
		apply_amnestic_effects(H, AMNESTIC_CLASS_A)

/obj/machinery/amnestic_gas_vent/proc/stop_gas()
	vent_active = FALSE
	visible_message(SPAN_NOTICE("[src] stops releasing gas."))

/proc/scp_has_anomalous_influence(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE
	if(H.humanStageHandler)
		if(H.humanStageHandler.getStage("BlueLady") || H.humanStageHandler.getStage("513_victim") || H.humanStageHandler.getStage("513_hallucinating"))
			return TRUE
	if(H.sanity)
		if(H.sanity.hallucination_level >= 20 || H.sanity.insanity_level >= 20 || length(H.sanity.traumas))
			return TRUE
	return FALSE

/decl/surgery_step/anomalous_purge
	name = "Purge anomalous influence"
	allowed_tools = list(
		/obj/item/hemostat = 100,
		/obj/item/screwdriver = 40
	)
	can_infect = 1
	blood_level = 1
	min_duration = 50
	max_duration = 70
	shock_level = 15
	delicate = 1
	surgery_candidate_flags = SURGERY_NO_CRYSTAL | SURGERY_NO_ROBOTIC | SURGERY_NO_STUMP | SURGERY_NEEDS_RETRACTED

/decl/surgery_step/anomalous_purge/assess_bodypart(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = ..()
	if(!affected || target_zone != BP_HEAD)
		return FALSE
	if(!scp_has_anomalous_influence(target))
		return FALSE
	return affected

/decl/surgery_step/anomalous_purge/pre_surgery_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	. = ..()
	if(!target.internal_organs_by_name[BP_BRAIN])
		to_chat(user, SPAN_WARNING("[target] doesn't have a brain to operate on."))
		return FALSE
	return .

/decl/surgery_step/anomalous_purge/begin_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	user.visible_message(SPAN_NOTICE("[user] begins carefully excising anomalous tissue from [target]'s brain."), SPAN_NOTICE("You begin carefully excising anomalous tissue from [target]'s brain."))
	..()

/decl/surgery_step/anomalous_purge/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/purged_something = FALSE
	if(target.humanStageHandler)
		if(target.cure_scp513())
			purged_something = TRUE
		if(target.cure_bluelady(3))
			purged_something = TRUE
		target.cure_scp151()
	if(target.sanity)
		if(target.sanity.hallucination_level > 0)
			target.sanity.hallucination_level = max(0, target.sanity.hallucination_level - 40)
			purged_something = TRUE
		if(target.sanity.insanity_level > 0)
			target.sanity.insanity_level = max(0, target.sanity.insanity_level - 30)
			purged_something = TRUE
		if(length(target.sanity.traumas))
			purged_something = TRUE
		target.sanity.apply_medication("surgical_purge", 150)
	target.adjustBrainLoss(20)
	if(purged_something)
		user.visible_message(SPAN_NOTICE("[user] successfully removes anomalous tissue from [target]'s brain!"), SPAN_NOTICE("You successfully remove anomalous tissue from [target]'s brain."))
		log_game("Anomalous purge surgery performed on [key_name(target)] by [key_name(user)]")
	else
		user.visible_message(SPAN_NOTICE("[user] finds no anomalous tissue to remove from [target]'s brain."), SPAN_NOTICE("You find no anomalous tissue to remove from [target]'s brain."))
	..()

/decl/surgery_step/anomalous_purge/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	..()
	if(target.internal_organs_by_name[BP_BRAIN])
		user.visible_message(SPAN_WARNING("[user] slips and damages [target]'s brain!"), SPAN_WARNING("Your hand slips and damages [target]'s brain!"))
		target.adjustBrainLoss(40)
		target.adjust_drowsiness(10 SECONDS)
	else
		user.visible_message(SPAN_WARNING("[user] suddenly notices the brain is gone."), SPAN_WARNING("You suddenly notice the brain is gone."))

/decl/surgery_step/memetic_shielding
	name = "Install memetic shielding"
	allowed_tools = list(
		/obj/item/stack/material/telekill = 85,
		/obj/item/hemostat = 40
	)
	can_infect = 1
	blood_level = 1
	min_duration = 70
	max_duration = 90
	shock_level = 20
	delicate = 1
	surgery_candidate_flags = SURGERY_NO_CRYSTAL | SURGERY_NO_ROBOTIC | SURGERY_NO_STUMP | SURGERY_NEEDS_RETRACTED

/decl/surgery_step/memetic_shielding/assess_bodypart(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = ..()
	if(!affected || target_zone != BP_HEAD)
		return FALSE
	if(!target.internal_organs_by_name[BP_BRAIN])
		return FALSE
	if(HAS_TRAIT(target, TRAIT_MEMETIC_SHIELDING))
		return FALSE
	return affected

/decl/surgery_step/memetic_shielding/pre_surgery_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	. = ..()
	if(!target.internal_organs_by_name[BP_BRAIN])
		to_chat(user, SPAN_WARNING("[target] doesn't have a brain."))
		return FALSE
	if(HAS_TRAIT(target, TRAIT_MEMETIC_SHIELDING))
		to_chat(user, SPAN_WARNING("[target] already has memetic shielding installed."))
		return FALSE
	return .

/decl/surgery_step/memetic_shielding/begin_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	user.visible_message(SPAN_NOTICE("[user] begins implanting a memetic shielding mesh over [target]'s brain."), SPAN_NOTICE("You begin implanting a memetic shielding mesh over [target]'s brain."))
	..()

/decl/surgery_step/memetic_shielding/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	ADD_TRAIT(target, TRAIT_MEMETIC_SHIELDING, "memetic_shielding_surgery")
	target.adjustBrainLoss(15)
	if(istype(tool, /obj/item/stack/material/telekill))
		var/obj/item/stack/material/telekill/TK = tool
		TK.use(1)
	user.visible_message(SPAN_NOTICE("[user] completes the memetic shielding implantation on [target]!"), SPAN_NOTICE("You complete the memetic shielding implantation on [target]!"))
	to_chat(target, SPAN_NOTICE("Your mind feels more resilient. Cognitohazards will have a harder time affecting you."))
	log_game("Memetic shielding surgery performed on [key_name(target)] by [key_name(user)]")
	..()

/decl/surgery_step/memetic_shielding/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	..()
	if(target.internal_organs_by_name[BP_BRAIN])
		user.visible_message(SPAN_WARNING("[user] damages [target]'s brain during the shielding procedure!"), SPAN_WARNING("You damage [target]'s brain during the shielding procedure!"))
		target.adjustBrainLoss(30)
		if(istype(tool, /obj/item/stack/material/telekill))
			var/obj/item/stack/material/telekill/TK = tool
			TK.use(1)
	else
		user.visible_message(SPAN_WARNING("[user] suddenly notices the brain is gone."), SPAN_WARNING("You suddenly notice the brain is gone."))
