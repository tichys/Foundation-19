var/datum/admin_secrets/admin_secrets = new()

/datum/admin_secrets
	var/list/datum/admin_secret_category/categories
	var/list/datum/admin_secret_item/items

/datum/admin_secrets/New()
	..()
	categories = init_subtypes(/datum/admin_secret_category)
	items = list()
	var/list/category_assoc = list()
	for(var/datum/admin_secret_category/category in categories)
		category_assoc[category.type] = category

	for(var/item_type in (typesof(/datum/admin_secret_item) - /datum/admin_secret_item))
		var/datum/admin_secret_item/secret_item = item_type
		if(!initial(secret_item.name))
			continue

		var/datum/admin_secret_item/item = new item_type()
		var/datum/admin_secret_category/category = category_assoc[item.category]
		dd_insertObjectList(category.items, item)
		items += item

//
// Secret Item Category - Each subtype is a category for organizing secret commands.
//
/datum/admin_secret_category
	var/name = ""
	var/desc = ""
	var/list/datum/admin_secret_item/items

/datum/admin_secret_category
	items = list()

/datum/admin_secret_category/proc/can_view(mob/user)
	for(var/datum/admin_secret_item/item in items)
		if(item.can_view(user))
			return 1
	return 0

//
// Secret Item Datum - Each subtype is a command on the secrets panel.
// 	Override execute() with the implementation of the command.
//
/datum/admin_secret_item
	var/name = ""
	var/category = null
	var/log = 1
	var/feedback = 1
	var/permissions = R_HOST
	var/warn_before_use = 0

/datum/admin_secret_item/dd_SortValue()
	return "[name]"

/datum/admin_secret_item/proc/name()
	return name

/datum/admin_secret_item/proc/can_view(mob/user)
	return check_rights(permissions, 0, user)

/datum/admin_secret_item/proc/can_execute(mob/user)
	if(can_view(user))
		if(!warn_before_use || alert("Execute the command '[name]'?[istext(warn_before_use) ? " [warn_before_use]" : ""]", name, "No","Yes") == "Yes")
			return can_view(user)
	return FALSE

/datum/admin_secret_item/proc/execute(mob/user)
	if(!can_execute(user))
		return FALSE

	if(log)
		log_and_message_staff("used secret '[name]'", user)
	if(feedback)
		SSstatistics.add_field("admin_secrets_used",1)
		SSstatistics.add_field_details("admin_secrets_used","[name]")
	. = TRUE
	do_execute(user)

/datum/admin_secret_item/proc/do_execute(mob/user)
	return

/datum/admin_secret_item/Topic()
	. = ..()
	return !. && !can_execute(usr)

/*************************
* Pre-defined categories *
*************************/
/datum/admin_secret_category/admin_secrets
	name = "Admin Secrets"

/datum/admin_secret_category/debug
	name = "Debug Tools"

/datum/admin_secret_category/investigation
	name = "Investigation"

/datum/admin_secret_category/fun_secrets
	name = "Fun Secrets"

/*************************
* Pre-defined base items *
*************************/
/datum/admin_secret_item/admin_secret
	category = /datum/admin_secret_category/admin_secrets
	log = 0
	permissions = R_ADMIN

/datum/admin_secret_item/debug
	category = /datum/admin_secret_category/debug
	log = 1
	permissions = R_DEBUG

/datum/admin_secret_item/investigation
	category = /datum/admin_secret_category/investigation
	log = 0
	permissions = R_ADMIN|R_MOD

/datum/admin_secret_item/fun_secret
	category = /datum/admin_secret_category/fun_secrets
	permissions = R_FUN
	warn_before_use = 1

/datum/admin_secrets_menu
	var/datum/admin_secret_category/active_category

/datum/admin_secrets_menu/New(mob/user, datum/admin_secret_category/category)
	active_category = category
	tgui_interact(user)

/datum/admin_secrets_menu/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/admin_secrets_menu/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AdminSecrets", "Secrets", 560, 520)
		ui.open()

/datum/admin_secrets_menu/tgui_data(mob/user)
	var/list/data = list()
	var/list/categories = list()
	for(var/datum/admin_secret_category/category in admin_secrets.categories)
		if(!category.can_view(user))
			continue
		categories += list(list("name" = category.name, "ref" = "\ref[category]"))
	data["categories"] = categories
	if(istype(active_category) && active_category.can_view(user))
		data["active_name"] = active_category.name
		data["active_desc"] = active_category.desc
		var/list/items = list()
		for(var/datum/admin_secret_item/item in active_category.items)
			if(!item.can_view(user))
				continue
			items += list(list("name" = item.name(), "ref" = "\ref[item]"))
		data["items"] = items
	else
		data["active_name"] = null
		data["active_desc"] = null
		data["items"] = list()
	return data

/datum/admin_secrets_menu/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("category")
			var/datum/admin_secret_category/category = locate(params["ref"]) in admin_secrets.categories
			if(category && category.can_view(usr))
				active_category = category
			return TRUE
		if("execute")
			var/datum/admin_secret_item/item = locate(params["ref"]) in admin_secrets.items
			if(item)
				item.execute(usr)
			return TRUE
	return FALSE
