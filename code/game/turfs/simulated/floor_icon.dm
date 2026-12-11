var/list/flooring_cache = list()

/turf/simulated/floor
	/// Signature of the overlay set + base appearance; lets on_update_icon skip the
	/// cut/add rebuild (and neighbour cascades) when nothing visible changed.
	var/tmp/floor_icon_signature

/turf/simulated/floor/on_update_icon(update_neighbors)

	update_flood_overlay()

	if(lava)
		if(permit_ao)
			queue_ao(FALSE)
		return

	var/has_smooth = 0 //This is just the has_border bitfield inverted for easier logic
	var/list/pending = list() // overlays to (re)apply only if the appearance changed
	var/list/sig = list()

	if(flooring)
		// Set initial icon and strings.
		SetName(flooring.name)
		desc = flooring.desc
		icon = flooring.icon
		color = flooring.color

		if(flooring_override)
			icon_state = flooring_override
		else
			icon_state = flooring.icon_base
			if(flooring.has_base_range)
				icon_state = "[icon_state][rand(0,flooring.has_base_range)]"
				flooring_override = icon_state

		// Work out edges, corners and inner corners, collecting what we WOULD add.
		var/has_border = 0
		//Check the cardinal turfs
		for(var/step_dir in GLOB.cardinal)
			var/turf/simulated/floor/T = get_step(src, step_dir)
			var/is_linked = flooring.symmetric_test_link(src, T)

			//Alright we've figured out whether or not we smooth with this turf
			if (!is_linked)
				has_border |= step_dir

				//Now, if we don't, then lets add a border
				pending += get_flooring_overlay("[flooring.icon]_[flooring.icon_base]-edge-[step_dir]", "[flooring.icon_base]_edges", step_dir, (flooring.flags & TURF_HAS_EDGES))

		has_smooth = ~(has_border & (NORTH | SOUTH | EAST | WEST))
		sig += "b[has_border]"

		//We can only have inner corners if we're smoothed with something
		if (has_smooth && flooring.flags & TURF_HAS_INNER_CORNERS)
			for(var/direction in GLOB.cornerdirs)
				if((has_smooth & direction) == direction)
					if(!flooring.symmetric_test_link(src, get_step(src, direction)))
						pending += get_flooring_overlay("[flooring.icon]_[flooring.icon_base]-corner-[direction]", "[flooring.icon_base]_corners", direction)
						sig += "ic[direction]"

		//Next up, outer corners
		if (has_border && flooring.flags & TURF_HAS_CORNERS)
			for(var/direction in GLOB.cornerdirs)
				if((has_border & direction) == direction)
					if(!flooring.symmetric_test_link(src, get_step(src, direction)))
						pending += get_flooring_overlay("[flooring.icon]_[flooring.icon_base]-edge-[direction]", "[flooring.icon_base]_edges", direction,(flooring.flags & TURF_HAS_EDGES))
						sig += "oc[direction]"

		if(flooring.can_paint && length(decals))
			pending += decals
			sig += "de[decals.Join()]"

		/*
		//Now lets handle those fancy floors which have many centre icons
		if(flooring.has_base_range)
			if (!has_border || (flooring.flags & TURF_HAS_RANDOM_BORDER))
				//Some floors can have random tiles on the borders, some don't. It all depends on the sprite
				icon_state = "[flooring.icon_base][rand(0,flooring.has_base_range)]"
				flooring_override = icon_state
			else
				icon_state = flooring.icon_base+"0"
		*/

	if(is_plating() && !(isnull(broken) && isnull(burnt))) //temp, todo
		icon = 'icons/turf/flooring/plating.dmi'
		icon_state = "dmg[rand(1,4)]"
		sig += "plating"
	else if(flooring)
		if(!isnull(broken) && (flooring.flags & TURF_CAN_BREAK))
			pending += get_damage_overlay("broken[broken]", BLEND_MULTIPLY)
			sig += "br[broken]"
		if(!isnull(burnt) && (flooring.flags & TURF_CAN_BURN))
			pending += get_damage_overlay("burned[burnt]")
			sig += "bu[burnt]"

	// Only rebuild the overlay stack when something visible actually changed.
	var/signature = "[flooring?.type]|[icon]|[icon_state]|[color]|[sig.Join()]"
	if(signature != floor_icon_signature)
		floor_icon_signature = signature
		cut_overlays()
		for(var/thing in pending)
			add_overlay(thing)

	queue_ao(FALSE)
	if(update_neighbors)
		for(var/turf/simulated/floor/F in orange(src, 1))
			F.queue_ao(FALSE)
			F.update_icon()

/turf/simulated/floor/proc/get_flooring_overlay(cache_key, icon_base, icon_dir = 0, external = FALSE)
	if(!flooring_cache[cache_key])
		var/image/I = image(icon = flooring.icon, icon_state = icon_base, dir = icon_dir)
		I.turf_decal_layerise()

		//External overlays will be offset out of this tile
		if (external)
			if (icon_dir & NORTH)
				I.pixel_y = world.icon_size
			else if (icon_dir & SOUTH)
				I.pixel_y = -world.icon_size

			if (icon_dir & WEST)
				I.pixel_x = -world.icon_size
			else if (icon_dir & EAST)
				I.pixel_x = world.icon_size
		I.layer = flooring.decal_layer

		flooring_cache[cache_key] = I
	return flooring_cache[cache_key]

/turf/simulated/floor/proc/get_damage_overlay(cache_key, blend)
	if(!flooring_cache[cache_key])
		var/image/I = image(icon = 'icons/turf/flooring/damage.dmi', icon_state = cache_key)
		if(blend)
			I.blend_mode = blend
		I.turf_decal_layerise()
		flooring_cache[cache_key] = I
	return flooring_cache[cache_key]

/decl/flooring/proc/test_link(turf/origin, turf/T)
	var/is_linked = FALSE
	//is_wall is true for wall turfs and for floors containing a low wall
	if(T.is_wall())
		if(wall_smooth == SMOOTH_ALL)
			is_linked = TRUE

	//If is_hole is true, then it's space or openspace
	else if(T.is_open())
		if(space_smooth == SMOOTH_ALL)
			is_linked = TRUE


	//If we get here then its a normal floor
	else if (T.is_floor())
		var/turf/simulated/floor/t = T // im conceding but this can be unsimulated aswell

		//Check for window frames.
		if(wall_smooth == SMOOTH_ALL)
			for(var/obj/structure/wall_frame/WF in T.contents)
				is_linked = TRUE
				break

		//If the floor is the same as us,then we're linked,
		if (istype(src, t.flooring))
			is_linked = TRUE
		else if (floor_smooth == SMOOTH_ALL)
			is_linked = TRUE

		else if (floor_smooth != SMOOTH_NONE)

			//If we get here it must be using a whitelist or blacklist
			if (floor_smooth == SMOOTH_WHITELIST)
				for (var/v in flooring_whitelist)
					if (istype(t.flooring, v))
						//Found a match on the list
						is_linked = TRUE
						break
			else if(floor_smooth == SMOOTH_BLACKLIST)
				is_linked = TRUE //Default to true for the blacklist, then make it false if a match comes up
				for (var/v in flooring_whitelist)
					if (istype(t.flooring, v))
						//Found a match on the list
						is_linked = FALSE
						break
	return is_linked

/decl/flooring/proc/symmetric_test_link(turf/A, turf/B)
	return test_link(A, B) && test_link(B,A)
