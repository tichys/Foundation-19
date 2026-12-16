/datum/bsp_node
	var/x
	var/y
	var/width
	var/height
	var/datum/bsp_node/parent
	var/datum/bsp_node/left
	var/datum/bsp_node/right

/datum/bsp_node/proc/get_center()
	return list(x + width / 2, y + height / 2)

/datum/bsp_tree
	var/min_width
	var/min_height
	var/datum/bsp_node/root
	var/list/datum/bsp_node/leaves

/datum/bsp_tree/New(x = 1, y = 1, width = 300, height = 300, min_width = 10, min_height = 10)
	..()
	if(width <= 0 || height <= 0 || min_width < 1 || min_height < 1)
		return
	src.root = new
	src.leaves = list()
	root.x = x
	root.y = y
	root.width = width
	root.height = height
	src.min_width = min_width
	src.min_height = min_height
	build_tree()

/datum/bsp_tree/proc/determine_split(datum/bsp_node/node)
	if(node.width <= src.min_width * 2 && node.height <= src.min_height * 2)
		src.leaves += node
		return
	var/split_x = prob(50)
	if(node.width > node.height && node.width > src.min_width * 2)
		split_x = TRUE
	else if(node.height > src.min_height * 2)
		split_x = FALSE
	. = split_x

/datum/bsp_tree/proc/split_node(datum/bsp_node/node)
	var/split_x = determine_split(node)
	if(isnull(split_x))
		return
	node.left = new/datum/bsp_node
	node.left.parent = node
	node.right = new/datum/bsp_node
	node.right.parent = node
	if(split_x)
		node.left.x = node.x
		node.left.y = node.y
		node.left.width = rand(src.min_width, node.width - src.min_width)
		node.left.height = node.height
		node.right.x = node.x + node.left.width
		node.right.y = node.y
		node.right.width = node.width - node.left.width
		node.right.height = node.height
	else
		node.left.x = node.x
		node.left.y = node.y
		node.left.width = node.width
		node.left.height = rand(src.min_height, node.height - src.min_height)
		node.right.x = node.x
		node.right.y = node.y + node.left.height
		node.right.width = node.width
		node.right.height = node.height - node.left.height
	. = node

/datum/bsp_tree/proc/are_nodes_adjacent(datum/bsp_node/a, datum/bsp_node/b)
	if(a.y < b.y + b.height && a.y + a.height > b.y)
		if(a.x + a.width == b.x)
			. = TRUE
		else if(b.x + b.width == a.x)
			. = TRUE
	if(a.x < b.x + b.width && a.x + a.width > b.x)
		if(a.y + a.height == b.y)
			. = TRUE
		else if(b.y + b.height == a.y)
			. = TRUE

/datum/bsp_tree/proc/get_leaves(datum/bsp_node/start)
	. = list()
	var/list/datum/bsp_node/nodes_to_divide = list(start)
	while(length(nodes_to_divide))
		var/datum/bsp_node/current = nodes_to_divide[length(nodes_to_divide)]
		nodes_to_divide -= current
		if(current.left)
			nodes_to_divide += current.left
			nodes_to_divide += current.right
		else
			. += current

/datum/bsp_tree/proc/build_tree()
	var/list/datum/bsp_node/nodes_to_divide = list(src.root)
	while(length(nodes_to_divide))
		var/datum/bsp_node/current = nodes_to_divide[length(nodes_to_divide)]
		nodes_to_divide -= current
		var/datum/bsp_node/result = split_node(current)
		if(result)
			nodes_to_divide += result.left
			nodes_to_divide += result.right

/datum/bsp_tree/maze/determine_split(datum/bsp_node/node)
	if(node.width <= src.min_width * 2 && node.height <= src.min_height * 4)
		src.leaves += node
		return
	else if(node.width <= src.min_width * 4 && node.height <= src.min_height * 2)
		src.leaves += node
		return
	var/split_x = prob(50)
	if(prob(33))
		if(node.width > node.height && node.width > src.min_width * 2)
			split_x = TRUE
		else if(node.height > src.min_height * 2)
			split_x = FALSE
	else
		if(node.width <= src.min_width * 2)
			split_x = FALSE
		else if(node.height <= src.min_height * 2)
			split_x = TRUE
	. = split_x
