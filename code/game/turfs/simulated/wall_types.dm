//Commonly used
/turf/simulated/wall/prepainted
	paint_color = COLOR_GUNMETAL

/turf/simulated/wall/prepainted/Initialize(mapload)
	. = ..(mapload, MATERIAL_STEEL)

/turf/simulated/wall/r_wall/prepainted
	paint_color = COLOR_GUNMETAL

/turf/simulated/wall/r_wall
	icon = 'icons/turf/walls/solid_wall_reinforced.dmi'
	explosion_block = 4

/turf/simulated/wall/r_wall/Initialize(mapload)
	. = ..(mapload, MATERIAL_PLASTEEL, MATERIAL_PLASTEEL) //3strong

/turf/simulated/wall/r_wall/hull
	name = "hull"
	color = COLOR_SOL

/turf/simulated/wall/r_wall/hull/vox
	initial_gas = list("nitrogen" = 101.38)
	color = COLOR_GREEN_GRAY

/turf/simulated/wall/prepainted
	paint_color = COLOR_WALL_GUNMETAL
/turf/simulated/wall/r_wall/prepainted
	paint_color = COLOR_WALL_GUNMETAL

/turf/simulated/wall/r_wall/hull/Initialize(mapload)
	. = ..(mapload, )
	paint_color = color
	color = null //color is just for mapping
	if(prob(40))
		var/spacefacing = FALSE
		for(var/direction in GLOB.cardinal)
			var/turf/T = get_step(src, direction)
			var/area/A = get_area(T)
			if(A && (A.area_flags & AREA_FLAG_EXTERNAL))
				spacefacing = TRUE
				break
		if(spacefacing)
			var/bleach_factor = rand(10,50)
			paint_color = adjust_brightness(paint_color, bleach_factor)
	update_icon()

/turf/simulated/wall/titanium
	explosion_block = 2

/turf/simulated/wall/titanium/Initialize(mapload)
	. = ..(mapload, MATERIAL_TITANIUM)

/turf/simulated/wall/r_titanium/Initialize(mapload)
	. = ..(mapload, MATERIAL_TITANIUM, MATERIAL_TITANIUM)

/turf/simulated/wall/ocp_wall
	explosion_block = 2

/turf/simulated/wall/ocp_wall/Initialize(mapload)
	. = ..(mapload, MATERIAL_OSMIUM_CARBIDE_PLASTEEL, MATERIAL_OSMIUM_CARBIDE_PLASTEEL)

//Material walls

/turf/simulated/wall/r_wall/rglass_wall/Initialize(mapload)
	. = ..(mapload, MATERIAL_GLASS, MATERIAL_STEEL)

/turf/simulated/wall/iron/Initialize(mapload)
	. = ..(mapload, MATERIAL_IRON)

/turf/simulated/wall/uranium/Initialize(mapload)
	. = ..(mapload, MATERIAL_URANIUM)

/turf/simulated/wall/diamond/Initialize(mapload)
	. = ..(mapload, MATERIAL_DIAMOND)

/turf/simulated/wall/gold/Initialize(mapload)
	. = ..(mapload, MATERIAL_GOLD)

/turf/simulated/wall/silver/Initialize(mapload)
	. = ..(mapload, MATERIAL_SILVER)

/turf/simulated/wall/phoron/Initialize(mapload)
	. = ..(mapload, MATERIAL_PHORON)

/turf/simulated/wall/sandstone/Initialize(mapload)
	. = ..(mapload, MATERIAL_SANDSTONE)

/turf/simulated/wall/rutile/Initialize(mapload)
	. = ..(mapload, MATERIAL_RUTILE)

/turf/simulated/wall/wood

/turf/simulated/wall/wood/Initialize(mapload)
	. = ..(mapload, MATERIAL_WOOD)

/turf/simulated/wall/mahogany

/turf/simulated/wall/mahogany/Initialize(mapload)
	. = ..(mapload, MATERIAL_MAHOGANY)

/turf/simulated/wall/maple

/turf/simulated/wall/maple/Initialize(mapload)
	. = ..(mapload, MATERIAL_MAPLE)

/turf/simulated/wall/ebony

/turf/simulated/wall/ebony/Initialize(mapload)
	. = ..(mapload, MATERIAL_EBONY)

/turf/simulated/wall/walnut

/turf/simulated/wall/walnut/Initialize(mapload)
	. = ..(mapload, MATERIAL_WALNUT)

/turf/simulated/wall/ironphoron/Initialize(mapload)
	. = ..(mapload, MATERIAL_IRON,MATERIAL_PHORON)

/turf/simulated/wall/golddiamond/Initialize(mapload)
	. = ..(mapload, MATERIAL_GOLD,MATERIAL_DIAMOND)

/turf/simulated/wall/silvergold/Initialize(mapload)
	. = ..(mapload, MATERIAL_SILVER,MATERIAL_GOLD)

/turf/simulated/wall/sandstonediamond/Initialize(mapload)
	. = ..(mapload, MATERIAL_SANDSTONE,MATERIAL_DIAMOND)

/turf/simulated/wall/crystal/Initialize(mapload)
	. = ..(mapload, MATERIAL_CRYSTAL)

/turf/simulated/wall/voxshuttle/Initialize(mapload)
	. = ..(mapload, MATERIAL_VOX)

/turf/simulated/wall/voxshuttle/attackby()
	return

/turf/simulated/wall/growth/Initialize(mapload)
	. = ..(mapload, MATERIAL_GROWTH)

/turf/simulated/wall/concrete/Initialize(mapload)
	. = ..(mapload, MATERIAL_CONCRETE)

//Alien metal walls
/turf/simulated/wall/alium
	floor_type = /turf/simulated/floor/fixed/alium

/turf/simulated/wall/alium/Initialize(mapload)
	. = ..(mapload, MATERIAL_ALIENALLOY)

//Cult wall
/turf/simulated/wall/cult

/turf/simulated/wall/cult/Initialize(mapload, reinforce = 0)
	. = ..(mapload, MATERIAL_CULT, reinforce ? MATERIAL_REINFORCED_CULT : null)

/turf/simulated/wall/cult/reinf/Initialize(mapload)
	. = ..(mapload, TRUE)

/turf/simulated/wall/cult/dismantle_wall()
	GLOB.cult.remove_cultiness(CULTINESS_PER_TURF)
	..()

