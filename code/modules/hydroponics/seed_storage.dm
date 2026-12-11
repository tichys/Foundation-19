/datum/seed_pile
	var/name
	var/amount
	var/datum/seed/seed_type // Keeps track of what our seed is
	var/list/obj/item/seeds/seeds = list() // Tracks actual objects contained in the pile
	var/ID

/datum/seed_pile/New(obj/item/seeds/O, ID)
	name = O.name
	amount = 1
	seed_type = O.seed
	seeds += O
	src.ID = ID

/datum/seed_pile/proc/matches(obj/item/seeds/O)
	if (O.seed == seed_type)
		return 1
	return 0

/obj/machinery/seed_storage
	name = "Seed storage"
	desc = "It stores, sorts, and dispenses seeds."
	icon = 'icons/obj/vending.dmi'
	icon_state = "seeds"
	density = TRUE
	anchored = TRUE
	idle_power_usage = 100

	var/list/datum/seed_pile/piles = list()
	var/list/starting_seeds = list()
	var/list/scanner = list() // What properties we can view

/obj/machinery/seed_storage/Initialize(mapload)
	. = ..()
	for(var/typepath in starting_seeds)
		var/amount = starting_seeds[typepath]
		if(isnull(amount))
			amount = 1
		for (var/i = 1 to amount)
			var/O = new typepath
			add(O)

/obj/machinery/seed_storage/random // This is mostly for testing, but I guess admins could spawn it
	name = "Random seed storage"
	scanner = list("stats", "produce", "soil", "temperature", "light")
	starting_seeds = list(/obj/item/seeds/random = 50)

/obj/machinery/seed_storage/garden
	name = "Garden seed storage"
	scanner = list("stats")
	icon_state = "seeds_generic"
	starting_seeds = list(
		/obj/item/seeds/algaeseed = 15,
		/obj/item/seeds/affelerin = 15,
		/obj/item/seeds/ambrosiavulgarisseed = 15,
		/obj/item/seeds/appleseed = 15,
		/obj/item/seeds/bamboo = 15,
		/obj/item/seeds/bananaseed = 15,
		/obj/item/seeds/berryseed = 15,
		/obj/item/seeds/blueberryseed = 15,
		/obj/item/seeds/strawberryseed = 15,
		/obj/item/seeds/cabbageseed = 15,
		/obj/item/seeds/carrotseed = 15,
		/obj/item/seeds/chantermycelium = 15,
		/obj/item/seeds/cherryseed = 15,
		/obj/item/seeds/chiliseed = 15,
		/obj/item/seeds/cinnamon = 15,
		/obj/item/seeds/cocoapodseed = 15,
		/obj/item/seeds/coconutseed = 15,
		/obj/item/seeds/coffeeseed = 15,
		/obj/item/seeds/cornseed = 15,
		/obj/item/seeds/peanutseed = 15,
		/obj/item/seeds/pearseed = 15,
		/obj/item/seeds/replicapod = 15,
		/obj/item/seeds/eggplantseed = 15,
		/obj/item/seeds/amanitamycelium = 15,
		/obj/item/seeds/garlicseed = 15,
		/obj/item/seeds/glowshroom = 15,
		/obj/item/seeds/grapeseed = 15,
		/obj/item/seeds/greengrapeseed = 15,
		/obj/item/seeds/whitegrapeseed = 15,
		/obj/item/seeds/grassseed = 15,
		/obj/item/seeds/gummen = 15,
		/obj/item/seeds/harebell = 15,
		/obj/item/seeds/iridast = 15,
		/obj/item/seeds/lavenderseed = 15,
		/obj/item/seeds/lemonseed = 15,
		/obj/item/seeds/libertymycelium = 15,
		/obj/item/seeds/limeseed = 15,
		/obj/item/seeds/melonseed = 15,
		/obj/item/seeds/mtearseed = 15,
		/obj/item/seeds/nettleseed = 15,
		/obj/item/seeds/olives = 15,
		/obj/item/seeds/onionseed = 15,
		/obj/item/seeds/orangeseed = 15,
		/obj/item/seeds/pearseed = 15,
		/obj/item/seeds/peppercornseed = 15,
		/obj/item/seeds/pineappleseed = 15,
		/obj/item/seeds/plumpmycelium = 15,
		/obj/item/seeds/poppyseed = 15,
		/obj/item/seeds/potatoseed = 15,
		/obj/item/seeds/pumpkinseed = 15,
		/obj/item/seeds/reishimycelium = 15,
		/obj/item/seeds/riceseed = 15,
		/obj/item/seeds/soyaseed = 15,
		/obj/item/seeds/sugarcaneseed = 15,
		/obj/item/seeds/sunflowerseed = 15,
		/obj/item/seeds/shandseed = 15,
		/obj/item/seeds/tobaccoseed = 15,
		/obj/item/seeds/tomatoseed = 15,
		/obj/item/seeds/towermycelium = 15,
		/obj/item/seeds/vanillaseed = 15,
		/obj/item/seeds/watermelonseed = 15,
		/obj/item/seeds/wheatseed = 15,
		/obj/item/seeds/whitebeetseed = 15,
		/obj/item/seeds/gukhe = 15,
		/obj/item/seeds/hrukhza = 15,
		/obj/item/seeds/aghrassh = 15,
		/obj/item/seeds/okrri = 15,
		/obj/item/seeds/ximikoa = 15,
		/obj/item/seeds/qokkloa = 15
	)

/obj/machinery/seed_storage/xenobotany
	name = "Xenobotany seed storage"
	scanner = list("stats", "produce", "soil", "temperature", "light")
	starting_seeds = list(
		/obj/item/seeds/appleseed = 15,
		/obj/item/seeds/bananaseed = 15,
		/obj/item/seeds/berryseed = 15,
		/obj/item/seeds/blueberryseed = 15,
		/obj/item/seeds/strawberryseed = 15,
		/obj/item/seeds/cabbageseed = 15,
		/obj/item/seeds/carrotseed = 15,
		/obj/item/seeds/chantermycelium = 15,
		/obj/item/seeds/cherryseed = 15,
		/obj/item/seeds/chiliseed = 15,
		/obj/item/seeds/cocoapodseed = 15,
		/obj/item/seeds/cornseed = 15,
		/obj/item/seeds/peanutseed = 15,
		/obj/item/seeds/replicapod = 15,
		/obj/item/seeds/eggplantseed = 15,
		/obj/item/seeds/amanitamycelium = 15,
		/obj/item/seeds/glowshroom = 15,
		/obj/item/seeds/grapeseed = 15,
		/obj/item/seeds/grassseed = 15,
		/obj/item/seeds/harebell = 15,
		/obj/item/seeds/kudzuseed = 15,
		/obj/item/seeds/lavenderseed = 15,
		/obj/item/seeds/lemonseed = 15,
		/obj/item/seeds/libertymycelium = 15,
		/obj/item/seeds/limeseed = 15,
		/obj/item/seeds/mtearseed = 15,
		/obj/item/seeds/nettleseed = 15,
		/obj/item/seeds/orangeseed = 15,
		/obj/item/seeds/plastiseed = 15,
		/obj/item/seeds/plumpmycelium = 15,
		/obj/item/seeds/poppyseed = 15,
		/obj/item/seeds/potatoseed = 15,
		/obj/item/seeds/onionseed = 15,
		/obj/item/seeds/garlicseed = 15,
		/obj/item/seeds/pumpkinseed = 15,
		/obj/item/seeds/reishimycelium = 15,
		/obj/item/seeds/riceseed = 15,
		/obj/item/seeds/soyaseed = 15,
		/obj/item/seeds/peppercornseed = 15,
		/obj/item/seeds/sugarcaneseed = 15,
		/obj/item/seeds/sunflowerseed = 15,
		/obj/item/seeds/shandseed = 15,
		/obj/item/seeds/tobaccoseed = 15,
		/obj/item/seeds/tomatoseed = 15,
		/obj/item/seeds/towermycelium = 15,
		/obj/item/seeds/watermelonseed = 15,
		/obj/item/seeds/wheatseed = 15,
		/obj/item/seeds/whitebeetseed = 15,
		/obj/item/seeds/algaeseed = 15,
		/obj/item/seeds/gukhe = 15,
		/obj/item/seeds/hrukhza = 15,
		/obj/item/seeds/aghrassh = 15,
		/obj/item/seeds/okrri = 15,
		/obj/item/seeds/ximikoa = 15,
		/obj/item/seeds/qokkloa = 15,
		/obj/item/seeds/iridast = 15,
		/obj/item/seeds/gummen = 15,
		/obj/item/seeds/affelerin = 15,
		/obj/item/seeds/random = 2
	)

/obj/machinery/seed_storage/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/seed_storage/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SeedStorage", name, 840, 540)
		ui.open()

/obj/machinery/seed_storage/tgui_data(mob/user)
	var/list/data = list()
	data["show_stats"] = ("stats" in scanner)
	data["show_temperature"] = ("temperature" in scanner)
	data["show_light"] = ("light" in scanner)
	data["show_soil"] = ("soil" in scanner)
	data["show_pressure"] = ("pressure" in scanner)

	var/list/piles_data = list()
	for (var/datum/seed_pile/S in piles)
		var/datum/seed/seed = S.seed_type
		if(!seed)
			continue
		var/list/entry = list()
		entry["id"] = S.ID
		entry["name"] = seed.seed_name
		entry["variety"] = seed.uid
		entry["amount"] = S.amount
		entry["notes"] = seed_display_notes(seed)
		if (data["show_stats"])
			entry["stats"] = list(
				seed.get_trait(TRAIT_ENDURANCE),
				seed.get_trait(TRAIT_YIELD),
				seed.get_trait(TRAIT_MATURATION),
				seed.get_trait(TRAIT_PRODUCTION),
				seed.get_trait(TRAIT_POTENCY),
				seed.get_trait(TRAIT_HARVEST_REPEAT) ? "Multiple" : "Single")
		if (data["show_temperature"])
			entry["temp"] = "[seed.get_trait(TRAIT_IDEAL_HEAT)] K"
		if (data["show_light"])
			entry["light"] = "[seed.get_trait(TRAIT_IDEAL_LIGHT)] L"
		if (data["show_soil"])
			if (seed.get_trait(TRAIT_REQUIRES_NUTRIENTS))
				var/consumption = seed.get_trait(TRAIT_NUTRIENT_CONSUMPTION)
				entry["nutri"] = consumption < 0.05 ? "Low" : consumption > 0.2 ? "High" : "Norm"
			else
				entry["nutri"] = "No"
			if (seed.get_trait(TRAIT_REQUIRES_WATER))
				var/consumption = seed.get_trait(TRAIT_WATER_CONSUMPTION)
				entry["water"] = consumption < 1 ? "Low" : consumption > 5 ? "High" : "Norm"
			else
				entry["water"] = "No"
		piles_data += list(entry)
	data["piles"] = piles_data
	return data

// Compact trait tags for the notes column, matching the old scanner readout.
/obj/machinery/seed_storage/proc/seed_display_notes(datum/seed/seed)
	var/notes = ""
	switch(seed.get_trait(TRAIT_CARNIVOROUS))
		if(1)
			notes += "CARN "
		if(2)
			notes += "CARN! "
	switch(seed.get_trait(TRAIT_SPREAD))
		if(1)
			notes += "VINE "
		if(2)
			notes += "VINE! "
	if ("pressure" in scanner)
		if(seed.get_trait(TRAIT_LOWKPA_TOLERANCE) < 20)
			notes += "LP "
		if(seed.get_trait(TRAIT_HIGHKPA_TOLERANCE) > 220)
			notes += "HP "
	if ("temperature" in scanner)
		if(seed.get_trait(TRAIT_HEAT_TOLERANCE) > 30)
			notes += "TEMRES "
		else if(seed.get_trait(TRAIT_HEAT_TOLERANCE) < 10)
			notes += "TEMSEN "
	if(seed.get_trait(TRAIT_TOXINS_TOLERANCE) < 3)
		notes += "TOXSEN "
	else if(seed.get_trait(TRAIT_TOXINS_TOLERANCE) > 6)
		notes += "TOXRES "
	if(seed.get_trait(TRAIT_PEST_TOLERANCE) < 3)
		notes += "PESTSEN "
	else if(seed.get_trait(TRAIT_PEST_TOLERANCE) > 6)
		notes += "PESTRES "
	if(seed.get_trait(TRAIT_WEED_TOLERANCE) < 3)
		notes += "WEEDSEN "
	else if(seed.get_trait(TRAIT_WEED_TOLERANCE) > 6)
		notes += "WEEDRES "
	if(seed.get_trait(TRAIT_PARASITE))
		notes += "PAR "
	if ("temperature" in scanner)
		if(seed.get_trait(TRAIT_ALTER_TEMP) > 0)
			notes += "TEMP+ "
		if(seed.get_trait(TRAIT_ALTER_TEMP) < 0)
			notes += "TEMP- "
	if(seed.get_trait(TRAIT_BIOLUM))
		notes += "LUM "
	return notes

/obj/machinery/seed_storage/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/id = text2num(params["id"])
	switch(action)
		if("vend")
			for (var/datum/seed_pile/N in piles)
				if (N.ID == id)
					var/obj/O = pick(N.seeds)
					if (O)
						--N.amount
						N.seeds -= O
						if (N.amount <= 0 || N.seeds.len <= 0)
							piles -= N
							qdel(N)
						flick("[initial(icon_state)]-vend", src)
						O.dropInto(loc)
					else
						piles -= N
						qdel(N)
					return TRUE
		if("purge")
			for (var/datum/seed_pile/N in piles)
				if (N.ID == id)
					QDEL_LIST(N.seeds)
					piles -= N
					qdel(N)
					return TRUE

/obj/machinery/seed_storage/attackby(obj/item/O as obj, mob/user as mob)
	if (istype(O, /obj/item/seeds))
		add(O)
		user.visible_message("[user] puts \the [O.name] into \the [src].", "You put \the [O] into \the [src].")
		return
	else if (istype(O, /obj/item/storage/plants))
		var/obj/item/storage/P = O
		var/loaded = 0
		for(var/obj/item/seeds/G in P.contents)
			++loaded
			P.remove_from_storage(G, src, 1)
			add(G, 1)
		P.finish_bulk_removal()
		if (loaded)
			user.visible_message("[user] puts the seeds from \the [O.name] into \the [src].", "You put the seeds from \the [O.name] into \the [src].")
		else
			to_chat(user, SPAN_NOTICE("There are no seeds in \the [O.name]."))
		return
	else if(isWrench(O))
		playsound(loc, 'sounds/items/Ratchet.ogg', 50, 1)
		anchored = !anchored
		to_chat(user, "You [anchored ? "wrench" : "unwrench"] \the [src].")

/obj/machinery/seed_storage/proc/add(obj/item/seeds/O, bypass_removal = 0)
	if(!bypass_removal)
		if (istype(O.loc, /mob))
			var/mob/user = O.loc
			if(!user.unEquip(O, src))
				return
		else if(istype(O.loc,/obj/item/storage))
			var/obj/item/storage/S = O.loc
			S.remove_from_storage(O, src)

	O.forceMove(src)
	var/newID = 0

	for (var/datum/seed_pile/N in piles)
		if (N.matches(O))
			++N.amount
			N.seeds += (O)
			return
		else if(N.ID >= newID)
			newID = N.ID + 1

	piles += new /datum/seed_pile(O, newID)
	flick("[initial(icon_state)]-vend", src)
	return
