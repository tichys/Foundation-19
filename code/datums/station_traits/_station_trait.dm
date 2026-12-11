///Base class of station traits. These are used to influence rounds in one way or the other by influencing the levers of the station.
/datum/station_trait
	///Name of the trait
	var/name = "unnamed station trait"
	///The type of this trait. Used to classify how this trait influences the station
	var/trait_type = STATION_TRAIT_NEUTRAL
	///Whether or not this trait uses process()
	var/trait_processes = FALSE
	///Chance relative to other traits of its type to be picked
	var/weight = 10
	///Does this trait show in the centcom report?
	var/show_in_report = FALSE
	///What message to show in the centcom report?
	var/report_message
	///What traits are incompatible with this one?
	var/blacklist
	///Whether admins can safely undo this trait mid-round via revert().
	var/can_revert = FALSE


/datum/station_trait/New()
	. = ..()
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(on_round_start)))
	if(trait_processes)
		START_PROCESSING(SSstation, src)

///Proc ran when round starts. Use this for roundstart effects.
/datum/station_trait/proc/on_round_start()
	return

///type of info the roundstart report has on this trait, if any.
/datum/station_trait/proc/get_report()
	return "[name] - [report_message]"

///Undo this trait's effects. Only called if can_revert is TRUE.
/datum/station_trait/proc/revert()
	return

///Human-readable label for a trait_type constant.
/proc/station_trait_type_name(trait_type)
	switch(trait_type)
		if(STATION_TRAIT_POSITIVE)
			return "Positive"
		if(STATION_TRAIT_NEGATIVE)
			return "Negative"
		else
			return "Neutral"

///Admin panel that lists the round's active station traits and allows
///reverting any trait that has opted into can_revert.
/datum/station_traits_panel/tgui_state(mob/user)
	return GLOB.always_tgui_state

/datum/station_traits_panel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "StationTraitsPanel")
		ui.open()

/datum/station_traits_panel/tgui_data(mob/user)
	var/list/current = list()
	for(var/datum/station_trait/T in SSstation.station_traits)
		current += list(list(
			"name" = T.name,
			"type" = station_trait_type_name(T.trait_type),
			"can_revert" = T.can_revert,
			"ref" = "\ref[T]",
		))
	return list("current_traits" = current)

/datum/station_traits_panel/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!check_rights(R_FUN, FALSE, usr?.client))
		return TRUE
	if(action == "revert")
		var/ref = params["ref"]
		for(var/datum/station_trait/T in SSstation.station_traits)
			if("\ref[T]" != ref)
				continue
			if(!T.can_revert)
				return TRUE
			T.revert()
			SSstation.station_traits -= T
			log_admin("[key_name(usr)] reverted the station trait [T.name] ([T.type]).")
			message_admins("[key_name_admin(usr)] reverted the station trait [T.name].")
			return TRUE
	return FALSE

/client/proc/station_traits_panel()
	set name = "Modify Station Traits"
	set category = "Admin"
	if(!check_rights(R_FUN, FALSE))
		return
	var/static/datum/station_traits_panel/panel = new
	panel.tgui_interact(mob)
