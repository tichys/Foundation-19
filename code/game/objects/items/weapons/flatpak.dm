/obj/item/flatpak
	name = "flatpak"
	desc = "A compact package that unfolds into a complete machine when deployed on an open floor."
	icon = 'icons/obj/module.dmi'
	icon_state = "id_mod"
	item_state = "electronic"
	w_class = ITEM_SIZE_NORMAL
	obj_flags = OBJ_FLAG_CONDUCTIBLE
	var/machine_type = null
	var/deployment_time = 8 SECONDS

/obj/item/flatpak/Initialize()
	. = ..()
	if(ispath(machine_type, /obj/machinery))
		var/obj/machinery/M = machine_type
		name = "[initial(M.name)] flatpak"
		desc = "A compact package that unfolds into \a [initial(M.name)] when deployed on an open floor."

/obj/item/flatpak/examine(mob/user)
	. = ..()
	if(ispath(machine_type, /obj/machinery))
		var/obj/machinery/M = machine_type
		to_chat(user, SPAN_NOTICE("Deploys \a <b>[initial(M.name)]</b> on an open floor."))

/obj/item/flatpak/afterattack(turf/T, mob/user, proximity)
	if(!proximity || !machine_type)
		return
	if(!istype(T) || T.density)
		to_chat(user, SPAN_WARNING("\The [src] must be deployed on an open floor."))
		return
	user.visible_message(SPAN_NOTICE("[user] begins deploying \the [src]..."), SPAN_NOTICE("You begin deploying \the [src]..."))
	if(!do_after(user, deployment_time, src))
		return
	if(!user || QDELETED(src) || !istype(T) || T.density)
		return
	var/obj/machinery/M = new machine_type(T)
	T.visible_message(SPAN_NOTICE("[user] deploys \a [M.name] from \the [src]."))
	playsound(T, 'sounds/items/rped.ogg', 50, TRUE)
	qdel(src)

/obj/item/flatpak/floodlight
	machine_type = /obj/machinery/floodlight

/obj/item/flatpak/heater
	machine_type = /obj/machinery/space_heater

/obj/item/flatpak/generator
	machine_type = /obj/machinery/power/port_gen/pacman
