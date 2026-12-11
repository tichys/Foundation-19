/obj/structure/cable/multiz
	name = "multi z layer cable hub"
	desc = "A superconducting insulated hub for transferring heavy-duty power between Z levels."
	d1 = 0
	d2 = 0

/obj/structure/cable/multiz/Initialize()
	. = ..()
	d1 = 0
	d2 = 0
	on_update_icon()

/obj/structure/cable/multiz/on_update_icon()
	icon_state = "0-1"
	alpha = invisibility ? 127 : 255

/obj/structure/cable/multiz/get_connections(powernetless_only = 0)
	. = list()
	var/turf/T = get_turf(src)
	if(T)
		for(var/obj/structure/cable/C in T)
			if(C != src)
				. += C
		var/obj/structure/cable/multiz/above = locate() in GetAbove(T)
		if(above)
			. += above
		var/obj/structure/cable/multiz/below = locate() in GetBelow(T)
		if(below)
			. += below
	if(powernetless_only)
		for(var/obj/structure/cable/C in .)
			if(C.powernet)
				. -= C
	return
