/obj/machinery/anomalous_refinery
	name = "Anomalous Material Refinery"
	desc = "A machine that processes raw anomalous materials into refined components."
	density = TRUE
	anchored = TRUE
	var/processing = FALSE
	var/process_progress = 0
	var/process_target = 100
	var/pending_amount = 0

/obj/machinery/anomalous_refinery/Initialize()
	. = ..()
	START_PROCESSING(SSprocessing, src)

/obj/machinery/anomalous_refinery/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/machinery/anomalous_refinery/attackby(obj/item/I, mob/user)
	if(processing)
		to_chat(user, SPAN_WARNING("[src] is already processing."))
		return
	if(!istype(I, /obj/item/stack/material))
		to_chat(user, SPAN_WARNING("This item cannot be refined."))
		return ..()
	var/obj/item/stack/material/S = I
	var/amt = S.amount
	pending_amount += amt
	qdel(S)
	to_chat(user, SPAN_NOTICE("You feed [amt] sheet(s) into [src]."))

/obj/machinery/anomalous_refinery/attack_hand(mob/user)
	if(processing)
		to_chat(user, SPAN_WARNING("[src] is already refining."))
		return
	if(pending_amount <= 0)
		to_chat(user, SPAN_NOTICE("[src] has nothing to refine."))
		return
	processing = TRUE
	process_progress = 0
	to_chat(user, SPAN_NOTICE("Refining process started."))

/obj/machinery/anomalous_refinery/Process()
	if(!processing)
		return
	process_progress += 2
	if(process_progress >= process_target)
		complete_refining()

/obj/machinery/anomalous_refinery/proc/complete_refining()
	processing = FALSE
	process_progress = 0
	var/out = max(1, round(pending_amount * 0.6))
	new /obj/item/stack/material/plasteel(get_turf(src), out)
	visible_message(SPAN_NOTICE("[src] finishes refining and produces [out] plasteel."))
	playsound(get_turf(src), 'sounds/machines/ping.ogg', 50, TRUE)
	pending_amount = 0
