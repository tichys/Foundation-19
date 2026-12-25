
#define RIOTS 1
#define WILD_ANIMAL_ATTACK 2
#define INDUSTRIAL_ACCIDENT 3
#define BIOHAZARD_OUTBREAK 4
#define WARSHIPS_ARRIVE 5
#define PIRATES 6
#define CORPORATE_ATTACK 7
#define ALIEN_RAIDERS 8
#define AI_LIBERATION 9
#define MOURNING 10
#define CULT_CELL_REVEALED 11
#define SECURITY_BREACH 12
#define ANIMAL_RIGHTS_RAID 13
#define FESTIVAL 14

#define RESEARCH_BREAKTHROUGH 15
#define BARGAINS 16
#define SONG_DEBUT 17
#define MOVIE_RELEASE 18
#define BIG_GAME_HUNTERS 19
#define ELECTION 20
#define GOSSIP 21
#define TOURISM 22
#define CELEBRITY_DEATH 23
#define RESIGNATION 24

#define DEFAULT 1

#define ADMINISTRATIVE 2
#define CLOTHING 3
#define SECURITY 4
#define SPECIAL_SECURITY 5

#define FOOD 6
#define ANIMALS 7

#define MINERALS 8

#define EMERGENCY 9
#define ECONOMY_GAS 10
#define MAINTENANCE 11
#define ELECTRICAL 12
#define ROBOTICS 13
#define BIOMEDICAL 14

#define GEAR_EVA 15

#define ACCOUNT_TYPE_PERSONAL 1
#define ACCOUNT_TYPE_DEPARTMENT 2

//---- The following corporations are friendly with NanoTrasen and loosely enable trade and travel:
//Corporation NanoTrasen - Generalised / high tech research and phoron exploitation.
//Corporation Vessel Contracting - Ship and station construction, materials research.
//Corporation Osiris Atmospherics - Atmospherics machinery construction and chemical research.
//Corporation Second Red Cross Society - 26th century Red Cross reborn as a dominating economic force in biomedical science (research and materials).
//Corporation Blue Industries - High tech and high energy research, in particular into the mysteries of bluespace manipulation and power generation.
//Corporation Kusanagi Robotics - Founded by robotics legend Kaito Kusanagi in the 2070s, they have been on the forefront of mechanical augmentation and robotics development ever since.
//Corporation Free traders - Not so much a corporation as a loose coalition of spacers, Free Traders are a roving band of smugglers, traders and fringe elements following a rigid (if informal) code of loyalty and honour. Mistrusted by most corporations, they are tolerated because of their uncanny ability to smell out a profit.

//---- Descriptions of destination types
//Space stations can be purpose built for a number of different things, but generally require regular shipments of essential supplies.
//Corvettes are small, fast warships generally assigned to border patrol or chasing down smugglers.
//Battleships are large, heavy cruisers designed for slugging it out with other heavies or razing planets.
//Yachts are fast civilian craft, often used for pleasure or smuggling.
//Destroyers are medium sized vessels, often used for escorting larger ships but able to go toe-to-toe with them if need be.
//Frigates are medium sized vessels, often used for escorting larger ships. They will rapidly find themselves outclassed if forced to face heavy warships head on.

var/global/datum/money_account/vendor_account
var/global/datum/money_account/station_account
var/global/list/datum/money_account/department_accounts = list()
var/global/num_financial_terminals = 1
var/global/next_account_number = 0
var/global/list/all_money_accounts = list()

/obj/item/coin
	name = "Coin"
	desc = "A simple coin you can flip."
	icon = 'icons/obj/economy.dmi'
	icon_state = "coin"
	force = 0
	throwforce = 0
	w_class = ITEM_SIZE_TINY
	slot_flags = SLOT_EARS
	var/string_attached
	var/sides = 2

/obj/item/coin/gold
	name = "gold coin"
	matter = list(MATERIAL_GOLD = 250)
	color = "#ffd700"

/obj/item/coin/silver
	name = "silver coin"
	matter = list(MATERIAL_SILVER = 250)
	color = "#c0c0c0"

/obj/item/coin/diamond
	name = "diamond coin"
	matter = list(MATERIAL_DIAMOND = 250)
	color = "#b9f2ff"

/obj/item/coin/iron
	name = "iron coin"
	matter = list(MATERIAL_IRON = 250)
	color = "#a0a0a0"

/obj/item/coin/phoron
	name = "solid phoron coin"
	matter = list(MATERIAL_PHORON = 250)
	color = "#e37108"

/obj/item/coin/uranium
	name = "uranium coin"
	matter = list(MATERIAL_URANIUM = 250)
	color = "#00a000"

/obj/item/coin/platinum
	name = "platinum coin"
	matter = list(MATERIAL_PLATINUM = 250)
	color = "#d1e6e3"

/obj/item/coin/aluminium
	name = "aluminium coin"
	matter = list(MATERIAL_ALUMINIUM = 250)
	color = "#c9d4de"

/obj/item/coin/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/stack/cable_coil))
		var/obj/item/stack/cable_coil/CC = W
		if(string_attached)
			to_chat(user, SPAN_NOTICE("There already is a string attached to this coin."))
			return TRUE
		if(CC.use(1))
			add_overlay("coin_string_overlay")
			string_attached = 1
			to_chat(user, SPAN_NOTICE("You attach a string to the coin."))
		else
			to_chat(user, SPAN_NOTICE("This cable coil appears to be empty."))
		return TRUE
	return ..()

/obj/item/coin/attack_self(mob/user)
	var/result = rand(1, sides)
	var/comment = result == 1 ? "tails" : "heads"
	user.visible_message(SPAN_NOTICE("[user] flips \the [src]. It lands on [comment]!"), SPAN_NOTICE("You flip \the [src]. It lands on [comment]!"))

/obj/item/moneybag
	icon = 'icons/obj/storage.dmi'
	icon_state = "moneybag"
	name = "money bag"
	desc = "A heavy bag for holding coins."
	force = 10
	throwforce = 2
	w_class = ITEM_SIZE_LARGE

/obj/item/moneybag/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/coin))
		if(!user.unEquip(W, src))
			return TRUE
		W.forceMove(src)
		to_chat(user, SPAN_NOTICE("You add \the [W] into \the [src]."))
		return TRUE
	if(istype(W, /obj/item/moneybag))
		var/obj/item/moneybag/C = W
		for(var/obj/O in C.contents)
			O.forceMove(src)
		to_chat(user, SPAN_NOTICE("You empty \the [C] into \the [src]."))
		return TRUE
	return ..()

/obj/item/moneybag/attack_self(mob/user)
	var/list/contents_by_name = list()
	for(var/obj/item/coin/C in contents)
		contents_by_name[C.name] = contents_by_name[C.name] + 1
	if(!length(contents_by_name))
		to_chat(user, SPAN_NOTICE("\The [src] is empty."))
		return
	to_chat(user, SPAN_NOTICE("The moneybag contains:"))
	for(var/coin_name in contents_by_name)
		to_chat(user, SPAN_NOTICE("- [contents_by_name[coin_name]] [coin_name]"))

/obj/item/moneybag/vault/Initialize()
	. = ..()
	new /obj/item/coin/silver(src)
	new /obj/item/coin/silver(src)
	new /obj/item/coin/silver(src)
	new /obj/item/coin/silver(src)
	new /obj/item/coin/gold(src)
	new /obj/item/coin/gold(src)

/obj/machinery/mineral/mint
	name = "coin press"
	desc = "A machine that presses metal sheets into coins."
	icon = 'icons/obj/stationobjs.dmi'
	icon_state = "coinpress0"
	density = TRUE
	anchored = TRUE
	var/amt_gold = 0
	var/amt_silver = 0
	var/amt_diamond = 0
	var/amt_iron = 0
	var/amt_phoron = 0
	var/amt_uranium = 0
	var/newCoins = 0
	var/processing = FALSE
	var/chosen = MATERIAL_STEEL
	var/coinsToProduce = 10

/obj/machinery/mineral/mint/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/stack))
		var/obj/item/stack/S = W
		var/mat = S.get_material_name()
		var/loaded = 100 * S.amount
		switch(mat)
			if(MATERIAL_GOLD)
				amt_gold += loaded
			if(MATERIAL_SILVER)
				amt_silver += loaded
			if(MATERIAL_DIAMOND)
				amt_diamond += loaded
			if(MATERIAL_IRON, MATERIAL_STEEL)
				amt_iron += loaded
			if(MATERIAL_PHORON)
				amt_phoron += loaded
			if(MATERIAL_URANIUM)
				amt_uranium += loaded
			else
				return ..()
		qdel(S)
		to_chat(user, SPAN_NOTICE("You feed \the [W] into \the [src]."))
		return TRUE
	return ..()

/obj/machinery/mineral/mint/interface_interact(mob/user)
	var/list/choices = list(
		"Gold" = MATERIAL_GOLD,
		"Silver" = MATERIAL_SILVER,
		"Iron" = MATERIAL_STEEL,
		"Diamond" = MATERIAL_DIAMOND,
		"Phoron" = MATERIAL_PHORON,
		"Uranium" = MATERIAL_URANIUM
	)
	var/list/menu = list("Set output amount ([coinsToProduce])", "Press coins")
	for(var/name in choices)
		menu += name
	var/choice = tgui_input_list(user, "Coin Press", "Select an action", menu)
	if(!choice)
		return TRUE
	if(choice == "Press coins")
		press_coins(user)
	else if(choice == "Set output amount ([coinsToProduce])")
		var/amt = tgui_input_number(user, "How many coins?", "Coin Press", coinsToProduce, 1000, 1)
		if(amt)
			coinsToProduce = amt
	else if(choice in choices)
		chosen = choices[choice]
		to_chat(user, SPAN_NOTICE("You set \the [src] to press [choice] coins next."))
	to_chat(user, SPAN_NOTICE("Stock: gold [amt_gold], silver [amt_silver], iron [amt_iron], diamond [amt_diamond], phoron [amt_phoron], uranium [amt_uranium]."))
	return TRUE

/obj/machinery/mineral/mint/proc/press_coins(mob/user)
	if(processing)
		return
	var/obj/item/coin/coin_type
	var/available = 0
	switch(chosen)
		if(MATERIAL_GOLD)
			coin_type = /obj/item/coin/gold
			available = amt_gold
		if(MATERIAL_SILVER)
			coin_type = /obj/item/coin/silver
			available = amt_silver
		if(MATERIAL_DIAMOND)
			coin_type = /obj/item/coin/diamond
			available = amt_diamond
		if(MATERIAL_STEEL, MATERIAL_IRON)
			coin_type = /obj/item/coin/iron
			available = amt_iron
		if(MATERIAL_PHORON)
			coin_type = /obj/item/coin/phoron
			available = amt_phoron
		if(MATERIAL_URANIUM)
			coin_type = /obj/item/coin/uranium
			available = amt_uranium
	if(!coin_type)
		return
	var/make = min(round(available / 20), coinsToProduce)
	if(make <= 0)
		to_chat(user, SPAN_WARNING("\The [src] lacks material for that coin type."))
		return
	processing = TRUE
	icon_state = "coinpress1"
	var/turf/drop_turf = drop_location()
	var/obj/item/moneybag/M = new(drop_turf)
	for(var/i = 1 to make)
		new coin_type(M)
	switch(chosen)
		if(MATERIAL_GOLD)
			amt_gold -= make * 20
		if(MATERIAL_SILVER)
			amt_silver -= make * 20
		if(MATERIAL_DIAMOND)
			amt_diamond -= make * 20
		if(MATERIAL_STEEL, MATERIAL_IRON)
			amt_iron -= make * 20
		if(MATERIAL_PHORON)
			amt_phoron -= make * 20
		if(MATERIAL_URANIUM)
			amt_uranium -= make * 20
	coinsToProduce -= make
	newCoins += make
	icon_state = "coinpress0"
	processing = FALSE
	to_chat(user, SPAN_NOTICE("\The [src] presses [make] coin\s into \the [M]."))

/datum/price_list
	var/list/prices = list()

/datum/price_list/proc/set_price(atom/A, price)
	if(!A)
		return
	prices[A.type] = max(0, price)

/datum/price_list/proc/get_price(atom/A)
	if(!A)
		return 0
	for(var/t in prices)
		if(istype(A, t))
			return prices[t]
	return 0

/obj/item/retail_scanner
	name = "retail scanner"
	desc = "A handheld scanner used to set prices for goods."
	icon = 'icons/obj/device.dmi'
	icon_state = "price_scanner"
	w_class = ITEM_SIZE_SMALL
	var/datum/price_list/price_list

/obj/item/retail_scanner/Initialize()
	. = ..()
	price_list = new

/obj/item/retail_scanner/afterattack(atom/A, mob/user, proximity)
	if(!proximity || !istype(A, /obj/item))
		return ..()
	var/price = tgui_input_number(user, "Set price for [A.name]", "Retail Scanner", price_list.get_price(A), 100000, 0)
	if(isnull(price))
		return TRUE
	price_list.set_price(A, price)
	to_chat(user, SPAN_NOTICE("\The [src] sets the price of [A.name] to [price]."))
	return TRUE

/obj/item/retail_scanner/attack_self(mob/user)
	if(!length(price_list.prices))
		to_chat(user, SPAN_NOTICE("\The [src] has no prices set."))
		return
	to_chat(user, SPAN_NOTICE("\The [src] lists:"))
	for(var/t in price_list.prices)
		to_chat(user, SPAN_NOTICE("- [t]: [price_list.prices[t]]"))

/obj/machinery/cash_register
	name = "cash register"
	desc = "A device for ringing up sales and handling cash."
	icon = 'icons/obj/device.dmi'
	icon_state = "eftpos"
	density = FALSE
	anchored = TRUE
	var/datum/price_list/price_list
	var/total = 0

/obj/machinery/cash_register/Initialize()
	. = ..()
	price_list = new

/obj/machinery/cash_register/proc/coin_value(obj/item/coin/C)
	if(istype(C, /obj/item/coin/gold))
		return 100
	if(istype(C, /obj/item/coin/silver))
		return 50
	if(istype(C, /obj/item/coin/diamond))
		return 500
	if(istype(C, /obj/item/coin/phoron))
		return 200
	if(istype(C, /obj/item/coin/uranium))
		return 150
	if(istype(C, /obj/item/coin/platinum))
		return 100
	return 10

/obj/machinery/cash_register/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/retail_scanner))
		var/obj/item/retail_scanner/S = W
		price_list = S.price_list
		to_chat(user, SPAN_NOTICE("You sync the scanner's price list to \the [src]."))
		return TRUE
	if(istype(W, /obj/item/spacecash))
		var/obj/item/spacecash/C = W
		if(!user.unEquip(W))
			return TRUE
		total += C.worth
		qdel(C)
		to_chat(user, SPAN_NOTICE("You add [C.worth] to the register. Total: [total]."))
		return TRUE
	if(istype(W, /obj/item/coin))
		var/obj/item/coin/C = W
		if(!user.unEquip(W))
			return TRUE
		var/val = coin_value(C)
		total += val
		qdel(C)
		to_chat(user, SPAN_NOTICE("You add [val] to the register. Total: [total]."))
		return TRUE
	if(istype(W, /obj/item))
		var/price = price_list.get_price(W)
		if(price <= 0)
			to_chat(user, SPAN_WARNING("\The [src] has no price set for [W.name]."))
			return TRUE
		total += price
		to_chat(user, SPAN_NOTICE("\The [src] rings up [W.name] for [price]. Total: [total]."))
		return TRUE
	return ..()

/obj/machinery/cash_register/interface_interact(mob/user)
	var/choice = tgui_input_list(user, "Cash Register", "Total: [total]", list("Complete sale", "Clear total", "Cancel"))
	if(choice == "Complete sale" && total > 0)
		var/obj/item/spacecash/bundle/B = new(drop_location())
		B.worth = total
		B.update_icon()
		total = 0
		to_chat(user, SPAN_NOTICE("\The [src] dispenses a bundle worth [B.worth]."))
	else if(choice == "Clear total")
		total = 0
		to_chat(user, SPAN_NOTICE("\The [src] total is cleared."))
	return TRUE