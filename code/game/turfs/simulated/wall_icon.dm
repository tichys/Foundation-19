/turf/simulated/wall
	/// Signature of everything that affects our overlays. Lets on_update_icon()
	/// skip the expensive cut/rebuild when a neighbour's smoothing touches us
	/// without actually changing our appearance.
	var/tmp/wall_icon_signature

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
	update_connections(1)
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

	if(!damage_overlays[1]) //list hasn't been populated; note that it is always of fixed length, so we must check for membership.
		generate_overlays()

	var/base_color = paint_color ? paint_color : material.icon_colour
	var/reinf_color = reinf_material ? (paint_color ? paint_color : reinf_material.icon_colour) : null
	var/dmg_index = 0
	if(get_damage_value() != 0)
		dmg_index = round((get_damage_percentage() / 100) * damage_overlays.len) + 1
		if(dmg_index > damage_overlays.len)
			dmg_index = damage_overlays.len

	// Everything below only changes when one of these inputs changes. If they
	// are identical to last time, the overlays are already correct -- bail out
	// instead of cut_overlays() + adding a dozen images again.
	var/wc = wall_connections ? wall_connections.Join() : ""
	var/oc = other_connections ? other_connections.Join() : ""
	var/signature = "[material?.type]|[material?.icon_base]|[base_color]|[reinf_material?.type]|[reinf_material?.icon_reinf]|[reinf_color]|[construction_stage]|[stripe_color]|[density]|[dmg_index]|[wc]|[oc]"
	if(signature == wall_icon_signature)
		return
	wall_icon_signature = signature

	cut_overlays()

	var/image/I
	if(!density)
		I = image('icons/turf/wall_masks.dmi', "[material.icon_base]fwall_open")
		I.color = base_color
		add_overlay(I)
		return

	var/conn_iter = 0
	for(var/connection in wall_connections)
		conn_iter++
		I = image('icons/turf/wall_masks.dmi', "[material.icon_base][connection]", dir = 1<<(conn_iter-1))
		I.color = base_color
		add_overlay(I)
		if(other_connections[conn_iter] != "0")
			I = image('icons/turf/wall_masks.dmi', "[material.icon_base]_other[connection]", dir = 1<<(conn_iter-1))
			I.color = base_color
			add_overlay(I)

	if(reinf_material)
		if(construction_stage != null && construction_stage < 6)
			I = image('icons/turf/wall_masks.dmi', "reinf_construct-[construction_stage]")
			I.color = reinf_color
			add_overlay(I)
		else
			if("[reinf_material.icon_reinf]0" in icon_states('icons/turf/wall_masks.dmi'))
				// Directional icon
				for(var/i = 1 to 4)
					I = image('icons/turf/wall_masks.dmi', "[reinf_material.icon_reinf][wall_connections[i]]", dir = 1<<(i-1))
					I.color = reinf_color
					add_overlay(I)
			else
				I = image('icons/turf/wall_masks.dmi', reinf_material.icon_reinf)
				I.color = reinf_color
				add_overlay(I)
	var/image/texture = material.get_wall_texture()
	if(texture)
		add_overlay(texture)
	if(stripe_color)
		for(var/i = 1 to 4)
			if(other_connections[i] != "0")
				I = image('icons/turf/wall_masks.dmi', "stripe_other[wall_connections[i]]", dir = 1<<(i-1))
			else
				I = image('icons/turf/wall_masks.dmi', "stripe[wall_connections[i]]", dir = 1<<(i-1))
			I.color = stripe_color
			add_overlay(I)

	if(dmg_index)
		add_overlay(damage_overlays[dmg_index])
	return

/turf/simulated/wall/proc/generate_overlays()
	var/alpha_inc = 256 / damage_overlays.len

	for(var/i = 1; i <= damage_overlays.len; i++)
		var/image/img = image(icon = 'icons/turf/walls.dmi', icon_state = "overlay_damage")
		img.blend_mode = BLEND_MULTIPLY
		img.alpha = (i * alpha_inc) - 1
		damage_overlays[i] = img


/turf/simulated/wall/proc/update_connections(propagate = 0)
	if(!material)
		return
	var/list/wall_dirs = list()
	var/list/other_dirs = list()

	for(var/turf/T as anything in RANGE_TURFS(src, 1))
		if(istype(T, /turf/simulated/wall))
			var/turf/simulated/wall/W = T
			switch(can_join_with(W))
				if(0)
					continue
				if(1)
					wall_dirs += get_dir(src, W)
				if(2)
					wall_dirs += get_dir(src, W)
					other_dirs += get_dir(src, W)
			if(propagate)
				W.update_connections()
				W.update_icon()

		var/success = 0
		for(var/obj/O in T)
			for(var/b_type in blend_objects)
				if(istype(O, b_type))
					success = TRUE
					break
			for(var/nb_type in noblend_objects)
				if(istype(O, nb_type))
					success = FALSE
					break

		if(success)
			wall_dirs += get_dir(src, T)
			if(get_dir(src, T) in GLOB.cardinal)
				other_dirs += get_dir(src, T)

	wall_connections = dirs_to_corner_states(wall_dirs)
	other_connections = dirs_to_corner_states(other_dirs)

/turf/simulated/wall/proc/can_join_with(turf/simulated/wall/W)
	if(material && W.material && material.icon_base == W.material.icon_base)
		if((reinf_material && W.reinf_material) || (!reinf_material && !W.reinf_material))
			return 1
		return 2
	for(var/wb_type in blend_turfs)
		if(istype(W, wb_type))
			return 2
	return 0
