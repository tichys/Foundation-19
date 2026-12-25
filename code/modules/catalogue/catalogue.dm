/atom
	var/catalogue_delay = 5 SECONDS
	var/list/catalogue_data = null

/mob
	catalogue_delay = 10 SECONDS

/atom/proc/can_catalogue(mob/user)
	var/list/data = get_catalogue_data()
	if(!LAZYLEN(data))
		if(user)
			to_chat(user, SPAN_WARNING("\The [src] is not interesting enough to catalogue."))
		return FALSE
	var/has_new_data = FALSE
	for(var/t in data)
		var/datum/category_item/catalogue/item = GLOB.catalogue_data.resolve_item(t)
		if(!item)
			continue
		if(!item.visible)
			has_new_data = TRUE
			break
	if(!has_new_data)
		if(user)
			to_chat(user, SPAN_WARNING("Scanning \the [src] would provide no new information."))
		return FALSE
	return TRUE

/mob/living/can_catalogue(mob/user)
	if(stat >= DEAD)
		if(user)
			to_chat(user, SPAN_WARNING("Entities must be alive for a comprehensive scan."))
		return FALSE
	return ..()

/obj/item/can_catalogue(mob/user)
	if(!is_identified())
		if(user)
			to_chat(user, SPAN_WARNING("The properties of this object have not been determined. Identify it first."))
		return FALSE
	return ..()

/atom/proc/get_catalogue_delay()
	return catalogue_delay

/atom/proc/get_catalogue_data()
	return catalogue_data


#define CATALOGUER_REWARD_TRIVIAL 10
#define CATALOGUER_REWARD_EASY 25
#define CATALOGUER_REWARD_MEDIUM 50
#define CATALOGUER_REWARD_HARD 100
#define CATALOGUER_REWARD_INSANE 250

GLOBAL_DATUM_INIT(catalogue_data, /datum/category_collection/catalogue, new)

/datum/category_collection/catalogue
	category_group_type = /datum/category_group/catalogue

/datum/category_collection/catalogue/proc/resolve_item(item_path)
	for(var/group in categories)
		var/datum/category_group/G = group
		var/datum/category_item/catalogue/C = item_path
		if(!C)
			continue
		var/name_to_search = initial(C.name)
		if(G.items_by_name[name_to_search])
			return G.items_by_name[name_to_search]
	return null

/datum/category_group/catalogue
	name = "Catalogue"

/datum/category_group/catalogue/flora
	name = "Flora"
	category_item_type = /datum/category_item/catalogue/flora

/datum/category_group/catalogue/fauna
	name = "Fauna"
	category_item_type = /datum/category_item/catalogue/fauna

/datum/category_group/catalogue/technology
	name = "Technology"
	category_item_type = /datum/category_item/catalogue/technology

/datum/category_group/catalogue/information
	name = "Information"
	category_item_type = /datum/category_item/catalogue/information

/datum/category_group/catalogue/anomalous
	name = "Anomalous"
	category_item_type = /datum/category_item/catalogue/anomalous

/datum/category_group/catalogue/material
	name = "Material"
	category_item_type = /datum/category_item/catalogue/material

/datum/category_item/catalogue
	var/desc = null
	var/value = 0
	var/visible = FALSE
	var/list/cataloguers = null
	var/list/unlocked_by_any = null
	var/list/unlocked_by_all = null

/datum/category_item/catalogue/proc/discover(mob/user, list/new_cataloguers)
	if(visible)
		return
	. = list(src)
	visible = TRUE
	cataloguers = new_cataloguers
	display_in_chatlog(user)
	. += attempt_chain_discoveries(user, new_cataloguers, type)

/datum/category_item/catalogue/proc/attempt_chain_discoveries(mob/user, list/new_cataloguers, type_to_test)
	. = list()
	if(!category || !category.collection)
		return
	for(var/G in category.collection.categories)
		var/datum/category_group/catalogue/group = G
		for(var/I in group.items)
			var/datum/category_item/catalogue/item = I
			if(LAZYLEN(item.unlocked_by_any))
				for(var/T in item.unlocked_by_any)
					if(ispath(type_to_test, T) && item.discover(user, new_cataloguers))
						. += item
			if(LAZYLEN(item.unlocked_by_all))
				if(type_to_test in item.unlocked_by_all)
					var/should_discover = TRUE
					for(var/T in item.unlocked_by_all)
						var/datum/category_item/catalogue/thing = GLOB.catalogue_data.resolve_item(T)
						if(istype(thing) && !thing.visible)
							should_discover = FALSE
							break
					if(should_discover && item.discover(user, new_cataloguers))
						. += item

/datum/category_item/catalogue/proc/display_in_chatlog(mob/user)
	to_chat(user, "<br>")
	to_chat(user, SPAN_NOTICE("<b>[uppertext(name)]</b>"))
	var/desc_length_limit = 750
	var/displayed_desc = desc || ""
	if(length(displayed_desc) > desc_length_limit)
		displayed_desc = copytext(displayed_desc, 1, desc_length_limit + 1)
		displayed_desc += "... (View databanks for full data)"
	to_chat(user, SPAN_NOTICE("<i>[displayed_desc]</i>"))
	to_chat(user, SPAN_NOTICE("Cataloguers : <b>[english_list(cataloguers)]</b>."))
	to_chat(user, SPAN_NOTICE("Contributes <b>[value]</b> points to personal exploration fund."))

/datum/category_item/catalogue/flora
/datum/category_item/catalogue/fauna
/datum/category_item/catalogue/technology
/datum/category_item/catalogue/information
/datum/category_item/catalogue/material

/datum/category_item/catalogue/anomalous
/datum/category_item/catalogue/anomalous/anomalous_object
	name = "Anomalous Object"
	desc = "An object exhibiting physical or perceptual properties inconsistent with the known baseline of reality. Such items require controlled study, secure storage, and a healthy respect for the unknown."
	value = CATALOGUER_REWARD_EASY
	unlocked_by_any = list(
		/datum/category_item/catalogue/anomalous/gravitic_core,
		/datum/category_item/catalogue/anomalous/whispering_idol,
		/datum/category_item/catalogue/anomalous/reality_fragment,
		/datum/category_item/catalogue/anomalous/cognitohazardous_relic,
	)

/datum/category_item/catalogue/anomalous/gravitic_core
	name = "Gravitic Core"
	desc = "A dense anomalous core that emits brief gravitational pulses when disturbed. Local mass readings spike during activation."
	value = CATALOGUER_REWARD_HARD

/datum/category_item/catalogue/anomalous/whispering_idol
	name = "Whispering Idol"
	desc = "A carved idol that produces low, unintelligible vocalizations near conscious listeners. No speaker or power source has been found."
	value = CATALOGUER_REWARD_HARD

/datum/category_item/catalogue/anomalous/reality_fragment
	name = "Reality Fragment"
	desc = "A crystalline fragment that bends light and local spatial geometry. Reflected images do not perfectly match their surroundings."
	value = CATALOGUER_REWARD_HARD

/datum/category_item/catalogue/anomalous/cognitohazardous_relic
	name = "Cognitohazardous Relic"
	desc = "A sealed relic bearing infohazardous markings. Direct visual or auditory exposure may induce acute psychological distress."
	value = CATALOGUER_REWARD_INSANE

/obj/item/card/id
	var/survey_points = 0

/obj/item/anomalous
	catalogue_delay = 8 SECONDS
	catalogue_data = list(/datum/category_item/catalogue/anomalous/anomalous_object)

/obj/item/anomalous/idol
	catalogue_data = list(/datum/category_item/catalogue/anomalous/whispering_idol)

/obj/item/anomalous/fragment
	catalogue_data = list(/datum/category_item/catalogue/anomalous/reality_fragment)

/obj/item/anomalous/relic
	catalogue_data = list(/datum/category_item/catalogue/anomalous/cognitohazardous_relic)

/obj/item/anomalous/gravitic_core
	catalogue_data = list(/datum/category_item/catalogue/anomalous/gravitic_core)


GLOBAL_LIST_EMPTY(all_cataloguers)

/obj/item/cataloguer
	name = "cataloguer"
	desc = "A hand-held device used for compiling information about objects and entities by scanning them. Alt-click to highlight scannable objects around you."
	icon = 'icons/obj/device.dmi'
	icon_state = "scanner"
	item_state = "analyzer"
	w_class = ITEM_SIZE_SMALL
	slot_flags = SLOT_BELT
	force = 0
	obj_flags = OBJ_FLAG_CONDUCTIBLE
	var/points_stored = 0
	var/scan_range = 3
	var/credit_sharing_range = 14
	var/datum/category_item/catalogue/displayed_data = null
	var/busy = FALSE
	var/debug = FALSE
	var/scan_speed = 1
	var/weakref/partial_scanned = null
	var/partial_scan_time = 0

/obj/item/cataloguer/advanced
	name = "advanced cataloguer"
	desc = "A hand-held device used for compiling information about objects and entities by scanning them. This upgraded model scans farther and faster."
	scan_range = 4
	scan_speed = 0.8

/obj/item/cataloguer/debug
	name = "omniscient cataloguer"
	desc = "A hand-held cataloguer device plated with gold. It seems to already know everything about the pieces of knowledge it encounters."
	scan_speed = 0.1
	scan_range = 7
	debug = TRUE

/obj/item/cataloguer/Initialize()
	GLOB.all_cataloguers += src
	return ..()

/obj/item/cataloguer/Destroy()
	GLOB.all_cataloguers -= src
	displayed_data = null
	return ..()

/obj/item/cataloguer/update_icon()
	icon_state = busy ? "atmos" : initial(icon_state)

/obj/item/cataloguer/proc/get_browser_id()
	return "cataloguer_display_[REF(src)]"

/obj/item/cataloguer/afterattack(atom/target, mob/user, proximity_flag)
	if(busy)
		to_chat(user, SPAN_WARNING("\The [src] is already scanning something."))
		return
	if(isturf(target) && (!target.can_catalogue()))
		var/turf/T = target
		for(var/a in T)
			var/atom/A = a
			if(A.can_catalogue())
				target = A
				break
	if(!target.can_catalogue(user))
		return
	if(get_dist(target, user) > scan_range)
		to_chat(user, SPAN_WARNING("You are too far away from \the [target] to catalogue it. Get closer."))
		return

	var/scan_delay = target.get_catalogue_delay() * scan_speed
	if(partial_scanned)
		if(partial_scanned.resolve() == target)
			scan_delay -= partial_scan_time
			to_chat(user, SPAN_NOTICE("Resuming previous scan."))
		else
			to_chat(user, SPAN_WARNING("Scanning new target. Previous scan buffer cleared."))

	busy = TRUE
	update_icon()
	var/datum/beam/scan_beam = user.Beam(target, icon_state = "rped_upgrade", time = scan_delay)
	var/filter_name = "cataloguer_scan_[REF(src)]"
	target.add_filter(filter_name, 1, list(type = "outline", size = 1, color = "#FFFFFF"))
	var/list/box_segments = list()
	if(user.client)
		box_segments = draw_box(target, scan_range, user.client)
		color_box(box_segments, "#00FF00", scan_delay)

	playsound(src, 'sounds/machines/quiet_beep.ogg', 50)
	var/scan_start_time = world.time
	if(do_after(user, scan_delay, target))
		if(target.can_catalogue(user))
			to_chat(user, SPAN_NOTICE("You successfully scan \the [target] with \the [src]."))
			playsound(src, 'sounds/machines/ping.ogg', 50)
			catalogue_object(target, user)
		else
			to_chat(user, SPAN_WARNING("\The [target] is no longer valid to scan with \the [src]."))
			playsound(src, 'sounds/machines/buzz-two.ogg', 50)
		partial_scanned = null
		partial_scan_time = 0
	else
		to_chat(user, SPAN_WARNING("You failed to finish scanning \the [target] with \the [src]."))
		playsound(src, 'sounds/machines/buzz-two.ogg', 50)
		if(length(box_segments) && user.client)
			color_box(box_segments, "#FF0000", 3)
		partial_scanned = weakref(target)
		partial_scan_time += world.time - scan_start_time
		sleep(3)
	busy = FALSE
	update_icon()
	QDEL_NULL(scan_beam)
	if(!QDELETED(target))
		target.remove_filter(filter_name)
	if(user.client && length(box_segments))
		delete_box(box_segments, user.client)

/obj/item/cataloguer/proc/catalogue_object(atom/target, mob/living/user)
	var/list/contributers = list()
	var/list/contributer_names = list()
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || L == user || !L.client)
			continue
		if(get_dist(L, user) <= credit_sharing_range)
			contributers += L
			contributer_names += L.name
	var/points_gained = 0
	var/list/object_data = target.get_catalogue_data()
	if(LAZYLEN(object_data))
		for(var/data_type in object_data)
			var/datum/category_item/catalogue/I = GLOB.catalogue_data.resolve_item(data_type)
			if(istype(I))
				var/list/discoveries = I.discover(user, list(user.name) + contributer_names)
				if(LAZYLEN(discoveries))
					for(var/D in discoveries)
						var/datum/category_item/catalogue/data = D
						points_gained += data.value
	if(points_gained)
		to_chat(user, SPAN_NOTICE("Gained [points_gained] points from this scan."))
		adjust_points(points_gained)
		if(length(contributers))
			for(var/mob/M in contributers)
				var/list/things = M.GetAllContents(3)
				var/obj/item/cataloguer/other_cataloguer = locate() in things
				if(other_cataloguer)
					to_chat(M, SPAN_NOTICE("Gained [points_gained] points from \the [user]'s scan of \the [target]."))
					other_cataloguer.adjust_points(points_gained)
			to_chat(user, SPAN_NOTICE("Shared discovery with [length(contributers)] other contributer\s."))

/obj/item/cataloguer/AltClick(mob/user)
	pulse_scan(user)

/obj/item/cataloguer/proc/pulse_scan(mob/user)
	if(busy)
		to_chat(user, SPAN_WARNING("\The [src] is busy doing something else."))
		return
	busy = TRUE
	update_icon()
	playsound(src, 'sounds/machines/quiet_beep.ogg', 50)
	var/list/scannable_atoms = list()
	for(var/a in view(world.view, user))
		var/atom/A = a
		if(A.can_catalogue())
			scannable_atoms += A
	var/filter_name = "cataloguer_pulse_[REF(src)]"
	for(var/a in scannable_atoms)
		var/atom/A = a
		A.add_filter(filter_name, 1, list(type = "outline", size = 1, color = "#00FF00"))
	to_chat(user, SPAN_NOTICE("\The [src] is highlighting scannable objects in green, if any exist."))
	sleep(2 SECONDS)
	for(var/a in scannable_atoms)
		var/atom/A = a
		if(QDELETED(A))
			continue
		A.remove_filter(filter_name)
	busy = FALSE
	update_icon()
	if(length(scannable_atoms))
		playsound(src, 'sounds/machines/ping.ogg', 50)
	else
		playsound(src, 'sounds/machines/buzz-two.ogg', 50)
	to_chat(user, SPAN_NOTICE("\The [src] found [length(scannable_atoms)] object\s that can be scanned."))

/obj/item/cataloguer/proc/adjust_points(amount)
	points_stored = max(0, points_stored + amount)

/obj/item/cataloguer/attack_self(mob/living/user)
	interact(user)

/obj/item/cataloguer/interact(mob/user)
	var/list/dat = list()
	var/title = "Cataloguer Data Display"
	dat += "Contains <b>[points_stored]</b> Exploration Points."
	dat += "<a href='?src=\ref[src];pulse_scan=1'>\[Highlight Scannables\]</a><a href='?src=\ref[src];refresh=1'>\[Refresh\]</a><a href='?src=\ref[src];close=1'>\[Close\]</a>"
	if(displayed_data)
		title = uppertext(displayed_data.name)
		dat += "<a href='?src=\ref[src];show_data=null'>\[Back to List\]</a>"
		if(debug && !displayed_data.visible)
			dat += "<a href='?src=\ref[src];debug_unlock=\ref[displayed_data]'>\[(DEBUG) Force Discovery\]</a>"
		dat += "<hr>"
		dat += "<i>[displayed_data.desc]</i>"
		if(LAZYLEN(displayed_data.cataloguers))
			dat += "Cataloguers : <b>[english_list(displayed_data.cataloguers)]</b>."
		else
			dat += "Catalogued by nobody."
		dat += "Worth <b>[displayed_data.value]</b> exploration points."
	else
		dat += "<hr>"
		for(var/G in GLOB.catalogue_data.categories)
			var/datum/category_group/group = G
			var/list/group_dat = list()
			var/show_group = FALSE
			group_dat += "<b>[group.name]</b>"
			for(var/I in group.items)
				var/datum/category_item/catalogue/item = I
				if(item.visible || debug)
					group_dat += "<a href='?src=\ref[src];show_data=\ref[item]'>[item.name]</a>"
					show_group = TRUE
			if(show_group || debug)
				dat += group_dat
	var/datum/browser/popup = new(user, get_browser_id(), title, 500, 600, src)
	popup.set_content(jointext(dat, "<br>"))
	popup.open()
	add_fingerprint(user)

/obj/item/cataloguer/Topic(href, href_list)
	if(..())
		usr << browse(null, "window=[get_browser_id()]")
		return 0
	if(href_list["close"])
		usr << browse(null, "window=[get_browser_id()]")
		return 0
	if(href_list["show_data"])
		displayed_data = locate(href_list["show_data"])
	if(href_list["pulse_scan"])
		pulse_scan(usr)
		return
	if(href_list["refresh"])
		interact(usr)
		return 1
	if(href_list["debug_unlock"] && debug)
		var/datum/category_item/catalogue/item = locate(href_list["debug_unlock"])
		if(item)
			item.discover(usr, list("Debugger"))
	interact(usr)
	return 1

/obj/item/cataloguer/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/card/id) && !busy)
		busy = TRUE
		var/obj/item/card/id/ID = W
		if(points_stored)
			ID.survey_points += points_stored
			points_stored = 0
			to_chat(user, SPAN_NOTICE("You swipe the id over \the [src]."))
		else
			to_chat(user, SPAN_NOTICE("\The [src] has no points available."))
		busy = FALSE
	return ..()


#define CATALOGUER_ICON_SIZE 32

/obj/item/cataloguer/proc/draw_box(atom/A, box_size, client/C)
	. = list()
	var/pixel_x_correction = -A.pixel_x
	var/pixel_y_correction = -A.pixel_y
	. += draw_line(A, SOUTHWEST, (-box_size * CATALOGUER_ICON_SIZE) + pixel_x_correction, (-box_size * CATALOGUER_ICON_SIZE) + pixel_y_correction, C)
	for(var/i = 1 to (box_size * 2) - 1)
		var/x_displacement = (-box_size * CATALOGUER_ICON_SIZE) + (CATALOGUER_ICON_SIZE * i) + pixel_x_correction
		var/y_displacement = (-box_size * CATALOGUER_ICON_SIZE) + pixel_y_correction
		. += draw_line(A, SOUTH, x_displacement, y_displacement, C)
	. += draw_line(A, SOUTHEAST, (box_size * CATALOGUER_ICON_SIZE) + pixel_x_correction, (-box_size * CATALOGUER_ICON_SIZE) + pixel_y_correction, C)
	for(var/i = 1 to (box_size * 2) - 1)
		var/x_displacement = (box_size * CATALOGUER_ICON_SIZE) + pixel_x_correction
		var/y_displacement = (-box_size * CATALOGUER_ICON_SIZE) + (CATALOGUER_ICON_SIZE * i) + pixel_y_correction
		. += draw_line(A, EAST, x_displacement, y_displacement, C)
	. += draw_line(A, NORTHEAST, (box_size * CATALOGUER_ICON_SIZE) + pixel_x_correction, (box_size * CATALOGUER_ICON_SIZE) + pixel_y_correction, C)
	for(var/i = 1 to (box_size * 2) - 1)
		var/x_displacement = (-box_size * CATALOGUER_ICON_SIZE) + (CATALOGUER_ICON_SIZE * i) + pixel_x_correction
		var/y_displacement = (box_size * CATALOGUER_ICON_SIZE) + pixel_y_correction
		. += draw_line(A, NORTH, x_displacement, y_displacement, C)
	. += draw_line(A, NORTHWEST, (-box_size * CATALOGUER_ICON_SIZE) + pixel_x_correction, (box_size * CATALOGUER_ICON_SIZE) + pixel_y_correction, C)
	for(var/i = 1 to (box_size * 2) - 1)
		var/x_displacement = (-box_size * CATALOGUER_ICON_SIZE) + pixel_x_correction
		var/y_displacement = (-box_size * CATALOGUER_ICON_SIZE) + (CATALOGUER_ICON_SIZE * i) + pixel_y_correction
		. += draw_line(A, WEST, x_displacement, y_displacement, C)

#undef CATALOGUER_ICON_SIZE

/obj/item/cataloguer/proc/draw_line(atom/A, line_dir, line_pixel_x, line_pixel_y, client/C)
	var/image/line = image(icon = 'icons/effects/effects.dmi', loc = A, icon_state = "stripes", dir = line_dir)
	line.pixel_x = line_pixel_x
	line.pixel_y = line_pixel_y
	line.plane = FULLSCREEN_PLANE
	line.appearance_flags = RESET_TRANSFORM|RESET_COLOR|RESET_ALPHA|NO_CLIENT_COLOR|TILE_BOUND
	line.alpha = 125
	C.images += line
	return line

/obj/item/cataloguer/proc/delete_box(list/box_segments, client/C)
	for(var/i in box_segments)
		C.images -= i

/obj/item/cataloguer/proc/color_box(list/box_segments, new_color, new_time)
	for(var/i in box_segments)
		animate(i, color = new_color, time = new_time)
