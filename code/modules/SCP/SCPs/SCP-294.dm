/obj/machinery/scp294
	name = "coffee machine"
	desc = "A standard coffee vending machine. This one seems to have a QWERTY keyboard."
	icon = 'icons/SCP/scp294.dmi'

	icon_state = "coffee_294"
	anchored = TRUE
	density = TRUE
	req_access = list(ACCESS_SCIENCE_LVL2)

	//Config

	///How long to wait until we can use again
	var/usage_cooldown = 15 MINUTES
	///How many times we can use the machine before it needs to cooldown
	var/max_uses = 30

	//Mechanical

	///Tracks our usage cooldown
	var/usage_cooldown_tracker
	///Tracks our uses
	var/uses_tracker
	///Have we started restock?
	var/started_restock = FALSE
	///Reagent types

	///Shortcut names for things like "poision" or "death" where it dosent match a reagent name exactly
	var/list/shortcut_chems = list(
		"spider" = /datum/reagent/toxin/venom,
		"sleep" = /datum/reagent/soporific,
		"kidnap" = /datum/reagent/chloral_hydrate,
		"zombie" = /datum/reagent/scp008,
		"death" = /datum/reagent/toxin/cyanide,
		"joe" = /datum/reagent/blood,
		"008" = /datum/reagent/scp008,
		"health" = /datum/reagent/scp500
	)

	///Blacklisted reagents DO NOT USE THIS UNLESS ABSOLUTLEY NECCESARY, I DISLIKE PEOPLE IDIOT PROOFING SCPS - Dark
	var/list/blacklist = list(
		/datum/reagent/scp008,
		/datum/reagent/scp500
	)

	///Custom abstract liquid effects (music, clarity, purity)
	var/list/custom_effect_definitions = list()

/obj/machinery/scp294/Initialize()
	. = ..()
	SCP = new /datum/scp(
		src, // Ref to actual SCP atom
		"coffee machine", //Name (Should not be the scp desg, more like what it can be described as to viewers)
		SCP_EUCLID, //Obj Class
		"294", //Numerical Designation
	)
	custom_effect_definitions = list(
		new /datum/scp294_custom_effect/music(),
		new /datum/scp294_custom_effect/clarity(),
		new /datum/scp294_custom_effect/purity(),
	)
//Mechanics

///Cycles through all reagents datums and picks out ones that contain the chemical we are looking for
/obj/machinery/scp294/proc/find_reagents_to_fill_from(input_path)
	var/list/datum/reagents/reagents_to_fill_from = list()
	if(!ispath(input_path))
		return FALSE
	for(var/datum/reagents/reagent_container in GLOB.reagents_datums)
		var/amount_contained = reagent_container.get_reagent_amount(input_path)
		var/turf/reagent_turf = get_turf(reagent_container.my_atom)
		if(!amount_contained || !reagent_turf || !(reagent_turf.z in GetConnectedZlevels(src.z)))
			continue
		LAZYADD(reagents_to_fill_from, reagent_container)
	return reagents_to_fill_from

///Adds reagent we want to passed cup from list made in find_reagents_to_fill_from
/obj/machinery/scp294/proc/add_reagent_to_cup(input_path, obj/item/reagent_containers/food/drinks/sillycup/scp294cup/D, reagents_to_fill_from)
	var/amount_need_filled = D.volume
	if(!ispath(input_path) || !istype(D) || !islist(reagents_to_fill_from))
		return
	for(var/datum/reagents/reagent_container in reagents_to_fill_from)
		var/amount_contained = reagent_container.get_reagent_amount(input_path)

		amount_contained = Clamp(amount_contained, 0, amount_need_filled)
		reagent_container.trans_to_obj(D, amount_contained)
		amount_need_filled -= amount_contained

		if(amount_need_filled <= 0)
			break

	D.reagents.update_total()
	D.on_reagent_change()

//Overrides

/obj/machinery/scp294/attack_hand(mob/user)
	if(user.a_intent != I_HELP)
		return ..()

	if(!allowed(user))
		to_chat(user, SPAN_WARNING("Access denied. Swipe your ID card to use this machine."))
		return

	if(((world.time - usage_cooldown_tracker) > usage_cooldown) && uses_tracker >= max_uses)
		uses_tracker = 0
		started_restock = FALSE

	if(uses_tracker >= max_uses)
		balloon_alert(user, "RESTOCKING...")
		if(!started_restock)
			usage_cooldown_tracker = world.time
			started_restock = TRUE
		return

	playsound(src, 'sounds/machines/cb_button.ogg', 35, TRUE)
	var/chosen_reagen_text = tgui_input_text(user, "Please type in your preffered beverage.", "[src] Keyboard")
	if(!chosen_reagen_text)
		return

	var/datum/scp294_custom_effect/chosen_custom_effect
	for(var/datum/scp294_custom_effect/effect in custom_effect_definitions)
		if(findtext(lowertext(chosen_reagen_text), lowertext(effect.name), 1, length(chosen_reagen_text) + 1))
			chosen_custom_effect = effect
			break
	if(chosen_custom_effect)
		dispense_custom_effect(user, chosen_custom_effect)
		return

	var/datum/reagent/chosen_reagent

	for(var/reagent_name in shortcut_chems)
		if(findtext(chosen_reagen_text, reagent_name, 1, length(chosen_reagen_text) + 1))
			chosen_reagent = shortcut_chems[reagent_name]
			break

	if(!chosen_reagent)
		for(var/datum/reagent/possible as anything in subtypesof(/datum/reagent))
			if(is_abstract(possible) || !initial(possible.name))
				continue
			var/chem_name = initial(possible.name) //It dosent work if we dont do this black magic
			if(findtext(chosen_reagen_text, chem_name))
				chosen_reagent = possible
				break

	if(chosen_reagent == /datum/reagent/scp500 && SSscp_cross_interactions && SSscp_cross_interactions.setup_complete)
		var/atom/panacea = find_scp_atom("500")
		if(panacea)
			SSscp_cross_interactions.trigger_cross_interaction("294_500", src, panacea)

	if(!chosen_reagent || (chosen_reagent in blacklist))
		balloon_alert(user, "OUT OF RANGE")
		playsound(src, 'sounds/machines/cb_button_fail.ogg', 35, TRUE)
		return

	var/list/reagents_to_fill_from = find_reagents_to_fill_from(chosen_reagent)
	if(!LAZYLEN(reagents_to_fill_from))
		balloon_alert(user, "OUT OF RANGE")
		playsound(src, 'sounds/machines/cb_button_fail.ogg', 35, TRUE)
		return

	uses_tracker++
	playsound(src, 'sounds/scp/294/dispense1.ogg', 35, FALSE)
	visible_message(SPAN_NOTICE("[src] dispenses a small paper cup and starts filling it with a liquid."))
	log_and_message_staff("[user.ckey]/[user.real_name] used SCP-[SCP.designation], dispensing [chosen_reagent]", user, get_turf(src))

	var/obj/item/reagent_containers/food/drinks/sillycup/scp294cup/D = new /obj/item/reagent_containers/food/drinks/sillycup/scp294cup(get_turf(src))
	D.anchored = TRUE
	spawn(3 SECONDS)
		add_reagent_to_cup(chosen_reagent, D, reagents_to_fill_from)
		D.anchored = FALSE

/obj/machinery/scp294/proc/dispense_custom_effect(mob/living/user, datum/scp294_custom_effect/effect)
	if(!effect || !istype(user))
		return
	uses_tracker++
	playsound(src, 'sounds/scp/294/dispense1.ogg', 35, FALSE)
	visible_message(SPAN_NOTICE("[src] dispenses a small paper cup and starts filling it with a liquid."))
	log_and_message_staff("[user.ckey]/[user.real_name] used SCP-[SCP.designation], dispensing [effect.name] (custom liquid)", user, get_turf(src))
	var/obj/item/reagent_containers/food/drinks/sillycup/scp294cup/D = new /obj/item/reagent_containers/food/drinks/sillycup/scp294cup(get_turf(src))
	D.anchored = TRUE
	D.custom_effect = effect
	D.reagents.add_reagent(effect.reagent_to_add, D.volume)
	D.on_reagent_change()
	D.SetName("A cup of [effect.name]")
	D.desc = effect.description
	addtimer(CALLBACK(src, PROC_REF(finalize_cup_unanchoring), D), 3 SECONDS)

/obj/machinery/scp294/proc/finalize_cup_unanchoring(obj/item/reagent_containers/food/drinks/sillycup/scp294cup/D)
	if(QDELETED(D))
		return
	D.anchored = FALSE

/datum/scp294_custom_effect
	var/name = "Abstract Liquid"
	var/description = "A strange, unidentifiable liquid."
	var/reagent_to_add = /datum/reagent/water

/datum/scp294_custom_effect/proc/apply_effect(mob/living/user)
	return

/datum/scp294_custom_effect/music
	name = "Music"
	description = "A strange liquid that hums with a continuous rhythm."

/datum/scp294_custom_effect/music/apply_effect(mob/living/user)
	. = ..()
	if(!istype(user))
		return
	to_chat(user, SPAN_NOTICE("You feel a continuous rhythm pulsating through your body, and a sudden urge to dance!"))
	to_chat(user, SPAN_NOTICE("Your movements become more fluid and energetic!"))
	user.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/scp294_music_buff, TRUE, -0.5)
	user.adjust_stamina(20)
	addtimer(CALLBACK(user, TYPE_PROC_REF(/mob, remove_movespeed_modifier), /datum/movespeed_modifier/scp294_music_buff), 99 SECONDS)
	addtimer(CALLBACK(user, TYPE_PROC_REF(/mob, adjust_stamina), -20), 99 SECONDS)

/datum/scp294_custom_effect/clarity
	name = "Clarity"
	description = "A liquid that grants unsettling insights."

/datum/scp294_custom_effect/clarity/apply_effect(mob/living/user)
	. = ..()
	if(!istype(user))
		return
	var/list/messages = list(
		"You feel someone watching over you, perhaps several people...",
		"You only exist while the server is running.",
		"The current simulation is running on BYOND.",
		"You are a player character in a heavily modified version of Space Station 13.",
		"You understand far too much. That can't be good.",
	)
	if(SSfoundation_events && length(SSfoundation_events.available_events))
		var/datum/foundation_event/E = pick(SSfoundation_events.available_events)
		messages += "You glimpse threads of fate, revealing a shadow of [E.name] on the horizon."
	to_chat(user, SPAN_WARNING(pick(messages)))

/datum/scp294_custom_effect/purity
	name = "Purity"
	description = "A cleansing liquid that purges all foreign substances."

/datum/scp294_custom_effect/purity/apply_effect(mob/living/user)
	. = ..()
	if(!istype(user))
		return
	to_chat(user, SPAN_NOTICE("You feel a profound cleansing as all foreign substances are purged from your system."))
	if(user.reagents)
		user.reagents.clear_reagents()
		user.reagents.update_total()

/datum/movespeed_modifier/scp294_music_buff
	variable = TRUE
