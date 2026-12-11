/obj/machinery/the_singularitygen/tesla
	name = "tesla ball generator"
	desc = "A machine that, when struck by a particle accelerator, unleashes a rampaging energy ball."
	icon = 'icons/obj/tesla_engine/tesla_generator.dmi'
	icon_state = "TheSingGen"

/obj/machinery/the_singularitygen/tesla/Process()
	var/turf/T = get_turf(src)
	if(energy >= 200)
		new /obj/machinery/power/tesla_ball(T)
		qdel(src)
