GLOBAL_LIST_EMPTY(landline_phones)
GLOBAL_VAR_INIT(landline_phone_counter, 0)

/obj/machinery/phone
	name = "landline phone"
	desc = "A landline telephone with a dial and a heavy receiver."
	icon = 'icons/obj/items.dmi'
	icon_state = "red_phone"
	anchored = TRUE
	density = FALSE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = TRUE
	var/phone_id = ""
	var/connected = TRUE
	var/ringing = FALSE
	var/answered = FALSE
	var/obj/machinery/phone/linked = null
	var/weakref/active_user
	var/caller_id = null
	var/ring_deadline = 0
	var/next_ring_sound = 0
	var/unlisted = FALSE

/obj/machinery/phone/Initialize()
	. = ..()
	GLOB.landline_phones += src
	GLOB.landline_phone_counter++
	if(!phone_id)
		var/area/A = get_area(src)
		phone_id = "[A ? A.name : "Landline"] [GLOB.landline_phone_counter]"
	START_PROCESSING(SSobj, src)

/obj/machinery/phone/Destroy()
	GLOB.landline_phones -= src
	if(linked)
		var/obj/machinery/phone/other = linked
		linked = null
		if(other && other.linked == src)
			other.reset_phone()
	reset_phone()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/machinery/phone/proc/resolve_active_user()
	if(!active_user)
		return null
	var/mob/M = active_user.resolve()
	if(!istype(M) || QDELETED(M))
		active_user = null
		return null
	return M

/obj/machinery/phone/proc/reset_phone()
	answered = FALSE
	ringing = FALSE
	linked = null
	caller_id = null
	ring_deadline = 0
	next_ring_sound = 0
	active_user = null

/obj/machinery/phone/proc/hang_up(mob/user)
	var/obj/machinery/phone/other = linked
	var/mob/other_user = other ? other.resolve_active_user() : null
	var/mob/local_user = user ? user : resolve_active_user()
	if(other && other.linked == src)
		other.reset_phone()
	reset_phone()
	if(local_user)
		to_chat(local_user, SPAN_NOTICE("You hang up \the [src]."))
	if(other_user && other_user != local_user)
		to_chat(other_user, SPAN_NOTICE("The line goes dead."))
	playsound(src, 'sounds/machines/buzz-two.ogg', 25, 1)

/obj/machinery/phone/Process()
	if(!ringing && !answered && !linked)
		return
	var/mob/local = resolve_active_user()
	if(local && (local.stat > CONSCIOUS || get_dist(local, src) > 2))
		hang_up(local)
		return
	if(ringing)
		if(ring_deadline && world.time >= ring_deadline)
			var/obj/machinery/phone/other = linked
			var/mob/other_user = other ? other.resolve_active_user() : null
			hang_up(null)
			if(other_user)
				to_chat(other_user, SPAN_NOTICE("There is no answer from [phone_id]."))
			return
		if(world.time >= next_ring_sound)
			playsound(src, 'sounds/machines/chime.ogg', 45, 1)
			next_ring_sound = world.time + 4 SECONDS

/obj/machinery/phone/interface_interact(mob/user)
	use_phone(user)
	return TRUE

/obj/machinery/phone/attack_ai(mob/user)
	return interface_interact(user)

/obj/machinery/phone/proc/use_phone(mob/user)
	if(!user || (!ishuman(user) && !issilicon(user)))
		return
	if(!connected)
		to_chat(user, SPAN_WARNING("The phone line is dead."))
		return
	if(ringing)
		answer_phone(user)
		return
	if(answered && resolve_active_user() && resolve_active_user() != user)
		to_chat(user, SPAN_WARNING("\The [src] is already in use."))
		return
	if(!answered)
		active_user = weakref(user)
		answered = TRUE
		user.visible_message(
			SPAN_NOTICE("[user] picks up \the [src]."),
			SPAN_NOTICE("You pick up \the [src]."))
		playsound(src, 'sounds/effects/fastbeep.ogg', 25, 1)
	open_phone_menu(user)

/obj/machinery/phone/proc/answer_phone(mob/user)
	if(!ringing)
		return
	ringing = FALSE
	ring_deadline = 0
	answered = TRUE
	active_user = weakref(user)
	playsound(src, 'sounds/machines/chime.ogg', 35, 1)
	user.visible_message(
		SPAN_NOTICE("[user] answers \the [src]."),
		SPAN_NOTICE("You answer \the [src]."))
	var/obj/machinery/phone/other = linked
	if(other)
		var/mob/other_user = other.resolve_active_user()
		if(other_user)
			to_chat(other_user, SPAN_NOTICE("The line connects."))
		to_chat(user, SPAN_NOTICE("You are connected to [other.phone_id]."))
	open_phone_menu(user)

/obj/machinery/phone/proc/open_phone_menu(mob/user)
	var/list/options = list()
	if(linked)
		options += "Speak into Phone"
		if(answered && linked.answered)
			options += "Hang Up"
		else
			options += "Wait for Answer"
			options += "Hang Up"
	else
		options += "Dial Phone"
		options += "Hang Up"
	options += "Cancel"
	var/choice = tgui_input_list(user, "Phone: [phone_id]", "Landline Phone", options)
	if(!choice || choice == "Cancel")
		return
	switch(choice)
		if("Dial Phone")
			dial_phone(user)
		if("Speak into Phone")
			speak_into_phone(user)
		if("Wait for Answer")
			to_chat(user, SPAN_NOTICE("You wait for someone to pick up."))
		if("Hang Up")
			hang_up(user)

/obj/machinery/phone/proc/dial_phone(mob/user)
	var/list/choices = list()
	var/list/phone_map = list()
	for(var/obj/machinery/phone/P in GLOB.landline_phones)
		if(P == src || QDELETED(P) || P.unlisted || !P.connected)
			continue
		var/label = P.phone_id
		if(phone_map[label])
			label = "[label] ([REF(P)])"
		choices += label
		phone_map[label] = P
	if(!length(choices))
		to_chat(user, SPAN_WARNING("There are no other phones on the line."))
		return
	choices += "Cancel"
	var/chosen = tgui_input_list(user, "Choose a number to dial:", "Phonebook", choices)
	if(!chosen || chosen == "Cancel")
		return
	var/obj/machinery/phone/target = phone_map[chosen]
	if(target && !QDELETED(target))
		call_phone(target, user)

/obj/machinery/phone/proc/call_phone(obj/machinery/phone/target, mob/user)
	if(!target || QDELETED(target) || target == src)
		return
	if(!connected || !target.connected)
		to_chat(user, SPAN_WARNING("The line is dead."))
		return
	if(target.linked || target.answered || target.ringing)
		to_chat(user, SPAN_WARNING("The line is busy."))
		playsound(src, 'sounds/machines/buzz-two.ogg', 30, 1)
		return
	linked = target
	target.linked = src
	target.ringing = TRUE
	target.answered = FALSE
	target.caller_id = phone_id
	target.ring_deadline = world.time + 30 SECONDS
	to_chat(user, SPAN_NOTICE("You dial [target.phone_id]."))
	var/turf/T = get_turf(target)
	if(T)
		T.visible_message(SPAN_NOTICE("\The [target] rings."))
	playsound(T || target, 'sounds/machines/chime.ogg', 40, 1)

/obj/machinery/phone/proc/speak_into_phone(mob/user)
	if(!linked || !answered || !linked.answered)
		to_chat(user, SPAN_WARNING("There is nobody on the line."))
		return
	var/message = tgui_input_text(user, "Say something over the phone:", "Phone [phone_id]", null, 280)
	if(!message)
		return
	message = sanitize(message, 280)
	if(!message)
		return
	var/mob/other_user = linked.resolve_active_user()
	to_chat(user, SPAN_NOTICE("You say into the phone: \"[message]\""))
	if(other_user && other_user != user)
		to_chat(other_user, SPAN_NOTICE("Phone ([phone_id]): [message]"))
		log_say("[key_name(user)] said over the phone ([phone_id]): [message]")

/obj/machinery/phone/examine(mob/user, distance)
	. = ..()
	if(distance > 2)
		return
	. += SPAN_NOTICE("It is labelled \"[phone_id]\". The line is [connected ? "connected" : "cut"].")
	if(ringing)
		. += SPAN_WARNING("It is ringing!")
	else if(answered && linked)
		. += SPAN_NOTICE("It is in use.")

/obj/machinery/phone/attackby(obj/item/W, mob/user)
	if(isMultitool(W))
		var/new_id = tgui_input_text(user, "What should the phone be labelled?", "Landline Phone", phone_id, 50)
		if(isnull(new_id))
			return TRUE
		new_id = sanitizeSafe(new_id, 50)
		if(!new_id)
			return TRUE
		phone_id = new_id
		to_chat(user, SPAN_NOTICE("You relabel the phone to \"[phone_id]\"."))
		return TRUE
	if(isWirecutter(W))
		connected = !connected
		if(!connected)
			hang_up(user)
		to_chat(user, SPAN_NOTICE("You [connected ? "repair" : "cut"] the phone line leading to \the [src]."))
		return TRUE
	return ..()
