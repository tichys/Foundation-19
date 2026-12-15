GLOBAL_LIST_EMPTY(allocated_pocket_regions)

/area/pocketdimension
	name = "Pocket Dimension"
	requires_power = FALSE
	has_gravity = TRUE
	dynamic_lighting = TRUE

/proc/get_or_create_pocket_dimension(area_type = /area/pocketdimension, region_width = 17, region_height = 17)
	if(pick_area_turf(area_type, list(GLOBAL_PROC_REF(not_turf_contains_dense_objects))))
		return TRUE
	var/datum/allocated_region/region = GLOB.region_allocator.allocate(region_width, region_height, "generated pocket dimension")
	if(!region)
		return FALSE
	if(!region.generate_rooms(/turf/simulated/floor, /turf/simulated/wall, area_type, 5))
		qdel(region)
		return FALSE
	LAZYADD(GLOB.allocated_pocket_regions, region)
	return TRUE

/client/proc/spawn_pocket_dimension()
	set name = "Spawn Pocket Dimension"
	set category = "Admin"
	set desc = "Allocate and generate a procedural pocket dimension, then move to it."

	if(!check_rights(R_ADMIN))
		return
	var/mob/M = usr
	if(!M)
		return
	var/datum/allocated_region/region = GLOB.region_allocator.allocate(31, 31, "admin pocket")
	if(!region)
		to_chat(usr, SPAN_WARNING("Failed to allocate a pocket region."))
		return
	if(!region.generate_rooms())
		qdel(region)
		to_chat(usr, SPAN_WARNING("Failed to generate pocket rooms."))
		return
	LAZYADD(GLOB.region_allocator.custom_admin_regions, region)
	var/turf/center = region.get_center()
	if(center)
		M.forceMove(center)
	to_chat(usr, SPAN_NOTICE("Pocket dimension generated[center ? " at [center.x], [center.y], [center.z]" : ""]."))

/datum/allocated_region/proc/generate_rooms(floor_type = /turf/simulated/floor, wall_type = /turf/simulated/wall, area/pocket_area = /area/pocketdimension, min_room = 5)
	if(width < min_room || height < min_room)
		return FALSE
	var/datum/bsp_tree/tree = new(1, 1, width, height, min_room, min_room)
	if(!tree.root)
		return FALSE
	var/list/datum/bsp_node/leaves = tree.get_leaves(tree.root)
	if(!length(leaves))
		return FALSE
	for(var/datum/bsp_node/leaf in leaves)
		fill_bsp_room(leaf, floor_type, wall_type)
	for(var/i in 1 to length(leaves))
		var/datum/bsp_node/a = leaves[i]
		for(var/j in (i + 1) to length(leaves))
			var/datum/bsp_node/b = leaves[j]
			if(tree.are_nodes_adjacent(a, b))
				carve_bsp_door(a, b, floor_type)
	if(pocket_area)
		if(ispath(pocket_area))
			pocket_area = new pocket_area(null)
		if(pocket_area)
			for(var/turf/T in region_turfs())
				ChangeArea(T, pocket_area)
	for(var/lx in 3 to width step 6)
		for(var/ly in 3 to height step 6)
			var/turf/lit_turf = turf_at(lx, ly)
			if(lit_turf)
				lit_turf.set_light(1, 3, 9)
	return TRUE

/datum/allocated_region/proc/fill_bsp_room(datum/bsp_node/leaf, floor_type, wall_type)
	for(var/lx in leaf.x to (leaf.x + leaf.width - 1))
		for(var/ly in leaf.y to (leaf.y + leaf.height - 1))
			var/turf/T = turf_at(lx, ly)
			if(!T)
				continue
			var/inside = lx > leaf.x && lx < (leaf.x + leaf.width - 1) && ly > leaf.y && ly < (leaf.y + leaf.height - 1)
			T.ChangeTurf(inside ? floor_type : wall_type, FALSE)
			if(inside && istype(T, /turf/simulated))
				T.make_air()

/datum/allocated_region/proc/carve_bsp_door(datum/bsp_node/a, datum/bsp_node/b, floor_type)
	if(a.x + a.width == b.x)
		carve_bsp_door_turfs(a.x + a.width - 1, b.x, max(a.y, b.y), min(a.y + a.height, b.y + b.height) - 1, TRUE, floor_type)
	else if(b.x + b.width == a.x)
		carve_bsp_door_turfs(b.x + b.width - 1, a.x, max(a.y, b.y), min(a.y + a.height, b.y + b.height) - 1, TRUE, floor_type)
	else if(a.y + a.height == b.y)
		carve_bsp_door_turfs(a.y + a.height - 1, b.y, max(a.x, b.x), min(a.x + a.width, b.x + b.width) - 1, FALSE, floor_type)
	else if(b.y + b.height == a.y)
		carve_bsp_door_turfs(b.y + b.height - 1, a.y, max(a.x, b.x), min(a.x + a.width, b.x + b.width) - 1, FALSE, floor_type)

/datum/allocated_region/proc/carve_bsp_door_turfs(edge_a, edge_b, range_start, range_end, horizontal, floor_type)
	if(range_end < range_start)
		return
	var/mid = round((range_start + range_end) / 2)
	if(horizontal)
		var/turf/T1 = turf_at(edge_a, mid)
		var/turf/T2 = turf_at(edge_b, mid)
		if(T1)
			T1.ChangeTurf(floor_type, FALSE)
			if(istype(T1, /turf/simulated))
				T1.make_air()
		if(T2)
			T2.ChangeTurf(floor_type, FALSE)
			if(istype(T2, /turf/simulated))
				T2.make_air()
	else
		var/turf/T1 = turf_at(mid, edge_a)
		var/turf/T2 = turf_at(mid, edge_b)
		if(T1)
			T1.ChangeTurf(floor_type, FALSE)
			if(istype(T1, /turf/simulated))
				T1.make_air()
		if(T2)
			T2.ChangeTurf(floor_type, FALSE)
			if(istype(T2, /turf/simulated))
				T2.make_air()
