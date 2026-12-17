/turf/simulated/wall/proc/get_wall_smooth_icon()
	if(reinf_material)
		if(material)
			switch(material.icon_base)
				if("wood")
					return 'icons/turf/walls/wood_wall.dmi'
				if("stone")
					return 'icons/turf/walls/stone_wall.dmi'
				if("cult")
					return 'icons/turf/walls/cult_wall.dmi'
		return 'icons/turf/walls/solid_wall_reinforced.dmi'
	if(material)
		switch(material.icon_base)
			if("wood")
				return 'icons/turf/walls/wood_wall.dmi'
			if("stone")
				return 'icons/turf/walls/stone_wall.dmi'
			if("cult")
				return 'icons/turf/walls/cult_wall.dmi'
	return 'icons/turf/walls/bimmer_walls.dmi'

/turf/simulated/wall/proc/update_material()
	if(reinf_material)
		construction_stage = 6
	else
		construction_stage = null
	if(!material)
		material = SSmaterials.get_material_by_name(DEFAULT_WALL_MATERIAL)
	if(material)
		explosion_resistance = material.explosion_resistance
	if(reinf_material && reinf_material.explosion_resistance > explosion_resistance)
		explosion_resistance = reinf_material.explosion_resistance

	if(reinf_material)
		SetName("reinforced [material.display_name] [material.wall_name]")
		desc = "It seems to be a section of hull reinforced with [reinf_material.display_name] and plated with [material.display_name]."
	else
		SetName("[material.display_name] [material.wall_name]")
		desc = "It seems to be a section of hull plated with [material.display_name]."

	set_opacity(material.opacity >= 0.5)

	SSradiation.resistance_cache.Remove(src)
	update_icon()
	calculate_damage_data()


/turf/simulated/wall/proc/set_material(material/newmaterial, material/newrmaterial)
	material = newmaterial
	reinf_material = newrmaterial
	update_material()

/turf/simulated/wall/on_update_icon()

	..()

	if(!material)
		return

	if(!damage_overlays[1])
		generate_overlays()

	icon = get_wall_smooth_icon()
	smoothing_base_icon_state = "wall"
	var/wall_color = paint_color || material.icon_colour || COLOR_STEEL
	color = wall_color

	cut_overlays()

	if(reinf_material && construction_stage != null && construction_stage < 6)
		var/image/construct = image('icons/turf/wall_masks.dmi', "reinf_construct-[construction_stage]")
		construct.appearance_flags = RESET_COLOR
		construct.color = paint_color || reinf_material.icon_colour
		add_overlay(construct)

	if(get_damage_value() != 0)
		var/dmg_index = round((get_damage_percentage() / 100) * damage_overlays.len) + 1
		if(dmg_index > damage_overlays.len)
			dmg_index = damage_overlays.len
		if(dmg_index > 0)
			add_overlay(damage_overlays[dmg_index])


/turf/simulated/wall/proc/generate_overlays()
	var/alpha_inc = 256 / damage_overlays.len

	for(var/i = 1; i <= damage_overlays.len; i++)
		var/image/img = image(icon = 'icons/turf/walls.dmi', icon_state = "overlay_damage")
		img.blend_mode = BLEND_MULTIPLY
		img.alpha = (i * alpha_inc) - 1
		img.appearance_flags = RESET_COLOR
		damage_overlays[i] = img
