/mob
	density = TRUE
	layer = MOB_LAYER

	appearance_flags = PIXEL_SCALE | LONG_GLIDE
	animate_movement = 2
	movable_flags = MOVABLE_FLAG_PROXMOVE

	virtual_mob = /mob/observer/virtual/mob

	movement_handlers = list(
		/datum/movement_handler/mob/relayed_movement,
		/datum/movement_handler/mob/death,
		/datum/movement_handler/mob/conscious,
		/datum/movement_handler/mob/machine,
		/datum/movement_handler/mob/eye,
		/datum/movement_handler/move_relay,
		/datum/movement_handler/mob/buckle_relay,
		/datum/movement_handler/mob/delay,
		/datum/movement_handler/mob/stop_effect,
		/datum/movement_handler/mob/physically_capable,
		/datum/movement_handler/mob/physically_restrained,
		/datum/movement_handler/mob/space,
		/datum/movement_handler/mob/multiz,
		/datum/movement_handler/mob/movement
	)

	var/mob_flags
	var/last_quick_move_time = 0
	var/list/client_images = list() // List of images applied to/removed from the client on login/logout
	var/datum/mind/mind

	var/lastKnownIP = null
	var/computer_id = null
	var/last_ckey

	//LOGGING STUFF: F19 Admin Logging Suite
	var/list/say_log = list()
	var/list/emote_log = list()
	var/list/ooc_log = list()
	var/list/dsay_log = list()
	var/list/interact_log = list()

	var/stat = CONSCIOUS //Whether a mob is alive or dead. TODO: Move this to living - Nodrak

	var/atom/movable/screen/cells = null

	var/atom/movable/screen/hands = null
	var/atom/movable/screen/pullin = null
	var/atom/movable/screen/purged = null
	var/atom/movable/screen/internals = null
	var/atom/movable/screen/oxygen = null
	var/atom/movable/screen/i_select = null
	var/atom/movable/screen/m_select = null
	var/atom/movable/screen/toxin = null
	var/atom/movable/screen/fire = null
	var/atom/movable/screen/bodytemp = null
	var/atom/movable/screen/healths = null
	var/atom/movable/screen/sanity_icon = null
	var/atom/movable/screen/blink_icon = null
	var/atom/movable/screen/throw_icon = null
	var/atom/movable/screen/nutrition_icon = null
	var/atom/movable/screen/hydration_icon = null
	var/atom/movable/screen/pressure = null
	var/atom/movable/screen/pain = null
	var/atom/movable/screen/gun/item/item_use_icon = null
	var/atom/movable/screen/gun/radio/radio_use_icon = null
	var/atom/movable/screen/gun/move/gun_move_icon = null
	var/atom/movable/screen/gun/run/gun_run_icon = null
	var/atom/movable/screen/gun/mode/gun_setting_icon = null

	var/atom/movable/screen/movable/ability_master/ability_master = null

	/*A bunch of this stuff really needs to go under their own defines instead of being globally attached to mob.
	A variable should only be globally attached to turfs/objects/whatever, when it is in fact needed as such.
	The current method unnecessarily clusters up the variable list, especially for humans (although rearranging won't really clean it up a lot but the difference will be noticable for other mobs).
	I'll make some notes on where certain variable defines should probably go.
	Changing this around would probably require a good look-over the pre-existing code.
	*/
	var/atom/movable/screen/zone_sel/zone_sel = null

	/// Cursor icon used when holding shift over things.
	var/examine_cursor_icon = 'icons/effects/mouse_pointers/examine_pointer.dmi'

	var/use_me = 1 //Allows all mobs to use the me verb by default, will have to manually specify they cannot
	var/damageoverlaytemp = 0
	var/obj/machinery/machine = null
	var/poll_answer = 0.0
	var/sdisabilities = 0	//Carbon
	var/disabilities = 0	//Carbon

	var/atom/movable/pulling = null
	var/other_mobs = null
	var/next_move = null
	/// Multiplies delays by this amount. TODO: move this to a system similar to movespeed/actionspeed
	var/next_move_modifier = 1
	var/hand = null
	var/real_name = null

	var/bhunger = 0			//Carbon

	var/sleeping = 0		//Carbon
	var/resting = FALSE			//Carbon
	var/is_shifted = FALSE
	var/lying = 0
	var/lying_prev = 0

	var/radio_interrupt_cooldown = 0

	var/unacidable = FALSE
	var/list/pinned = list()            // List of things pinning this creature to walls (see living_defense.dm)
	var/list/embedded = list()          // Embedded items, since simple mobs don't have organs.
	var/list/languages = list()         // For speaking/listening.
	var/species_language = null			// For species who want reset to use a specified default.
	var/only_species_language  = 0		// For species who can only speak their default and no other languages. Does not effect understanding.
	var/list/speak_emote = list("says") // Verbs used when speaking. Defaults to 'say' if speak_emote is null.
	var/emote_type = 1		// Define emote default type, 1 for seen emotes, 2 for heard emotes
	var/facing_dir = null   // Used for the ancient art of moonwalking.

	var/name_archive //For admin things like possession

	var/timeofdeath = 0

	var/bodytemperature = 310.055	//98.7 F
	var/default_pixel_x = 0
	var/default_pixel_y = 0
	var/default_pixel_z = 0

	var/shakecamera = 0
	var/a_intent = I_HELP//Living

	var/decl/move_intent/move_intent = /decl/move_intent/walk
	var/list/move_intents = list(/decl/move_intent/walk)

	var/decl/move_intent/default_walk_intent
	var/decl/move_intent/default_run_intent

	var/obj/buckled = null//Living
	var/obj/item/l_hand = null//Living
	var/obj/item/r_hand = null//Living
	var/obj/item/back = null//Human/Monkey
	var/obj/item/storage/s_active = null//Carbon
	var/obj/item/clothing/mask/wear_mask = null//Carbon

	var/list/grabbed_by = list()

	var/in_throw_mode = 0

	var/inertia_dir = 0

//	var/job = null//Living

	var/can_pull_size = ITEM_SIZE_NO_CONTAINER // Maximum w_class the mob can pull.
	var/can_pull_mobs = MOB_PULL_SAME          // Whether or not the mob can pull other mobs.

	var/datum/dna/dna = null//Carbon
	var/list/active_genes=list()
	var/list/mutations = list() //Carbon -- Doohl
	//see: setup.dm for list of mutations

	var/radiation = 0.0//Carbon

	var/voice_name = "unidentifiable voice"

	var/faction = MOB_FACTION_NEUTRAL //Used for checking whether hostile simple animals will attack you, possibly more stuff later
	var/ear_deaf = null		//Carbon

//The last mob/living/carbon to push/drag/grab this mob (mostly used by slimes friend recognition)
	var/mob/living/carbon/LAssailant = null

	mouse_drag_pointer = MOUSE_ACTIVE_POINTER

	var/update_icon = 1 //Set to 1 to trigger update_icons() at the next life() call

	var/status_flags = CANSTUN|CANWEAKEN|CANPARALYSE|CANPUSH	//bitflags defining which status effects can be inflicted (replaces canweaken, canstun, etc)

	var/area/lastarea = null

	var/digitalcamo = 0 // Can they be tracked by the AI?

	var/obj/control_object //Used by admins to possess objects. All mobs should have this var

	//Whether or not mobs can understand other mobtypes. These stay in /mob so that ghosts can hear everything.
	var/universal_speak = FALSE // Set to TRUE to enable the mob to speak to everyone -- TLE
	var/universal_understand = FALSE // Set to TRUE to enable the mob to understand everyone, not necessarily speak

	//If set, indicates that the client "belonging" to this (clientless) mob is currently controlling some other mob
	//so don't treat them as being SSD even though their client var is null.
	var/mob/teleop = null

	var/turf/listed_turf = null  	//the current turf being examined in the stat panel

	var/mob_size = MOB_MEDIUM

	var/paralysis = 0
	var/stunned = 0
	var/weakened = 0

	var/flavor_text = ""

	var/datum/skillset/skillset = /datum/skillset


	var/list/additional_vision_handlers = list() //Basically a list of atoms from which additional vision data is retrieved

	///Allows a datum to intercept all click calls this mob is the source of
	var/datum/click_intercept

	///Stops players spamming emotes, see [EMOTE_COOLDOWN]
	COOLDOWN_DECLARE(emote_spam_cooldown)

	var/datum/player_panel/mob_panel

	var/list/datum/action/actions = list()

	/// Contains [/atom/movable/screen/alert] only.	On [/mob] so clientless mobs will throw alerts properly.
	var/list/alerts = list()

	/// List of movement speed modifiers applying to this mob
	var/list/movespeed_modification //Lazy list, see mob_movespeed.dm
	/// List of movement speed modifiers ignored by this mob. List -> List (id) -> List (sources)
	var/list/movespeed_mod_immunities //Lazy list, see mob_movespeed.dm
	/// The calculated mob speed slowdown based on the modifiers list
	var/cached_multiplicative_slowdown

	/// The calculated mob action speed slowdown based on the modifiers list
	var/cached_multiplicative_actions_slowdown
	/// List of action speed modifiers applying to this mob
	var/list/actionspeed_modification //Lazy list, see mob_movespeed.dm
	/// List of action speed modifiers ignored by this mob. List -> List (id) -> List (sources)
	var/list/actionspeed_mod_immunities //Lazy list, see mob_movespeed.dm

	/// List of traits that this mob has by default
	var/list/roundstart_traits = list()
