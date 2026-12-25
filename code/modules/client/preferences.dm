#define SAVE_RESET -1

#define JOB_PRIORITY_HIGH   (1<<0)
#define JOB_PRIORITY_MEDIUM (1<<1)
#define JOB_PRIORITY_LOW    (1<<2)
#define JOB_PRIORITY_LIKELY 3
#define JOB_PRIORITY_PICKED 7 //fucking ew but fuck it

#define MAX_LOAD_TRIES 5

/datum/preferences
	//doohickeys for savefiles
	var/is_guest = FALSE
	var/default_slot = 1				//Holder so it doesn't default to slot 1, rather the last one used

	// Cache, mapping slot record ids to character names
	// Saves reading all the slot records when listing
	var/list/slot_names = null

	//non-preference stuff
	var/warns = 0
	var/muted = 0
	var/last_ip
	var/last_id

	// Populated with an error message if loading fails.
	var/load_failed = null

	//game-preferences
	var/lastchangelog = ""				//Saved changlog filesize to detect if there was a change

	/// TRUE in Hotkey mode and FALSE in Focus Chat; mirrors the saved HOTKEY_MODE setting
	var/hotkeys = TRUE
	var/list/key_bindings = list()

	var/datum/tgui_macro/macros

	// Mob preview
	var/icon/preview_icon = null
	/// Set when a preference change may alter the preview; consumed by tgui_data.
	var/preview_dirty = TRUE
	/// Bumped each time a new preview PNG is pushed to the client; used as a
	/// cache-busting query string so the browser reloads the image.
	var/preview_asset_version = 0
	/// 1 = north, 2 = west, 3 = south (facings for the preview icon)
	var/preview_dir_index = 1

	var/client/client = null
	var/client_ckey = null

	var/datum/category_collection/player_setup_collection/player_setup
	var/datum/browser/panel

	var/list/quirks = list()

/datum/preferences/New(client/C)
	// give them default keybinds too
	key_bindings = deepCopyList(GLOB.hotkey_keybinding_list_by_key)
	macros = new(C, src)
	if(istype(C))
		client = C
		client_ckey = C.ckey
		SScharacter_setup.preferences_datums[C.ckey] = src

		if(SScharacter_setup.initialized)
			setup()
		else
			SScharacter_setup.prefs_awaiting_setup += src
	..()

/datum/preferences/proc/setup()
	if(!length(GLOB.skills))
		decls_repository.get_decl(/decl/hierarchy/skill)
	player_setup = new(src)
	gender = pick(MALE, FEMALE)
	real_name = random_name(gender,species)
	b_type = RANDOM_BLOOD_TYPE

	if(client)
		if(IsGuestKey(client.key))
			is_guest = TRUE
		else
			load_data()

	sanitize_preferences()
	// They might disconnect while it's being loaded. We also use a few of these without a client.
	if(client)
		SEND_SIGNAL(client, COMSIG_CLIENT_PREFS_LOADED, src)

/datum/preferences/proc/load_data()
	load_failed = null
	var/stage = "pre"
	try
		var/pref_path = get_path(client_ckey, "preferences")
		if(!fexists(pref_path))
			return

		stage = "load"
		load_preferences()
		load_character()
	catch(var/exception/E)
		load_failed = "{[stage]} [E]"
		throw E

/datum/preferences/tgui_state(mob/user)
	return GLOB.always_tgui_state

/datum/preferences/tgui_close(mob/user)
	preview_icon = null
	if(istype(user, /mob/new_player))
		var/mob/new_player/np = user
		np.npp?.open()
	return ..()

/datum/preferences/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/list/existing_uis = user.tgui_open_uis.Copy()
		for(var/datum/tgui/other_ui in existing_uis)
			other_ui.close(can_be_suspended = FALSE)
		ui = new(user, src, "CharacterSetup", "SCP PERSONNEL CONFIGURATION TERMINAL v5.0", 800, 600)
		ui.open()
		preview_dirty = TRUE
	return

/datum/preferences/tgui_data(mob/user)
	var/list/data = list()

	data["is_guest"] = is_guest
	data["load_failed"] = load_failed
	data["default_slot"] = default_slot

	if(!is_guest && !load_failed)
		var/list/slots = list()
		for(var/i = 1, i <= config.character_slots, i++)
			var/name = (slot_names && slot_names[get_slot_key(i)]) || "Character[i]"
			slots += list(list("slot" = i, "name" = name, "selected" = (i == default_slot)))
		data["slots"] = slots

	if(player_setup)
		data["selected_tab"] = player_setup.selected_category?.name
		var/list/tabs = list()
		for(var/datum/category_group/player_setup_category/PS in player_setup.categories)
			tabs += PS.name
		data["tabs"] = tabs
		// Build ONLY the active tab's data. The frontend selects its tab via
		// the 'CS.activeTab' shared state; each setSharedState already
		// triggers an update, so switching tabs rebuilds just that tab. The
		// shared state round-trips back inside every payload, keeping the
		// frontend and backend in sync across suspend/resume.
		var/active_tab_name = null
		var/raw_tab = LAZYACCESS(tgui_shared_states, "CS.activeTab")
		if(raw_tab)
			active_tab_name = json_decode(raw_tab)
		var/datum/category_group/player_setup_category/active_category = null
		if(active_tab_name && player_setup.categories_by_name)
			active_category = player_setup.categories_by_name[active_tab_name]
		if(!active_category)
			active_category = player_setup.selected_category || player_setup.categories[1]
		data["selected_tab"] = active_category.name
		data["tab_data"] = player_setup.get_single_category_data(active_category, user)

	// Icon-based preview: render the character into a PNG, push it to the
	// client's rsc cache, and let the frontend <img> it. No map elements,
	// no black backdrops, browser-scaled crisply.
	// Wait for SSatoms: before it runs, the outfit items built for the preview
	// aren't initialized, and the next refresh deletes them ("Was deleted
	// before initalization"). preview_dirty stays set, so it renders later.
	if(preview_dirty && SSatoms.atom_init_stage >= INITIALIZATION_INNEW_MAPLOAD)
		preview_dirty = FALSE
		try
			update_preview_icon()
			preview_asset_version++
			send_rsc(user, preview_icon, "charpreview.png")
		catch(var/exception/E)
			log_game("Character preview render failed: [E]")
	if(preview_icon)
		data["preview_png"] = "charpreview.png?v=[preview_asset_version]"
	else
		data["preview_png"] = null
	data["preview_options"] = list("Naked", "Underwear", "Loadout", "Job Gear")
	data["preview_selection"] = "Naked"
	if(equip_preview_mob & 1)
		data["preview_selection"] = "Loadout"
	else if(equip_preview_mob & 2)
		data["preview_selection"] = "Job Gear"

	return data

/datum/preferences/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE

	if(action == "save")
		save_preferences()
		save_character()
		return TRUE

	if(action == "reload")
		load_preferences()
		load_character()
		sanitize_preferences()
		preview_dirty = TRUE
		return TRUE

	if(action == "load")
		if(!IsGuestKey(usr.key))
			open_load_dialog(usr)
		return TRUE

	if(action == "changeslot")
		var/slot = text2num(params["slot"])
		if(slot)
			load_character(slot)
			sanitize_preferences()
			preview_dirty = TRUE
			close_load_dialog(usr)
		return TRUE

	if(action == "resetslot")
		if(real_name != input("This will reset the current slot. Enter the character's full name to confirm."))
			return FALSE
		load_character(SAVE_RESET)
		sanitize_preferences()
		preview_dirty = TRUE
		return TRUE

	if(action == "tab")
		if(player_setup && params["tab"])
			for(var/datum/category_group/player_setup_category/PS in player_setup.categories)
				if(PS.name == params["tab"])
					player_setup.selected_category = PS
					break
		return TRUE

	if(action == "rotate")
		preview_dir_index = (preview_dir_index % 3) + 1
		preview_dirty = TRUE
		return TRUE

	if(action == "set_preview_pref")
		var/value = params["value"]
		equip_preview_mob = 3
		if(value == "Naked")
			equip_preview_mob = 0
		else if(value == "Underwear")
			equip_preview_mob = 0
		else if(value == "Loadout")
			equip_preview_mob = 1
		else if(value == "Job Gear")
			equip_preview_mob = 2
		preview_dirty = TRUE
		return TRUE

	if(player_setup)
		. = player_setup.tgui_act(action, params, ui, state)
		if(.)
			preview_dirty = TRUE
		return .

	return FALSE

/datum/preferences/proc/open_setup_window(mob/user)
	if (!SScharacter_setup.initialized)
		return
	tgui_interact(user)

/datum/preferences/proc/update_setup_window(mob/user)
	SStgui.update_uis(src)

/datum/preferences/proc/process_link(mob/user, list/href_list)

	if(!user)	return
	if(isliving(user)) return

	if(href_list["preference"] == "open_whitelist_forum")
		if(config.forumurl)
			send_link(user, config.forumurl)
		else
			to_chat(user, SPAN_DANGER("The forum URL is not set in the server configuration."))
			return
	update_setup_window(usr)
	return 1

/datum/preferences/proc/copy_to(mob/living/carbon/human/character, is_preview_copy = FALSE)
	// Sanitizing rather than saving as someone might still be editing when copy_to occurs.
	player_setup.sanitize_setup()
	character.set_species(species)

	if(be_random_name)
		var/decl/cultural_info/culture = SSculture.get_culture(cultural_info[TAG_CULTURE])
		if(culture) real_name = culture.get_random_name(gender)

	character.fully_replace_character_name(real_name)

	character.gender = gender
	character.age = age
	character.b_type = b_type

	character.r_eyes = r_eyes
	character.g_eyes = g_eyes
	character.b_eyes = b_eyes

	character.h_style = h_style
	character.r_hair = r_hair
	character.g_hair = g_hair
	character.b_hair = b_hair

	character.f_style = f_style
	character.r_facial = r_facial
	character.g_facial = g_facial
	character.b_facial = b_facial

	character.r_skin = r_skin
	character.g_skin = g_skin
	character.b_skin = b_skin

	character.s_tone = s_tone
	character.s_base = s_base

	character.h_style = h_style
	character.f_style = f_style

	// Replace any missing limbs.
	for(var/name in BP_ALL_LIMBS)
		var/obj/item/organ/external/O = character.organs_by_name[name]
		if(!O && organ_data[name] != "amputated")
			var/list/organ_data = character.species.has_limbs[name]
			if(!islist(organ_data)) continue
			var/limb_path = organ_data["path"]
			O = new limb_path(character)

	// Destroy/cyborgize organs and limbs. The order is important for preserving low-level choices for robolimb sprites being overridden.
	for(var/name in BP_BY_DEPTH)
		var/status = organ_data[name]
		var/obj/item/organ/external/O = character.organs_by_name[name]
		if(!O)
			continue
		O.status = 0
		O.model = null
		if(status == "amputated")
			character.organs_by_name[O.organ_tag] = null
			character.organs -= O
			if(O.children) // This might need to become recursive.
				for(var/obj/item/organ/external/child in O.children)
					character.organs_by_name[child.organ_tag] = null
					character.organs -= child
					qdel(child)
			qdel(O)
		else if(status == "cyborg")
			if(rlimb_data[name])
				O.robotize(rlimb_data[name])
			else
				O.robotize()
		else //normal organ
			O.force_icon = initial(O.force_icon)
			O.SetName(initial(O.name))
			O.desc = initial(O.desc)

	//For species that don't care about your silly prefs
	character.species.handle_limbs_setup(character)
	character.pain_cache = null // limbs were just removed, reset or made robotic~
	if(!is_preview_copy)
		for(var/name in list(BP_HEART,BP_EYES,BP_BRAIN,BP_LUNGS,BP_LIVER,BP_KIDNEYS,BP_STOMACH))
			var/status = organ_data[name]
			if(!status)
				continue
			var/obj/item/organ/I = character.internal_organs_by_name[name]
			if(I)
				if(status == "assisted")
					I.mechassist()
				else if(status == "mechanical")
					I.robotize()

	QDEL_NULL_LIST(character.worn_underwear)
	character.worn_underwear = list()

	for(var/underwear_category_name in all_underwear)
		var/datum/category_group/underwear/underwear_category = GLOB.underwear.categories_by_name[underwear_category_name]
		if(underwear_category)
			var/underwear_item_name = all_underwear[underwear_category_name]
			var/datum/category_item/underwear/UWD = underwear_category.items_by_name[underwear_item_name]
			var/metadata = all_underwear_metadata[underwear_category_name]
			var/obj/item/underwear/UW = UWD.create_underwear(character, metadata)
			if(UW)
				UW.ForceEquipUnderwear(character, FALSE)
		else
			all_underwear -= underwear_category_name

	character.backpack_setup = new(backpack, backpack_metadata["[backpack]"])

	for(var/N in character.organs_by_name)
		var/obj/item/organ/external/O = character.organs_by_name[N]
		O.markings.Cut()

	for(var/M in body_markings)
		var/datum/sprite_accessory/marking/mark_datum = GLOB.body_marking_styles_list[M]
		var/mark_color = "[body_markings[M]]"

		for(var/BP in mark_datum.body_parts)
			var/obj/item/organ/external/O = character.organs_by_name[BP]
			if (O)
				O.markings[mark_datum] = mark_color

	character.force_update_limbs()
	character.update_mutations(0)
	character.update_body(0)
	character.update_underwear(0)
	character.update_hair(0)
	character.update_icons()

	if(is_preview_copy)
		return

	for(var/token in cultural_info)
		character.set_cultural_value(token, cultural_info[token], defer_language_update = TRUE)
	character.update_languages()
	for(var/lang in alternate_languages)
		character.add_language(lang)

	character.flavor_texts["general"] = flavor_texts["general"]
	character.flavor_texts["head"] = flavor_texts["head"]
	character.flavor_texts["face"] = flavor_texts["face"]
	character.flavor_texts["eyes"] = flavor_texts["eyes"]
	character.flavor_texts["torso"] = flavor_texts["torso"]
	character.flavor_texts["arms"] = flavor_texts["arms"]
	character.flavor_texts["hands"] = flavor_texts["hands"]
	character.flavor_texts["legs"] = flavor_texts["legs"]
	character.flavor_texts["feet"] = flavor_texts["feet"]

	character.public_record = public_record
	character.med_record = med_record
	character.sec_record = sec_record
	character.gen_record = gen_record
	character.exploit_record = exploit_record

	if(LAZYLEN(character.descriptors))
		for(var/entry in body_descriptors)
			character.descriptors[entry] = body_descriptors[entry]

	if(!character.isSynthetic())
		character.set_nutrition(rand(140,360))
		character.set_hydration(rand(140,360))

	if(!is_preview_copy)
		SSquirks.AssignQuirks(character, client)
		character.mood_datum = new /datum/mood(character)

/datum/preferences/proc/open_load_dialog(mob/user, details)
	var/dat  = list()
	dat += "<body>"
	dat += "<tt><center>"

	dat += "<b>Select a character slot to load</b><hr>"
	for(var/i=1, i<= config.character_slots, i++)
		var/name = (slot_names && slot_names[get_slot_key(i)]) || "Character[i]"
		if(i==default_slot)
			name = "<b>[name]</b>"
		dat += "<a href='byond://?src=\ref[src];changeslot=[i];[details?"details=1":""]'>[name]</a><br>"

	dat += "<hr>"
	dat += "</center></tt>"
	panel = new(user, "Character Slots", "Character Slots", 300, 390, src)
	panel.set_content(jointext(dat,null))
	panel.open()

/datum/preferences/proc/close_load_dialog(mob/user)
	if(panel)
		panel.close()
		panel = null
	close_browser(user, "window=saves")

/datum/preferences/proc/selected_jobs_titles(priority = JOB_PRIORITY_PICKED)
	. = list()
	if (priority & JOB_PRIORITY_HIGH)
		. |= job_high
	if (priority & JOB_PRIORITY_MEDIUM)
		. |= job_medium
	if (priority & JOB_PRIORITY_LOW)
		. |= job_low

/datum/preferences/proc/selected_jobs_list(priority = JOB_PRIORITY_PICKED)
	. = list()
	for (var/title in selected_jobs_titles(priority))
		var/datum/job/job = SSjobs.get_by_title(title)
		if (!job)
			continue
		. += job

/datum/preferences/proc/selected_jobs_assoc(priority = JOB_PRIORITY_PICKED)
	. = list()
	for (var/title in selected_jobs_titles(priority))
		var/datum/job/job = SSjobs.get_by_title(title)
		if (!job)
			continue
		.[title] = job

/datum/preferences/proc/for_each_selected_job(datum/callback/callback, priority = JOB_PRIORITY_LIKELY)
	. = list()
	if (!islist(priority))
		priority = selected_jobs_assoc(priority)
	for (var/title in priority)
		var/datum/job/job = priority[title]
		.[title] = callback.Invoke(job)

/datum/preferences/proc/for_each_selected_job_multi(list/callbacks, priority = JOB_PRIORITY_LIKELY)
	. = list()
	if (!islist(priority))
		priority = selected_jobs_assoc(priority)
	for (var/callback in callbacks)
		. += for_each_selected_job(callback, priority)
