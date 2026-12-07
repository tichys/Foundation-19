// Shy in room: the parent mob's item interactions refuse to work while
// standing in a blacklisted area. Adapted from daedalusdock; instead of
// hooking five tg click signals, we check the area live via a virtual
// signal helper — mobs query is_shy_location() where relevant.
/datum/component/shy_in_room
	can_transfer = TRUE
	var/list/blacklist
	var/message = "This room is too unsettling to do that!"

/datum/component/shy_in_room/Initialize(blacklist, message)
	if(!ismob(parent))
		return COMPONENT_INCOMPATIBLE
	src.blacklist = blacklist || list()
	if(message)
		src.message = message

/// TRUE when the mob is standing in a blacklisted area and cannot act.
/datum/component/shy_in_room/proc/is_shy_location(mob/user)
	if(!user || user != parent)
		return FALSE
	var/area/A = get_area(user)
	return A && (A.type in blacklist)

/// Convenience check for callers: returns TRUE and messages if blocked.
/datum/component/shy_in_room/proc/blocked(mob/user)
	if(!is_shy_location(user))
		return FALSE
	to_chat(user, SPAN_WARNING("[get_area_name(user)] [message]"))
	return TRUE
