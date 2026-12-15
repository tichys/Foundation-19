/client/proc/edit_admin_permissions()
	set category = "Admin"
	set name = "Permissions Panel"
	set desc = "Edit admin permissions"
	if(!check_rights(R_PERMISSIONS))	return
	usr.client.holder.edit_admin_permissions()

/datum/admins/proc/edit_admin_permissions()
	if(!check_rights(R_PERMISSIONS))	return
	new /datum/admin_permissions(usr)

/datum/admins/proc/log_admin_rank_modification(adm_ckey, new_rank)
	if(config.admin_legacy_system)	return

	if(!usr.client)
		return

	if(!usr.client.holder || !(usr.client.holder.rights & R_PERMISSIONS))
		to_chat(usr, SPAN_WARNING("You do not have permission to do this!"))
		return

	if(!SSdbcore.Connect())
		to_chat(usr, SPAN_WARNING("Failed to establish database connection"))
		return

	if(!adm_ckey || !new_rank)
		return

	adm_ckey = ckey(adm_ckey)

	if(!adm_ckey)
		return

	if(!istext(adm_ckey) || !istext(new_rank))
		return

	var/datum/db_query/select_query = SSdbcore.NewQuery("SELECT id FROM erro_admin WHERE ckey = '[adm_ckey]'")
	select_query.Execute()

	var/new_admin = 1
	var/admin_id
	while(select_query.NextRow())
		new_admin = 0
		admin_id = text2num(select_query.item[1])

	qdel(select_query)
	if(new_admin)
		var/datum/db_query/insert_query = SSdbcore.NewQuery("INSERT INTO `erro_admin` (`id`, `ckey`, `adminrank`, `adminlevel`, `flags`) VALUES (null, '[adm_ckey]', '[new_rank]', -1, 0)")
		insert_query.Execute()
		var/datum/db_query/log_query = SSdbcore.NewQuery("INSERT INTO `erro_admin_log` (`id` ,`datetime` ,`adminckey` ,`adminip` ,`log` ) VALUES (NULL , NOW( ) , '[usr.ckey]', '[usr.client.address]', 'Added new admin [adm_ckey] to rank [new_rank]');")
		log_query.Execute()
		to_chat(usr, SPAN_NOTICE("New admin added."))
		qdel(insert_query)
		qdel(log_query)
	else
		if(!isnull(admin_id) && isnum(admin_id))
			var/datum/db_query/insert_query = SSdbcore.NewQuery("UPDATE `erro_admin` SET adminrank = '[new_rank]' WHERE id = [admin_id]")
			insert_query.Execute()
			var/datum/db_query/log_query = SSdbcore.NewQuery("INSERT INTO `erro_admin_log` (`id` ,`datetime` ,`adminckey` ,`adminip` ,`log` ) VALUES (NULL , NOW( ) , '[usr.ckey]', '[usr.client.address]', 'Edited the rank of [adm_ckey] to [new_rank]');")
			log_query.Execute()
			to_chat(usr, SPAN_NOTICE("Admin rank changed."))
			qdel(insert_query)
			qdel(log_query)

/datum/admins/proc/log_admin_permission_modification(adm_ckey, new_permission)
	if(config.admin_legacy_system)	return

	if(!usr.client)
		return

	if(!usr.client.holder || !(usr.client.holder.rights & R_PERMISSIONS))
		to_chat(usr, SPAN_WARNING("You do not have permission to do this!"))
		return

	if(!SSdbcore.Connect())
		to_chat(usr, SPAN_WARNING("Failed to establish database connection"))
		return

	if(!adm_ckey || !new_permission)
		return

	adm_ckey = ckey(adm_ckey)

	if(!adm_ckey)
		return

	if(istext(new_permission))
		new_permission = text2num(new_permission)

	if(!istext(adm_ckey) || !isnum(new_permission))
		return

	var/datum/db_query/select_query = SSdbcore.NewQuery("SELECT id, flags FROM erro_admin WHERE ckey = '[adm_ckey]'")
	select_query.Execute()

	var/admin_id
	var/admin_rights
	while(select_query.NextRow())
		admin_id = text2num(select_query.item[1])
		admin_rights = text2num(select_query.item[2])

	qdel(select_query)
	if(!admin_id)
		return

	if(admin_rights & new_permission) //This admin already has this permission, so we are removing it.
		var/datum/db_query/insert_query = SSdbcore.NewQuery("UPDATE `erro_admin` SET flags = [admin_rights & ~new_permission] WHERE id = [admin_id]")
		insert_query.Execute()
		var/datum/db_query/log_query = SSdbcore.NewQuery("INSERT INTO `erro_admin_log` (`id` ,`datetime` ,`adminckey` ,`adminip` ,`log` ) VALUES (NULL , NOW( ) , '[usr.ckey]', '[usr.client.address]', 'Removed permission [rights2text(new_permission)] (flag = [new_permission]) to admin [adm_ckey]');")
		log_query.Execute()
		to_chat(usr, SPAN_NOTICE("Permission removed."))
		qdel(insert_query)
		qdel(log_query)
	else //This admin doesn't have this permission, so we are adding it.
		var/datum/db_query/insert_query = SSdbcore.NewQuery("UPDATE `erro_admin` SET flags = '[admin_rights | new_permission]' WHERE id = [admin_id]")
		insert_query.Execute()
		var/datum/db_query/log_query = SSdbcore.NewQuery("INSERT INTO `erro_admin_log` (`id` ,`datetime` ,`adminckey` ,`adminip` ,`log` ) VALUES (NULL , NOW( ) , '[usr.ckey]', '[usr.client.address]', 'Added permission [rights2text(new_permission)] (flag = [new_permission]) to admin [adm_ckey]')")
		log_query.Execute()
		to_chat(usr, SPAN_NOTICE("Permission added."))
		qdel(insert_query)
		qdel(log_query)

/datum/admin_permissions/New(mob/user)
	tgui_interact(user)

/datum/admin_permissions/tgui_state(mob/user)
	return GLOB.admin_tgui_state

/datum/admin_permissions/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AdminPermissions", "Permissions Panel", 640, 700)
		ui.open()

/datum/admin_permissions/tgui_data(mob/user)
	var/list/data = list()
	var/list/admins = list()
	for(var/adm_ckey in GLOB.admin_datums)
		var/datum/admins/D = GLOB.admin_datums[adm_ckey]
		if(!D)
			continue
		var/rt = rights2text(D.rights, " ")
		if(!rt)
			rt = "*none*"
		admins += list(list("ckey" = adm_ckey, "rank" = D.rank ? D.rank : "*none*", "rights" = rt, "flags" = D.rights))
	data["admins"] = admins
	var/list/ranks = list()
	if(admin_ranks.len)
		for(var/r in admin_ranks)
			ranks += r
	else
		ranks = list("Game Master","Game Admin","Trial Admin","Admin Observer")
	data["ranks"] = ranks
	var/list/permissions = list()
	for(var/i = 1, i <= R_MAXPERMISSION, i <<= 1)
		permissions += list(list("name" = rights2text(i), "value" = i))
	data["permissions"] = permissions
	return data

/datum/admin_permissions/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!check_rights(R_PERMISSIONS))
		return TRUE
	var/datum/admins/holder = usr.client ? usr.client.holder : null
	switch(action)
		if("add")
			var/new_ckey = ckey(params["ckey"])
			if(!new_ckey)
				return TRUE
			if(new_ckey in GLOB.admin_datums)
				to_chat(usr, SPAN_WARNING("[new_ckey] is already an admin."))
				return TRUE
			var/new_rank = params["rank"]
			if(!new_rank)
				new_rank = "Administrator"
			var/rights = 0
			if(config.admin_legacy_system)
				new_rank = ckeyEx(new_rank)
				if(admin_ranks.len)
					if(new_rank in admin_ranks)
						rights = admin_ranks[new_rank]
					else
						admin_ranks[new_rank] = 0
			var/datum/admins/D = new /datum/admins(new_rank, rights, new_ckey)
			var/client/C = GLOB.ckey_directory[new_ckey]
			D.associate(C)
			if(C)
				to_chat(C, "[key_name_admin(usr)] has set your admin rank to: [new_rank].")
			message_staff("[key_name_admin(usr)] added [new_ckey] as admin rank [new_rank]")
			log_admin("[key_name(usr)] added [new_ckey] as admin rank [new_rank]")
			if(holder)
				holder.log_admin_rank_modification(new_ckey, new_rank)
			SStgui.update_uis(src)
			return TRUE
		if("remove")
			var/adm_ckey = ckey(params["ckey"])
			var/datum/admins/D = GLOB.admin_datums[adm_ckey]
			if(!D)
				return TRUE
			if(alert(usr, "Are you sure you want to remove [adm_ckey]?", "Message", "Yes", "Cancel") != "Yes")
				return TRUE
			GLOB.admin_datums -= adm_ckey
			D.disassociate()
			message_staff("[key_name_admin(usr)] removed [adm_ckey] from the admins list")
			log_admin("[key_name(usr)] removed [adm_ckey] from the admins list")
			if(holder)
				holder.log_admin_rank_modification(adm_ckey, "Removed")
			SStgui.update_uis(src)
			return TRUE
		if("rank")
			var/adm_ckey = ckey(params["ckey"])
			var/new_rank = params["rank"]
			if(!adm_ckey || !new_rank)
				return TRUE
			var/datum/admins/D = GLOB.admin_datums[adm_ckey]
			var/rights = D ? D.rights : 0
			if(config.admin_legacy_system)
				new_rank = ckeyEx(new_rank)
				if(admin_ranks.len)
					if(new_rank in admin_ranks)
						rights = admin_ranks[new_rank]
					else
						admin_ranks[new_rank] = 0
			if(D)
				D.disassociate()
				D.rank = new_rank
				D.rights = rights
			else
				D = new /datum/admins(new_rank, rights, adm_ckey)
			var/client/C = GLOB.ckey_directory[adm_ckey]
			D.associate(C)
			if(C)
				to_chat(C, "[key_name_admin(usr)] has set your admin rank to: [new_rank].")
			message_staff("[key_name_admin(usr)] edited the admin rank of [adm_ckey] to [new_rank]")
			log_admin("[key_name(usr)] edited the admin rank of [adm_ckey] to [new_rank]")
			if(holder)
				holder.log_admin_rank_modification(adm_ckey, new_rank)
			SStgui.update_uis(src)
			return TRUE
		if("permission")
			var/adm_ckey = ckey(params["ckey"])
			var/datum/admins/D = GLOB.admin_datums[adm_ckey]
			if(!D)
				return TRUE
			var/flag = text2num(params["flag"])
			if(!flag)
				return TRUE
			D.rights ^= flag
			var/client/C = GLOB.ckey_directory[adm_ckey]
			if(C)
				to_chat(C, "[key_name_admin(usr)] has toggled your permission: [rights2text(flag)].")
			message_staff("[key_name_admin(usr)] toggled the [rights2text(flag)] permission of [adm_ckey]")
			log_admin("[key_name(usr)] toggled the [rights2text(flag)] permission of [adm_ckey]")
			if(holder)
				holder.log_admin_permission_modification(adm_ckey, flag)
			SStgui.update_uis(src)
			return TRUE
	return FALSE
