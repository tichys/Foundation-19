#define UAV_OFF 0
#define UAV_ON 1
#define UAV_PAIRING 2
#define UAV_PACKED 3

/obj/item/uav
	name = "recon skimmer"
	desc = "A semi-portable reconnaissance drone that folds into a backpack-sized carrying case."
	icon = 'icons/obj/uav.dmi'
	icon_state = "uav"
	density = TRUE
	w_class = ITEM_SIZE_HUGE

	var/obj/item/cell/cell
	var/cell_type = null
	var/health = 100
	var/max_health = 100
	var/power_per_process = 5
	var/state = UAV_OFF
	var/datum/effect/effect/system/trail/ion/ion_trail
	var/list/mob/living/masters
	var/nickname = "Unnamed UAV"
	var/static/image/radial_pickup = image(icon = 'icons/mob/radial.dmi', icon_state = "radial_pickup")
	var/static/image/radial_wrench = image(icon = 'icons/mob/radial.dmi', icon_state = "radial_wrench")
	var/static/image/radial_power = image(icon = 'icons/mob/radial.dmi', icon_state = "radial_power")
	var/static/image/radial_pair = image(icon = 'icons/mob/radial.dmi', icon_state = "radial_pair")
	var/next_move = 0
	var/no_masters_time = 0

/obj/item/uav/loaded
	cell_type = /obj/item/cell/high

/obj/item/uav/Initialize()
	. = ..()
	if(!cell && cell_type)
		cell = new cell_type(src)
	ion_trail = new /datum/effect/effect/system/trail/ion()
	ion_trail.set_up(src)
	ion_trail.stop()
	on_update_icon()

/obj/item/uav/Destroy()
	QDEL_NULL(cell)
	QDEL_NULL(ion_trail)
	LAZYCLEARLIST(masters)
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/uav/attack_hand(mob/user)
	if(!isturf(loc))
		return ..()
	var/list/options = list(
		"Pick Up" = radial_pickup,
		"(Dis)Assemble" = radial_wrench,
		"Toggle Power" = radial_power,
		"Pairing Mode" = radial_pair
	)
	var/choice = show_radial_menu(user, src, options, require_near = !issilicon(user))
	switch(choice)
		if("Pick Up")
			if(state == UAV_OFF || state == UAV_PACKED)
				return ..()
			else
				to_chat(user, SPAN_WARNING("Turn [nickname] off or pack it first!"))
				return
		if("(Dis)Assemble")
			if(can_transition_to(state == UAV_PACKED ? UAV_OFF : UAV_PACKED, user) && do_after(user, 10 SECONDS, src))
				return toggle_packed(user)
		if("Toggle Power")
			if(can_transition_to(state == UAV_ON ? UAV_OFF : UAV_ON, user))
				return toggle_power(user)
		if("Pairing Mode")
			if(can_transition_to(state == UAV_PAIRING ? UAV_OFF : UAV_PAIRING, user))
				return toggle_pairing(user)

/obj/item/uav/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/modular_computer) && state == UAV_PAIRING)
		var/obj/item/modular_computer/MC = I
		if(!MC.paired_uavs)
			MC.paired_uavs = list()
		MC.paired_uavs |= weakref(src)
		playsound(src, 'sounds/machines/buttonbeep.ogg', 50, 1)
		visible_message(SPAN_NOTICE("[user] pairs [I] to [nickname]."))
		toggle_pairing()
	else if(isScrewdriver(I) && cell)
		if(do_after(user, 3 SECONDS, src))
			to_chat(user, SPAN_NOTICE("You remove [cell] from [nickname]."))
			playsound(src, 'sounds/items/Deconstruct.ogg', 50, 1)
			power_down()
			cell.forceMove(get_turf(src))
			cell = null
	else if(istype(I, /obj/item/cell) && !cell)
		if(do_after(user, 3 SECONDS, src))
			to_chat(user, SPAN_NOTICE("You insert [I] into [nickname]."))
			playsound(src, 'sounds/items/Deconstruct.ogg', 50, 1)
			power_down()
			if(user.unEquip(I, src))
				I.forceMove(src)
				cell = I
	else if(istype(I, /obj/item/pen) || istype(I, /obj/item/device/flashlight/pen))
		var/tmp_label = sanitize(tgui_input_text(user, "Enter a nickname for [src]", "Nickname", nickname), MAX_NAME_LEN)
		if(!tmp_label || length(tmp_label) > 50 || length(tmp_label) < 3)
			to_chat(user, SPAN_NOTICE("The nickname must be between 3 and 50 characters."))
		else
			to_chat(user, SPAN_NOTICE("You scribble your new nickname on the side of [src]."))
			nickname = tmp_label
			desc = initial(desc) + " This one has '[nickname]' scribbled on the side."
	else
		return ..()

/obj/item/uav/proc/can_transition_to(new_state, mob/user)
	switch(state)
		if(UAV_ON)
			if(new_state == UAV_OFF || new_state == UAV_PACKED)
				. = TRUE
		if(UAV_OFF)
			if(new_state == UAV_ON || new_state == UAV_PACKED || new_state == UAV_PAIRING)
				. = TRUE
		if(UAV_PAIRING)
			if(new_state == UAV_OFF)
				. = TRUE
		if(UAV_PACKED)
			if(new_state == UAV_OFF)
				. = TRUE
	if(!.)
		if(user)
			to_chat(user, SPAN_WARNING("You can't do that while [nickname] is in this state."))
		return FALSE

/obj/item/uav/on_update_icon()
	cut_overlays()
	switch(state)
		if(UAV_PAIRING)
			add_overlay("[initial(icon_state)]_pairing")
			icon_state = "[initial(icon_state)]"
		if(UAV_ON)
			icon_state = "[initial(icon_state)]_on"
		if(UAV_OFF)
			icon_state = "[initial(icon_state)]"
		if(UAV_PACKED)
			icon_state = "[initial(icon_state)]_packed"

/obj/item/uav/Process()
	if(cell?.use(power_per_process) != power_per_process)
		visible_message(SPAN_WARNING("[src] sputters and thuds to the ground, inert."))
		playsound(src, 'sounds/items/drop/component.ogg', 75, 1)
		power_down()
		health -= initial(health) * 0.25
	if(LAZYLEN(masters))
		no_masters_time = 0
	else if(no_masters_time++ > 50)
		power_down()

/obj/item/uav/proc/toggle_pairing()
	switch(state)
		if(UAV_PAIRING)
			state = UAV_OFF
			on_update_icon()
			return TRUE
		if(UAV_OFF)
			state = UAV_PAIRING
			on_update_icon()
			return TRUE
	return FALSE

/obj/item/uav/proc/toggle_power()
	switch(state)
		if(UAV_OFF)
			power_up()
			return TRUE
		if(UAV_ON)
			power_down()
			return TRUE
	return FALSE

/obj/item/uav/proc/toggle_packed(mob/user)
	if(state == UAV_ON)
		power_down()
	switch(state)
		if(UAV_OFF)
			state = UAV_PACKED
			w_class = ITEM_SIZE_LARGE
			density = FALSE
			on_update_icon()
			return TRUE
		if(UAV_PACKED)
			state = UAV_OFF
			w_class = ITEM_SIZE_HUGE
			density = TRUE
			on_update_icon()
			return TRUE
	return FALSE

/obj/item/uav/proc/power_up()
	if(state != UAV_OFF || !isturf(loc))
		return
	if(cell?.use(power_per_process) != power_per_process)
		visible_message(SPAN_WARNING("[src] sputters and chugs as it tries, and fails, to power up."))
		return
	state = UAV_ON
	on_update_icon()
	start_hover()
	set_light(1, 0, 4, 2, "#FFFFFF")
	START_PROCESSING(SSobj, src)
	no_masters_time = 0
	visible_message(SPAN_NOTICE("[nickname] buzzes and lifts into the air."))

/obj/item/uav/proc/power_down()
	if(state != UAV_ON)
		return
	state = UAV_OFF
	on_update_icon()
	stop_hover()
	set_light(0)
	LAZYCLEARLIST(masters)
	STOP_PROCESSING(SSobj, src)
	visible_message(SPAN_NOTICE("[nickname] gracefully settles onto the ground."))

/obj/item/uav/get_cell()
	return cell

/obj/item/uav/relaymove(mob/user, direction, signal = 1)
	if(signal && state == UAV_ON && (weakref(user) in masters))
		if(next_move <= world.time)
			next_move = world.time + (1 SECOND / signal)
			step(src, direction)
		return TRUE
	return FALSE

/obj/item/uav/proc/get_status_string()
	return "[nickname] - [x],[y],[z] - I:[health]/[max_health] - C:[cell ? "[cell.charge]/[cell.maxcharge]" : "Not Installed"]"

/obj/item/uav/proc/add_master(mob/living/M)
	if(!masters)
		masters = list()
	masters |= weakref(M)

/obj/item/uav/proc/remove_master(mob/living/M)
	masters -= weakref(M)

/obj/item/uav/check_eye()
	if(state == UAV_ON)
		return 0
	else
		return -1

/obj/item/uav/proc/start_hover()
	if(!ion_trail.on)
		ion_trail.start()
		var/base_y = initial(pixel_y)
		var/amplitude = 2
		var/period = 36
		var/top = base_y + amplitude
		var/bottom = base_y - amplitude
		var/half_period = period / 2
		var/quarter_period = period / 4
		animate(src, pixel_y = top, time = quarter_period, easing = SINE_EASING | EASE_OUT, loop = -1)
		animate(pixel_y = bottom, time = half_period, easing = SINE_EASING, loop = -1)
		animate(pixel_y = base_y, time = quarter_period, easing = SINE_EASING | EASE_IN, loop = -1)

/obj/item/uav/proc/stop_hover()
	if(ion_trail.on)
		ion_trail.stop()
		animate(src, pixel_y = initial(pixel_y), time = 5, easing = SINE_EASING | EASE_IN)

/obj/item/uav/hear_talk(mob/M, text, verb, datum/language/speaking)
	if(!LAZYLEN(masters))
		return
	var/name_used = M.name
	if(isliving(M))
		var/mob/living/L = M
		name_used = L.GetVoice()
	var/rendered = "<i><span class='game say'>UAV received: <span class='name'>[name_used]</span> <span class='message'>[text]</span></span></i>"
	for(var/wr_master in masters)
		var/weakref/wr = wr_master
		var/mob/master = wr.resolve()
		if(master)
			master.show_message(rendered, AUDIBLE_MESSAGE)

/obj/item/uav/see_emote(mob/M, text, emote_type)
	if(!LAZYLEN(masters))
		return
	var/rendered = "<i><span class='game say'>UAV received, <span class='message'>[text]</span></span></i>"
	for(var/wr_master in masters)
		var/weakref/wr = wr_master
		var/mob/master = wr.resolve()
		if(master)
			master.show_message(rendered, AUDIBLE_MESSAGE)

/obj/item/uav/show_message(msg, type, alt, alt_type)
	if(!LAZYLEN(masters))
		return
	var/rendered = "<i><span class='game say'>UAV received, <span class='message'>[msg]</span></span></i>"
	for(var/wr_master in masters)
		var/weakref/wr = wr_master
		var/mob/master = wr.resolve()
		if(master)
			master.show_message(rendered, type)

/obj/item/uav/proc/take_damage(damage)
	health -= damage
	CheckHealth()
	return

/obj/item/uav/attack_generic(mob/user, damage = 10, attack_message = "attacks")
	visible_message(SPAN_DANGER("[user] [attack_message] \the [src]!"))
	playsound(src, 'sounds/weapons/smash.ogg', 50, 1)
	user.do_attack_animation(src)
	health -= damage
	CheckHealth()
	return

/obj/item/uav/ex_act(severity)
	switch(severity)
		if(1)
			die()
		if(2)
			health -= 25
			CheckHealth()

/obj/item/uav/proc/CheckHealth()
	if(health <= 0)
		die()

/obj/item/uav/proc/die()
	visible_message(SPAN_DANGER("[src] shorts out and explodes!"))
	power_down()
	var/turf/T = get_turf(src)
	qdel(src)
	if(istype(T))
		explosion(T, -1, 0, 1, 2)

/obj/item/uav/remove_visual(mob/M)
	if(!M || !M.client)
		return
	M.clear_fullscreen("fishbed", 0)
	M.clear_fullscreen("scanlines", 0)
	M.clear_fullscreen("whitenoise", 0)
	if(ishuman(M))
		var/mob/living/carbon/human/H = M
		if(H.machine_visual == src)
			H.machine_visual = null

/obj/item/modular_computer
	var/list/paired_uavs

/datum/computer_file/program/uav
	filename = "rigger"
	filedesc = "UAV Control"
	program_icon_state = "comm_monitor"
	program_key_state = "generic_key"
	program_menu_icon = "link"
	extended_desc = "This program allows remote control of certain drones, but only when paired with this device."
	size = 12
	available_on_ntnet = TRUE
	tguimodule_path = /datum/tgui_module/uav

#define UAV_SIGNAL_NONE 0
#define UAV_SIGNAL_WEAK 1
#define UAV_SIGNAL_STRONG 2
/datum/tgui_module/uav
	name = "UAV Control"
	tgui_id = "UAV"
	ntos = TRUE
	var/obj/item/uav/current_uav = null
	var/signal_strength = 0
	var/signal_test_counter = 0
	var/list/viewers = list()
	var/adhoc_range = 30

/datum/tgui_module/uav/tgui_data(mob/user, datum/tgui/ui, datum/tgui_state/state)
	var/list/data = ..()
	if(current_uav)
		if(QDELETED(current_uav))
			set_current(null)
		else if(signal_test_counter-- <= 0)
			signal_strength = get_signal_to(current_uav)
			if(!signal_strength)
				set_current(null)
			else
				signal_test_counter = 20
	data["current_uav"] = null
	if(current_uav)
		data["current_uav"] = list("status" = current_uav.get_status_string(), "power" = current_uav.state == UAV_ON)
	var/signal_text = "None"
	if(signal_strength >= UAV_SIGNAL_STRONG)
		signal_text = "High"
	else if(signal_strength >= UAV_SIGNAL_WEAK)
		signal_text = "Low"
	data["signal_strength"] = signal_text
	data["in_use"] = LAZYLEN(viewers)
	var/list/paired_map = list()
	var/obj/item/modular_computer/mc_host = tgui_host()
	if(istype(mc_host) && mc_host.paired_uavs)
		for(var/puav in mc_host.paired_uavs)
			var/weakref/wr = puav
			var/obj/item/uav/U = wr.resolve()
			if(U)
				paired_map.Add(list(list("name" = U.nickname, "uavref" = "\ref[U]")))
	data["paired_uavs"] = paired_map
	return data

/datum/tgui_module/uav/tgui_act(action, params)
	if(..())
		return TRUE
	switch(action)
		if("switch_uav")
			var/obj/item/uav/U = locate(params["switch_uav"])
			if(!istype(U))
				to_chat(usr, SPAN_WARNING("Something is blocking the connection to that UAV. In-person investigation is required."))
				return FALSE
			if(!get_signal_to(U))
				to_chat(usr, SPAN_WARNING("The screen freezes for a moment, before returning to the UAV selection menu. It's not able to connect to that UAV."))
				return FALSE
			set_current(U)
			return TRUE
		if("del_uav")
			var/refstring = params["del_uav"]
			var/obj/item/modular_computer/mc_host = tgui_host()
			if(istype(mc_host) && mc_host.paired_uavs)
				for(var/weakref/wr in mc_host.paired_uavs.Copy())
					if(wr.ref == refstring)
						if(current_uav && current_uav.weakref == wr)
							set_current(null)
						mc_host.paired_uavs -= wr
			return TRUE
		if("view_uav")
			if(!current_uav)
				return FALSE
			if(current_uav.check_eye(usr) < 0)
				to_chat(usr, SPAN_WARNING("The screen freezes for a moment, before returning to the UAV selection menu. It's not able to connect to that UAV."))
			else
				if(viewing_uav(usr))
					unlook(usr)
				else
					look(usr)
			return TRUE
		if("power_uav")
			if(!current_uav)
				return FALSE
			if(current_uav.toggle_power())
				for(var/weakref/W in viewers.Copy())
					var/mob/M = W.resolve()
					if(M)
						unlook(M)
				return TRUE
	return FALSE

/datum/tgui_module/uav/proc/set_current(obj/item/uav/U)
	if(current_uav == U)
		return
	signal_strength = UAV_SIGNAL_NONE
	if(LAZYLEN(viewers))
		for(var/weakref/W in viewers.Copy())
			var/mob/M = W.resolve()
			if(M)
				unlook(M)
	current_uav = U

/datum/tgui_module/uav/proc/get_signal_to(atom/movable/AM)
	var/obj/item/modular_computer/host = tgui_host()
	if(!istype(host) || !AM)
		return UAV_SIGNAL_NONE
	var/our_signal = host.get_ntnet_status()
	var/their_z = get_z(AM)
	if(!our_signal)
		if(get_z(host) == their_z && get_dist(host, AM) < adhoc_range)
			return UAV_SIGNAL_WEAK
		return UAV_SIGNAL_NONE
	var/list/zlevels_in_range = GetConnectedZlevels(their_z)
	var/their_signal = UAV_SIGNAL_NONE
	for(var/relay in ntnet_global.relays)
		var/obj/machinery/ntnet_relay/R = relay
		if(!R.operable())
			continue
		if(R.z == their_z || (R.z in zlevels_in_range))
			their_signal = UAV_SIGNAL_STRONG
			break
	if(!their_signal)
		if(get_z(host) == their_z && get_dist(host, AM) < adhoc_range)
			return UAV_SIGNAL_WEAK
		return UAV_SIGNAL_NONE
	return max(our_signal, their_signal)

/datum/tgui_module/uav/Destroy()
	if(LAZYLEN(viewers))
		for(var/weakref/W in viewers.Copy())
			var/mob/M = W.resolve()
			if(M)
				unlook(M)
	return ..()

/datum/tgui_module/uav/tgui_status(mob/user, datum/tgui_state/state)
	. = ..()
	if(. > STATUS_DISABLED)
		if(viewing_uav(user))
			look(user)
		return
	unlook(user)

/datum/tgui_module/uav/tgui_close(mob/user)
	unlook(user)
	return ..()

/datum/tgui_module/uav/proc/viewing_uav(mob/user)
	if(!user)
		return FALSE
	return (weakref(user) in viewers)

/datum/tgui_module/uav/proc/look(mob/user)
	if(!istype(user) || !current_uav)
		return
	if(issilicon(user))
		to_chat(user, SPAN_WARNING("Regulations prevent you from controlling several corporeal forms at the same time!"))
		return
	if(user.machine != tgui_host())
		user.set_machine(tgui_host())
	user.reset_view(current_uav)
	current_uav.add_master(user)
	viewers |= weakref(user)

/datum/tgui_module/uav/proc/unlook(mob/user)
	if(!istype(user))
		return
	user.unset_machine()
	user.reset_view()
	if(current_uav)
		current_uav.remove_master(user)
	viewers -= weakref(user)

/datum/tgui_module/uav/check_eye(mob/user)
	if(!istype(user))
		return -1
	if(get_dist(user, tgui_host()) > 1 || user.is_blind() || !current_uav)
		unlook(user)
		return -1
	var/viewflag = current_uav.check_eye(user)
	if(viewflag < 0)
		unlook(user)
		return -1
	return viewflag

/datum/tgui_module/uav/relaymove(mob/user, direction)
	if(current_uav)
		return current_uav.relaymove(user, direction, signal_strength)
	return FALSE

/datum/tgui_module/uav/apply_visual(mob/M)
	if(!M || !M.client)
		return
	if(weakref(M) in viewers)
		M.overlay_fullscreen("fishbed", /atom/movable/screen/fullscreen/fishbed)
		M.overlay_fullscreen("scanlines", /atom/movable/screen/fullscreen/scanline)
		if(signal_strength <= UAV_SIGNAL_WEAK)
			M.overlay_fullscreen("whitenoise", /atom/movable/screen/fullscreen/noise)
		else
			M.clear_fullscreen("whitenoise", 0)
		if(ishuman(M))
			var/mob/living/carbon/human/H = M
			H.machine_visual = current_uav
	else
		remove_visual(M)

/datum/tgui_module/uav/remove_visual(mob/M)
	if(!M || !M.client)
		return
	M.clear_fullscreen("fishbed", 0)
	M.clear_fullscreen("scanlines", 0)
	M.clear_fullscreen("whitenoise", 0)
	if(ishuman(M))
		var/mob/living/carbon/human/H = M
		if(H.machine_visual == current_uav)
			H.machine_visual = null

#undef UAV_SIGNAL_NONE
#undef UAV_SIGNAL_WEAK
#undef UAV_SIGNAL_STRONG
#undef UAV_OFF
#undef UAV_ON
#undef UAV_PAIRING
#undef UAV_PACKED
