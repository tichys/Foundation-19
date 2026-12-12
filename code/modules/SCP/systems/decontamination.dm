/obj/machinery/decontamination_chamber
	name = "Decontamination Chamber"
	desc = "A sealed chamber that neutralizes biological and anomalous contaminants."
	density = TRUE
	anchored = TRUE
	var/scp_active = FALSE
	var/cycle_time = 100
	var/radiation_strength = 5
	var/cooldown = 0

/obj/machinery/decontamination_chamber/examine(mob/user)
	. = ..()
	. += "Status: [scp_active ? "ACTIVE - Decontamination in progress" : "STANDBY"]"

/obj/machinery/decontamination_chamber/attack_hand(mob/user)
	if(scp_active)
		to_chat(user, SPAN_WARNING("Decontamination is already in progress!"))
		return
	if(cooldown > world.time)
		to_chat(user, SPAN_WARNING("The chamber is recharging. Please wait."))
		return
	start_decontamination(user)

/obj/machinery/decontamination_chamber/proc/start_decontamination(mob/user)
	scp_active = TRUE
	set_light(0.8, 2, 1, 2, COLOR_RED)
	visible_message(SPAN_WARNING("[src] activates! Decontamination cycle starting!"))
	var/list/targets = list()
	for(var/mob/living/L in range(1, src))
		targets += L
	for(var/mob/living/L in targets)
		to_chat(L, SPAN_WARNING("You are engulfed in decontamination radiation!"))
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/decontamination_chamber, apply_decontamination), targets), cycle_time / 2)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/decontamination_chamber, finish_decontamination)), cycle_time)

/obj/machinery/decontamination_chamber/proc/apply_decontamination(list/targets)
	for(var/mob/living/L in targets)
		if(QDELETED(L))
			continue
		if(ishuman(L))
			var/mob/living/carbon/human/H = L
			H.adjustBrainLoss(radiation_strength * 2)
		to_chat(L, SPAN_NOTICE("Decontamination radiation sears through you."))

/obj/machinery/decontamination_chamber/proc/finish_decontamination()
	scp_active = FALSE
	set_light(0)
	cooldown = world.time + 200
	visible_message(SPAN_NOTICE("[src] finishes its decontamination cycle."))

/obj/machinery/decontamination_shower
	name = "emergency decontamination shower"
	desc = "An emergency shower that sprays decontaminant. Not as thorough as a full chamber cycle."
	density = FALSE
	anchored = TRUE
	var/uses = 5

/obj/machinery/decontamination_shower/attack_hand(mob/user)
	if(uses <= 0)
		to_chat(user, SPAN_WARNING("The shower has run out of decontaminant!"))
		return
	uses--
	visible_message(SPAN_WARNING("[src] activates, spraying decontaminant!"))
	playsound(loc, 'sounds/effects/spray.ogg', 50, TRUE)
	for(var/mob/living/L in range(1, src))
		if(ishuman(L))
			var/mob/living/carbon/human/H = L
			H.adjust_fire_stacks(-5)
		to_chat(L, SPAN_NOTICE("Decontaminant washes over you."))
	if(uses <= 0)
		to_chat(user, SPAN_WARNING("[src] sputters and runs dry."))
