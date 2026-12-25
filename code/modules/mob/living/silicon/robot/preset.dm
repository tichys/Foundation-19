/mob/living/silicon/robot/syndicate
	lawupdate = FALSE
	scrambledcodes = TRUE
	icon_state = "securityrobot"
	modtype = "Security"
	lawchannel = "State"
	laws = /datum/ai_laws/insurgency_override
	idcard = /obj/item/card/id/syndicate
	module = /obj/item/robot_module/syndicate
	silicon_radio = /obj/item/device/radio/borg/syndicate
	spawn_sound = 'sounds/mecha/nominalsyndi.ogg'
	cell = /obj/item/cell/super
	pitch_toggle = FALSE

/mob/living/silicon/robot/combat
	lawupdate = FALSE
	scrambledcodes = TRUE
	modtype = "Combat"
	module = /obj/item/robot_module/security/combat
	spawn_sound = 'sounds/mecha/nominalsyndi.ogg'
	cell = /obj/item/cell/super
	pitch_toggle = FALSE

/mob/living/silicon/robot/combat/foundation
	laws = /datum/ai_laws/foundation_aggressive
	idcard = /obj/item/card/id/centcom/ERT
	silicon_radio = /obj/item/device/radio/borg/ert

/mob/living/silicon/robot/flying/ascent
	desc = "A small, sleek, dangerous-looking hover-drone."
	speak_statement = "clicks"
	speak_exclamation = "rasps"
	speak_query = "chirps"
	lawupdate = FALSE
	scrambledcodes = TRUE
	speed = -2
	icon_state = "drone-ascent"
	spawn_sound = 'sounds/voice/ascent1.ogg'
	cell =   /obj/item/cell/mantid
//	laws =   /datum/ai_laws/ascent
	idcard = /obj/item/card/id/ascent
	module = /obj/item/robot_module/flying/ascent
	req_access = list(ACCESS_ASCENT)
	silicon_radio = null
	machine_restriction = FALSE
	faction = "kharmaani"
	var/global/ascent_drone_count = 0

/mob/living/silicon/robot/flying/ascent/add_ion_law(law)
	return FALSE

/mob/living/silicon/robot/flying/ascent/Initialize()
	. = ..()
	remove_language(LANGUAGE_ENGLISH)
	remove_language(LANGUAGE_EAL)
	remove_language(LANGUAGE_ROBOT_GLOBAL)
	default_language = all_languages[LANGUAGE_MANTID_NONVOCAL]

/mob/living/silicon/robot/flying/ascent/examine(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.species.name == SPECIES_SKRELL) // TODO make codex searches able to check the reader's species.
			to_chat(H, SPAN_NOTICE("You recognize it as a product of the warlike, insectoid Ascent, long-time rivals to your people."))
			return
	to_chat(user, SPAN_NOTICE("The design is clearly not of human manufacture."))

/mob/living/silicon/robot/flying/ascent/initialize_components()
	components["actuator"] =       new/datum/robot_component/actuator/ascent(src)
	components["power cell"] =     new/datum/robot_component/cell/ascent(src)
	components["diagnosis unit"] = new/datum/robot_component/diagnosis_unit(src)
	components["armour"] =         new/datum/robot_component/armour/light(src)

/mob/living/silicon/robot/flying/ascent/law_channels()
	var/list/channels = new()
	channels += additional_law_channels
	channels += LANGUAGE_MANTID_BROADCAST
	return channels

/mob/living/silicon/robot/flying/ascent/statelaws(datum/ai_laws/laws)
	var/prefix = ""
	if (lawchannel == LANGUAGE_MANTID_BROADCAST)
		prefix = "[get_language_prefix()]\["

	if (prefix)
		dostatelaws(lawchannel, prefix, laws)
	else
		..()


// Since they don't have binary, camera or radio to soak
// damage, they get some hefty buffs to cell and actuator.
/datum/robot_component/actuator/ascent
	max_damage = 100
/datum/robot_component/cell/ascent
	max_damage = 100

/mob/living/silicon/robot/flying/ascent/Initialize()
	. = ..()
	name = "Strange Cyborg [rand(0, 500)]"

// Sorry, you're going to have to actually deal with these guys.
/mob/living/silicon/robot/flying/ascent/flash_eyes(intensity = FLASH_PROTECTION_MODERATE, override_blindness_check = FALSE, affect_silicon = FALSE, visual = FALSE, type = /atom/movable/screen/fullscreen/flash)
	emp_act(2)

/mob/living/silicon/robot/flying/ascent/emp_act(severity)
	adjust_confusion_up_to(rand(3, 5) SECONDS, (severity == 1 ? 40 SECONDS : 30 SECONDS))

/mob/living/silicon/robot/platform
	name = "support platform"
	desc = "A large quadrupedal AI platform, colloquially known as a 'think-tank' due to the flexible onboard intelligence."
	icon = 'icons/mob/robots_platform.dmi'
	icon_state = "tachi"
	color = "#68a2f2"
	cell = /obj/item/cell/super
	idcard = /obj/item/card/id/platform
	dismantle_type = /obj/item/robot_parts/robot_suit/platform
	lawupdate = FALSE
	modtype = "Standard"
	speak_statement = "chirps"
	mob_bump_flag = HEAVY
	mob_swap_flags = ~HEAVY
	mob_push_flags = HEAVY
	mob_size = MOB_LARGE
	module_category = ROBOT_MODULE_TYPE_PLATFORM
	module = /obj/item/robot_module/robot/platform
	var/mapped = FALSE
	var/has_had_player = FALSE
	var/platform_respawn_time = 3 MINUTES
	var/last_recharge_state = FALSE
	var/recharge_complete = FALSE
	var/recharger_charge_amount = 2 KILOWATTS
	var/recharger_tick_cost = 16 KILOWATTS
	var/weakref/recharging

/mob/living/silicon/robot/platform/Initialize()
	if(mapped && !mmi)
		mmi = new /obj/item/device/mmi/digital/robot(src)
	. = ..()
	if(mapped)
		SetName("inactive [initial(name)]")
	update_icon()

/mob/living/silicon/robot/platform/initialize_components()
	components["actuator"] = new /datum/robot_component/actuator(src)
	components["radio"] = new /datum/robot_component/radio(src)
	components["power cell"] = new /datum/robot_component/cell(src)
	components["diagnosis unit"] = new /datum/robot_component/diagnosis_unit(src)
	components["camera"] = new /datum/robot_component/camera(src)
	components["comms"] = new /datum/robot_component/binary_communication(src)
	components["armour"] = new /datum/robot_component/armour/platform(src)

/mob/living/silicon/robot/platform/updatename(prefix as text)
	if(prefix)
		modtype = prefix
	braintype = BORG_BRAINTYPE_PLATFORM
	var/changed_name = custom_name ? custom_name : "[modtype] [braintype]-[num2text(ident)]"
	create_or_rename_email(changed_name, "root.rt")
	real_name = changed_name
	name = real_name
	if(mind)
		mind.name = changed_name
	if(camera)
		camera.c_tag = changed_name

/mob/living/silicon/robot/platform/Login()
	..()
	has_had_player = TRUE

/mob/living/silicon/robot/platform/Destroy()
	var/obj/item/robot_module/robot/platform/thinktank_module = module
	if(istype(thinktank_module) && thinktank_module.stored_atoms)
		for(var/weakref/drop_ref in thinktank_module.stored_atoms.Copy())
			var/atom/movable/drop_atom = drop_ref.resolve()
			if(istype(drop_atom) && !QDELETED(drop_atom) && drop_atom.loc == src)
				drop_atom.dropInto(loc)
		thinktank_module.stored_atoms = null
	if(recharging)
		var/obj/item/cell/recharging_atom = recharging.resolve()
		if(istype(recharging_atom) && recharging_atom.loc == src)
			recharging_atom.dropInto(loc)
		recharging = null
	return ..()

/mob/living/silicon/robot/platform/examine(mob/user, distance)
	. = ..(user, distance)
	if(distance <= 3)
		if(recharging)
			var/obj/item/cell/recharging_atom = recharging.resolve()
			if(istype(recharging_atom) && !QDELETED(recharging_atom))
				to_chat(user, SPAN_NOTICE("It has \a [recharging_atom] slotted into its recharging port."))
				to_chat(user, SPAN_NOTICE("The cell readout shows [round(recharging_atom.percent(), 1)]% charge."))
			else
				to_chat(user, SPAN_NOTICE("Its recharging port is empty."))
		else
			to_chat(user, SPAN_NOTICE("Its recharging port is empty."))
		var/obj/item/robot_module/robot/platform/thinktank_module = module
		if(istype(thinktank_module) && length(thinktank_module.stored_atoms))
			var/list/atom_names = list()
			for(var/weakref/stored_ref in thinktank_module.stored_atoms)
				var/atom/movable/AM = stored_ref.resolve()
				if(istype(AM))
					atom_names += "\a [AM]"
			if(length(atom_names))
				to_chat(user, SPAN_NOTICE("It has [english_list(atom_names)] loaded into its transport bay."))
		else
			to_chat(user, SPAN_NOTICE("Its cargo bay is empty."))

/mob/living/silicon/robot/platform/on_update_icon()
	cut_overlays()
	underlays.Cut()
	var/use_armor_color
	var/use_pupil_color
	var/use_base_color
	var/use_eye_color
	var/use_state
	var/list/use_decals
	var/obj/item/robot_module/robot/platform/tank_module = module
	if(istype(tank_module))
		use_pupil_color = tank_module.pupil_color
		use_base_color = tank_module.base_color
		use_eye_color = tank_module.eye_color
		use_armor_color = tank_module.armor_color
		icon = tank_module.user_icon
		use_state = tank_module.user_icon_state
		use_decals = tank_module.decals
	else
		tank_module = /obj/item/robot_module/robot/platform
		use_pupil_color = initial(tank_module.pupil_color)
		use_base_color = initial(tank_module.base_color)
		use_eye_color = initial(tank_module.eye_color)
		use_armor_color = initial(tank_module.armor_color)
		icon = initial(tank_module.user_icon)
		use_state = initial(tank_module.user_icon_state)

	icon_state = "blank"
	color = null

	var/image/I = image(icon, use_state)
	I.color = use_base_color
	I.appearance_flags |= (RESET_COLOR|PIXEL_SCALE)
	underlays += I

	if(use_armor_color)
		I = image(icon, "[use_state]_armour")
		I.color = use_armor_color
		I.appearance_flags |= (RESET_COLOR|PIXEL_SCALE)
		add_overlay(I)

	for(var/decal in use_decals)
		I = image(icon, "[use_state]_[decal]")
		I.color = use_decals[decal]
		I.appearance_flags |= (RESET_COLOR|PIXEL_SCALE)
		add_overlay(I)

	if(use_eye_color)
		I = image(icon, "[use_state]_eyes")
		I.color = use_eye_color
		I.appearance_flags |= (RESET_COLOR|PIXEL_SCALE)
		add_overlay(I)

	if(use_pupil_color && client && key && stat == CONSCIOUS)
		I = image(icon, "[use_state]_pupils")
		I.color = use_pupil_color
		I.plane = EFFECTS_ABOVE_LIGHTING_PLANE
		I.appearance_flags |= (RESET_COLOR|PIXEL_SCALE)
		add_overlay(I)

	if(opened)
		add_overlay("[use_state]-open")
		if(wiresexposed)
			I = image(icon, "[use_state]-wires")
		else if(cell)
			I = image(icon, "[use_state]-cell")
		else
			I = image(icon, "[use_state]-nowires")
		I.appearance_flags |= (RESET_COLOR|PIXEL_SCALE)
		add_overlay(I)

/mob/living/silicon/robot/platform/use_power()
	. = ..()
	if(stat != DEAD && cell)
		var/turf/current_turf = get_turf(src)
		var/outdoors = istype(current_turf, /turf/space) || (current_turf && current_turf.is_outside())
		if(outdoors != last_recharge_state)
			last_recharge_state = outdoors
			if(outdoors)
				to_chat(src, SPAN_NOTICE("<b>Your integrated solar panels begin recharging your battery.</b>"))
			else
				to_chat(src, SPAN_DANGER("Your integrated solar panels cease recharging your battery."))
		if(outdoors)
			var/charge_amt = recharger_charge_amount * CELLRATE
			cell.give(charge_amt)
			used_power_this_tick -= charge_amt
			if(module)
				module.respawn_consumable(src, charge_amt / 50)
		if(recharging)
			var/obj/item/cell/recharging_atom = recharging.resolve()
			if(!istype(recharging_atom) || QDELETED(recharging_atom) || recharging_atom.loc != src)
				recharging = null
				return
			if(recharging_atom.percent() < 100)
				var/charge_amount = recharger_tick_cost * CELLRATE
				if(cell.check_charge(charge_amount * 1.5) && cell.checked_use(charge_amount))
					recharging_atom.give(charge_amount)
					used_power_this_tick += charge_amount
			if(!recharge_complete && recharging_atom.percent() >= 100)
				recharge_complete = TRUE
				visible_message(SPAN_NOTICE("\The [src] beeps and flashes a green light above \his recharging port."))

/mob/living/silicon/robot/platform/death(gibbed, deathmessage, show_dead_message)
	if(gibbed)
		if(recharging)
			var/obj/item/cell/recharging_atom = recharging.resolve()
			if(istype(recharging_atom) && !QDELETED(recharging_atom) && recharging_atom.loc == src)
				recharging_atom.dropInto(loc)
				recharging_atom.throw_at(get_edge_target_turf(src, pick(GLOB.alldirs)), rand(1, 3), 30)
			recharging = null
		var/obj/item/robot_module/robot/platform/thinktank_module = module
		if(istype(thinktank_module) && thinktank_module.stored_atoms)
			for(var/weakref/stored_ref in thinktank_module.stored_atoms.Copy())
				var/atom/movable/dropping = stored_ref.resolve()
				if(istype(dropping) && !QDELETED(dropping) && dropping.loc == src)
					dropping.dropInto(loc)
					dropping.throw_at(get_edge_target_turf(src, pick(GLOB.alldirs)), rand(1, 3), 30)
			thinktank_module.stored_atoms = null
	return ..(gibbed, deathmessage, show_dead_message)

/mob/living/silicon/robot/platform/attack_hand(mob/user)
	if(!opened)
		if(recharging)
			var/obj/item/cell/recharging_atom = recharging.resolve()
			if(istype(recharging_atom) && !QDELETED(recharging_atom) && recharging_atom.loc == src)
				recharging_atom.dropInto(loc)
				user.put_in_hands(recharging_atom)
				user.visible_message(SPAN_NOTICE("\The [user] pops \the [recharging_atom] out of \the [src]'s recharging port."))
			recharging = null
			return TRUE
		if(try_remove_cargo(user))
			return TRUE
	return ..()

/mob/living/silicon/robot/platform/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/cell) && !opened)
		if(recharging)
			to_chat(user, SPAN_WARNING("\The [src] already has \a [recharging.resolve()] inserted into its recharging port."))
		else if(user.unEquip(W, src))
			W.forceMove(src)
			recharging = weakref(W)
			recharge_complete = FALSE
			user.visible_message(SPAN_NOTICE("\The [user] slots \the [W] into \the [src]'s recharging port."))
		return TRUE
	return ..()

/mob/living/silicon/robot/platform/attack_ai(mob/user)
	if(isrobot(user) && user.Adjacent(src))
		return try_remove_cargo(user)
	return ..()

/mob/living/silicon/robot/platform/attack_ghost(mob/observer/ghost/user)
	if(!mapped || client || key || stat == DEAD)
		return ..()
	var/confirm = alert("Do you wish to take control of \the [src]?", "Platform Control", "No", "Yes")
	if(confirm != "Yes" || QDELETED(src) || client || key || stat == DEAD)
		return ..()
	if(jobban_isbanned(user, "Robot"))
		to_chat(user, SPAN_WARNING("You are banned from synthetic roles and cannot take control of \the [src]."))
		return
	if(user.timeofdeath && (world.time - user.timeofdeath) < platform_respawn_time)
		to_chat(user, SPAN_WARNING("You must wait before taking control of \the [src]."))
		return
	if(user.mind)
		user.mind.transfer_to(src)
	if(key != user.key)
		key = user.key
	updatename()
	addtimer(CALLBACK(src, TYPE_PROC_REF(/mob/living/silicon/robot/platform, welcome_client)), 1)
	qdel(user)

/mob/living/silicon/robot/platform/proc/welcome_client()
	if(client)
		to_chat(src, SPAN_NOTICE("<b>You are a think-tank</b>, a kind of flexible and adaptive drone intelligence installed into an armoured platform. Your programming compels you to be friendly and helpful wherever possible."))
		SetSleeping(0)
		SetWeakened(0)
		SetParalysis(0)
		resting = FALSE

/mob/living/silicon/robot/platform/proc/can_store_atom(atom/movable/storing, mob/user)
	var/obj/item/robot_module/robot/platform/thinktank_module = module
	if(!istype(thinktank_module))
		to_chat(user, SPAN_WARNING("Select a module first!"))
		return FALSE
	if(!istype(storing))
		to_chat(user, SPAN_WARNING("You cannot store that."))
		return FALSE
	if(!isturf(storing.loc))
		return FALSE
	if(storing.anchored)
		to_chat(user, SPAN_WARNING("\The [storing] won't budge!"))
		return FALSE
	if(storing == src)
		to_chat(user, SPAN_WARNING("You cannot store yourself!"))
		return FALSE
	if(thinktank_module.stored_atoms && length(thinktank_module.stored_atoms) >= thinktank_module.max_stored_atoms)
		to_chat(user, SPAN_WARNING("Your cargo compartment is full."))
		return FALSE
	if(ismob(storing))
		var/mob/M = storing
		if(M.mob_size >= mob_size)
			to_chat(user, SPAN_WARNING("\The [storing] is too big for your storage compartment."))
			return FALSE
	var/storable = FALSE
	for(var/store_type in thinktank_module.can_store_types)
		if(istype(storing, store_type))
			storable = TRUE
			break
	if(storable)
		for(var/store_type in thinktank_module.cannot_store_types)
			if(istype(storing, store_type))
				storable = FALSE
				break
	if(!storable)
		to_chat(user, SPAN_WARNING("You cannot store \the [storing]."))
	return storable

/mob/living/silicon/robot/platform/proc/store_atom(atom/movable/storing, mob/user)
	var/obj/item/robot_module/robot/platform/thinktank_module = module
	if(istype(thinktank_module) && istype(storing))
		storing.forceMove(src)
		if(!thinktank_module.stored_atoms)
			thinktank_module.stored_atoms = list()
		thinktank_module.stored_atoms |= weakref(storing)

/mob/living/silicon/robot/platform/proc/drop_stored_atom(atom/movable/ejecting, mob/user)
	var/obj/item/robot_module/robot/platform/thinktank_module = module
	if(!istype(thinktank_module))
		return
	if(!ejecting && thinktank_module.stored_atoms && length(thinktank_module.stored_atoms))
		var/weakref/stored_ref = thinktank_module.stored_atoms[length(thinktank_module.stored_atoms)]
		if(istype(stored_ref))
			ejecting = stored_ref.resolve()
	if(ejecting)
		thinktank_module.stored_atoms -= weakref(ejecting)
		if(!QDELETED(ejecting) && ejecting.loc == src)
			ejecting.dropInto(loc)
			if(user == src)
				visible_message(SPAN_NOTICE("\The [src] ejects \the [ejecting] from its cargo compartment."))
			else if(user)
				user.visible_message(SPAN_NOTICE("\The [user] pulls \the [ejecting] from \the [src]'s cargo compartment."))

/mob/living/silicon/robot/platform/proc/try_remove_cargo(mob/user)
	var/obj/item/robot_module/robot/platform/thinktank_module = module
	if(!istype(thinktank_module) || !thinktank_module.stored_atoms || !length(thinktank_module.stored_atoms) || !istype(user))
		return FALSE
	var/weakref/remove_ref = thinktank_module.stored_atoms[length(thinktank_module.stored_atoms)]
	var/atom/movable/removing = remove_ref?.resolve()
	if(!istype(removing) || QDELETED(removing) || removing.loc != src)
		thinktank_module.stored_atoms -= remove_ref
	else
		user.visible_message(SPAN_NOTICE("\The [user] begins unloading \the [removing] from \the [src]'s cargo compartment."))
		if(do_after(user, 3 SECONDS, src) && !QDELETED(removing) && removing.loc == src)
			drop_stored_atom(removing, user)
	return TRUE

/mob/living/silicon/robot/platform/verb/drop_stored_atom_verb()
	set name = "Eject Cargo"
	set category = "Silicon Commands"
	set desc = "Drop something from your internal storage."
	if(incapacitated())
		to_chat(src, SPAN_WARNING("You are not in any state to do that."))
		return
	var/obj/item/robot_module/robot/platform/thinktank_module = module
	if(istype(thinktank_module) && thinktank_module.stored_atoms && length(thinktank_module.stored_atoms))
		drop_stored_atom(user = src)
	else
		to_chat(src, SPAN_WARNING("You have nothing in your cargo compartment."))

/mob/living/silicon/robot/platform/MouseDrop_T(atom/movable/dropping, mob/living/user)
	if(!istype(user) || !istype(dropping) || user.incapacitated())
		return FALSE
	if(!can_mouse_drop(dropping, user) || !can_store_atom(dropping, user))
		return FALSE
	if(user == src)
		visible_message(SPAN_NOTICE("\The [src] begins loading \the [dropping] into its cargo compartment."))
	else
		user.visible_message(SPAN_NOTICE("\The [user] begins loading \the [dropping] into \the [src]'s cargo compartment."))
	if(do_after(user, 3 SECONDS, src) && can_mouse_drop(dropping, user) && can_store_atom(dropping, user))
		store_atom(dropping, user)
	return FALSE

/mob/living/silicon/robot/platform/proc/can_mouse_drop(atom/dropping, mob/user)
	if(!istype(user) || !istype(dropping) || QDELETED(dropping) || QDELETED(user) || QDELETED(src))
		return FALSE
	if(user.incapacitated() || !Adjacent(user) || !dropping.Adjacent(user))
		return FALSE
	return TRUE
/mob/living/silicon/robot/gravekeeper
	lawupdate = FALSE
	scrambledcodes = TRUE
	icon_state = "sleek-gravekeeper"
	modtype = "Gravekeeper"
	lawchannel = "State"
	braintype = "Drone"
	idcard = /obj/item/card/id
	icon_selected = TRUE
	cell = /obj/item/cell/high
	spawn_sound = 'sounds/mecha/nominalsyndi.ogg'
	pitch_toggle = FALSE
	laws = /datum/ai_laws/gravekeeper
	module = /obj/item/robot_module/robot/gravekeeper

/mob/living/silicon/robot/gravekeeper/Initialize()
	. = ..()
	if(!istype(mmi, /obj/item/device/mmi/digital/robot))
		mmi = new /obj/item/device/mmi/digital/robot(src)
	updatename("Gravekeeper")
	update_icon()

/mob/living/silicon/robot/flying/lost
	lawupdate = FALSE
	scrambledcodes = TRUE
	icon_state = "drone-lost"
	modtype = "Lost"
	lawchannel = "State"
	braintype = "Drone"
	idcard = /obj/item/card/id
	icon_selected = TRUE
	cell = /obj/item/cell/high
	spawn_sound = 'sounds/mecha/nominalsyndi.ogg'
	pitch_toggle = FALSE
	module = /obj/item/robot_module/robot/lost

/mob/living/silicon/robot/flying/lost/Initialize()
	. = ..()
	if(!istype(mmi, /obj/item/device/mmi/digital/robot))
		mmi = new /obj/item/device/mmi/digital/robot(src)
	updatename("Lost")
	update_icon()

/mob/living/silicon/robot/flying/lost/randomlaws/Initialize()
	. = ..()
	laws = give_random_lawset()