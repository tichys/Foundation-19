SUBSYSTEM_DEF(supply_trading)
	name = "Supply Trading"
	flags = SS_NO_FIRE

	var/list/trade_offers = list()
	var/list/completed_trades = list()
	var/total_trades = 0

/datum/controller/subsystem/supply_trading/proc/post_offer(mob/living/carbon/human/offerer, offer_item, request_item, offer_qty, request_qty, department)
	if(!ishuman(offerer) || !offer_item || !request_item)
		return FALSE
	offer_qty = max(1, offer_qty || 1)
	request_qty = max(1, request_qty || 1)
	var/offer_id = "trade_[world.time]_[offerer.ckey]"
	trade_offers += list(list(
		"id" = offer_id,
		"offerer" = offerer.real_name,
		"department" = department || "Science",
		"offer_item" = offer_item,
		"request_item" = request_item,
		"offer_quantity" = offer_qty,
		"request_quantity" = request_qty,
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	to_chat(offerer, SPAN_NOTICE("Trade offer posted: [offer_qty]x [offer_item] for [request_qty]x [request_item]."))
	return TRUE

/datum/controller/subsystem/supply_trading/proc/accept_offer(offer_id, mobile)
	if(!offer_id)
		return FALSE
	for(var/i in 1 to length(trade_offers))
		var/list/o = trade_offers[i]
		if(o["id"] == offer_id)
			trade_offers.Cut(i, i + 1)
			completed_trades += list(o)
			total_trades++
			if(SSdepartment_reputation)
				SSdepartment_reputation.adjust_reputation("Science", 2, "trade_completed")
				SSdepartment_reputation.adjust_reputation("Supply", 2, "trade_completed")
			var/i_offer = o["offer_quantity"]
			var/i_offer_item = o["offer_item"]
			var/i_request = o["request_quantity"]
			var/i_request_item = o["request_item"]
			goi_notify("trading_offer_accepted", list("user" = mobile))
			if(ishuman(mobile))
				to_chat(mobile, SPAN_NOTICE("You accepted a trade: [i_offer]x [i_offer_item] for [i_request]x [i_request_item]."))
			return TRUE
	return FALSE

/datum/controller/subsystem/supply_trading/proc/cancel_offer(offer_id, mobile)
	if(!offer_id)
		return FALSE
	for(var/i in 1 to length(trade_offers))
		var/list/o = trade_offers[i]
		if(o["id"] == offer_id)
			trade_offers.Cut(i, i + 1)
			if(ishuman(mobile))
				to_chat(mobile, SPAN_NOTICE("Trade offer cancelled."))
			return TRUE
	return FALSE

/datum/computer_file/program/trading_post
	filename = "trading_post"
	filedesc = "Trading Post"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Post and accept inter-department trade offers for supplies and anomalous materials."
	size = 3
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	tgui_id = "TradingPost"

/datum/computer_file/program/trading_post/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/offers = list()
	for(var/list/offer in SSsupply_trading.trade_offers)
		offers += list(list(
			"id" = offer["id"],
			"offerer" = offer["offerer"],
			"department" = offer["department"],
			"offer_item" = offer["offer_item"],
			"request_item" = offer["request_item"],
			"offer_quantity" = offer["offer_quantity"],
			"request_quantity" = offer["request_quantity"],
			"time" = offer["time"],
		))
	data["offers"] = offers
	data["completed_trades"] = min(length(SSsupply_trading.completed_trades), 20)
	data["total_trades"] = SSsupply_trading.total_trades
	return data

/datum/computer_file/program/trading_post/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	switch(action)
		if("post_offer")
			var/offer_item = input(H, "Item you are offering:", "Trading Post") as text|null
			if(!offer_item)
				return TRUE
			var/request_item = input(H, "Item you want in return:", "Trading Post") as text|null
			if(!request_item)
				return TRUE
			var/offer_qty = input(H, "Quantity offered:", "Trading Post", 1) as num|null
			var/request_qty = input(H, "Quantity requested:", "Trading Post", 1) as num|null
			SSsupply_trading.post_offer(H, offer_item, request_item, offer_qty, request_qty, "Science")
			. = TRUE
		if("accept_offer")
			SSsupply_trading.accept_offer(params["offer_id"], H)
			. = TRUE
		if("cancel_offer")
			SSsupply_trading.cancel_offer(params["offer_id"], H)
			. = TRUE
	return TRUE
