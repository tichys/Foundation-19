/mob/living/carbon/human

	//Hair colour and style
	var/r_hair = 0
	var/g_hair = 0
	var/b_hair = 0
	var/h_style = "Bald"

	//Facial hair colour and style
	var/r_facial = 0
	var/g_facial = 0
	var/b_facial = 0
	var/f_style = "Shaved"

	//Eye colour
	var/r_eyes = 0
	var/g_eyes = 0
	var/b_eyes = 0

	var/s_tone = 0  //Skin tone

	var/hunger_activity = 0
	var/turf/last_hunger_turf
	var/last_defecation = 0
	var/s_base = "" //Skin base

	//Skin colour
	var/r_skin = 0
	var/g_skin = 0
	var/b_skin = 0

	var/size_multiplier = 1 //multiplier for the mob's icon size
	var/damage_multiplier = 1 //multiplies melee combat damage
	var/icon_update = 1 //whether icon updating shall take place

	var/lip_style = null	//no lipstick by default- arguably misleading, as it could be used for general makeup

	var/age = 30		//Player's age (pure fluff)
	var/b_type = "A+"	//Player's bloodtype

	var/list/worn_underwear = list()

	var/datum/backpack_setup/backpack_setup

	var/list/cultural_info = list()

	//Equipment slots
	var/obj/item/wear_suit = null
	var/obj/item/w_uniform = null
	var/obj/item/shoes = null
	var/obj/item/belt = null
	var/obj/item/gloves = null
	var/obj/item/glasses = null
	var/obj/item/head = null
	var/obj/item/l_ear = null
	var/obj/item/r_ear = null
	var/obj/item/wear_id = null
	var/obj/item/r_store = null
	var/obj/item/l_store = null
	var/obj/item/s_store = null

	var/icon/stand_icon = null
	var/icon/lying_icon = null

	var/voice = ""	//Instead of new say code calling GetVoice() over and over and over, we're just going to ask this variable, which gets updated in Life()

	var/last_dam = -1	//Used for determining if we need to process all organs or just some or even none.
	var/list/bad_external_organs = list()// organs we check until they are good.

	var/xylophone = 0 //For the spoooooooky xylophone cooldown

	//Blink related vars
	var/blink_total					//The total amount of blink time a human is given
	var/blink_current				//The current amount of blink time a human has, when this reaches zero the human blinks
	var/is_blinking	= FALSE			//Whether blinking is enabled for a human
	var/list/blink_causers = list()	//What is causing the human to blink

	var/mob/remoteview_target = null
	var/hand_blood_color

	var/list/flavor_texts = list()
	var/pulling_punches    // Are you trying not to hurt your opponent?
	var/full_prosthetic    // We are a robutt.
	var/robolimb_count = 0 // Number of robot limbs.
	var/last_attack = 0    // The world_time where an unarmed attack was done

	mob_bump_flag = HUMAN
	mob_push_flags = ~HEAVY
	mob_swap_flags = ~HEAVY

	var/flash_protection = 0				// Total level of flash protection
	var/equipment_tint_total = 0			// Total level of visualy impairing items
	var/equipment_darkness_modifier			// Darkvision modifier from equipped items
	var/equipment_vision_flags				// Extra vision flags from equipped items
	var/equipment_see_invis					// Max see invibility level granted by equipped items
	var/visual_insulation = V_INSL_NONE		// How much your eyes are insulated, I.E how blinded you are. Different from tint in that insulation does not always mean your view is physically obstructed.
	var/audible_insulation = A_INSL_NONE	// How much your ears are insulated, I.E how deafened you are.
	var/equipment_light_protection
	var/list/equipment_overlays = list()	// Extra overlays from equipped items

	var/public_record = ""
	var/med_record = ""
	var/sec_record = ""
	var/gen_record = ""
	var/exploit_record = ""

	var/stance_damage = 0 //Whether this mob's ability to stand has been affected

	var/datum/unarmed_attack/default_attack	//default unarmed attack
	var/datum/martial_art/primary_martial_art	//the martial art whose combat hooks are currently active
	var/list/known_martial_arts = list()	//all martial arts this mob has learned

	var/obj/machinery/machine_visual //machine that is currently applying visual effects to this mob. Only used for camera monitors currently.
	var/shock_stage

	var/obj/item/grab/current_grab_type 	// What type of grab they use when they grab someone.

	//vars for fountain of youth examine lines
	var/became_older
	var/became_younger

	var/list/descriptors

	var/last_smelt = 0

	///Stage Handler (so we dont have a billion vars for scps)
	var/datum/stageHandler/humanStageHandler = new /datum/stageHandler()

	/// SCP psychological sanity datum (sanity_system.dm). Declared here
	/// so chemistry/life code that reads .sanity compiles regardless of
	/// dme include order -- the datum itself is created in human/New()
	/// from sanity_system.dm.
	var/datum/sanity/sanity
	var/scp1048_harvests = 0
