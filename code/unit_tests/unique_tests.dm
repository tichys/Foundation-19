/datum/unit_test/cable_colors_shall_be_unique
	name = "UNIQUENESS: Cable Colors Shall Be Unique"

/datum/unit_test/cable_colors_shall_be_unique/start_test()
	var/list/names = list()
	var/list/colors = list()

	var/index = 0
	for(var/color_name in GLOB.possible_cable_colours)
		group_by(names, color_name, index)
		group_by(colors, GLOB.possible_cable_colours[color_name], index)
		index++

	var/number_of_issues = number_of_issues(names, "Names")
	number_of_issues += number_of_issues(colors, "Colors")

	if(number_of_issues)
		fail("[number_of_issues] issues with cable colors found.")
	else
		pass("All cable colors are unique.")

	return TRUE

/datum/unit_test/research_designs_shall_be_unique
	name = "UNIQUENESS: Research Designs Shall Be Unique"

/datum/unit_test/research_designs_shall_be_unique/start_test()
	var/list/ids = list()
	var/list/build_paths = list()

	for(var/design_type in subtypesof(/datum/design))
		var/datum/design/design = design_type
		if(initial(design.id) == "id")
			continue

		group_by(ids, initial(design.id), design)
		group_by(build_paths, initial(design.build_path), design)

	var/number_of_issues = number_of_issues(ids, "IDs")
	number_of_issues += number_of_issues(build_paths, "Build Paths")

	if(number_of_issues)
		fail("[number_of_issues] issues with research designs found.")
	else
		pass("All research designs are unique.")

	return TRUE

/datum/unit_test/player_preferences_shall_have_unique_key
	name = "UNIQUENESS: Player Preferences Shall Be Unique"

/datum/unit_test/player_preferences_shall_have_unique_key/start_test()
	var/list/preference_keys = list()

	for(var/cp in get_client_preferences())
		var/datum/client_preference/client_pref = cp
		group_by(preference_keys, client_pref.key, client_pref)

	var/number_of_issues = number_of_issues(preference_keys, "Keys")
	if(number_of_issues)
		fail("[number_of_issues] issues with player preferences found.")
	else
		pass("All player preferences have unique keys.")
	return TRUE

/datum/unit_test/access_datums_shall_be_unique
	name = "UNIQUENESS: Access Datums Shall Be Unique"

/datum/unit_test/access_datums_shall_be_unique/start_test()
	var/list/access_ids = list()
	var/list/access_descs = list()

	for(var/a in get_all_access_datums())
		var/datum/access/access = a
		group_by(access_ids, access.id, access)
		group_by(access_descs, access.desc, access)

	var/number_of_issues = number_of_issues(access_ids, "Ids")
	number_of_issues += number_of_issues(access_descs, "Descriptions")
	if(number_of_issues)
		fail("[number_of_issues] issue\s with access datums found.")
	else
		pass("All access datums are unique.")
	return TRUE

/* I don't particularily care, plus this gets in the way of map specific job outfits for no real reason
/datum/unit_test/outfit_datums_shall_have_unique_names
	name = "UNIQUENESS: Outfit Datums Shall Have Unique Names"

/datum/unit_test/outfit_datums_shall_have_unique_names/start_test()
	var/list/outfits_by_name = list()

	for(var/a in outfits())
		var/decl/hierarchy/outfit/outfit = a
		group_by(outfits_by_name, outfit.name, outfit.type)

	var/number_of_issues = number_of_issues(outfits_by_name, "Names")
	if(number_of_issues)
		fail("[number_of_issues] issue\s with outfit datums found.")
	else
		pass("All outfit datums have unique names.")
	return TRUE
*/

/datum/unit_test/languages_shall_have_unique_names
	name = "UNIQUENESS: Languages Shall Have Unique Names"

/datum/unit_test/languages_shall_have_unique_names/start_test()
	var/list/languages_by_name = list()

	for(var/lt in subtypesof(/datum/language))
		var/datum/language/l = lt
		group_by(languages_by_name, initial(l.name), lt)

	var/number_of_issues = number_of_issues(languages_by_name, "Language Names")
	if(number_of_issues)
		fail("[number_of_issues] issue\s with language datums found.")
	else
		pass("All languages datums have unique names.")
	return TRUE

/datum/unit_test/languages_shall_have_no_or_unique_keys
	name = "UNIQUENESS: Languages Shall Have No or Unique Keys"

/datum/unit_test/languages_shall_have_no_or_unique_keys/start_test()
	var/list/languages_by_key = list()

	for(var/lt in subtypesof(/datum/language))
		var/datum/language/l = lt
		var/language_key = initial(l.key)
		if(!language_key)
			continue

		group_by(languages_by_key, language_key, lt)

	var/number_of_issues = number_of_issues(languages_by_key, "Language Keys")
	if(number_of_issues)
		fail("[number_of_issues] issue\s with language datums found.")
	else
		pass("All languages datums have unique keys.")
	return TRUE

/datum/unit_test/outfit_backpacks_shall_have_unique_names
	name = "UNIQUENESS: Outfit Backpacks Shall Have Unique Names"

/datum/unit_test/outfit_backpacks_shall_have_unique_names/start_test()
	var/list/backpacks_by_name = list()

	var/bos = decls_repository.get_decls_of_subtype(/decl/backpack_outfit)
	for(var/bo in bos)
		var/decl/backpack_outfit/backpack_outfit = bos[bo]
		group_by(backpacks_by_name, backpack_outfit.name, backpack_outfit)

	var/number_of_issues = number_of_issues(backpacks_by_name, "Outfit Backpack Names")
	if(number_of_issues)
		fail("[number_of_issues] duplicate outfit backpacks\s found.")
	else
		pass("All outfit backpacks have unique names.")
	return TRUE

/datum/unit_test/space_suit_modifiers_shall_have_unique_names
	name = "UNIQUENESS: Space Suit Modifiers Shall Have Unique Names"

/datum/unit_test/space_suit_modifiers_shall_have_unique_names/start_test()
	var/list/space_suit_modifiers_by_name = list()

	var/sss = decls_repository.get_decls_of_subtype(/decl/item_modifier/space_suit)
	for(var/ss in sss)
		var/decl/item_modifier/space_suit/space_suit_modifier = sss[ss]
		group_by(space_suit_modifiers_by_name, space_suit_modifier.name, space_suit_modifier)

	var/number_of_issues = number_of_issues(space_suit_modifiers_by_name, "Space Suit Modifier Names")
	if(number_of_issues)
		fail("[number_of_issues] duplicate space suit modifier\s found.")
	else
		pass("All space suit modifiers have unique names.")
	return TRUE

/datum/unit_test/decls_shall_have_unique_uids
	name = "UNIQUENESS: Decls Shall Have Unique UIDs"

/datum/unit_test/decls_shall_have_unique_uids/start_test()
	var/list/decls_by_uid = list()
	var/missing_uids = 0

	for(var/decl_type in subtypesof(/decl))
		var/decl/decl_proto = decl_type
		var/decl_uid = initial(decl_proto.uid)
		// the type that sets DECL_FLAG_MANDATORY_UID is the prototype; only its subtypes need a uid~
		var/decl/parent_proto = type2parent(decl_type)
		if(isnull(decl_uid))
			if((initial(decl_proto.decl_flags) & DECL_FLAG_MANDATORY_UID) && (initial(parent_proto.decl_flags) & DECL_FLAG_MANDATORY_UID))
				log_bad("[decl_type] has DECL_FLAG_MANDATORY_UID but no uid.")
				missing_uids++
			continue
		if(!istext(decl_uid) || !length(decl_uid))
			log_bad("[decl_type] has a uid that is not a non-empty string.")
			missing_uids++
			continue
		group_by(decls_by_uid, decl_uid, "[decl_type]")

	var/number_of_issues = number_of_issues(decls_by_uid, "Decl UIDs") + missing_uids
	if(number_of_issues)
		fail("[number_of_issues] decl uid issue\s found.")
	else
		pass("All decl uids are unique and every mandatory decl has one.")
	return TRUE

/datum/unit_test/proc/number_of_issues(list/entries, type, feedback = /decl/noi_feedback)
	var/issues = 0
	for(var/key in entries)
		var/list/values = entries[key]
		if(values.len > 1)
			var/decl/noi_feedback/noif = decls_repository.get_decl(feedback)
			noif.print(src, type, key, values)
			issues++

	return issues

/decl/noi_feedback/proc/priv_print(datum/unit_test/ut, type, key, output_text)
	ut.log_bad("[type] - [key] - The following entries have the same value: [output_text]")

/decl/noi_feedback/proc/print(datum/unit_test/ut, type, key, list/entries)
	priv_print(ut, type, key, english_list(entries))

/decl/noi_feedback/detailed/print(datum/unit_test/ut, type, key, list/entries)
	var/list/pretty_print = list()
	pretty_print += ""
	for(var/entry in entries)
		pretty_print += log_info_line(entry)
	priv_print(ut, type, key, jointext(pretty_print, "\n"))
