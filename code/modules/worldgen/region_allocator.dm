#define NODE_STATE_FREE 0
#define NODE_STATE_USED 1
#define NODE_STATE_SPLIT 2

#define MINIMUM_NODE_SIZE 9

GLOBAL_DATUM_INIT(region_allocator, /datum/region_allocator, new)

/datum/region_node
	var/size
	var/x
	var/y
	var/z
	var/state = NODE_STATE_FREE
	var/list/datum/region_node/children
	var/datum/region_node/parent = null
	var/n_free_children = 0

/datum/region_node/New(x, y, z, size, parent = null)
	..()
	src.x = x
	src.y = y
	src.z = z
	src.size = size
	src.parent = parent
	if(src.parent)
		LAZYADD(src.parent.children, src)
		ASSERT(src.parent.state != NODE_STATE_USED)
		src.parent.set_state(NODE_STATE_SPLIT)
		src.parent.n_free_children++
	LAZYADD(GLOB.region_allocator.free_nodes["[size]"], src)

/datum/region_node/proc/set_state(new_state)
	if(src.state == NODE_STATE_FREE && new_state != NODE_STATE_FREE)
		GLOB.region_allocator.free_nodes["[size]"] -= src
		if(src.parent)
			src.parent.n_free_children--
	else if(src.state != NODE_STATE_FREE && new_state == NODE_STATE_FREE)
		GLOB.region_allocator.free_nodes["[size]"] += src
		if(src.parent)
			src.parent.n_free_children++
	src.state = new_state

/datum/region_node/Destroy()
	if(src.state == NODE_STATE_FREE)
		GLOB.region_allocator.free_nodes["[size]"] -= src
		if(src.parent)
			src.parent.n_free_children--
	return ..()

/datum/region_node/proc/split()
	if(src.state != NODE_STATE_FREE)
		return FALSE
	var/child_size = round(src.size / 2)
	if(child_size < MINIMUM_NODE_SIZE)
		return FALSE
	new /datum/region_node(src.x + child_size, src.y + child_size, src.z, child_size, src)
	new /datum/region_node(src.x + child_size, src.y, src.z, child_size, src)
	new /datum/region_node(src.x, src.y + child_size, src.z, child_size, src)
	new /datum/region_node(src.x, src.y, src.z, child_size, src)
	return TRUE

/datum/region_node/proc/free_up_from_used()
	ASSERT(src.state == NODE_STATE_USED)
	set_state(NODE_STATE_FREE)
	if(length(GLOB.region_allocator.free_nodes["[size]"]) > 4)
		if(src.parent)
			src.parent.attempt_join()

/datum/region_node/proc/attempt_join()
	ASSERT(length(children) == 4 && src.state == NODE_STATE_SPLIT)
	if(n_free_children != 4)
		return FALSE
	for(var/datum/region_node/child in children)
		qdel(child)
	src.children = null
	src.set_state(NODE_STATE_FREE)
	return TRUE

/datum/allocated_region
	var/turf/bottom_left
	var/width
	var/height
	var/datum/region_node/node
	var/name

/datum/allocated_region/New(turf/bottom_left, width, height, datum/region_node/node, name)
	..()
	src.bottom_left = bottom_left
	src.width = width
	src.height = height
	ASSERT(node.state == NODE_STATE_FREE)
	node.set_state(NODE_STATE_USED)
	src.node = node
	src.name = name
	GLOB.region_allocator.allocated_regions += weakref(src)

/datum/allocated_region/proc/free()
	ASSERT(node.state == NODE_STATE_USED)
	node.free_up_from_used()
	src.node = null
	GLOB.region_allocator.allocated_regions -= src.weakref

/datum/allocated_region/proc/clean_up(turf/main_turf = /turf/space, turf/edge_turf = /turf/simulated/wall, area/main_area = /area/space)
	if(ispath(main_area))
		main_area = new main_area(null)
	for(var/turf/T in region_turfs())
		var/target_type = turf_on_border(T) ? edge_turf : main_turf
		T = T.ChangeTurf(target_type, FALSE)
		if(T && main_area)
			ChangeArea(T, main_area)
		for(var/atom/movable/AM in T)
			qdel(AM)

/datum/allocated_region/proc/move_movables_to(atom/destination)
	for(var/turf/T in region_turfs())
		for(var/atom/movable/AM in T)
			if(!AM.anchored)
				AM.forceMove(destination)

/datum/allocated_region/proc/region_turfs()
	RETURN_TYPE(/list)
	return block(locate(bottom_left.x, bottom_left.y, bottom_left.z), locate(bottom_left.x + width - 1, bottom_left.y + height - 1, bottom_left.z))

/datum/allocated_region/proc/get_center()
	RETURN_TYPE(/turf)
	. = locate(src.bottom_left.x + round(src.width / 2), src.bottom_left.y + round(src.height / 2), src.bottom_left.z)

/datum/allocated_region/proc/get_random_turf()
	RETURN_TYPE(/turf)
	. = locate(src.bottom_left.x + rand(0, src.width - 1), src.bottom_left.y + rand(0, src.height - 1), src.bottom_left.z)

/datum/allocated_region/proc/turf_at(x, y)
	RETURN_TYPE(/turf)
	if(x > width || y > height || x < 1 || y < 1)
		return null
	return locate(bottom_left.x + x - 1, bottom_left.y + y - 1, bottom_left.z)

/datum/allocated_region/proc/turf_in_region(turf/T)
	return T.z == bottom_left.z && T.x >= bottom_left.x && T.x < bottom_left.x + width && T.y >= bottom_left.y && T.y < bottom_left.y + height

/datum/allocated_region/proc/relative_turf_coords(turf/T)
	if(turf_in_region(T))
		. = list(T.x - bottom_left.x, T.y - bottom_left.y)

/datum/allocated_region/proc/turf_on_border(turf/T)
	if(T.z != bottom_left.z)
		return FALSE
	return T.x == bottom_left.x || T.x == bottom_left.x + width - 1 || T.y == bottom_left.y || T.y == bottom_left.y + height - 1

/datum/allocated_region/Destroy()
	if(src.node)
		free()
	return ..()

/datum/region_allocator
	var/list/list/free_nodes = list()
	var/list/allocated_regions = list()
	var/list/datum/allocated_region/custom_admin_regions

/datum/region_allocator/proc/add_z_level()
	RETURN_TYPE(/datum/region_node)
	INCREMENT_WORLD_Z_SIZE
	var/size = min(world.maxx, world.maxy)
	. = new /datum/region_node(1, 1, world.maxz, size, parent = null)

/datum/region_allocator/proc/get_free_node(size)
	RETURN_TYPE(/datum/region_node)
	var/datum/region_node/best_fit = null
	for(var/node_size_str in src.free_nodes)
		if(length(src.free_nodes[node_size_str]) <= 0)
			continue
		var/node_size = text2num(node_size_str)
		if(node_size < size)
			continue
		if(isnull(best_fit) || node_size < best_fit.size)
			best_fit = src.free_nodes[node_size_str][length(src.free_nodes[node_size_str])]
	if(isnull(best_fit))
		best_fit = src.add_z_level()
	while(round(best_fit.size / 2) >= size)
		if(!best_fit.split())
			break
		best_fit = best_fit.children[length(best_fit.children)]
	return best_fit

/datum/region_allocator/proc/allocate(width, height, name)
	RETURN_TYPE(/datum/allocated_region)
	var/datum/region_node/node = src.get_free_node(max(width, height))
	. = new /datum/allocated_region(locate(node.x, node.y, node.z), width, height, node, name)

#undef NODE_STATE_FREE
#undef NODE_STATE_USED
#undef NODE_STATE_SPLIT

#undef MINIMUM_NODE_SIZE
