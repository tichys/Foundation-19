/mob/living/carbon/human/scp105
	name = "SCP-105"
	desc = "A young woman with blonde hair. She possesses the ability to see and interact with objects through photographs."
	icon = 'icons/unsorted/simple_human.dmi'
	icon_state = "nanotrasen"
	real_name = "SCP-105"
	gender = FEMALE

	var/reach_cooldown = 0
	var/reach_cooldown_duration = 15 SECONDS
	var/max_active_photos = 3
	var/list/active_photo_links = list()
	var/obj/item/photo/scp105_photo/viewing_photo = null

	var/datum/action/innate/scp105_photo/photo_action
	var/datum/action/innate/scp105_view/view_action
	var/datum/action/innate/scp105_reach/reach_action
	var/datum/action/innate/scp105_close/close_action

/mob/living/carbon/human/scp105/Initialize(mapload, new_species)
	. = ..()
	name = "SCP-105"
	real_name = "SCP-105"
	SCP = new /datum/scp(src, "SCP-105", SCP_SAFE, "105")
	update_icon()
	photo_action = new /datum/action/innate/scp105_photo(src)
	view_action = new /datum/action/innate/scp105_view(src)
	reach_action = new /datum/action/innate/scp105_reach(src)
	close_action = new /datum/action/innate/scp105_close(src)
	photo_action.Grant(src)
	view_action.Grant(src)
	reach_action.Grant(src)
	close_action.Grant(src)

/mob/living/carbon/human/scp105/update_icons()
	return

/mob/living/carbon/human/scp105/on_update_icon()
	icon_state = "nanotrasen"
	transform = null
	return

/mob/living/carbon/human/scp105/Destroy()
	QDEL_NULL(photo_action)
	QDEL_NULL(view_action)
	QDEL_NULL(reach_action)
	QDEL_NULL(close_action)
	close_all_photo_links()
	active_photo_links = null
	QDEL_NULL(SCP)
	return ..()

/mob/living/carbon/human/scp105/Life()
	. = ..()
	var/stale = list()
	for(var/obj/item/photo/scp105_photo/P in active_photo_links)
		if(QDELETED(P))
			stale += P
	for(var/S in stale)
		active_photo_links -= S

/datum/action/innate/scp105_photo
	name = "Take Photo"
	desc = "Take a photograph of your current location to establish a link."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_view"

/datum/action/innate/scp105_photo/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/carbon/human/scp105))
		return FALSE
	var/mob/living/carbon/human/scp105/S = owner
	if(S.stat == DEAD)
		return FALSE
	return TRUE

/datum/action/innate/scp105_photo/Activate()
	var/mob/living/carbon/human/scp105/S = owner
	if(length(S.active_photo_links) >= S.max_active_photos)
		to_chat(S, SPAN_WARNING("You have too many active photo links. Close one first."))
		return
	var/turf/current_turf = get_turf(S)
	if(!current_turf)
		to_chat(S, SPAN_WARNING("You cannot take a photo here."))
		return
	var/obj/item/photo/scp105_photo/photo = new /obj/item/photo/scp105_photo(get_turf(S))
	photo.link_to(current_turf)
	S.active_photo_links += photo
	S.visible_message(SPAN_NOTICE("[S] takes a photograph of the surroundings."))
	playsound(S, 'sounds/items/polaroid1.ogg', 30, TRUE)
	to_chat(S, SPAN_NOTICE("You take a photograph, establishing a link to this location. Active links: [length(S.active_photo_links)]/[S.max_active_photos]"))
	if(ishuman(S))
		var/mob/living/carbon/human/H = S
		hook_scp_interaction(H, "105", "photo_taken", list("type" = "photo_taken"))

/datum/action/innate/scp105_view
	name = "View Through Photo"
	desc = "Look through a held photo to see its location in real-time."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_view"

/datum/action/innate/scp105_view/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/carbon/human/scp105))
		return FALSE
	var/mob/living/carbon/human/scp105/S = owner
	if(S.stat == DEAD)
		return FALSE
	return TRUE

/datum/action/innate/scp105_view/Activate()
	var/mob/living/carbon/human/scp105/S = owner
	var/obj/item/photo/scp105_photo/target_photo = S.select_held_photo()
	if(!target_photo)
		return
	if(!target_photo.linked_turf)
		to_chat(S, SPAN_WARNING("This photo has no linked location."))
		return
	if(S.viewing_photo == target_photo)
		to_chat(S, SPAN_NOTICE("You are already viewing through this photo."))
		return
	S.close_current_view()
	S.viewing_photo = target_photo
	S.viewing_photo.being_viewed = TRUE
	var/turf/T = target_photo.linked_turf
	var/area/A = T.loc
	to_chat(S, SPAN_NOTICE("You gaze into the photograph, seeing [A?.name || "an unknown location"] as if you were there."))
	to_chat(S, SPAN_NOTICE("Use 'Reach Through Photo' to interact with objects at the location, or 'Close Photo Link' to stop viewing."))
	S.sight |= SEE_TURFS
	if(ishuman(S))
		var/mob/living/carbon/human/H = S
		hook_scp_interaction(H, "105", "photo_view", list("type" = "photo_view", "location" = "[A?.name || "unknown"]"))

/datum/action/innate/scp105_reach
	name = "Reach Through Photo"
	desc = "Reach through a photo to interact with objects at its linked location."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_project"

/datum/action/innate/scp105_reach/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/carbon/human/scp105))
		return FALSE
	var/mob/living/carbon/human/scp105/S = owner
	if(S.stat == DEAD)
		return FALSE
	if(world.time < S.reach_cooldown)
		return FALSE
	return TRUE

/datum/action/innate/scp105_reach/Activate()
	var/mob/living/carbon/human/scp105/S = owner
	if(world.time < S.reach_cooldown)
		to_chat(S, SPAN_WARNING("Your reach is still recovering. Wait [max(1, round((S.reach_cooldown - world.time) / 10))] seconds."))
		return
	var/obj/item/photo/scp105_photo/target_photo = S.select_held_photo()
	if(!target_photo)
		return
	if(!target_photo.linked_turf)
		to_chat(S, SPAN_WARNING("This photo has no linked location."))
		return
	var/turf/T = target_photo.linked_turf
	if(!T)
		return
	var/list/interactable = list()
	for(var/atom/movable/AM in view(3, T))
		if(AM == S)
			continue
		if(istype(AM, /mob) || istype(AM, /obj))
			interactable += AM
	if(!length(interactable))
		to_chat(S, SPAN_WARNING("There is nothing to interact with at the photo's location."))
		return
	var/atom/movable/target = input(S, "Select something to interact with through the photo:", "Reach Through Photo") as null|anything in interactable
	if(!target || QDELETED(target))
		return
	S.reach_cooldown = world.time + S.reach_cooldown_duration
	if(istype(target, /mob))
		var/mob/M = target
		to_chat(S, SPAN_NOTICE("You reach through the photograph and touch [M] from afar."))
		M.visible_message(SPAN_WARNING("[M] seems to be touched by something invisible!"), SPAN_WARNING("You feel an unseen hand brush against you!"))
		playsound(M, 'sounds/effects/ghost2.ogg', 25, TRUE)
	else if(istype(target, /obj/item))
		var/obj/item/I = target
		if(I.w_class <= ITEM_SIZE_SMALL)
			I.forceMove(get_turf(S))
			to_chat(S, SPAN_NOTICE("You reach through the photograph and pull [I] toward you!"))
			S.visible_message(SPAN_NOTICE("[S] pulls [I] out of a photograph!"))
			playsound(S, 'sounds/effects/ghost2.ogg', 25, TRUE)
		else
			to_chat(S, SPAN_NOTICE("You reach through the photograph and push [I]."))
			var/dir_push = pick(NORTH, SOUTH, EAST, WEST)
			I.throw_at(get_step(I, dir_push), 1, 1)
			playsound(I, 'sounds/effects/ghost2.ogg', 25, TRUE)
	else if(istype(target, /obj))
		var/obj/O = target
		to_chat(S, SPAN_NOTICE("You reach through the photograph and interact with [O]."))
		O.attack_hand(S)
		playsound(O, 'sounds/effects/ghost2.ogg', 25, TRUE)
	if(ishuman(S))
		var/mob/living/carbon/human/H = S
		hook_scp_interaction(H, "105", "photo_reach", list("type" = "photo_reach", "target" = target.name))

/datum/action/innate/scp105_close
	name = "Close Photo Link"
	desc = "Stop viewing through a photo and close the link."
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "jaunt"

/datum/action/innate/scp105_close/IsAvailable(feedback = FALSE)
	if(!istype(owner, /mob/living/carbon/human/scp105))
		return FALSE
	var/mob/living/carbon/human/scp105/S = owner
	if(S.stat == DEAD)
		return FALSE
	return TRUE

/datum/action/innate/scp105_close/Activate()
	var/mob/living/carbon/human/scp105/S = owner
	var/obj/item/photo/scp105_photo/target_photo = S.select_held_photo()
	if(!target_photo)
		return
	if(S.viewing_photo == target_photo)
		S.close_current_view()
	if(target_photo in S.active_photo_links)
		S.active_photo_links -= target_photo
		target_photo.linked_turf = null
	to_chat(S, SPAN_NOTICE("You close the link to the photograph. Active links: [length(S.active_photo_links)]/[S.max_active_photos]"))

/mob/living/carbon/human/scp105/proc/close_all_photo_links()
	for(var/obj/item/photo/scp105_photo/P in active_photo_links)
		if(!QDELETED(P))
			P.linked_turf = null
			P.being_viewed = FALSE
	active_photo_links.Cut()
	close_current_view()

/mob/living/carbon/human/scp105/proc/close_current_view()
	if(viewing_photo && !QDELETED(viewing_photo))
		viewing_photo.being_viewed = FALSE
		to_chat(src, SPAN_NOTICE("Your vision returns to normal."))
	viewing_photo = null
	sight = initial(sight)

/mob/living/carbon/human/scp105/proc/select_held_photo()
	var/list/held_photos = list()
	for(var/obj/item/photo/scp105_photo/P in src)
		held_photos += P
	if(!length(held_photos))
		to_chat(src, SPAN_WARNING("You are not carrying any SCP-105 photographs. Use 'Take Photo' first."))
		return null
	if(length(held_photos) == 1)
		return held_photos[1]
	var/obj/item/photo/scp105_photo/choice = input(src, "Select a photograph:", "SCP-105 Photo") as null|anything in held_photos
	return choice

/mob/living/carbon/human/scp105/examine(mob/user)
	. = ..()
	if(ishuman(user))
		to_chat(user, SPAN_NOTICE("This is SCP-105, 'Iris'. A young woman with blonde hair. She possesses the ability to see and interact with objects through photographs."))

/mob/living/carbon/human/scp105/get_status_tab_items()
	. = ..()
	. += "Active Photo Links: [length(active_photo_links)]/[max_active_photos]"
	. += "Reach Cooldown: [world.time < reach_cooldown ? "[max(1, round((reach_cooldown - world.time) / 10))]s" : "Ready"]"
	if(viewing_photo && !QDELETED(viewing_photo) && viewing_photo.linked_turf)
		var/area/A = viewing_photo.linked_turf.loc
		. += "Viewing: [A?.name || "Unknown"]"

/obj/item/photo/scp105_photo
	name = "SCP-105 photograph"
	desc = "A photograph taken by SCP-105. Looking at it closely, the image seems to shift and move."
	w_class = ITEM_SIZE_TINY
	var/turf/linked_turf
	var/being_viewed = FALSE

/obj/item/photo/scp105_photo/proc/link_to(turf/T)
	if(!T)
		return
	linked_turf = T
	var/area/A = T.loc
	name = "photograph - [A?.name || "unknown location"]"
	desc = "A photograph taken by SCP-105. The image shows [A?.name || "an unknown location"] and seems to shift slightly."

/obj/item/photo/scp105_photo/Destroy()
	linked_turf = null
	being_viewed = FALSE
	return ..()

/obj/item/photo/scp105_photo/examine(mob/user)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.SCP && istype(H.SCP, /datum/scp))
			if(linked_turf)
				var/area/A = linked_turf.loc
				to_chat(H, SPAN_NOTICE("You focus on the photograph, seeing [A?.name || "the location"] as it is right now."))
			else
				to_chat(H, SPAN_WARNING("This photograph's link has faded."))
			return
	. = ..()
	if(linked_turf)
		to_chat(user, SPAN_NOTICE("The image in this photograph seems to shimmer slightly, as if alive."))
	else
		to_chat(user, SPAN_NOTICE("A faded photograph. The image seems static and lifeless."))

/obj/item/photo/scp105_photo/attack_self(mob/user)
	if(istype(user, /mob/living/carbon/human/scp105))
		return
	return ..()
