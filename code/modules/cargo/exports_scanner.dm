var/global/list/export_datums

/proc/get_export_datums()
	if(!export_datums)
		export_datums = list()
		for(var/etype in subtypesof(/datum/export))
			export_datums += new etype()
	return export_datums

/datum/export
	var/unit_name = "item"
	var/cost = 10
	var/k_elasticity = 1.0 / 30
	var/list/export_types = list()
	var/include_subtypes = TRUE
	var/list/exclude_types = list()
	var/total_amount = 0
	var/total_cost = 0

/datum/export/proc/applies_to(atom/movable/thing)
	if(!length(export_types))
		return FALSE
	for(var/etype in export_types)
		if(include_subtypes ? istype(thing, etype) : thing.type == etype)
			for(var/ex in exclude_types)
				if(istype(thing, ex))
					return FALSE
			return TRUE
	return FALSE

/datum/export/proc/unit_cost()
	return max(1, round(cost / (1 + k_elasticity * total_amount)))

/datum/export/proc/sell_object(atom/movable/thing)
	var/price = unit_cost()
	total_amount += 1
	total_cost += price
	return price

/datum/export/stacks
	unit_name = "stack"
	cost = 4
	export_types = list(/obj/item/stack)

/datum/export/containers
	unit_name = "container"
	cost = 8
	export_types = list(/obj/item/reagent_containers)

/datum/export/misc_item
	unit_name = "item"
	cost = 2
	export_types = list(/obj/item)

/obj/item/device/export_scanner
	name = "export scanner"
	desc = "A handheld scanner that evaluates items for export and sells them to the cargo account."
	icon = 'icons/obj/device.dmi'
	icon_state = "export_scanner"
	w_class = ITEM_SIZE_SMALL

/obj/item/device/export_scanner/proc/best_export(atom/movable/thing)
	var/datum/export/best
	for(var/datum/export/E in get_export_datums())
		if(!E.applies_to(thing))
			continue
		if(!best || E.cost > best.cost)
			best = E
	return best

/obj/item/device/export_scanner/proc/quote(mob/living/carbon/human/user, atom/movable/thing)
	var/datum/export/E = best_export(thing)
	if(!E)
		to_chat(user, SPAN_WARNING("[thing] has no export value."))
		return FALSE
	to_chat(user, SPAN_NOTICE("[thing] is valued at [E.unit_cost()] credits ([E.unit_name])."))
	return TRUE

/obj/item/device/export_scanner/attack_self(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/I = H.get_active_hand()
	if(!istype(I) || I == src)
		I = H.get_inactive_hand()
	if(!istype(I) || I == src)
		to_chat(H, SPAN_WARNING("Hold an item to evaluate it."))
		return
	quote(H, I)

/obj/item/device/export_scanner/afterattack(atom/target, mob/user, adjacent, params)
	. = ..()
	if(!adjacent || !ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(!istype(target, /obj/item) || target == src)
		return
	var/datum/export/E = best_export(target)
	if(!E)
		to_chat(H, SPAN_WARNING("[target] has no export value."))
		return
	var/datum/money_account/cargo_acct = department_accounts["Logistics"] || department_accounts["cargo"]
	var/amount = 1
	if(istype(target, /obj/item/stack))
		var/obj/item/stack/stack = target
		amount = max(1, stack.amount)
	if(!cargo_acct)
		to_chat(H, SPAN_WARNING("No cargo account available. [target] is valued at [E.unit_cost() * amount] credits."))
		return
	var/price = 0
	for(var/i in 1 to amount)
		price += E.sell_object(target)
	var/item_name = target.name
	cargo_acct.deposit(price, "export")
	goi_notify("export_sale", list("user" = H, "value" = price))
	qdel(target)
	to_chat(H, SPAN_NOTICE("Exported [item_name] for [price] credits."))
