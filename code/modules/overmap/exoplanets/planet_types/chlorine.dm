/obj/effect/overmap/visitable/sector/exoplanet/chlorine
	name = "chlorine exoplanet"
	desc = "An exoplanet with a chlorine based ecosystem. Large quantities of liquid chlorine are present."
	scan_summary = "Warm, wet exoplanet characterized by an atmosphere containing high amounts of liquid chlorine. Complex life has developed, presumably utilizing chorine as a biological solvent instead of water; several distinct species of flora and fauna are present."
	scan_assessment = "Hostile atmosphere necessitates use of internals and possibly pressure suits."
	color = "#c9df9f"
	planetary_area = /area/exoplanet/chlorine
	rock_colors = list(COLOR_GRAY80, COLOR_PALE_GREEN_GRAY, COLOR_PALE_BTL_GREEN)
	plant_colors = list("#eba487", "#ceeb87", "#eb879c", "#ebd687", "#f6d6c9", "#f2b3e0")
	map_generators = list(/datum/random_map/noise/exoplanet/chlorine, /datum/random_map/noise/ore/poor)
	ruin_tags_blacklist = RUIN_HABITAT|RUIN_WATER
	surface_color = "#a3b879"
	water_color = COLOR_BOTTLE_GREEN
	habitability_distribution = HABITABILITY_BAD
	has_trees = FALSE
	flora_diversity = 5
	fauna_types = list(/mob/living/simple_animal/thinbug, /mob/living/simple_animal/hostile/retaliate/beast/samak/alt, /mob/living/simple_animal/yithian, /mob/living/simple_animal/tindalos, /mob/living/simple_animal/hostile/retaliate/jelly, /mob/living/simple_animal/basic/xeno_grazer, /mob/living/simple_animal/basic/xeno_stalker)
	megafauna_types = list(/mob/living/simple_animal/hostile/retaliate/jelly/mega)

/obj/effect/overmap/visitable/sector/exoplanet/chlorine/get_atmosphere_color()
	return "#e5f2bd"

/obj/effect/overmap/visitable/sector/exoplanet/chlorine/generate_map()
	if(prob(50))
		lightlevel = rand(7,10)/10 //It could be night.
	else
		lightlevel = 0.1
	..()

/obj/effect/overmap/visitable/sector/exoplanet/chlorine/generate_atmosphere()
	..()
	if(atmosphere)
		atmosphere.adjust_gas(GAS_CHLORINE, MOLES_O2STANDARD)
		atmosphere.temperature = T100C - rand(0, 100)
		atmosphere.update_values()

/datum/random_map/noise/exoplanet/chlorine
	descriptor = "chlorine exoplanet"
	smoothing_iterations = 3
	land_type = /turf/simulated/floor/exoplanet/chlorine_sand
	water_type = /turf/simulated/floor/exoplanet/water/shallow/chlorine_liquid
	water_level_min = 2
	water_level_max = 3
	fauna_prob = 2
	flora_prob = 5
	large_flora_prob = 0

/area/exoplanet/chlorine
	ambience = list('sounds/effects/wind/desert0.ogg','sounds/effects/wind/desert1.ogg','sounds/effects/wind/desert2.ogg','sounds/effects/wind/desert3.ogg','sounds/effects/wind/desert4.ogg','sounds/effects/wind/desert5.ogg')
	base_turf = /turf/simulated/floor/exoplanet/chlorine_sand

/turf/simulated/floor/exoplanet/water/shallow/chlorine_liquid
	name = "chlorine marsh"
	icon = 'icons/turf/chlorine.dmi'
	icon_state = "chlorine_liquid"
	desc = "A pool of noxious liquid chlorine. It's full of silt and plant matter."
	dirt_color = "#d2e0b7"
	reagent_type = /datum/reagent/toxin/chlorine

/turf/simulated/floor/exoplanet/chlorine_sand
	name = "chlorinated sand"
	icon = 'icons/turf/chlorine.dmi'
	icon_state = "chlorine_sand1"
	desc = "Sand that has been heavily contaminated by chlorine."
	dirt_color = "#d2e0b7"
	footstep_type = /decl/footsteps/sand

/turf/simulated/floor/exoplanet/chlorine_sand/New()
	icon_state = "chlorine_sand[rand(0,11)]"
	..()
