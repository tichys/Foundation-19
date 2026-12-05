// Dressup via tgui: pick an outfit for a target mob from a searchable list
// instead of the old unsorted input() picker. Target selection stays in the
// right-click "Dressup" verb / Select equipment verb; this datum equips.

GLOBAL_DATUM_INIT(dressup_tgui_state, /datum/tgui_state/dressup_state, new)

/datum/tgui_state/dressup_state/can_use_tgui_topic(src_object, mob/user)
	if(check_rights(R_SPAWN, FALSE, user.client))
		return UI_INTERACTIVE
	return UI_CLOSE

/datum/dressup_menu
	/// The admin using the UI.
	var/client/ui_user
	/// The mob being dressed.
	var/mob/target
	/// Selected outfit typepath (key of outfits_decls_by_type_).
	var/selected_outfit
	/// Delete existing equipment before equipping.
	var/reset_equipment = TRUE
	/// Search filter for the outfit list.
	var/search = ""
	/// Outfit typepath -> preview asset URL (dummy human snapshot).
	var/list/preview_cache = list()
	/// Preview URL for the currently selected outfit.
	var/preview_url

/datum/dressup_menu/New(client/user, mob/candidate)
	ui_user = user
	target = candidate
	tgui_interact(user.mob)

/datum/dressup_menu/Destroy()
	target = null
	ui_user = null
	preview_cache = null
	preview_url = null
	return ..()

/client/var/datum/dressup_menu/dressup_menu

/// Entry point for the right-click Dressup verb and Select equipment verb.
/proc/dressup_menu_open(client/user, mob/candidate)
	if(!check_rights(R_SPAWN, FALSE, user))
		return
	if(!user.dressup_menu || QDELETED(user.dressup_menu))
		user.dressup_menu = new /datum/dressup_menu(user, candidate)
	else
		user.dressup_menu.target = candidate
		user.dressup_menu.tgui_interact(user.mob)

/datum/dressup_menu/tgui_state(mob/user)
	return GLOB.dressup_tgui_state // R_SPAWN only

/datum/dressup_menu/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DressupMenu", "Dressup", 520, 620)
		ui.open()

/datum/dressup_menu/tgui_static_data(mob/user)
	var/list/data = list()
	if(!outfits_decls_root_)
		init_outfit_decls()
	// Full catalog rides static data once; the JS filters it locally by
	// the search box so we never round-trip on every keystroke.
	data["outfits"] = list()
	for(var/decl/hierarchy/outfit/outfit as anything in outfits())
		data["outfits"] += list(list(
			"id" = "[outfit.type]",
			"name" = outfit.name,
		))
	return data

/datum/dressup_menu/tgui_data(mob/user, datum/tgui/ui)
	var/list/data = list()
	data["selected_outfit"] = "[selected_outfit]"
	data["reset_equipment"] = reset_equipment
	data["search"] = search
	data["target_name"] = target ? "[target.name] ([target.key])" : null
	data["target_alive"] = target ? !QDELETED(target) : FALSE
	data["preview_url"] = preview_url
	return data

/// Renders the selected outfit onto a throwaway dummy human and returns a
/// client-viewable asset URL (same pipeline as crew-record portraits).
/datum/dressup_menu/proc/update_preview()
	preview_url = null
	var/decl/hierarchy/outfit/outfit = outfits_decls_by_type_[selected_outfit]
	if(!outfit || !ui_user)
		return
	if(preview_cache[selected_outfit])
		preview_url = preview_cache[selected_outfit]
		return
	// Same pattern as crew records: loc-less dummy, equip, flatten, delete.
	// Some outfits runtime on a bare dummy (missing species data etc.) — a
	// failed preview must not error-spam the admin, just show a placeholder.
	var/mob/living/carbon/human/dummy = new()
	try
		outfit.equip(dummy)
	catch(var/exception/e)
		log_game("Dressup preview: outfit [outfit.type] failed to equip dummy: [e]")
		qdel(dummy)
		return
	preview_url = costly_icon2html(dummy, ui_user, TRUE)
	qdel(dummy)
	if(preview_url)
		preview_cache[selected_outfit] = preview_url

/datum/dressup_menu/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("select_outfit")
			var/type = text2path(params["outfit"])
			if(type && outfits_decls_by_type_[type])
				selected_outfit = type
				update_preview()
			return TRUE
		if("update_search")
			search = params["search"]
			return TRUE
		if("toggle_reset")
			reset_equipment = !reset_equipment
			return TRUE
		if("apply")
			var/type = selected_outfit
			var/decl/hierarchy/outfit/outfit = outfits_decls_by_type_[type]
			if(!outfit)
				to_chat(ui_user.mob, SPAN_WARNING("Select an outfit first."))
				return TRUE
			if(QDELETED(target) || !target)
				to_chat(ui_user.mob, SPAN_DANGER("The target mob has been deleted."))
				return TRUE
			// Ghosts spawn their prefs character first, matching the old flow.
			if(isghost(target))
				if(!target.client)
					target = new /mob/living/carbon/human(get_turf(target))
				else
					target = target.client.SpawnPrefsCharacter(get_turf(target))
			if(!ishuman(target))
				to_chat(ui_user.mob, SPAN_DANGER("Target is no longer a valid human."))
				return TRUE
			// The outfit's own flag decides default behavior; explicit
			// toggle overrides it either way.
			var/undress = reset_equipment
			dressup_human(target, outfit, undress)
			ui.close()
			return TRUE

	return TRUE
