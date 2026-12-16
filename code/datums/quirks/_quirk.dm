//every quirk in this folder should be coded around being applied on spawn
//these are NOT "mob quirks" like GOTTAGOFAST, but exist as a medium to apply them and other different effects
/datum/quirk
	abstract_type = /datum/quirk

	var/name = "Test Quirk"
	var/desc = "This is a test quirk."
	var/quirk_genre = QUIRK_GENRE_NEUTRAL
	/// Signed point value: negative = cost (boon), positive = points granted (bane). Null derives from genre.
	var/quirk_points = null
	var/quirk_flags = QUIRK_HUMAN_ONLY
	var/mob/living/quirk_holder
	var/gain_text
	var/lose_text
	var/medical_record_text
	var/mob_trait
	var/list/incompatible_quirks = list()

/datum/quirk/Destroy()
	if(quirk_holder)
		remove_from_current_holder()
	return ..()

/datum/quirk/proc/on_holder_qdeleting(mob/living/source, force)
	SIGNAL_HANDLER
	qdel(src)

/datum/quirk/proc/add_to_holder(mob/living/new_holder, quirk_transfer = FALSE, client/client_source)
	if(!new_holder)
		CRASH("Quirk attempted to be added to null mob.")

	if((quirk_flags & QUIRK_HUMAN_ONLY) && !ishuman(new_holder))
		CRASH("Human only quirk attempted to be added to non-human mob.")

	if(new_holder.has_quirk(type))
		CRASH("Quirk attempted to be added to mob which already had this quirk.")

	if(quirk_holder)
		CRASH("Attempted to add quirk to a holder when it already has a holder.")

	quirk_holder = new_holder
	quirk_holder.quirks += src
	client_source = client_source || quirk_holder.client

	if(mob_trait)
		ADD_TRAIT(quirk_holder, mob_trait, QUIRK_TRAIT)

	add()

	if(quirk_flags & QUIRK_PROCESSES)
		START_PROCESSING(SSquirks, src)

	if(!quirk_transfer)
		if(gain_text)
			to_chat(quirk_holder, gain_text)
		add_unique(client_source)

		if(quirk_holder.client)
			post_add()
		else
			RegisterSignal(quirk_holder, COMSIG_MOB_LOGIN, PROC_REF(on_quirk_holder_first_login))

	RegisterSignal(quirk_holder, COMSIG_PARENT_QDELETING, PROC_REF(on_holder_qdeleting))

	return TRUE

/datum/quirk/proc/remove_from_current_holder(quirk_transfer = FALSE)
	if(!quirk_holder)
		CRASH("Attempted to remove quirk from the current holder when it has no current holder.")

	UnregisterSignal(quirk_holder, list(COMSIG_MOB_LOGIN, COMSIG_PARENT_QDELETING))

	quirk_holder.quirks -= src

	if(!quirk_transfer && lose_text)
		to_chat(quirk_holder, lose_text)

	if(mob_trait)
		REMOVE_TRAIT(quirk_holder, mob_trait, QUIRK_TRAIT)

	if(quirk_flags & QUIRK_PROCESSES)
		STOP_PROCESSING(SSquirks, src)

	remove()

	quirk_holder = null

/datum/quirk/proc/on_quirk_holder_first_login(mob/living/source)
	SIGNAL_HANDLER
	UnregisterSignal(source, COMSIG_MOB_LOGIN)
	INVOKE_ASYNC(src, PROC_REF(post_add))

/datum/quirk/proc/add()
	return

/datum/quirk/proc/add_unique(client/client_source)
	return

/datum/quirk/proc/remove()
	return

/datum/quirk/proc/post_add()
	return

/datum/quirk/Process(seconds_per_tick, times_fired)
	return PROCESS_KILL

/datum/quirk/item_quirk
	abstract_type = /datum/quirk/item_quirk
	var/list/where_items_spawned
	var/open_backpack = FALSE

/datum/quirk/item_quirk/proc/give_item_to_holder(quirk_item, list/valid_slots, flavour_text = null, default_location = "at your feet", notify_player = TRUE)
	if(ispath(quirk_item))
		quirk_item = new quirk_item(get_turf(quirk_holder))

	var/mob/living/carbon/human/human_holder = quirk_holder
	var/where = human_holder.equip_in_one_of_slots(quirk_item, valid_slots, del_on_fail = FALSE) || default_location

	if(where == slot_back_str)
		open_backpack = TRUE

	if(notify_player)
		LAZYADD(where_items_spawned, SPAN_NOTICE("You have \a [quirk_item] [where]. [flavour_text]"))

/datum/quirk/item_quirk/post_add()
	if(open_backpack)
		var/mob/living/carbon/human/human_holder = quirk_holder
		if(human_holder.back)
			human_holder.back.attack_hand(human_holder)

	for(var/chat_string in where_items_spawned)
		to_chat(quirk_holder, chat_string)

	where_items_spawned = null

/mob/living/proc/get_quirk_string(medical, category = CAT_QUIRK_ALL)
	var/list/dat = list()
	switch(category)
		if(CAT_QUIRK_ALL)
			for(var/datum/quirk/T as anything in quirks)
				if(medical && !T.medical_record_text)
					continue
				dat += medical ? T.medical_record_text : T.name

		if(CAT_QUIRK_DISABILITIES)
			for(var/datum/quirk/T as anything in quirks)
				if(medical && !T.medical_record_text)
					continue
				if(T.quirk_genre == QUIRK_GENRE_BANE)
					dat += medical ? T.medical_record_text : T.name

		if(CAT_QUIRK_NOTES)
			for(var/datum/quirk/T as anything in quirks)
				if(medical && !T.medical_record_text)
					continue
				if(T.quirk_genre != QUIRK_GENRE_BOON)
					dat += medical ? T.medical_record_text : T.name

	if(!dat.len)
		return medical ? "No issues have been declared." : "None"

	return medical ? dat.Join("<br>") : dat.Join(", ")

/mob/living/proc/cleanse_quirk_datums()
	QDEL_LIST(quirks)

/mob/living/proc/transfer_quirk_datums(mob/living/to_mob)
	var/datum/preferences/to_pass = client || to_mob.client
	for(var/datum/quirk/quirk as anything in quirks)
		if((quirk.quirk_flags & QUIRK_HUMAN_ONLY) && !ishuman(to_mob))
			continue
		quirk.remove_from_current_holder(quirk_transfer = TRUE)
		quirk.add_to_holder(to_mob, quirk_transfer = TRUE, client_source = to_pass)

/proc/cmp_quirk_asc(datum/quirk/A, datum/quirk/B)
	var/a_sign = initial(A.quirk_genre) * -1
	var/b_sign = initial(B.quirk_genre) * -1

	var/a_name = initial(A.name)
	var/b_name = initial(B.name)

	if(a_sign != b_sign)
		return a_sign - b_sign
	return sorttext(b_name, a_name)
