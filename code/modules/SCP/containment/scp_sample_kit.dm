// SCP specimen collection kit and vials.

/obj/item/scp_sample_vial
	name = "specimen vial"
	desc = "A sealed vial containing an anomalous specimen sample. Use it in hand to analyze the sample."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "vial"
	w_class = ITEM_SIZE_TINY
	var/scp_designation = "unknown"
	var/scp_class = "unknown"
	var/research_value = 15
	var/analyzed = FALSE
	var/collector_ckey

/obj/item/scp_sample_vial/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Specimen: [scp_designation]"))
	to_chat(user, SPAN_NOTICE("Classification: [scp_class]"))
	if(analyzed)
		to_chat(user, SPAN_NOTICE("Status: Analyzed"))
	else
		to_chat(user, SPAN_WARNING("Status: Unanalyzed - use in hand to analyze"))

/obj/item/scp_sample_vial/attack_self(mob/user)
	if(analyzed)
		to_chat(user, SPAN_NOTICE("This sample has already been analyzed."))
		return
	analyze(user)

/obj/item/scp_sample_vial/proc/analyze(mob/user)
	if(analyzed)
		return FALSE
	analyzed = TRUE
	var/bonus = round(research_value * 0.5)
	var/total = research_value + bonus
	var/awarded = scp_systems_award_research(total, "sample_analysis:[scp_designation]", scp_designation)
	if(!awarded && GLOB.scp_research_director)
		GLOB.scp_research_director.award_pool_points(total, "sample_analysis:[scp_designation]", "BONUS")
	if(user)
		hook_scp_interaction(user, scp_designation, "sample_analysis", list("analysis" = TRUE))
		to_chat(user, SPAN_NOTICE("Sample analyzed: [scp_designation] ([scp_class]). Research points: [total]"))
	return TRUE

/obj/item/scp_sample_kit
	name = "SCP Specimen Collection Kit"
	desc = "A sterile kit for taking biological and material samples from contained SCPs. Creates sealed vials for analysis."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "syringe_kit"
	w_class = ITEM_SIZE_SMALL
	var/vials_remaining = 5
	var/sample_cooldown = 0
	var/sample_cooldown_time = 30 SECONDS

/obj/item/scp_sample_kit/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Empty vials remaining: [vials_remaining]"))
	to_chat(user, SPAN_NOTICE("Use on a contained SCP to collect a specimen sample."))

/obj/item/scp_sample_kit/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!proximity_flag || !ishuman(user))
		return
	if(!istype(target))
		return
	var/atom/A = target
	if(!A.SCP || !A.SCP.designation)
		return
	if(vials_remaining <= 0)
		to_chat(user, SPAN_WARNING("No empty vials remaining in the kit!"))
		return
	if(world.time < sample_cooldown)
		to_chat(user, SPAN_WARNING("The sample kit is recharging..."))
		return
	if(ismob(A))
		var/mob/living/L = A
		if(L.stat == DEAD)
			to_chat(user, SPAN_WARNING("This specimen is dead - samples would be contaminated."))
			return
	if(A.SCP.research && A.SCP.research.containment_status == SCP_BREACHED)
		to_chat(user, SPAN_WARNING("It's too dangerous to sample an uncontained SCP!"))
		return
	to_chat(user, SPAN_NOTICE("You begin collecting a sample from [A]..."))
	if(!do_after(user, 4 SECONDS, A))
		return
	sample_cooldown = world.time + sample_cooldown_time
	vials_remaining--
	var/designation = A.SCP.designation
	var/classification = A.SCP.classification || "unknown"
	var/research_value = 15
	if(classification == SCP_KETER)
		research_value = 40
	else if(classification == SCP_EUCLID)
		research_value = 25
	var/obj/item/scp_sample_vial/vial = new /obj/item/scp_sample_vial(get_turf(user))
	vial.scp_designation = designation
	vial.scp_class = capitalize(classification)
	vial.research_value = research_value
	vial.collector_ckey = user.ckey
	vial.SetName("SCP-[designation] specimen vial")
	vial.desc = "A sealed vial containing a sample from SCP-[designation] ([vial.scp_class]). Use in hand to analyze."
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.put_in_hands(vial)
	hook_scp_interaction(user, designation, "sample_collected", list("sample_collected" = TRUE))
	to_chat(user, SPAN_NOTICE("You collect a sample from [A]. Vial created. ([vials_remaining] vials remaining)"))

/obj/item/scp_sample_kit/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/scp_sample_vial))
		var/obj/item/scp_sample_vial/vial = W
		if(vial.analyzed)
			to_chat(user, SPAN_NOTICE("This vial has already been analyzed. No need to return it."))
			return TRUE
		to_chat(user, SPAN_NOTICE("You place the unanalyzed vial back into the kit for safe transport."))
		qdel(vial)
		vials_remaining = min(5, vials_remaining + 1)
		return TRUE
	return ..()
