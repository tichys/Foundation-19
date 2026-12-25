/obj/machinery/hologram_ai
	name = "hologram projector platform"
	desc = "A floor-mounted platform that lets an artificial intelligence project a stationary holographic avatar."
	icon = 'icons/obj/stationobjs.dmi'
	icon_state = "holopad-B0"
	anchored = TRUE
	density = FALSE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = TRUE
	var/obj/effect/overlay/projection = null
	var/mob/living/silicon/ai/owner = null

/obj/machinery/hologram_ai/Destroy()
	clear_projection()
	return ..()

/obj/machinery/hologram_ai/Process()
	if(projection && (!owner || QDELETED(owner) || !owner.client || owner.stat == DEAD))
		clear_projection()

/obj/machinery/hologram_ai/examine(mob/user, distance)
	. = ..()
	if(distance > 2)
		return
	if(projection)
		. += SPAN_NOTICE("It is projecting a holographic avatar[owner ? " of [owner.name]" : ""].")
	else
		. += SPAN_NOTICE("It is idle.")

/obj/machinery/hologram_ai/interface_interact(mob/user)
	to_chat(user, SPAN_WARNING("Only an artificial intelligence can operate \the [src]."))
	return TRUE

/obj/machinery/hologram_ai/attack_ai(mob/living/silicon/ai/user)
	if(!istype(user))
		return
	if(projection)
		if(owner && owner != user)
			to_chat(user, SPAN_WARNING("Another artificial intelligence is already using \the [src]."))
			return
		clear_projection()
		return
	project_hologram(user)

/obj/machinery/hologram_ai/proc/project_hologram(mob/living/silicon/ai/user)
	if(!user || !istype(user, /mob/living/silicon/ai))
		return
	if(!user.holo_icon)
		to_chat(user, SPAN_WARNING("You have no hologram icon available."))
		return
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/obj/effect/overlay/H = new(T)
	H.SetName("[user.name] (Hologram)")
	H.add_overlay(user.holo_icon)
	if(user.holo_icon_malf)
		H.add_overlay(icon('icons/effects/effects.dmi', "malf-scanline"))
	H.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	H.layer = ABOVE_HUMAN_LAYER
	H.anchored = TRUE
	H.set_light(1, 0.1, 2)
	projection = H
	owner = user
	icon_state = "holopad-B1"
	set_light(1, 0.1, 2)
	visible_message(SPAN_NOTICE("A holographic image of [user] flickers to life above \the [src]!"))
	playsound(src, 'sounds/machines/chime.ogg', 40, 1)
	START_PROCESSING(SSobj, src)

/obj/machinery/hologram_ai/proc/clear_projection()
	if(projection && !QDELETED(projection))
		qdel(projection)
	projection = null
	owner = null
	icon_state = "holopad-B0"
	set_light(0)
	STOP_PROCESSING(SSobj, src)
