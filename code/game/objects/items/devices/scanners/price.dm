/obj/item/device/scanner/price
	name = "price scanner"
	desc = "Using an up-to-date database of various costs and prices, this device estimates the market price of an item up to 0.001% accuracy. It also flags cargo bounties an item can satisfy."
	icon_state = "price_scanner"
	origin_tech = list(TECH_MATERIAL = 6, TECH_MAGNET = 4)
	scan_sound = 'sounds/effects/checkout.ogg'
	/// Structured results for the tgui readout: name, value, amount, matching bounties.
	var/list/scan_list = list()

/obj/item/device/scanner/price/is_valid_scan_target(atom/movable/target)
	return !!get_value(target)

/obj/item/device/scanner/price/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ExportScanner", "Export Scanner")
		ui.open()

/obj/item/device/scanner/price/tgui_data(mob/user)
	return list(
		"items" = scan_list,
		"currency" = GLOB.using_map.local_currency_name,
	)

/obj/item/device/scanner/price/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(action == "clear")
		scan_data = null
		scan_title = null
		scan_list = list()
		return TRUE
	if(..())
		return TRUE
	return FALSE

/obj/item/device/scanner/price/scan(atom/movable/target, mob/user)
	scan_title = "Price estimations"
	var/value = get_value(target)
	var/amount = 1
	if(istype(target, /obj/item/stack))
		var/obj/item/stack/S = target
		amount = S.get_amount()
	var/data = "\The [target]: [value] [GLOB.using_map.local_currency_name]"
	if(!scan_data)
		scan_data = data
	else
		scan_data += "<br>[data]"
	user.show_message(data)

	scan_list += list(list(
		"name" = "[target]",
		"value" = value,
		"amount" = amount,
		"bounties" = bounties_for(target),
	))

/// Active export bounties this item can contribute to.
/obj/item/device/scanner/price/proc/bounties_for(atom/A)
	var/list/matches = list()
	for(var/datum/bounty/B in SSsupply.active_bounties)
		if(!istype(A, B.required_type))
			continue
		matches += list(list(
			"name" = B.name,
			"remaining" = max(B.required_amount - B.progress, 0),
			"reward" = B.reward,
		))
	return matches
