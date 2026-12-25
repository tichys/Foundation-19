SUBSYSTEM_DEF(supply_contracts)
	name = "Supply Contracts"
	flags = SS_NO_FIRE

	var/list/active_contracts = list()
	var/list/contract_history = list()
	var/total_contracts_signed = 0
	var/list/supply_bonuses = list()

/datum/controller/subsystem/supply_contracts/proc/generate_contract_offer()
	var/list/suppliers = list("Prometheus Labs", "Serpent's Hand Black Market", "Marshall, Carter & Dark", "Foundation Logistics Hub", "Wilson's Wildlife Solutions", "Dr. Wondertainment Co.", "Anderson Robotics", "Global Occult Coalition Supply")
	var/list/goods = list("Medical Supplies", "Engineering Materials", "Security Equipment", "Anomalous Samples", "Research Equipment", "Ration Packs", "Construction Materials", "Electronic Components")
	var/supplier = pick(suppliers)
	var/good = pick(goods)
	var/quantity = rand(1, 5)
	var/cost = quantity * rand(5, 15)
	var/duration = (5 + rand(1, 10)) MINUTES
	var/contract_id = "contract_[world.time]"
	active_contracts[contract_id] = list(
		"id" = contract_id,
		"supplier" = supplier,
		"good" = good,
		"quantity" = quantity,
		"cost" = cost,
		"duration" = duration,
		"signed" = FALSE,
		"start_time" = world.time,
		"signed_by" = null,
		"bonus_type" = get_bonus_type(good),
		"bonus_value" = rand(5, 20),
	)
	return contract_id

/datum/controller/subsystem/supply_contracts/proc/get_bonus_type(good)
	switch(good)
		if("Medical Supplies")
			return "medical"
		if("Engineering Materials")
			return "engineering"
		if("Security Equipment")
			return "security"
		if("Anomalous Samples")
			return "research"
		if("Research Equipment")
			return "research"
		if("Ration Packs")
			return "service"
		if("Construction Materials")
			return "engineering"
		if("Electronic Components")
			return "engineering"
	return "general"

/datum/controller/subsystem/supply_contracts/proc/sign_contract(contract_id, mob/living/carbon/human/signer)
	if(!active_contracts[contract_id] || !ishuman(signer))
		return FALSE
	var/list/contract = active_contracts[contract_id]
	if(contract["signed"])
		to_chat(signer, SPAN_WARNING("This contract has already been signed."))
		return FALSE
	contract["signed"] = TRUE
	contract["signed_by"] = signer.real_name
	total_contracts_signed++
	supply_bonuses[contract["bonus_type"]] = (supply_bonuses[contract["bonus_type"]] || 0) + contract["bonus_value"]
	if(SSdepartment_reputation)
		SSdepartment_reputation.adjust_reputation("Supply", 3, "contract_signed")
	contract_history += list(list(
		"id" = contract_id,
		"supplier" = contract["supplier"],
		"good" = contract["good"],
		"quantity" = contract["quantity"],
		"cost" = contract["cost"],
		"signed_by" = signer.real_name,
		"bonus_type" = contract["bonus_type"],
		"bonus_value" = contract["bonus_value"],
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	if(length(contract_history) > 100)
		contract_history.Cut(1, 25)
	var/c_supplier = contract["supplier"]
	var/c_good = contract["good"]
	var/c_qty = contract["quantity"]
	goi_notify("supply_contract_signed", list("signer" = signer))
	to_chat(signer, SPAN_NOTICE("Contract signed with [c_supplier] for [c_qty]x [c_good]."))
	return TRUE

/datum/controller/subsystem/supply_contracts/proc/get_supply_bonus(bonus_type)
	return supply_bonuses[bonus_type] || 0

/datum/computer_file/program/supply_contracts
	filename = "supply_contracts"
	filedesc = "Supply Contracts"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Negotiate and sign supply contracts with various suppliers to bolster departments."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_CARGO
	tgui_id = "SupplyContracts"

/datum/computer_file/program/supply_contracts/tgui_data(mob/user)
	var/list/data = get_header_data()
	if(SSsupply_contracts)
		if(length(SSsupply_contracts.active_contracts) < 3)
			for(var/i in 1 to (3 - length(SSsupply_contracts.active_contracts)))
				SSsupply_contracts.generate_contract_offer()
		var/list/contracts = list()
		for(var/c_id in SSsupply_contracts.active_contracts)
			var/list/c = SSsupply_contracts.active_contracts[c_id]
			contracts += list(list(
				"id" = c_id,
				"supplier" = c["supplier"],
				"good" = c["good"],
				"quantity" = c["quantity"],
				"cost" = c["cost"],
				"signed" = c["signed"],
				"bonus_type" = c["bonus_type"],
				"bonus_value" = c["bonus_value"],
			))
		data["contracts"] = contracts
		data["supply_bonuses"] = SSsupply_contracts.supply_bonuses
		data["total_signed"] = SSsupply_contracts.total_contracts_signed
		data["history"] = SSsupply_contracts.contract_history.Copy(max(1, length(SSsupply_contracts.contract_history) - 14), 0)
	return data

/datum/computer_file/program/supply_contracts/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_CARGO in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Cargo access."))
		return TRUE
	switch(action)
		if("sign_contract")
			SSsupply_contracts.sign_contract(params["contract_id"], H)
			. = TRUE
		if("generate_offers")
			SSsupply_contracts.generate_contract_offer()
			SSsupply_contracts.generate_contract_offer()
			SSsupply_contracts.generate_contract_offer()
			to_chat(H, SPAN_NOTICE("New contract offers generated."))
			. = TRUE
	return TRUE
