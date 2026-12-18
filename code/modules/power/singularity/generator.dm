/////SINGULARITY SPAWNER
/obj/machinery/the_singularitygen/
	name = "Gravitational Singularity Generator"
	desc = "An Odd Device which produces a Gravitational Singularity when set up."
	icon = 'icons/obj/singularity.dmi'
	icon_state = "TheSingGen"
	anchored = FALSE
	density = TRUE
	use_power = POWER_USE_OFF
	var/energy = 0

/obj/machinery/the_singularitygen/Process()
	var/turf/T = get_turf(src)
	if(src.energy >= 200)
		new /obj/singularity/(T, 50)
		if(src) qdel(src)

/obj/machinery/the_singularitygen/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/wrench))
		anchored = !anchored
		playsound(src.loc, 'sounds/items/Ratchet.ogg', 75, 1)
		if(anchored)
			user.visible_message("[user.name] secures [src.name] to the floor.", \
				"You secure the [src.name] to the floor.", \
				"You hear a ratchet")
		else
			user.visible_message("[user.name] unsecures [src.name] from the floor.", \
				"You unsecure the [src.name] from the floor.", \
				"You hear a ratchet")
		return
	return ..()

/obj/machinery/the_singularitygen/containment
	name = "containment singularity generator"
	desc = "An odd device which produces a gravitational singularity once fully enclosed by active containment fields."
	var/activating = FALSE

/obj/machinery/the_singularitygen/containment/Process()
	if(activating)
		return
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/containment_distance = singularity_containment_check(T)
	if(isnull(containment_distance))
		return
	activating = TRUE
	visible_message(SPAN_DANGER("[src] begins to ripple as a singularity forms..."))
	investigate_log("activated by containment fields at [T.x],[T.y],[T.z].", I_SINGULO)
	log_game("[name] activated by containment fields at [T.x],[T.y],[T.z].")
	addtimer(CALLBACK(src, PROC_REF(finish_activation), T), 7 SECONDS)

/obj/machinery/the_singularitygen/containment/proc/finish_activation(turf/T)
	if(QDELETED(src) || QDELETED(T))
		return
	new /obj/singularity(T, 50)
	qdel(src)