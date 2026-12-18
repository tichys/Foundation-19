GLOBAL_LIST_EMPTY(radio_jammers)

#define DEFAULT_RADIO_JAMMER_RANGE 5
#define MAX_RADIO_JAMMER_RANGE 10

/obj/item/device/radio_jammer
	name = "signal jammer"
	desc = "An illegal device used to jam radio signals in a small area."
	icon = 'icons/obj/device.dmi'
	icon_state = "powersink0"
	w_class = ITEM_SIZE_TINY
	var/active = FALSE
	var/range = DEFAULT_RADIO_JAMMER_RANGE
	var/base_icon_state = "powersink"

/obj/item/device/radio_jammer/on_update_icon()
	..()
	icon_state = "[base_icon_state][active ? "1" : "0"]"

/obj/item/device/radio_jammer/Destroy()
	GLOB.radio_jammers -= src
	active = FALSE
	return ..()

/obj/item/device/radio_jammer/attack_self(mob/user)
	toggle(user)

/obj/item/device/radio_jammer/proc/toggle(mob/user)
	active = !active
	if(active)
		GLOB.radio_jammers |= src
	else
		GLOB.radio_jammers -= src
	update_icon()
	if(user)
		to_chat(user, SPAN_NOTICE("You [active ? "activate" : "deactivate"] \the [src]."))

/obj/item/device/radio_jammer/attackby(obj/item/W, mob/user)
	if(isScrewdriver(W) || isMultitool(W))
		var/inputted_number = tgui_input_number(user, "Input radio jammer range ([1]-[MAX_RADIO_JAMMER_RANGE]):", name, range, MAX_RADIO_JAMMER_RANGE, 1)
		if(!isnum(inputted_number))
			return
		if(!user.Adjacent(src))
			to_chat(user, SPAN_WARNING("You are too far away from \the [src]."))
			return
		range = between(1, round(inputted_number), MAX_RADIO_JAMMER_RANGE)
		to_chat(user, SPAN_NOTICE("You set \the [src]'s range to [range]."))
		return
	return ..()

/obj/item/device/radio_jammer/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("Its range is currently set to [range]. It is [active ? "active" : "inactive"].")

/proc/is_radio_jammed(atom/source, atom/target)
	if(!length(GLOB.radio_jammers))
		return FALSE
	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return FALSE
	var/turf/source_turf = source ? get_turf(source) : null
	for(var/obj/item/device/radio_jammer/jammer in GLOB.radio_jammers)
		if(QDELETED(jammer) || !jammer.active)
			continue
		var/turf/jammer_turf = get_turf(jammer)
		if(!jammer_turf || jammer_turf.z != target_turf.z)
			continue
		if(get_dist(jammer_turf, target_turf) <= jammer.range)
			return TRUE
		if(source_turf && source_turf.z == jammer_turf.z && get_dist(jammer_turf, source_turf) <= jammer.range)
			return TRUE
	return FALSE

#undef DEFAULT_RADIO_JAMMER_RANGE
#undef MAX_RADIO_JAMMER_RANGE
