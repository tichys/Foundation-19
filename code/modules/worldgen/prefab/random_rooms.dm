/datum/mapPrefab/random_room
	folder = "random_rooms"
	maxNum = 1

/datum/mapPrefab/random_room/post_init()
	..()
	if(tags)
		for(var/tag in tags)
			var/list/parts = splittext(tag, "x")
			if(parts.len == 2)
				var/sizex = text2num(parts[1])
				var/sizey = text2num(parts[2])
				if(!isnull(sizex) && !isnull(sizey) && "[sizex]" == parts[1] && "[sizey]" == parts[2])
					prefabSizeX = sizex
					prefabSizeY = sizey
	if(prefabPath)
		var/list/path_parts = splittext(prefabPath, "/")
		var/filename = path_parts[path_parts.len]
		if(lowertext(copytext(filename, -4, 0)) == ".dmm")
			filename = copytext(filename, 1, length(filename) - 3)
		var/underscore = 0
		for(var/i = length(filename) to 1 step -1)
			if(copytext(filename, i, i + 1) == "_")
				underscore = i
				break
		if(underscore)
			var/weight = text2num(copytext(filename, underscore + 1))
			if(!isnull(weight))
				probability = weight

/proc/build_random_rooms()
	var/list/room_landmarks = list()
	for(var/obj/effect/landmark/random_room/landmark in landmarks_list)
		room_landmarks += landmark
	while(length(room_landmarks))
		var/obj/effect/landmark/random_room/landmark = pick_n_take(room_landmarks)
		landmark.apply()

/obj/effect/landmark/random_room
	name = "random_room"
	icon = 'icons/effects/landmarks.dmi'
	icon_state = "x2"
	invisibility = 101
	var/size = null
	var/list/additional_tags = null

/obj/effect/landmark/random_room/proc/apply()
	var/list/required_tags = list()
	if(size)
		required_tags += size
	if(length(additional_tags))
		required_tags += additional_tags
	var/datum/mapPrefab/random_room/room_prefab = pick_map_prefab(/datum/mapPrefab/random_room, null, required_tags)
	if(isnull(room_prefab))
		log_error("No random room prefab found for [src.type] (size: [size], additional tags: [english_list(additional_tags)])")
		qdel(src)
		return FALSE
	var/turf/T = get_turf(src)
	if(!room_prefab.applyTo(T))
		log_error("Failed to apply random room prefab '[room_prefab.name]' at [T ? "[T.x],[T.y],[T.z]" : "invalid turf"]")
		qdel(src)
		return FALSE
	log_debug("Applied random room prefab: [room_prefab.name] to [T.x],[T.y],[T.z]")
	qdel(src)
	return TRUE

/obj/effect/landmark/random_room/size3x3
	size = "3x3"

/obj/effect/landmark/random_room/size3x5
	size = "3x5"

/obj/effect/landmark/random_room/size5x3
	size = "5x3"
