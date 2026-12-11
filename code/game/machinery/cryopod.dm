/*
 * Cryogenic refrigeration unit. Basically a despawner.
 * Stealing a lot of concepts/code from sleepers due to massive laziness.
 * The despawn tick will only fire if it's been more than time_till_despawned ticks
 * since time_entered, which is world.time when the occupant moves in.
 */


//Main cryopod console.

/obj/machinery/computer/cryopod
	name = "cryogenic oversight console"
	desc = "An interface between crew and the cryogenic storage oversight systems."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "cellconsole"
	density = FALSE
	interact_offline = 1
	var/mode = null
	var/view_mode = null

	//Used for logging people entering cryosleep and important items they are carrying.
	var/list/frozen_crew = list()
	var/list/frozen_items = list()
	var/list/_admin_logs = list() // _ so it shows first in VV

	var/storage_type = "crewmembers"
	var/storage_name = "Cryogenic Oversight Control"
	var/allow_items = 1

/obj/machinery/computer/cryopod/robot
	name = "robotic storage console"
	desc = "An interface between crew and the robotic storage systems."
	icon = 'icons/obj/robot_storage.dmi'
	icon_state = "console"

	storage_type = "cyborgs"
	storage_name = "Robotic Storage Control"
	allow_items = 0

/obj/machinery/computer/cryopod/living_quarters
	name = "living quarters oversight console"
	desc = "An interface between the main ship and the living quarters where the crew lives."

	storage_name = "Living Quarters Oversight Control"
	allow_items = TRUE

/obj/machinery/computer/cryopod/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/computer/cryopod/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		view_mode = null
		ui = new(user, src, "CryopodConsole", "Cryopod Console")
		ui.open()

/obj/machinery/computer/cryopod/tgui_data(mob/user)
	var/list/data = list()
	data["storage_name"] = storage_name
	data["storage_type"] = storage_type
	data["allow_items"] = allow_items
	data["user_name"] = user.real_name
	data["view_mode"] = view_mode
	var/list/crew = list()
	for(var/person in frozen_crew)
		crew += person
	data["frozen_crew"] = crew
	var/list/items = list()
	for(var/obj/item/I in frozen_items)
		items += list(list(
			"name" = I.name,
			"ref" = REF(I)))
	data["frozen_items"] = items
	return data

/obj/machinery/computer/cryopod/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("log")
			view_mode = "log"
		if("view")
			if(!allow_items) return TRUE
			view_mode = "view"
		if("item")
			if(!allow_items) return TRUE
			if(frozen_items.len == 0)
				to_chat(usr, SPAN_NOTICE("There is nothing to recover from storage."))
				return TRUE
			view_mode = "recover"
		if("recover")
			if(!allow_items) return TRUE
			if(frozen_items.len == 0)
				to_chat(usr, SPAN_NOTICE("There is nothing to recover from storage."))
				return TRUE
			var/obj/item/I = locate(params["item"])
			if(isnull(I))
				return TRUE
			if(!(I in frozen_items))
				to_chat(usr, SPAN_NOTICE("\The [I] is no longer in storage."))
				return TRUE
			visible_message(SPAN_NOTICE("The console beeps happily as it disgorges \the [I]."), range = 3)
			I.dropInto(loc)
			frozen_items -= I
		if("allitems")
			if(!allow_items) return TRUE
			if(frozen_items.len == 0)
				to_chat(usr, SPAN_NOTICE("There is nothing to recover from storage."))
				return TRUE
			visible_message(SPAN_NOTICE("The console beeps happily as it disgorges the desired objects."), range = 3)
			for(var/obj/item/I in frozen_items)
				I.dropInto(loc)
				frozen_items -= I
		if("back")
			view_mode = null
	SStgui.update_uis(src)
	return TRUE

/obj/item/stock_parts/circuitboard/cryopodcontrol
	name = "Circuit board (Cryogenic Oversight Console)"
	build_path = /obj/machinery/computer/cryopod
	origin_tech = list(TECH_DATA = 3)

/obj/item/stock_parts/circuitboard/robotstoragecontrol
	name = "Circuit board (Robotic Storage Console)"
	build_path = /obj/machinery/computer/cryopod/robot
	origin_tech = list(TECH_DATA = 3)

/obj/item/circuitboard/living_quarters_cryo
	name = "Circuit board (Living Quarters Console)"
	origin_tech = list(TECH_DATA = 3)

//Decorative structures to go alongside cryopods.
/obj/structure/cryofeed

	name = "cryogenic feed"
	desc = "A bewildering tangle of machinery and pipes."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "cryo_rear"
	anchored = TRUE
	dir = WEST

//Cryopods themselves.
/obj/machinery/cryopod
	name = "cryogenic freezer"
	desc = "A man-sized pod for entering suspended animation."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "body_scanner_0"
	density = TRUE
	anchored = TRUE
	dir = WEST

	var/base_icon_state = "body_scanner_0"
	var/occupied_icon_state = "body_scanner_1"
	var/on_store_message = "has entered long-term storage."
	var/on_store_visible_message = "hums and hisses as it moves $occupant$ into storage." // $occupant$ is automatically converted to the occupant's name
	var/on_store_name = "Cryogenic Oversight"
	var/on_enter_occupant_message = "You feel cool air surround you. You go numb as your senses turn inward."
	var/allow_occupant_types = list(/mob/living/carbon/human)
	var/disallow_occupant_types = list()

	var/mob/occupant = null       // Person waiting to be despawned.
	var/time_till_despawn = 5 MINUTES // how long an ssd sleeper waits before despawning~
	var/time_entered = 0          // Used to keep track of the safe period.
	var/obj/item/device/radio/intercom/announce //
	var/announce_despawn = TRUE

	var/obj/machinery/computer/cryopod/control_computer
	var/last_no_computer_message = 0
	var/applies_stasis = 1

	// These items are preserved when the process() despawn proc occurs.
	var/list/preserve_items = list(
		/obj/item/integrated_circuit/manipulation/bluespace_rift,
		/obj/item/integrated_circuit/input/teleporter_locator,
		/obj/item/card/id/captains_spare,
		/obj/item/aicard,
		/obj/item/device/mmi,
		/obj/item/device/paicard,
		/obj/item/gun,
		/obj/item/pinpointer,
		/obj/item/clothing/suit,
		/obj/item/clothing/shoes/magboots,
		/obj/item/blueprints,
		/obj/item/clothing/head/helmet/space,
		/obj/item/storage/internal
	)

/obj/machinery/cryopod/robot
	name = "robotic storage unit"
	desc = "A storage unit for robots."
	icon = 'icons/obj/robot_storage.dmi'
	icon_state = "pod_0"
	base_icon_state = "pod_0"
	occupied_icon_state = "pod_1"
	on_store_message = "has entered robotic storage."
	on_store_name = "Robotic Storage Oversight"
	on_enter_occupant_message = "The storage unit broadcasts a sleep signal to you. Your systems start to shut down, and you enter low-power mode."
	allow_occupant_types = list(/mob/living/silicon/robot)
	disallow_occupant_types = list(/mob/living/silicon/robot/drone)
	applies_stasis = 0

/obj/machinery/cryopod/living_quarters
	name = "living quarters lift"
	desc = "A lift heading to the living quarters."
	icon = 'icons/obj/crew_quarters_lift.dmi'
	icon_state = "lift_open"
	base_icon_state = "lift_open"
	occupied_icon_state = "lift_occupied"
	on_store_message = "has departed for the living quarters."
	on_store_name = "Living Quarters Oversight"

	on_enter_occupant_message = "The elevator door closes slowly, ready to bring you down to the living quarters."
	disallow_occupant_types = list(/mob/living/silicon/robot)

/obj/machinery/cryopod/lifepod
	name = "life pod"
	desc = "A man-sized pod for entering suspended animation. Dubbed 'cryocoffin' by more cynical spacers, it is pretty barebone, counting on stasis system to keep the victim alive rather than packing extended supply of food or air. Can be ordered with symbols of common religious denominations to be used in space funerals too."
	on_store_name = "Life Pod Oversight"
	time_till_despawn = 20 MINUTES
	icon_state = "redpod0"
	base_icon_state = "redpod0"
	occupied_icon_state = "redpod1"
	var/launched = 0
	var/datum/gas_mixture/airtank

/obj/machinery/cryopod/lifepod/Initialize()
	. = ..()
	airtank = new()
	airtank.temperature = T0C
	airtank.adjust_gas(GAS_OXYGEN, MOLES_O2STANDARD, 0)
	airtank.adjust_gas(GAS_NITROGEN, MOLES_N2STANDARD)

/obj/machinery/cryopod/lifepod/return_air()
	return airtank

/obj/machinery/cryopod/lifepod/proc/launch()
	launched = 1
	for(var/d in GLOB.cardinal)
		var/turf/T = get_step(src,d)
		var/obj/machinery/door/blast/B = locate() in T
		if(B?.density)
			B.force_open()
			break

	var/list/possible_locations = list()
	if(GLOB.using_map.use_overmap)
		var/obj/effect/overmap/visitable/O = map_sectors["[z]"]
		for(var/obj/effect/overmap/visitable/OO in range(O,2))
			if(OO.in_space || istype(OO,/obj/effect/overmap/visitable/sector/exoplanet))
				possible_locations |= text2num(level)

	var/newz = GLOB.using_map.get_empty_zlevel()
	if(possible_locations.len && prob(10))
		newz = pick(possible_locations)
	var/turf/nloc = locate(rand(TRANSITIONEDGE, world.maxx-TRANSITIONEDGE), rand(TRANSITIONEDGE, world.maxy-TRANSITIONEDGE),newz)
	if(!isspaceturf(nloc))
		explosion(nloc, 1, 2, 3)
	playsound(loc,'sounds/effects/rocket.ogg',100)
	forceMove(nloc)

//Don't use these for in-round leaving
/obj/machinery/cryopod/lifepod/Process()
	if(evacuation_controller && evacuation_controller.state >= EVAC_LAUNCHING)
		if(occupant && !launched)
			launch()
		..()

/obj/machinery/cryopod/New()
	announce = new /obj/item/device/radio/intercom(src)
	..()

/obj/machinery/cryopod/Destroy()
	if(occupant)
		occupant.forceMove(loc)
	. = ..()

/obj/machinery/cryopod/Initialize()
	. = ..()
	find_control_computer()

/obj/machinery/cryopod/proc/find_control_computer(urgent=0)
	// Workaround for http://www.byond.com/forum/?post=2007448
	for(var/obj/machinery/computer/cryopod/C in src.loc.loc)
		control_computer = C
		break
	// control_computer = locate(/obj/machinery/computer/cryopod) in src.loc.loc

	// Don't send messages unless we *need* the computer, and less than five minutes have passed since last time we messaged
	if(!control_computer && urgent && last_no_computer_message + 5*60*10 < world.time)
		log_and_message_staff("Cryopod in [src.loc.loc] could not find control computer!")
		last_no_computer_message = world.time

	return control_computer != null

/obj/machinery/cryopod/proc/check_occupant_allowed(mob/M)
	var/correct_type = 0
	for(var/type in allow_occupant_types)
		if(istype(M, type))
			correct_type = 1
			break

	if(!correct_type) return 0

	for(var/type in disallow_occupant_types)
		if(istype(M, type))
			return 0

	return 1

/obj/machinery/cryopod/examine(mob/user)
	. = ..()
	if (occupant && user.Adjacent(src))
		occupant.examine(arglist(args))

//Lifted from Unity stasis.dm and refactored.
/obj/machinery/cryopod/Process()
	if(occupant)
		if(applies_stasis && iscarbon(occupant) && (world.time > time_entered + 20 SECONDS))
			var/mob/living/carbon/C = occupant
			C.SetStasis(2)

		//Allow a ten minute gap between entering the pod and actually despawning.
		// Only provide the gap if the occupant hasn't ghosted
		if ((world.time - time_entered < time_till_despawn) && (occupant.ckey))
			return

		if(!occupant.client && occupant.stat<2) //Occupant is living and has no client.
			if(!control_computer)
				if(!find_control_computer(urgent=1))
					return

			despawn_occupant()

// This function can not be undone; do not call this unless you are sure
// Also make sure there is a valid control computer
/obj/machinery/cryopod/robot/despawn_occupant()
	var/mob/living/silicon/robot/R = occupant
	if(!istype(R)) return ..()

	qdel(R.mmi)
	for(var/obj/item/I in R.module) // the tools the borg has; metal, glass, guns etc
		for(var/obj/item/O in I) // the things inside the tools, if anything; mainly for janiborg trash bags
			O.forceMove(R)
		qdel(I)
	qdel(R.module)

	. = ..()

// This function can not be undone; do not call this unless you are sure
// Also make sure there is a valid control computer
/obj/machinery/cryopod/proc/despawn_occupant()
	if (!occupant)
		log_and_message_staff("A mob was deleted while in a cryopod. This may cause errors!")
		return

	//Drop all items into the pod.
	for(var/obj/item/W in occupant)
		occupant.drop_from_inventory(W)
		W.forceMove(src)

		if(W.contents.len) //Make sure we catch anything not handled by qdel() on the items.
			for(var/obj/item/O in W.contents)
				if(istype(O,/obj/item/storage/internal)) //Stop eating pockets, you fuck!
					continue
				O.forceMove(src)

	//Delete all items not on the preservation list.
	var/list/items = src.contents.Copy()
	items -= occupant // Don't delete the occupant
	items -= announce // or the autosay radio.
	items -= component_parts

	for(var/obj/item/W in items)

		var/preserve = null
		// Snowflaaaake.
		if(istype(W, /obj/item/device/mmi))
			var/obj/item/device/mmi/brain = W
			if(brain.brainmob && brain.brainmob.client && brain.brainmob.key)
				preserve = 1
			else
				continue
		else
			for(var/T in preserve_items)
				if(istype(W,T))
					preserve = 1
					break

		if(!preserve)
			qdel(W)
		else
			if(control_computer && control_computer.allow_items)
				control_computer.frozen_items += W
				W.forceMove(null)
			else
				W.forceMove(src.loc)

	SEND_SIGNAL(occupant, COMSIG_HUMAN_DESPAWNED)

	//Update any existing objectives involving this mob.
	for(var/datum/objective/O in all_objectives)
		// We don't want revs to get objectives that aren't for heads of staff. Letting
		// them win or lose based on cryo is silly so we remove the objective.
		if(O.target == occupant.mind)
			if(O.owner && O.owner.current)
				to_chat(O.owner.current, SPAN_WARNING("You get the feeling your target is no longer within your reach..."))
			qdel(O)

	//Handle job slot/tater cleanup.
	if(occupant.mind)
		if(occupant.mind.assigned_job)
			occupant.mind.assigned_job.clear_slot()

		if(occupant.mind.objectives.len)
			occupant.mind.objectives = null
			occupant.mind.special_role = null

	// Delete them from datacore.
	var/sanitized_name = occupant.real_name
	sanitized_name = sanitize(sanitized_name)
	var/datum/computer_file/report/crew_record/R = get_crewmember_record(sanitized_name)
	if(R)
		qdel(R)

	icon_state = base_icon_state

	//TODO: Check objectives/mode, update new targets if this mob is the target, spawn new antags?


	//Make an announcement and log the person entering storage.

	// Titles should really be fetched from data records
	//  and records should not be fetched by name as there is no guarantee names are unique
	var/role_alt_title = occupant.mind ? occupant.mind.role_alt_title : "Unknown"

	if(control_computer)
		control_computer.frozen_crew += "[occupant.real_name], [role_alt_title] - [station_time_timestamp("hh:mm")]"
		control_computer._admin_logs += "[key_name(occupant)] ([role_alt_title]) at [station_time_timestamp("hh:mm")]"
	log_and_message_staff("[key_name(occupant)] ([role_alt_title]) entered cryostorage.")

	if(announce_despawn)
		announce.autosay("[occupant.real_name], [role_alt_title], [on_store_message]", "[on_store_name]")

	var/despawnmessage = replacetext(on_store_visible_message, "$occupant$", occupant.real_name)
	visible_message(SPAN_NOTICE("\The [initial(name)] " + despawnmessage), range = 3)

	// Delete the mob.
	var/mob/observer/ghost/g = find_dead_player(occupant.last_ckey, TRUE)
	occupant.ckey = null
	if(!g) // Player didn't ghost. Ghost then delete.
		g = occupant.ghostize(FALSE)
	g?.skip_respawn_timer = TRUE
	qdel(occupant)
	set_occupant(null)

/obj/machinery/cryopod/proc/attempt_enter(mob/target, mob/user)
	if (!ISADVANCEDTOOLUSER(user))
		to_chat(user, SPAN_WARNING("You're too simple to understand how to do that."))
		return
	if (user.incapacitated() || !user.Adjacent(src))
		to_chat(user, SPAN_WARNING("You're in no position to do that."))
		return
	if (!user.Adjacent(target))
		to_chat(user, SPAN_WARNING("\The [target] isn't close enough."))
		return
	if (user != target  && target.client)
		var/response = alert(target, "Enter the [src]?", null, "Yes", "No")
		if (response != "Yes")
			to_chat(user, SPAN_WARNING("\The [target] refuses."))
			return
	if (user.incapacitated() || !user.Adjacent(src))
		to_chat(user, SPAN_WARNING("You're in no position to do that."))
		return
	if (!user.Adjacent(target))
		to_chat(user, SPAN_WARNING("\The [target] isn't close enough."))
		return
	add_fingerprint(user)
	if (!do_after(user, 2.5 SECONDS, src, do_flags = DO_DEFAULT | DO_TARGET_UNIQUE_ACT, bonus_percentage = 25))
		return
	if (QDELETED(target))
		return
	if (!user.Adjacent(target))
		to_chat(user, SPAN_WARNING("\The [target] isn't close enough."))
		return
	set_occupant(target)
	if (user != target)
		add_fingerprint(target)
	log_and_message_staff("placed [target == user ? "themself" : key_name_admin(target)] into \a [src]")

//Like grap-put, but for mouse-drop.
/obj/machinery/cryopod/MouseDrop_T(mob/target, mob/user)
	if(!check_occupant_allowed(target))
		return
	if(occupant)
		to_chat(user, SPAN_NOTICE("\The [src] is in use."))
		return

	user.visible_message(SPAN_NOTICE("\The [user] begins placing \the [target] into \the [src]."), SPAN_NOTICE("You start placing \the [target] into \the [src]."))
	attempt_enter(target, user)

/obj/machinery/cryopod/attackby(obj/item/G as obj, mob/user as mob)

	if(istype(G, /obj/item/grab))
		var/obj/item/grab/grab = G
		if(occupant)
			to_chat(user, SPAN_NOTICE("\The [src] is in use."))
			return

		if(!ismob(grab.affecting))
			return

		if(!check_occupant_allowed(grab.affecting))
			return

		attempt_enter(grab.affecting, user)

/obj/machinery/cryopod/verb/eject()
	set name = "Eject Pod"
	set category = "Object"
	set src in oview(1)
	if(usr.stat != 0 || usr.incapacitated())
		return

	// someone else asleep in here keeps their gear safe~
	if(occupant && usr != occupant && occupant.stat != DEAD)
		// a sleeper with no client is ssd; nobody pulls them out~
		if(!occupant.client)
			playsound(src, 'sounds/machines/buzz-sigh.ogg', 50, TRUE)
			to_chat(usr, SPAN_WARNING("\The [src] won't open; [occupant] is in solid-state sleeping disorder (SSD) stasis."))
			return
		// only a mob that already holds every access on the sleeper's id may pull them out; so no one gains access this way~
		// ids stashed in pockets; wallets or bags count too; GetAllContents() digs through them~
		var/list/sleeper_access = occupant.GetAccess()
		for(var/obj/item/I in occupant.GetAllContents())
			// some GetAccess() overrides return null; skip those so a null doesn't lock everyone out~
			var/list/item_access = I.GetAccess()
			if(length(item_access))
				sleeper_access |= item_access
		if(!has_access(sleeper_access, usr.GetAccess()))
			playsound(src, 'sounds/machines/buzz-sigh.ogg', 50, TRUE)
			to_chat(usr, SPAN_WARNING("\The [src] won't open; you need at least [occupant]'s access to open it."))
			return
		log_and_message_staff("ejected [key_name_admin(occupant)] from \a [src]")

	icon_state = base_icon_state

	//Eject any items that aren't meant to be in the pod.
	var/list/items = contents - component_parts
	if(occupant) items -= occupant
	if(announce) items -= announce

	for(var/obj/item/W in items)
		W.dropInto(loc)

	src.go_out()
	add_fingerprint(usr)

	SetName(initial(name))
	return

/obj/machinery/cryopod/verb/move_inside()
	set name = "Enter Pod"
	set category = "Object"
	set src in oview(1)

	if(usr.stat != 0 || !check_occupant_allowed(usr))
		return

	if(src.occupant)
		to_chat(usr, SPAN_NOTICE("<B>\The [src] is in use.</B>"))
		return

	for(var/mob/living/carbon/slime/M in range(1,usr))
		if(M.Victim == usr)
			to_chat(usr, "You're too busy getting your life sucked out of you.")
			return

	visible_message("\The [usr] starts climbing into \the [src].", range = 3)

	if(do_after(usr, 2.5 SECONDS, src, bonus_percentage = 25))

		if(!usr || !usr.client)
			return

		if(src.occupant)
			to_chat(usr, SPAN_NOTICE("<B>\The [src] is in use.</B>"))
			return

		set_occupant(usr)

		src.add_fingerprint(usr)

	return

/obj/machinery/cryopod/proc/go_out()

	if(!occupant)
		return

	if(occupant.client)
		occupant.client.eye = src.occupant.client.mob
		occupant.client.perspective = MOB_PERSPECTIVE

	occupant.dropInto(loc)
	set_occupant(null)
	// a clean exit pings like the synth ping emote~
	playsound(src, 'sounds/machines/ping.ogg', 50, TRUE)

	icon_state = base_icon_state

	return

/obj/machinery/cryopod/proc/set_occupant(mob/living/carbon/occupant, silent)
	src.occupant = occupant
	if(!occupant)
		SetName(initial(name))
		return

	occupant.stop_pulling()
	if(occupant.client)
		if(!silent)
			// the pod seals with a hydraulic hiss; late-join spawns stay quiet~
			playsound(src, 'sounds/machines/hiss.ogg', 50, TRUE)
			to_chat(occupant, SPAN_NOTICE("[on_enter_occupant_message]"))
			to_chat(occupant, SPAN_NOTICE("<b>If you ghost, log out or close your client now, your character will shortly be permanently removed from the round.</b>"))
		occupant.client.perspective = EYE_PERSPECTIVE
		occupant.client.eye = src
	occupant.forceMove(src)
	time_entered = world.time

	SetName("[name] ([occupant])")
	icon_state = occupied_icon_state

/obj/machinery/cryopod/relaymove(mob/user)
	go_out()

//A prop version for away missions and such

/obj/structure/broken_cryo
	name = "broken cryo sleeper"
	desc = "Whoever was inside isn't going to wake up now. It looks like you could pry it open with a crowbar."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "broken_cryo"
	anchored = TRUE
	density = TRUE
	var/closed = 1
	var/busy = 0
	var/remains_type = /obj/item/remains/human

/obj/structure/broken_cryo/attack_hand(mob/user)
	..()
	if (closed)
		to_chat(user, SPAN_NOTICE("You tug at the glass but can't open it with your hands alone."))
	else
		to_chat(user, SPAN_NOTICE("The glass is already open."))

/obj/structure/broken_cryo/attackby(obj/item/W as obj, mob/user as mob)
	if (busy)
		to_chat(user, SPAN_NOTICE("Someone else is attempting to open this."))
		return
	if (closed)
		if (isCrowbar(W))
			busy = 1
			visible_message("[user] starts to pry the glass cover off of \the [src].")
			if (!do_after(user, 7 SECONDS, src, bonus_percentage = 25))
				visible_message("[user] stops trying to pry the glass off of \the [src].")
				busy = 0
				return
			closed = 0
			busy = 0
			icon_state = "broken_cryo_open"
			var/obj/dead = new remains_type(loc)
			dead.dir = src.dir//skeleton is oriented as cryo
	else
		to_chat(user, SPAN_NOTICE("The glass cover is already open."))
