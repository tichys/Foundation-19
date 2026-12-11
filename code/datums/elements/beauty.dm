
/datum/element/beauty
	element_flags = ELEMENT_BESPOKE | ELEMENT_DETACH
	id_arg_index = 2
	var/beauty = 0

/datum/element/beauty/Attach(datum/target, beauty = 0)
	. = ..()
	if(!isatom(target))
		return ELEMENT_INCOMPATIBLE
	src.beauty = beauty
	var/area/AR = get_area(target)
	if(AR)
		AR.total_beauty += beauty

/datum/element/beauty/Detach(datum/target)
	var/area/AR = get_area(target)
	if(AR)
		AR.total_beauty -= src.beauty
	return ..()

/datum/mood_event/beauty/pleasant
	description = "This place is pleasantly decorated."
	mood_change = 4

/datum/mood_event/beauty/ugly
	description = "This place is a depressing eyesore."
	mood_change = -4

/// Read the current area's beauty and apply/refresh the matching moodlet.
/datum/mood/proc/update_beauty_moodlets()
	var/area/A = get_area(mob_parent)
	if(!A)
		return
	if(A.total_beauty >= 25)
		add_mood_event(MOOD_CATEGORY_BEAUTY, /datum/mood_event/beauty/pleasant)
	else if(A.total_beauty <= -15)
		add_mood_event(MOOD_CATEGORY_BEAUTY, /datum/mood_event/beauty/ugly)
	else
		clear_mood_event(MOOD_CATEGORY_BEAUTY)
