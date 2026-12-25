/mob/living/carbon/
	gender = MALE
	var/datum/species/species //Contains icon generation and language information, set during New().

	var/life_tick = 0      // The amount of life ticks that have processed on this mob.
	var/obj/item/handcuffed = null //Whether or not the mob is handcuffed
	//Surgery info
	var/list/surgeries_in_progress
	//Active emote/pose
	var/pose = null
	var/list/chem_effects = list()
	var/list/chem_doses = list()
	var/datum/reagents/metabolism/bloodstr = null
	var/datum/reagents/metabolism/touching = null
	var/losebreath = 0 //if we failed to breathe last tick

	var/coughedtime = null

	/// Who is giving this mob CPR right now; null while nobody is.
	var/mob/living/carbon/human/cpr_performer
	var/lastpuke = 0
	var/nutrition = 400
	var/hydration = 400

	var/obj/item/tank/internal = null//Human/Monkey


	//these two help govern taste. The first is the last time a taste message was shown to the plaer.
	//the second is the message in question.
	var/last_taste_time = 0
	var/last_taste_text = ""

	// organ-related variables, see organ.dm and human_organs.dm
	var/list/internal_organs = list()
	var/list/organs = list()
	var/list/obj/item/organ/external/organs_by_name = list() // map organ names to organs
	var/list/internal_organs_by_name = list() // so internal organs have less ickiness too
	/// Sum of get_pain() over every limb as getHalLoss() last counted it; null means it has to be counted again.
	var/pain_cache

	var/list/stasis_sources = list()
	var/stasis_value

	var/player_triggered_sleeping = 0
	var/handcuffs_breakout_modifier = 1.0

	/// Assoc list of addiction values, key is the type of withdrawal (as singleton type), and the value is the amount of addiction points (as number)
	var/list/addiction_points
	/// Assoc list of key active addictions and value amount of cycles that it has been active.
	var/list/active_addictions
