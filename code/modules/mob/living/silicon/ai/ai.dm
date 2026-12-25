#define AI_CHECK_WIRELESS 1
#define AI_CHECK_RADIO 2
#define MULTICAM_VIEWPORT_MIN_DIM 1
#define MULTICAM_VIEWPORT_MAX_DIM 5
#define MULTICAM_VIEWPORT_DEFAULT_DIM 3
#define MULTICAM_REFRESH_INTERVAL (2 SECONDS)

var/list/ai_list = list()
var/list/ai_verbs_default = list(
	/mob/living/silicon/ai/proc/ai_announcement,
	/mob/living/silicon/ai/proc/ai_call_shuttle,
	/mob/living/silicon/ai/proc/ai_emergency_message,
	/mob/living/silicon/ai/proc/ai_camera_track,
	/mob/living/silicon/ai/proc/ai_camera_list,
	/mob/living/silicon/ai/proc/ai_goto_location,
	/mob/living/silicon/ai/proc/ai_remove_location,
	/mob/living/silicon/ai/proc/ai_hologram_change,
	/mob/living/silicon/ai/proc/ai_network_change,
	/mob/living/silicon/ai/proc/ai_statuschange,
	/mob/living/silicon/ai/proc/ai_store_location,
	/mob/living/silicon/ai/proc/ai_checklaws,
	/mob/living/silicon/ai/proc/control_integrated_radio,
	/mob/living/silicon/ai/proc/core,
	/mob/living/silicon/ai/proc/pick_icon,
	/mob/living/silicon/ai/proc/sensor_mode,
	/mob/living/silicon/ai/proc/show_laws_verb,
	/mob/living/silicon/ai/proc/toggle_acceleration,
	/mob/living/silicon/ai/proc/toggle_camera_light,
	/mob/living/silicon/ai/proc/multitool_mode,
	/mob/living/silicon/ai/proc/toggle_hologram_movement,
	/mob/living/silicon/ai/proc/ai_view_images,
	/mob/living/silicon/ai/proc/ai_take_image,
	/mob/living/silicon/ai/proc/change_floor,
	/mob/living/silicon/ai/proc/show_crew_monitor,
	/mob/living/silicon/ai/proc/show_crew_records,
	/mob/living/silicon/ai/proc/show_crew_manifest,
	/mob/living/silicon/ai/proc/ai_power_override,
	/mob/living/silicon/ai/proc/ai_shutdown,
	/mob/living/silicon/ai/proc/ai_reset_radio_keys,
	/mob/living/silicon/ai/proc/eye_puppet_toggle,
	/mob/living/silicon/ai/proc/access_area_apc,
	/mob/living/silicon/ai/proc/toggle_multicam_verb,
	/mob/living/silicon/ai/proc/add_multicam_verb,
	/mob/living/silicon/ai/proc/deploy_to_shell_act,
)

//Not sure why this is necessary...
/proc/AutoUpdateAI(obj/subject)
	var/is_in_use = 0
	if (subject!=null)
		for(var/A in ai_list)
			var/mob/living/silicon/ai/M = A
			if ((M.client && M.machine == subject))
				is_in_use = 1
				subject.attack_ai(M)
	return is_in_use


/mob/living/silicon/ai
	name = "AIC"
	icon = 'icons/mob/AI.dmi'//
	icon_state = "ai"
	anchored = TRUE // -- TLE
	density = TRUE
	status_flags = CANSTUN|CANPARALYSE|CANPUSH
	maxHealth = 200
	var/list/network = list("Exodus")
	var/obj/machinery/camera/camera = null
	var/list/connected_robots = list()
	var/aiRestorePowerRoutine = 0
	var/viewalerts = FALSE
	var/icon/holo_icon//Blue hologram. Face is assigned when AI is created.
	var/icon/holo_icon_longrange //Yellow hologram.
	var/holo_icon_malf = FALSE // for new hologram system
	var/obj/item/device/multitool/aiMulti = null

	silicon_camera = /obj/item/device/camera/siliconcam/ai_camera
	silicon_radio = /obj/item/device/radio/headset/heads/ai_integrated
	var/obj/item/device/radio/headset/heads/ai_integrated/ai_radio

	var/camera_light_on = 0	//Defines if the AI toggled the light on the camera it's looking through.
	var/datum/trackable/track = null
	var/last_announcement = ""
	var/control_disabled = 0
	var/datum/announcement/priority/announcement
	var/obj/machinery/ai_powersupply/psupply = null // Backwards reference to AI's powersupply object.
	var/hologram_follow = 1 //This is used for the AI eye, to determine if a holopad's hologram should follow it or not
	var/power_override_active = 0 				// If set to 1 the AI gains oxyloss (power loss damage) much faster, but is able to work as if powered normally.
	var/admin_powered = 0						// For admin/debug use only, makes the AI have infinite power.
	var/self_shutdown = 0						// Set to 1 when the AI uses self-shutdown verb to turn itself off. Reduces power usage but makes the AI mostly inoperable.

	//NEWMALF VARIABLES
	var/malfunctioning = 0						// Master var that determines if AI is malfunctioning.
	var/datum/malf_hardware/hardware = null		// Installed piece of hardware.
	var/datum/malf_research/research = null		// Malfunction research datum.
	var/obj/machinery/apc/hack = null		// APC that is currently being hacked.
	var/list/hacked_apcs = null					// List of all hacked APCs
	var/APU_power = 0							// If set to 1 AI runs on APU power
	var/hacking = 0								// Set to 1 if AI is hacking APC, cyborg, other AI, or running system override.
	var/system_override = 0						// Set to 1 if system override is initiated, 2 if succeeded.
	var/hack_can_fail = 1						// If 0, all abilities have zero chance of failing.
	var/hack_fails = 0							// This increments with each failed hack, and determines the warning message text.
	var/errored = 0								// Set to 1 if runtime error occurs. Only way of this happening i can think of is admin fucking up with varedit.
	var/bombing_core = 0						// Set to 1 if core auto-destruct is activated
	var/bombing_station = 0						// Set to 1 if station nuke auto-destruct is activated
	var/override_CPUStorage = 0					// Bonus/Penalty CPU Storage. For use by admins/testers.
	var/override_CPURate = 0					// Bonus/Penalty CPU generation rate. For use by admins/testers.
	var/uncardable = 0							// Whether the AI can be carded when malfunctioning.
	var/hacked_apcs_hidden = 0					// Whether the hacked APCs belonging to this AI are hidden, reduces CPU generation from APCs.
	/// Whether the AI intercepts fax and emergency transmission communications.
	var/intercepts_communication = 0
	var/last_failed_malf_message = null
	var/last_failed_malf_title = null

	var/datum/ai_icon/selected_sprite			// The selected icon set
	var/carded

	var/multitool_mode = 0

	var/default_ai_icon = /datum/ai_icon/blue

	var/multicam_allowed = TRUE
	var/multicam_on = FALSE
	var/list/multicam_viewports = list()
	var/next_multicam_id = 0
	var/max_multicams = 6
	var/mob/living/silicon/robot/deployed_shell = null

/mob/living/silicon/ai/proc/add_ai_verbs()
	add_verb(src, ai_verbs_default)
	remove_verb(src, /mob/living/verb/ghost)

/mob/living/silicon/ai/proc/remove_ai_verbs()
	remove_verb(src, ai_verbs_default)
	add_verb(src, /mob/living/verb/ghost)

/mob/living/silicon/ai/Initialize(mapload, datum/ai_laws/L, obj/item/device/mmi/B, safety = 0)
	announcement = new()
	announcement.title = "A.I.C. Announcement"
	announcement.announcement_type = "A.I.C. Announcement"
	announcement.newscast = 1

	var/list/possibleNames = GLOB.ai_names

	var/pickedName = null
	while(!pickedName)
		pickedName = pick(GLOB.ai_names)
		for (var/mob/living/silicon/ai/A in GLOB.silicon_mob_list)
			if (A.real_name == pickedName && possibleNames.len > 1) //fixing the theoretically possible infinite loop
				possibleNames -= pickedName
				pickedName = null

	fully_replace_character_name(pickedName)
	anchored = TRUE
	set_density(1)

	holo_icon = getHologramIcon(icon('icons/mob/hologram.dmi',"Face"))
	holo_icon_longrange = getHologramIcon(icon('icons/mob/hologram.dmi',"Face"), hologram_color = HOLOPAD_LONG_RANGE)

	if(istype(L, /datum/ai_laws))
		laws = L

	aiMulti = new(src)

	additional_law_channels["Holopad"] = ":h"

	if (istype(loc, /turf))
		add_ai_verbs(src)

	//Languages
	add_language(LANGUAGE_ROBOT_GLOBAL, 1)
	add_language(LANGUAGE_EAL, 1)
	add_language(LANGUAGE_HUMAN_GERMAN, 1)
	add_language(LANGUAGE_HUMAN_ARABIC, 1)
	add_language(LANGUAGE_HUMAN_CHINESE, 1)
	add_language(LANGUAGE_HUMAN_SPANISH, 1)
	add_language(LANGUAGE_HUMAN_FRENCH, 1)
	add_language(LANGUAGE_HUMAN_INDIAN, 1)
	add_language(LANGUAGE_HUMAN_RUSSIAN, 1)
	add_language(LANGUAGE_UNATHI_SINTA, 1)
	add_language(LANGUAGE_SKRELLIAN, 1)
	add_language(LANGUAGE_ENGLISH, 1)
	add_language(LANGUAGE_SIGN, 0)

	if(!safety)//Only used by AIize() to successfully spawn an AI.
		if (!B)//If there is no player/brain inside.
			empty_playable_ai_cores += new/obj/structure/AIcore/deactivated(loc)//New empty terminal.
			qdel(src)//Delete AI.
			return
		else
			if (B.brainmob.mind)
				B.brainmob.mind.transfer_to(src)

	create_powersupply()

	hud_list[HEALTH_HUD]      = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[STATUS_HUD]      = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[LIFE_HUD] 		  = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[ID_HUD]          = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[WANTED_HUD]      = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[IMPLOYAL_HUD]    = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[IMPCHEM_HUD]     = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[IMPTRACK_HUD]    = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")
	hud_list[SPECIALROLE_HUD] = new /image/hud_overlay('icons/mob/hud.dmi', src, "hudblank")

	ai_list += src
	.=..()
	ai_radio = silicon_radio
	ai_radio.myAi = src

/mob/living/silicon/ai/proc/on_mob_init()
	to_chat(src, "<B>You are playing the [station_name()]'s AI. The AI cannot move, but can interact with many objects while viewing them (through cameras).</B>")
	to_chat(src, "<B>To look at other areas, click on yourself to get a camera menu.</B>")
	to_chat(src, "<B>While observing through a camera, you can use most (networked) devices which you can see, such as computers, APCs, intercoms, doors, etc.</B>")
	to_chat(src, "To use something, simply click on it.")
	to_chat(src, "Use say [get_language_prefix()]b to speak to your cyborgs through binary. Use say :h to speak from an active holopad.")
	to_chat(src, "For department channels, use the following say commands:")

	var/radio_text = ""
	for(var/i = 1 to silicon_radio.channels.len)
		var/channel = silicon_radio.channels[i]
		var/key = get_radio_key_from_channel(channel)
		radio_text += "[key] - [channel]"
		if(i != silicon_radio.channels.len)
			radio_text += ", "

	to_chat(src, radio_text)

	//Prevents more than one active core spawning on the same tile. Technically just a sanitization for roundstart join
	for(var/obj/structure/AIcore/deactivated/C in src.loc)
		qdel(C)

	if (GLOB.malf && !(mind in GLOB.malf.current_antagonists))
		show_laws()
		to_chat(src, "<b>These laws may be changed by other players or by other random events.</b>")

	job = "AIC"
	eyeobj.possess(src)

/mob/living/silicon/ai/Destroy()
	for(var/robot in connected_robots)
		var/mob/living/silicon/robot/S = robot
		S.connected_ai = null
	connected_robots.Cut()

	if(multicam_on)
		end_multicam()
	for(var/datum/multicam_viewport/V in multicam_viewports)
		V.cached_icon = null
		V.image_b64 = null
	multicam_viewports.Cut()

	ai_list -= src
	ai_radio = null

	QDEL_NULL(announcement)
	QDEL_NULL(eyeobj)
	QDEL_NULL(psupply)
	QDEL_NULL(aiMulti)
	hack = null

	. = ..()

/mob/living/silicon/ai/pointed(atom/A as mob|obj|turf in view())
	set popup_menu = 0
	set src = usr.contents
	return 0

/mob/living/silicon/ai/fully_replace_character_name(pickedName as text)
	..()
	announcement.announcer = pickedName
	if(eyeobj)
		eyeobj.SetName("[pickedName] (AI Eye)")

/mob/living/silicon/ai/proc/pick_icon()
	set category = "Silicon Commands"
	set name = "Set AI Core Display"
	if(stat || !has_power())
		return

	var/new_sprite = tgui_input_list(usr, "Select an icon!", "Iconner.exe", available_icons())
	if(new_sprite)
		selected_sprite = new_sprite

	update_icon()

/mob/living/silicon/ai/proc/available_icons()
	. = list()
	var/all_ai_icons = decls_repository.get_decls_of_subtype(/datum/ai_icon)
	for(var/ai_icon_type in all_ai_icons)
		var/datum/ai_icon/ai_icon = all_ai_icons[ai_icon_type]
		if(ai_icon.may_used_by_ai(src))
			dd_insertObjectList(., ai_icon)

/mob/living/silicon/ai/var/message_cooldown = 0
/mob/living/silicon/ai/proc/ai_announcement()
	set category = "Silicon Commands"
	set name = "Make Site-wide Announcement"

	if(check_unable(AI_CHECK_WIRELESS | AI_CHECK_RADIO))
		return

	if(message_cooldown)
		to_chat(src, SPAN_WARNING("Please allow one minute to pass between announcements."))
		return
	var/input = tgui_input_text(usr, "Please write a message to announce to the [station_name()] crew.", "A.I.C. Announcement")
	if(!input)
		return
	if(check_unable(AI_CHECK_WIRELESS | AI_CHECK_RADIO))
		return

	announcement.Announce(input)
	message_cooldown = 1
	spawn(600)//One minute cooldown
		message_cooldown = 0

/mob/living/silicon/ai/proc/ai_call_shuttle()
	set category = "Silicon Commands"
	set name = "Call Evacuation"

	if(check_unable(AI_CHECK_WIRELESS))
		return

	var/confirm = tgui_alert(usr, "Are you sure you want to evacuate?", "EvacMate.exe", list("Yes", "No"))

	if(check_unable(AI_CHECK_WIRELESS))
		return

	if(confirm == "Yes")
		call_shuttle_proc(src)

	post_status("shuttle")

/mob/living/silicon/ai/proc/ai_recall_shuttle()
	set category = "Silicon Commands"
	set name = "Cancel Evacuation"

	if(check_unable(AI_CHECK_WIRELESS))
		return

	var/confirm = alert("Are you sure you want to cancel the evacuation?", "Confirm Cancel", "Yes", "No")
	if(check_unable(AI_CHECK_WIRELESS))
		return

	if(confirm == "Yes")
		cancel_call_proc(src)

/mob/living/silicon/ai/var/emergency_message_cooldown = 0
/mob/living/silicon/ai/proc/ai_emergency_message()
	set category = "Silicon Commands"
	set name = "Send Emergency Message"

	var/datum/offsite/targetOffsite = SSoffsites.offsites[SSoffsites.default_offsite]
	if(!istype(targetOffsite))
		return
	if(check_unable(AI_CHECK_WIRELESS))
		return
	if(!is_relay_online())
		to_chat(usr, SPAN_WARNING("Radio antenna not responding. Unable to transmit message."))
		return
	if(emergency_message_cooldown)
		to_chat(usr, SPAN_WARNING("Supercapacitors recharging. Please stand by."))
		return
	var/input = sanitize(tgui_input_text(usr, "Please type a message to transmit to [targetOffsite.name] via encrypted radio frequency. Abuse may lead to decommissioning. There is a 30 second delay before you may send another message; be clear, full and concise.", "Command Emergency Message", "To abort, enter an empty message"))
	if(!input)
		return

	message_offsite(input, usr, targetOffsite)

	to_chat(usr, SPAN_NOTICE("Message transmitted."))
	log_say("[key_name_admin(usr)] has made an emergency AIC [targetOffsite.name] announcement: [input]")
	emergency_message_cooldown = 1
	spawn(30 SECONDS)
		emergency_message_cooldown = 0


/mob/living/silicon/ai/check_eye(mob/user as mob)
	if (!camera)
		return -1
	return 0

/mob/living/silicon/ai/restrained()
	return 0

/mob/living/silicon/ai/can_be_floored()
	return FALSE

/mob/living/silicon/ai/emp_act(severity)
	if(status_flags & GODMODE)
		return
	if(deployed_shell)
		disconnect_shell("EMP detected; remote connection lost.")

	if (prob(30))
		view_core()
	..()

/mob/living/silicon/ai/OnSelfTopic(href_list, topic_status)
	if (topic_status == STATUS_INTERACTIVE)
		if (href_list["mach_close"]) // Overrides behavior handled in the ..()
			if (href_list["mach_close"] == "aialerts")
				viewalerts = TRUE
			return ..() // Does further work on this key

		if (href_list["switchcamera"])
			switchCamera(locate(href_list["switchcamera"])) in cameranet.cameras
			return TOPIC_HANDLED

		if (href_list["showalerts"])
			open_subsystem(/datum/tgui_module/alarm_monitor/all/robot)
			return TOPIC_HANDLED

		//Carn: holopad requests
		if (href_list["jumptoholopad"])
			var/obj/machinery/hologram/holopad/H = locate(href_list["jumptoholopad"])
			if(stat == CONSCIOUS)
				if(H)
					H.attack_ai(src) //may as well recycle
				else
					to_chat(src, SPAN_NOTICE("Unable to locate the holopad."))
			return TOPIC_HANDLED

		if (href_list["track"])
			var/mob/target = locate(href_list["track"]) in SSmobs.mob_list
			var/mob/living/carbon/human/H = target

			if(!istype(H) || (html_decode(href_list["trackname"]) == H.get_visible_name()) || (html_decode(href_list["trackname"]) == H.get_id_name()))
				ai_actual_track(target)
			else
				to_chat(src, SPAN_WARNING("System error. Cannot locate [html_decode(href_list["trackname"])]."))
			return TOPIC_HANDLED

	return ..()

/mob/living/silicon/ai/reset_view(atom/A)
	if(multicam_on)
		end_multicam()
	if(camera)
		camera.set_light(0)
	if(istype(A,/obj/machinery/camera))
		camera = A
	..()
	if(istype(A,/obj/machinery/camera))
		if(camera_light_on)	A.set_light(0.5, 0.1, AI_CAMERA_LUMINOSITY)
		else				A.set_light(0)


/mob/living/silicon/ai/proc/switchCamera(obj/machinery/camera/C)
	if (!C || stat == DEAD) //C.can_use())
		return 0

	if(!src.eyeobj)
		view_core()
		return
	// ok, we're alive, camera is good and in our network...
	eyeobj.setLoc(get_turf(C))
	//machine = src

	return 1

/mob/living/silicon/ai/cancel_camera()
	set category = "Silicon Commands"
	set name = "Cancel Camera View"

	//src.cameraFollow = null
	src.view_core()

//Replaces /mob/living/silicon/ai/verb/change_network() in ai.dm & camera.dm
//Adds in /mob/living/silicon/ai/proc/ai_network_change() instead
//Addition by Mord_Sith to define AI's network change ability
/mob/living/silicon/ai/proc/get_camera_network_list()
	if(check_unable())
		return

	var/list/cameralist = new()
	for (var/obj/machinery/camera/C in cameranet.cameras)
		if(!C.can_use())
			continue
		var/list/tempnetwork = difflist(C.network, GLOB.restricted_camera_networks, 1)
		for(var/i in tempnetwork)
			cameralist[i] = i

	cameralist = sortAssoc(cameralist)
	return cameralist

/mob/living/silicon/ai/proc/ai_network_change(network in get_camera_network_list())
	set category = "Silicon Commands"
	set name = "Jump To Network"
	unset_machine()

	if(!network)
		return

	if(!eyeobj)
		view_core()
		return

	src.network = network

	for(var/obj/machinery/camera/C in cameranet.cameras)
		if(!C.can_use())
			continue
		if(network in C.network)
			eyeobj.setLoc(get_turf(C))
			break
	to_chat(src, SPAN_NOTICE("Switched to [network] camera network."))
//End of code by Mord_Sith

/mob/living/silicon/ai/proc/ai_statuschange()
	set category = "Silicon Commands"
	set name = "AIC Status"

	if(check_unable(AI_CHECK_WIRELESS))
		return

	set_ai_status_displays(src)
	return

//I am the icon meister. Bow fefore me.	//>fefore
/mob/living/silicon/ai/proc/ai_hologram_change()
	set name = "Change Hologram"
	set desc = "Change the default hologram available to AIC to something else."
	set category = "Silicon Commands"

	if(check_unable())
		return

	var/input
	if(tgui_alert(usr, "Would you like to select a hologram based on a crew member or switch to unique avatar?", "Hologrammer.exe", list("Crew Member", "Unique"))=="Crew Member")
		var/personnel_list[] = list()

		for(var/datum/computer_file/report/crew_record/t in GLOB.all_crew_records)//Look in data core locked.
			personnel_list["[t.get_name()]: [t.get_class()]"] = t.uncropped_photo_front//Pull names, rank, and image.

		if(personnel_list.len)
			input = input("Select a crew member:") as null|anything in personnel_list
			var/icon/character_icon = personnel_list[input]
			if(character_icon)
				qdel(holo_icon)//Clear old icon so we're not storing it in memory.
				qdel(holo_icon_longrange)
				holo_icon = getHologramIcon(icon(character_icon))
				holo_icon_longrange = getHologramIcon(icon(character_icon), hologram_color = HOLOPAD_LONG_RANGE)
		else
			alert("No suitable records found. Aborting.")

	else
		var/list/hologramsAICanUse = list()
		var/holograms_by_type = decls_repository.get_decls_of_subtype(/decl/ai_holo)
		for (var/holo_type in holograms_by_type)
			var/decl/ai_holo/holo = holograms_by_type[holo_type]
			if (holo.may_be_used_by_ai(src))
				hologramsAICanUse.Add(holo)
		var/decl/ai_holo/choice = tgui_input_list(usr, "Please select a hologram:", "Hologrammer.exe", hologramsAICanUse)
		if(choice)
			qdel(holo_icon)
			qdel(holo_icon_longrange)
			holo_icon = getHologramIcon(icon(choice.icon, choice.icon_state), noDecolor=choice.bypass_colorize)
			holo_icon_longrange = getHologramIcon(icon(choice.icon, choice.icon_state), noDecolor=choice.bypass_colorize, hologram_color = HOLOPAD_LONG_RANGE)
			holo_icon_malf = choice.requires_malf
	return

//Toggles the luminosity and applies it by re-entereing the camera.
/mob/living/silicon/ai/proc/toggle_camera_light()
	set name = "Toggle Camera Light"
	set desc = "Toggles the light on the camera the AIC is looking through."
	set category = "Silicon Commands"

	if(check_unable())
		return

	camera_light_on = !camera_light_on
	to_chat(src, "Camera lights [camera_light_on ? "activated" : "deactivated"].")
	if(!camera_light_on)
		if(camera)
			camera.set_light(0)
			camera = null
	else
		lightNearbyCamera()



// Handled camera lighting, when toggled.
// It will get the nearest camera from the eyeobj, lighting it.

/mob/living/silicon/ai/proc/lightNearbyCamera()
	if(camera_light_on && camera_light_on < world.timeofday)
		if(src.camera)
			var/obj/machinery/camera/camera = near_range_camera(src.eyeobj)
			if(camera && src.camera != camera)
				src.camera.set_light(0)
				if(!camera.light_disabled)
					src.camera = camera
					src.camera.set_light(0.5, 0.1, AI_CAMERA_LUMINOSITY)
				else
					src.camera = null
			else if(isnull(camera))
				src.camera.set_light(0)
				src.camera = null
		else
			var/obj/machinery/camera/camera = near_range_camera(src.eyeobj)
			if(camera && !camera.light_disabled)
				src.camera = camera
				src.camera.set_light(0.5, 0.1, AI_CAMERA_LUMINOSITY)
		camera_light_on = world.timeofday + 1 * 20 // Update the light every 2 seconds.


/mob/living/silicon/ai/attackby(obj/item/W as obj, mob/user as mob)
	if(istype(W, /obj/item/aicard))

		var/obj/item/aicard/card = W
		card.grab_ai(src, user)

	else if(isWrench(W))
		if(anchored)
			user.visible_message(SPAN_NOTICE("\The [user] starts to unbolt \the [src] from the plating..."))
			if(!do_after(user, 5 SECONDS, src, bonus_percentage = 25))
				user.visible_message(SPAN_NOTICE("\The [user] decides not to unbolt \the [src]."))
				return
			user.visible_message(SPAN_NOTICE("\The [user] finishes unfastening \the [src]!"))
			anchored = FALSE
			return
		else
			user.visible_message(SPAN_NOTICE("\The [user] starts to bolt \the [src] to the plating..."))
			if(!do_after(user, 4 SECONDS, src, bonus_percentage = 25))
				user.visible_message(SPAN_NOTICE("\The [user] decides not to bolt \the [src]."))
				return
			user.visible_message(SPAN_NOTICE("\The [user] finishes fastening down \the [src]!"))
			anchored = TRUE
			return
	else
		return ..()

/mob/living/silicon/ai/proc/control_integrated_radio()
	set name = "Radio Settings"
	set desc = "Allows you to change settings of your radio."
	set category = "Silicon Commands"

	if(check_unable(AI_CHECK_RADIO))
		return

	to_chat(src, "Accessing Subspace Transceiver control...")
	if (src.silicon_radio)
		src.silicon_radio.interact(src)

/mob/living/silicon/ai/proc/sensor_mode()
	set name = "Set Sensor Augmentation"
	set category = "Silicon Commands"
	set desc = "Augment visual feed with internal sensor overlays."
	toggle_sensor_mode()

/mob/living/silicon/ai/proc/toggle_hologram_movement()
	set name = "Toggle Hologram Movement"
	set category = "Silicon Commands"
	set desc = "Toggles hologram movement based on moving with your virtual eye."

	hologram_follow = !hologram_follow
	to_chat(usr, SPAN_INFO("Your hologram will now [hologram_follow ? "follow" : "no longer follow"] you."))

/mob/living/silicon/ai/proc/check_unable(flags = 0, feedback = 1)
	if(stat == DEAD)
		if(feedback) to_chat(src, SPAN_WARNING("You are dead!"))
		return 1

	if(!has_power())
		if(feedback) to_chat(src, SPAN_WARNING("You lack power!"))
		return 1

	if(self_shutdown)
		if(feedback) to_chat(src, SPAN_WARNING("You are offline!"))
		return 1

	if((flags & AI_CHECK_WIRELESS) && src.control_disabled)
		if(feedback) to_chat(src, SPAN_WARNING("Wireless control is disabled!"))
		return 1
	if((flags & AI_CHECK_RADIO) && src.ai_radio.disabledAi)
		if(feedback) to_chat(src, SPAN_WARNING("System Error - Transceiver Disabled!"))
		return 1
	return 0

/mob/living/silicon/ai/proc/is_in_chassis()
	return istype(loc, /turf)

/mob/living/silicon/ai/proc/multitool_mode()
	set name = "Toggle Multitool Mode"
	set category = "Silicon Commands"

	multitool_mode = !multitool_mode
	to_chat(src, SPAN_NOTICE("Multitool mode: [multitool_mode ? "E" : "Dise"]ngaged"))

/mob/living/silicon/ai/proc/ai_reset_radio_keys()
	set name = "Reset Radio Encryption Keys"
	set category = "Silicon Commands"

	silicon_radio.recalculateChannels()
	to_chat(src, SPAN_NOTICE("Integrated radio encryption keys have been reset."))

/mob/living/silicon/ai/on_update_icon()
	if(!selected_sprite || !(selected_sprite in available_icons()))
		selected_sprite = decls_repository.get_decl(default_ai_icon)

	icon = selected_sprite.icon
	if(stat == DEAD)
		icon_state = selected_sprite.dead_icon
		set_light(0.7, 0.1, 1, 2, selected_sprite.dead_light)
	else if(!has_power())
		icon_state = selected_sprite.nopower_icon
		set_light(0.4, 0.1, 1, 2, selected_sprite.nopower_light)
	else
		icon_state = selected_sprite.alive_icon
		set_light(0.4, 0.1, 1, 2, selected_sprite.alive_light)

// Pass lying down or getting up to our pet human, if we're in a rig.
/mob/living/silicon/ai/lay_down()
	set name = "Rest"
	set category = "IC"

	resting = FALSE
	var/obj/item/rig/rig = src.get_rig()
	if(rig)
		rig.force_rest(src)

/mob/living/silicon/ai/proc/ai_take_image()
	set name = "Take Photo"
	set desc = "Activates the given subsystem"
	set category = "Silicon Commands"

	silicon_camera.toggle_camera_mode()

/mob/living/silicon/ai/proc/ai_view_images()
	set name = "View Photo"
	set desc = "Activates the given subsystem"
	set category = "Silicon Commands"

	silicon_camera.viewpictures()

/mob/living/silicon/ai/proc/change_floor()
	set name = "Change Grid Color"
	set category = "Silicon Commands"

	var/f_color = input("Choose your color, dark colors are not recommended!") as color
	var/list/black_list = list("#000000","#080808", "#111111", "#1c1c1c", "#292929", "#333333","#4d4d4d")
	if(f_color in black_list)
		to_chat(usr, SPAN_WARNING("Color \"[f_color]\" is not allowed!"))
		return
	if(!f_color)
		return
	var/area/A = get_area(usr)
	for(var/turf/simulated/floor/bluegrid/F in A)
		F.color = f_color
	to_chat(usr, SPAN_NOTICE("Proccessing strata color was change to [f_color]"))

/mob/living/silicon/ai/proc/show_crew_manifest()
	set category = "Silicon Commands"
	set name = "Show Crew Manifest"

	open_subsystem(/datum/nano_module/crew_manifest)

/mob/living/silicon/ai/proc/show_crew_monitor()
	set category = "Silicon Commands"
	set name = "Show Crew Lifesigns Monitor"

	open_subsystem(/datum/nano_module/crew_monitor)

/mob/living/silicon/ai/proc/show_crew_records()
	set category = "Silicon Commands"
	set name = "Show Crew Records"

	open_subsystem(/datum/nano_module/records)

/mob/living/silicon/ai/get_exp_list(minutes)
	. = ..()

	var/datum/job/ai/ai_job_ref = SSjobs.get_by_path(/datum/job/ai)

	.[ai_job_ref.title] = minutes


// AI SHELLS

/mob/living/silicon/ai/proc/deploy_to_shell(mob/living/silicon/robot/target)
	if(!config.allow_ai_shells)
		to_chat(src, SPAN_WARNING("AI Shells are not allowed on this server."))
		return
	if(incapacitated())
		to_chat(src, SPAN_WARNING("You are incapacitated!"))
		return
	if(check_unable(AI_CHECK_WIRELESS))
		return
	var/list/possible = list()
	for(var/thing in GLOB.available_ai_shells)
		var/mob/living/silicon/robot/R = thing
		if(istype(R) && R.shell && !R.deployed && (R.stat != DEAD) && (!R.connected_ai || (R.connected_ai == src)))
			possible += R
	if(!LAZYLEN(possible))
		to_chat(src, SPAN_WARNING("No usable AI shell beacons detected."))
		return
	if(!target || !(target in possible))
		target = tgui_input_list(src, "Which body to control?", "Deploy to Shell", possible)
	if(!target || target.stat == DEAD || target.deployed || !(!target.connected_ai || (target.connected_ai == src)))
		if(target)
			to_chat(src, SPAN_WARNING("It is no longer possible to deploy to \the [target]."))
		else
			to_chat(src, SPAN_NOTICE("Deployment aborted."))
		return
	if(!mind)
		return
	deployed_shell = target
	target.deploy_init(src)
	mind.transfer_to(target)
	target.post_deploy()

/mob/living/silicon/ai/proc/deploy_to_shell_act()
	set category = "Silicon Commands"
	set name = "Deploy to Shell"
	deploy_to_shell()

/mob/living/silicon/ai/proc/disconnect_shell(message = "Your remote connection has been reset!")
	if(deployed_shell)
		var/mob/living/silicon/robot/R = deployed_shell
		deployed_shell = null
		R.undeploy(message)

// MULTICAM

/datum/multicam_viewport
	var/id = 0
	var/x = 0
	var/y = 0
	var/z = 1
	var/width = MULTICAM_VIEWPORT_DEFAULT_DIM
	var/height = MULTICAM_VIEWPORT_DEFAULT_DIM
	var/area_name = "Unknown"
	var/signal = FALSE
	var/icon/cached_icon
	var/image_b64
	var/last_render = -1
	var/dirty = TRUE
	var/forced = TRUE

/datum/multicam_viewport/New(new_id, turf/center)
	id = new_id
	if(center)
		set_center(center, FALSE)

/datum/multicam_viewport/proc/center_turf()
	return locate(x, y, z)

/datum/multicam_viewport/proc/set_center(turf/T, mark_dirty = TRUE)
	if(!T)
		return FALSE
	x = T.x
	y = T.y
	z = T.z
	var/area/A = get_area(T)
	area_name = A ? A.name : "Unknown"
	if(mark_dirty)
		dirty = TRUE
		forced = TRUE
	return TRUE

/datum/multicam_viewport/proc/resize(delta)
	var/old_dim = width
	width = clamp(width + delta, MULTICAM_VIEWPORT_MIN_DIM, MULTICAM_VIEWPORT_MAX_DIM)
	height = width
	if(width != old_dim)
		dirty = TRUE
		forced = TRUE
		return TRUE
	return FALSE

/datum/multicam_viewport/proc/render()
	var/turf/center = center_turf()
	last_render = world.time
	dirty = FALSE
	forced = FALSE
	if(!center)
		cached_icon = null
		image_b64 = null
		signal = FALSE
		return FALSE
	var/max_x = max(1, world.maxx - width + 1)
	var/max_y = max(1, world.maxy - height + 1)
	var/x0 = clamp(x - round(width / 2), 1, max_x)
	var/y0 = clamp(y - round(height / 2), 1, max_y)
	var/end_x = min(world.maxx, x0 + width - 1)
	var/end_y = min(world.maxy, y0 + height - 1)
	var/list/atoms = list()
	var/any_visible = FALSE
	for(var/tx in x0 to end_x)
		for(var/ty in y0 to end_y)
			var/turf/T = locate(tx, ty, z)
			if(!T)
				continue
			if(!cameranet.is_turf_visible(T))
				continue
			any_visible = TRUE
			atoms += T
			for(var/atom/A in T)
				if(QDELETED(A))
					continue
				if(A.invisibility || A.alpha <= 0)
					continue
				if(istype(A, /atom/movable/lighting_overlay))
					continue
				if(istype(A, /atom/movable/screen))
					continue
				atoms += A
	signal = any_visible
	var/icon/cap = icon('icons/effects/96x96.dmi', "")
	cap.Scale(width * world.icon_size, height * world.icon_size)
	cap.Blend("#000", ICON_OVERLAY)
	atoms = sort_atoms_by_layer(atoms)
	for(var/atom/A in atoms)
		var/icon/img = getFlatIcon(A)
		if(!img)
			continue
		if(istype(A, /mob/living))
			var/mob/living/L = A
			if(L.lying)
				img.BecomeLying()
		var/px = (A.x - x0) * world.icon_size + A.pixel_x
		var/py = (A.y - y0) * world.icon_size + A.pixel_y
		cap.Blend(img, blendMode2iconMode(A.blend_mode), px, py)
	cached_icon = cap
	var/encoded = icon2base64(cap)
	image_b64 = encoded ? encoded : null
	return TRUE

/mob/living/silicon/ai/proc/toggle_multicam_verb()
	set name = "Toggle Multicam"
	set category = "Silicon Commands"
	toggle_multicam()

/mob/living/silicon/ai/proc/add_multicam_verb()
	set name = "Add Multicam Viewport"
	set category = "Silicon Commands"
	drop_new_multicam()

/mob/living/silicon/ai/proc/create_multicam_viewport(silent = FALSE)
	if(!multicam_allowed)
		if(!silent)
			to_chat(src, SPAN_WARNING("This action is currently disabled. Contact an administrator to enable this feature."))
		return null
	if(!eyeobj)
		return null
	if(length(multicam_viewports) >= max_multicams)
		if(!silent)
			to_chat(src, SPAN_WARNING("Cannot place more than [max_multicams] multicamera windows."))
		return null
	var/turf/T = get_turf(eyeobj)
	if(!T)
		return null
	next_multicam_id++
	var/datum/multicam_viewport/V = new(next_multicam_id, T)
	multicam_viewports += V
	return V

/mob/living/silicon/ai/proc/get_multicam_viewport(view_id)
	if(istext(view_id))
		view_id = text2num(view_id)
	if(!isnum(view_id))
		return null
	for(var/datum/multicam_viewport/V in multicam_viewports)
		if(V.id == view_id)
			return V
	return null

/mob/living/silicon/ai/proc/drop_new_multicam(silent = FALSE)
	var/datum/multicam_viewport/V = create_multicam_viewport(silent)
	if(!V)
		return null
	if(!multicam_on)
		multicam_on = TRUE
	tgui_interact(src)
	if(!silent)
		to_chat(src, SPAN_NOTICE("Added new multicamera window."))
	return V

/mob/living/silicon/ai/proc/toggle_multicam()
	if(!multicam_allowed)
		to_chat(src, SPAN_WARNING("This action is currently disabled. Contact an administrator to enable this feature."))
		return
	if(multicam_on)
		end_multicam()
	else
		start_multicam()

/mob/living/silicon/ai/proc/start_multicam()
	if(multicam_on || aiRestorePowerRoutine || !isturf(loc) || !eyeobj || !multicam_allowed)
		return
	if(!length(multicam_viewports))
		if(!create_multicam_viewport(TRUE))
			return
	multicam_on = TRUE
	tgui_interact(src)
	to_chat(src, SPAN_NOTICE("Multiple-camera viewing mode activated."))

/mob/living/silicon/ai/proc/end_multicam()
	if(!multicam_on)
		return
	multicam_on = FALSE
	var/datum/tgui/ui = SStgui.get_open_ui(src, src)
	if(ui)
		ui.close()
	to_chat(src, SPAN_NOTICE("Multiple-camera viewing mode deactivated."))

/mob/living/silicon/ai/proc/render_multicam_panes()
	if(!length(multicam_viewports))
		return
	var/datum/multicam_viewport/forced
	var/datum/multicam_viewport/stale
	for(var/datum/multicam_viewport/V in multicam_viewports)
		if(V.forced)
			if(!forced)
				forced = V
			continue
		if(V.dirty || (world.time - V.last_render >= MULTICAM_REFRESH_INTERVAL))
			if(!stale || V.last_render < stale.last_render)
				stale = V
	if(forced)
		forced.render()
	else if(stale)
		stale.render()

/mob/living/silicon/ai/tgui_interact(mob/user, datum/tgui/ui)
	if(user != src || !multicam_on)
		if(ui)
			ui.close()
		return
	if(!user.client)
		if(ui)
			ui.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AiMulticam", "Multicamera Array")
		ui.open()

/mob/living/silicon/ai/tgui_data(mob/user)
	if(multicam_on)
		render_multicam_panes()
	var/list/data = list()
	data["multicam_allowed"] = multicam_allowed
	data["max_viewports"] = max_multicams
	data["can_add"] = multicam_allowed && length(multicam_viewports) < max_multicams && eyeobj && isturf(loc)
	var/list/views = list()
	for(var/datum/multicam_viewport/V in multicam_viewports)
		views[++views.len] = list(
			"id" = V.id,
			"x" = V.x,
			"y" = V.y,
			"z" = V.z,
			"width" = V.width,
			"height" = V.height,
			"area" = V.area_name,
			"signal" = V.signal,
			"image" = V.image_b64,
			"can_shrink" = V.width > MULTICAM_VIEWPORT_MIN_DIM,
			"can_grow" = V.width < MULTICAM_VIEWPORT_MAX_DIM
		)
	data["viewports"] = views
	return data

/mob/living/silicon/ai/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(usr != src)
		return TRUE
	switch(action)
		if("add_viewport")
			drop_new_multicam()
			return TRUE
		if("jump_viewport")
			var/datum/multicam_viewport/V = get_multicam_viewport(params["id"])
			if(V && eyeobj)
				var/turf/T = V.center_turf()
				if(T)
					eyeobj.setLoc(T)
			return TRUE
		if("retarget_viewport")
			var/datum/multicam_viewport/V = get_multicam_viewport(params["id"])
			var/turf/T = eyeobj ? get_turf(eyeobj) : null
			if(V && T)
				V.set_center(T)
			return TRUE
		if("resize_viewport")
			var/datum/multicam_viewport/V = get_multicam_viewport(params["id"])
			var/delta = text2num(params["delta"])
			if(V && isnum(delta))
				V.resize(delta)
			return TRUE
		if("refresh_viewport")
			var/datum/multicam_viewport/V = get_multicam_viewport(params["id"])
			if(V)
				V.dirty = TRUE
				V.forced = TRUE
			return TRUE
		if("refresh_all")
			for(var/datum/multicam_viewport/V in multicam_viewports)
				V.dirty = TRUE
			return TRUE
		if("close_viewport")
			var/datum/multicam_viewport/V = get_multicam_viewport(params["id"])
			if(V)
				V.cached_icon = null
				V.image_b64 = null
				multicam_viewports -= V
				qdel(V)
			return TRUE
	return FALSE

/mob/living/silicon/ai/tgui_close(mob/user)
	multicam_on = FALSE

#undef AI_CHECK_WIRELESS
#undef AI_CHECK_RADIO
#undef MULTICAM_VIEWPORT_MIN_DIM
#undef MULTICAM_VIEWPORT_MAX_DIM
#undef MULTICAM_VIEWPORT_DEFAULT_DIM
#undef MULTICAM_REFRESH_INTERVAL
