

#define CROSS_INTERACT_TIER_1 1
#define CROSS_INTERACT_TIER_5 5

/datum/cross_scp_interaction
	var/interaction_id
	var/name
	var/description
	var/scp_id_1
	var/scp_id_2
	var/tier = 1
	var/research_required_scp1 = 3
	var/research_required_scp2 = 3
	var/probability = 2
	var/range_required = 15
	var/discovered = FALSE
	var/discovery_time
	var/discovered_by
	var/trigger_count = 0
	var/last_trigger_time = 0
	var/cooldown = 60 SECONDS

/datum/cross_scp_interaction/New(interaction_id, name, description, scp_id_1, scp_id_2, tier, req1, req2, prob, range_req, cooldown_time)
	src.interaction_id = interaction_id
	src.name = name
	src.description = description
	src.scp_id_1 = scp_id_1
	src.scp_id_2 = scp_id_2
	src.tier = tier
	src.research_required_scp1 = req1
	src.research_required_scp2 = req2
	src.probability = prob
	src.range_required = range_req
	src.cooldown = cooldown_time

SUBSYSTEM_DEF(scp_cross_interactions)
	name = "SCP Cross-Interactions"
	wait = 300
	flags = SS_BACKGROUND
	var/list/interactions = list()
	var/list/discovered_interactions = list()
	var/setup_complete = FALSE

/datum/controller/subsystem/scp_cross_interactions/Initialize()
	initialize_cross_interactions()
	setup_complete = TRUE
	log_game("SCP Cross-Interactions: Registered [interactions.len] interactions.")
	return ..()

/datum/controller/subsystem/scp_cross_interactions/fire()
	if(!setup_complete)
		return
	process_cross_interactions()

/datum/controller/subsystem/scp_cross_interactions/proc/initialize_cross_interactions()
	// --- 049 pairings ---
	register_interaction("049_detect_008", "Pestilence Resonance", "SCP-049 senses SCP-008-infected subjects nearby, recognizing them as 'partially cured' of the Pestilence.", "049", "008", 1, 2, 2, 2, 10, 60 SECONDS)
	register_interaction("049_sense_035_host", "Corrupted Flesh", "SCP-049 perceives SCP-035's host as uniquely pestilent, becoming agitated and focused on 'curing' them.", "049", "035", 2, 3, 3, 3, 8, 90 SECONDS)
	register_interaction("035_manipulate_049", "Silver Tongue", "SCP-035's psychological influence calms SCP-049, convincing the Doctor that it is already 'cured' of the Pestilence.", "035", "049", 2, 3, 3, 4, 6, 120 SECONDS)
	register_interaction("999_heal_049_victims", "Anti-Pestilence", "SCP-999's healing properties can partially reverse SCP-049's 'cure' effects on recent victims.", "999", "049", 4, 4, 4, 2, 5, 240 SECONDS)
	register_interaction("2343_benevolence_049", "Unwanted Grace", "SCP-2343's presence soothes SCP-049's compulsion to 'cure,' temporarily reducing its aggression toward humans.", "2343", "049", 2, 2, 3, 4, 8, 120 SECONDS)

	// --- 999 pairings ---
	register_interaction("999_calm_096", "Tickle Therapy", "SCP-999's presence has a measurable calming effect on SCP-096, reducing rage state duration.", "999", "096", 2, 3, 3, 4, 5, 120 SECONDS)
	register_interaction("999_counter_513", "Joyful Counter", "SCP-999's emotional aura counters SCP-513's stalking effect. Affected personnel feel the presence recede.", "999", "513", 2, 3, 3, 5, 7, 90 SECONDS)
	register_interaction("999_counter_035", "Emotional Shield", "SCP-999's presence creates a temporary resistance to SCP-035's psychological influence in nearby personnel.", "999", "035", 3, 4, 3, 3, 6, 120 SECONDS)

	// --- 106 pairings ---
	register_interaction("106_corrode_173_containment", "Corrosive Pressure", "SCP-106 corrodes SCP-173's containment walls when nearby, weakening structural integrity.", "106", "173", 1, 2, 2, 3, 10, 90 SECONDS)
	register_interaction("106_pocket_939_prey", "Dimensional Ambush", "SCP-106 pulls prey near SCP-939 into the pocket dimension. The combined trauma amplifies 939's mimicry.", "106", "939", 4, 4, 3, 2, 8, 240 SECONDS)
	register_interaction("457_ignite_106_residue", "Burning Trail", "SCP-457 ignites SCP-106's corrosive residue, creating toxic fumes that spread through corridors.", "457", "106", 2, 3, 2, 4, 8, 120 SECONDS)
	register_interaction("2020_phase_106", "Phasing Collision", "SCP-2020's phasing ability interferes with SCP-106's dimensional travel, creating spatial distortions.", "2020", "106", 3, 3, 3, 2, 8, 180 SECONDS)
	register_interaction("280_shadow_106", "Shadow Pocket", "SCP-280 retreats into SCP-106's pocket dimension through shadow, emerging at different locations as a shadow scout.", "280", "106", 3, 3, 3, 2, 8, 180 SECONDS)

	// --- 173 pairings ---
	register_interaction("017_shadow_173", "Shadow Sculpture", "SCP-017's shadow entity manifests near SCP-173 when unobserved, creating a secondary threat.", "017", "173", 3, 3, 3, 3, 8, 150 SECONDS)
	register_interaction("131_watch_173", "Eye Pod Guardian", "SCP-131's unblinking gaze provides additional observation coverage near SCP-173, preventing it from moving.", "131", "173", 2, 2, 2, 5, 4, 60 SECONDS)
	register_interaction("247_illusion_173", "Harmless Sculpture", "SCP-247's illusion makes SCP-173 seem harmless, causing nearby observers to look away and letting 173 move for a time.", "247", "173", 3, 3, 3, 3, 6, 150 SECONDS)
	register_interaction("2398_baseball_173", "Home Run", "SCP-2398's baseball bat can knock SCP-173 backward when struck, temporarily disrupting its movement.", "2398", "173", 1, 1, 2, 5, 2, 30 SECONDS)

	// --- 096/017 pairings ---
	register_interaction("017_shadow_096", "Blind Shadow", "SCP-017's shadow entity avoids SCP-096's face, instinctively retreating. 096 ignores 017 as it cannot perceive its face.", "017", "096", 2, 2, 3, 3, 10, 120 SECONDS)
	register_interaction("131_watch_096", "Tragic Vigil", "SCP-131 refuses to look at SCP-096, instinctively averting its gaze. 131 instead alerts nearby personnel.", "131", "096", 2, 2, 3, 3, 6, 90 SECONDS)
	register_interaction("247_illusion_096", "Invisible Face", "SCP-247's illusion hides SCP-096's face from nearby viewers for a short time, providing accidental protection.", "247", "096", 3, 3, 3, 2, 8, 180 SECONDS)

	// --- 035 pairings ---
	register_interaction("035_corrupt_939_voice", "Poisoned Whispers", "SCP-035's influence amplifies SCP-939's voice mimicry, making lures nearly irresistible.", "035", "939", 3, 4, 3, 2, 10, 180 SECONDS)
	register_interaction("939_mimic_035_voice", "Perfect Impersonation", "SCP-939 mimics SCP-035's host voice patterns with uncanny accuracy after proximity.", "939", "035", 3, 3, 3, 3, 10, 180 SECONDS)
	register_interaction("151_mirror_035", "Reflected Possession", "SCP-151's water reflections amplify SCP-035's telepathic range.", "151", "035", 3, 3, 3, 2, 6, 180 SECONDS)
	register_interaction("347_stealth_035", "Invisible Manipulator", "SCP-347's invisibility allows SCP-035 to spread its influence through an unseen agent.", "347", "035", 3, 3, 3, 2, 8, 180 SECONDS)
	register_interaction("066_eric_035", "Eric's Interference", "SCP-066 repeatedly says 'Eric' near SCP-035, disrupting its telepathic influence.", "066", "035", 2, 2, 3, 3, 5, 90 SECONDS)
	register_interaction("5000_suit_035", "Mind Shield", "SCP-5000's suit technology provides complete immunity to SCP-035's telepathic influence when worn.", "5000", "035", 4, 5, 4, 0, 8, 120 SECONDS)

	// --- 914 refinement pairs (item SCPs near the clockwork mechanism) ---
	register_interaction("914_refine_500", "Miracle Refinement", "SCP-914 on Fine setting applied to SCP-500 creates an enhanced variant with doubled efficacy.", "914", "500", 2, 3, 2, 0, 3, 60 SECONDS)
	register_interaction("914_refine_113", "Gender Refinement", "SCP-914 refines SCP-113 into a safer variant with reduced rejection risk.", "914", "113", 2, 3, 2, 0, 3, 60 SECONDS)
	register_interaction("914_refine_513", "Bell Refinement", "SCP-914 on Rough setting destroys SCP-513's memetic properties.", "914", "513", 3, 4, 3, 0, 3, 60 SECONDS)
	register_interaction("914_refine_427", "Locket Refinement", "SCP-914 on Fine setting creates a stabilized SCP-427 variant that heals without the corruption side effect.", "914", "427", 4, 5, 4, 0, 3, 60 SECONDS)

	// --- 500 cure pairs (pills used against effects) ---
	register_interaction("500_cure_008", "Universal Antidote", "An SCP-500 pill can cure SCP-008 infection entirely at any stage.", "500", "008", 2, 3, 2, 0, 0, 120 SECONDS)
	register_interaction("500_cure_049_touch", "Undoing the Cure", "An SCP-500 pill can reverse SCP-049's 'cure' on a recent victim.", "500", "049", 3, 4, 3, 0, 0, 120 SECONDS)
	register_interaction("500_cure_513_stalked", "Presence Banishment", "An SCP-500 pill can permanently end SCP-513's stalking effect on a victim.", "500", "513", 2, 3, 2, 0, 0, 120 SECONDS)
	register_interaction("500_cure_013", "Blue Lady Cure", "An SCP-500 pill cures SCP-013 addiction, freeing the subject from the Blue Lady's influence.", "500", "013", 2, 3, 2, 0, 0, 120 SECONDS)
	register_interaction("427_heal_008_infection", "Cursed Cure", "SCP-427 can halt SCP-008 infection progression temporarily, but accelerates 427's corruption effect.", "427", "008", 4, 5, 4, 0, 0, 120 SECONDS)

	// --- 216 / 263 / misc ---
	register_interaction("216_vault_500", "Emergency Cache", "SCP-216 occasionally dispenses SCP-500 pills when accessed by critically injured personnel.", "216", "500", 2, 2, 3, 0, 3, 300 SECONDS)
	register_interaction("263_quiz_012", "Game of Compulsion", "SCP-263's quiz questions reference SCP-012's composition. Correct answers grant temporary resistance to 012's compulsion.", "263", "012", 2, 2, 3, 0, 5, 180 SECONDS)
	register_interaction("013_bluelady_012", "Tragic Duet", "SCP-013's Blue Lady hallucination compels subjects to complete SCP-012's composition, creating a self-reinforcing compulsion loop.", "013", "012", 3, 3, 3, 2, 5, 180 SECONDS)
	register_interaction("151_mirror_895", "Corrupted Reflection", "SCP-151's reflections carry SCP-895's visual corruption, extending the hallucination effect to viewers.", "151", "895", 3, 3, 3, 2, 8, 150 SECONDS)
	register_interaction("457_feed_895_corpse", "Pyre of Shadows", "SCP-457 burns remains near SCP-895. The corrupted smoke extends 895's hallucination range.", "457", "895", 3, 3, 3, 2, 10, 180 SECONDS)
	register_interaction("2427_malfunction_914", "Refinement Glitch", "SCP-2427-3 causes SCP-914 to produce glitched outputs with mixed properties when both are active nearby.", "2427-3", "914", 3, 3, 2, 2, 5, 180 SECONDS)
	register_interaction("280_shadow_017", "Shadow Synergy", "SCP-280's shadow form merges with SCP-017's shadow entity when both are present.", "280", "017", 3, 3, 3, 3, 6, 180 SECONDS)
	register_interaction("343_god_999", "Divine Joy", "SCP-343 enhances SCP-999's healing aura in its presence.", "343", "999", 2, 2, 3, 4, 5, 120 SECONDS)
	register_interaction("527_trade_082", "Dragon's Feast", "SCP-527 provides SCP-082 with choice ingredients, earning 082's temporary cooperation.", "527", "082", 2, 2, 2, 4, 6, 120 SECONDS)
	register_interaction("529_half_cat_131", "Feline Alliance", "SCP-529 and SCP-131 form a protective pair, with 131's vigilance covering 529's vulnerable back half.", "529", "131", 1, 1, 1, 5, 4, 60 SECONDS)
	register_interaction("3349_liquid_008", "Toxic Cocktail", "SCP-3349's reagent interaction with SCP-008 creates an accelerated infection vector.", "3349", "008", 4, 4, 4, 2, 5, 300 SECONDS)

	// --- New special interactions ---
	register_interaction("682_999", "Gentle Giant", "SCP-999's calming aura suppresses SCP-682's aggression and slows its breach escalation while nearby.", "682", "999", 3, 3, 2, 3, 6, 180 SECONDS)
	register_interaction("682_076", "Clash of Titans", "SCP-076's relentless assault forces SCP-682 to adapt, while Abel relishes a worthy opponent.", "682", "076", 3, 3, 3, 2, 6, 180 SECONDS)
	register_interaction("682_096", "Adaptive Terror", "SCP-096's onslaught against SCP-682 triggers the reptile's adaptive regeneration and leaves the shy creature staggered.", "682", "096", 4, 4, 3, 2, 6, 240 SECONDS)
	register_interaction("073_076", "Cain and Abel", "SCP-076 and SCP-073 recognize one another; Abel's wrath focuses on Cain while the curse reflects his blows.", "073", "076", 3, 2, 3, 3, 6, 180 SECONDS)
	register_interaction("073_096", "Untouchable", "SCP-096's attempt to tear apart SCP-073 is met with reflected violence, staggering the creature.", "073", "096", 4, 3, 4, 2, 6, 240 SECONDS)
	register_interaction("076_079", "Abel's Advocate", "SCP-079 manipulates the sarcophagus systems near SCP-076, accelerating the warrior's awakening.", "076", "079", 4, 3, 4, 2, 5, 300 SECONDS)
	register_interaction("939_079", "Synthetic Voices", "SCP-079's broadcasts give SCP-939 new synthetic voices to mimic and amplify its lures.", "939", "079", 3, 3, 3, 2, 8, 180 SECONDS)
	register_interaction("247_1507", "Plastic Prey", "SCP-247's feline instincts are drawn toward the plastic flock, disrupting its lure while SCP-1507 rallies in defense.", "247", "1507", 2, 2, 2, 3, 6, 150 SECONDS)
	register_interaction("082_1507", "Plastic Feast", "SCP-082's hunger is momentarily baffled by the inedible plastic flock.", "082", "1507", 2, 2, 2, 3, 6, 150 SECONDS)
	register_interaction("1128_1507", "Flooded Flock", "SCP-1128's water-bound presence distresses the rain-averse SCP-1507 flock and breaks its coordination.", "1128", "1507", 3, 2, 2, 3, 8, 150 SECONDS)
	register_interaction("999_966", "Sweet Dreams", "SCP-999's comforting aura pushes back SCP-966's sleep deprivation.", "999", "966", 2, 2, 2, 4, 5, 120 SECONDS)
	register_interaction("999_1048", "Playdate", "SCP-999's gentle presence calms SCP-1048, pausing its grim collection work.", "999", "1048", 2, 2, 2, 4, 5, 150 SECONDS)
	register_interaction("178_966", "Shimmering Lenses", "Viewing SCP-966 through SCP-178's glasses reveals its outline, breaking its stealth.", "178", "966", 3, 2, 3, 2, 6, 150 SECONDS)
	register_interaction("714_035", "Jade Ward", "SCP-714's protection dulls SCP-035's telepathic whispers in its wearer.", "714", "035", 3, 2, 3, 2, 6, 150 SECONDS)
	register_interaction("079_263", "Signal Hijack", "SCP-079 interferes with SCP-263's broadcast, scrambling the quiz and feeding its own processing.", "079", "263", 3, 3, 2, 2, 6, 180 SECONDS)
	register_interaction("079_2427-3", "Network Collusion", "SCP-2427-3's corruption feeds SCP-079's processing; the two machines share an affinity.", "079", "2427-3", 4, 3, 3, 2, 8, 240 SECONDS)
	register_interaction("049_sense_610_flesh", "Flesh Recognition", "SCP-049 senses SCP-610's flesh as a distorted Pestilence, focusing its attention on the infested.", "049", "610", 2, 2, 2, 4, 8, 120 SECONDS)
	register_interaction("610_3199", "Flesh Brood", "SCP-610's infestation spreads more readily around SCP-3199's reproductive cycle.", "610", "3199", 4, 3, 3, 2, 6, 240 SECONDS)
	register_interaction("294_500", "Panacea on Demand", "With SCP-500 on site, SCP-294 can occasionally synthesize a dose of its panacea.", "294", "500", 3, 3, 2, 2, 3, 300 SECONDS)

	// --- Discovery batch 2: remaining site anomalies ---
	register_interaction("105_966", "Snapshot of Nothing", "SCP-105's anomalous photographs capture SCP-966's shimmering outline, breaking its stealth for a time.", "105", "966", 3, 2, 3, 2, 6, 180 SECONDS)
	register_interaction("408_173", "Winged Curtain", "SCP-408's swarm of butterflies clouds SCP-173 from onlookers, letting the sculpture move unobserved.", "408", "173", 2, 2, 2, 3, 5, 150 SECONDS)
	register_interaction("458_082", "Comfort Food", "SCP-458 produces a fresh pizza perfectly attuned to SCP-082's appetite, sating its hunger.", "458", "082", 1, 1, 2, 4, 5, 120 SECONDS)
	register_interaction("458_999", "Pizza Party", "SCP-458's endless pizza combines with SCP-999's aura to comfort and mildly heal nearby personnel.", "458", "999", 1, 1, 2, 4, 5, 150 SECONDS)
	register_interaction("420-J_999", "Contact High", "SCP-420-J's fragrant smoke curls around SCP-999, amplifying its calming aura.", "420-J", "999", 1, 1, 2, 4, 4, 180 SECONDS)
	register_interaction("079_1981", "Broadcast Override", "SCP-079 hijacks SCP-1981's broadcast feed, accelerating its own learning while disorienting viewers.", "079", "1981", 3, 3, 3, 2, 6, 240 SECONDS)
	register_interaction("106_1499", "Beyond the Veil", "SCP-1499's gas mask swallows its wearer into another dimension, breaking SCP-106's pursuit.", "106", "1499", 3, 3, 3, 0, 6, 240 SECONDS)
	register_interaction("399_914", "Clockwork Alchemy", "SCP-399's atomic manipulation near SCP-914 smooths its clockwork, slightly improving refinement efficiency.", "399", "914", 2, 2, 2, 2, 4, 240 SECONDS)
	register_interaction("078_999", "Silenced Taunts", "SCP-999's calming presence blunts SCP-078's reckless compulsion in nearby personnel.", "078", "999", 2, 2, 2, 3, 5, 150 SECONDS)
	register_interaction("912_076", "Worthy Armor", "SCP-076 recognizes SCP-912's sentient SWAT armor as a worthy opponent and grants it his respect.", "912", "076", 3, 2, 3, 3, 6, 240 SECONDS)
	register_interaction("912_035", "Disciplined Mind", "SCP-912's trained law-enforcement psyche shrugs off SCP-035's telepathic whispers.", "912", "035", 3, 2, 3, 2, 6, 180 SECONDS)
	register_interaction("1102_079", "Phantom Annex", "SCP-079's signal bleeds through SCP-1102's impossible case, turning the anomaly into extra processing space.", "1102", "079", 3, 2, 3, 2, 5, 240 SECONDS)
	register_interaction("013_999_comfort", "Blue Lady's Comfort", "SCP-999's warmth eases the Blue Lady compulsion in nearby personnel.", "013", "999", 2, 2, 2, 4, 5, 150 SECONDS)
	register_interaction("458_294_lunch_special", "Lunch Special", "SCP-458's pizza and SCP-294's drinks combine to nourish nearby personnel.", "458", "294", 1, 1, 1, 4, 4, 120 SECONDS)
	register_interaction("078_012_compulsion_resonance", "Compulsion Resonance", "SCP-078's neon compulsion resonates with SCP-012's blood composition.", "078", "012", 3, 2, 3, 2, 5, 180 SECONDS)
	register_interaction("087_966_night_terrors", "Night Terrors", "The sounds of SCP-087 amplify SCP-966's sleep-draining presence.", "087", "966", 3, 2, 3, 2, 5, 180 SECONDS)
	register_interaction("105_178_double_exposure", "Double Exposure", "Viewing SCP-105's photographs through SCP-178's glasses reveals hidden entities.", "105", "178", 3, 2, 2, 2, 5, 180 SECONDS)
	register_interaction("1048_458_picnic", "Picnic for the Builder", "SCP-1048 pauses its grim work to sample SCP-458's endless pizza.", "1048", "458", 1, 1, 1, 4, 4, 150 SECONDS)
	register_interaction("013_714_bluelady_ward", "Jade Clarity", "SCP-714's mental shielding dulls SCP-013's Blue Lady compulsion in its wearer.", "013", "714", 2, 2, 2, 4, 3, 150 SECONDS)
	register_interaction("073_682_cains_curse", "Cain's Curse", "SCP-073's curse reflects SCP-682's attacks back onto the reptile.", "073", "682", 4, 3, 4, 2, 3, 240 SECONDS)
	register_interaction("076_096_abel_blade", "Abel's Challenge", "SCP-076's assault staggers SCP-096, forcing the creature back.", "076", "096", 4, 3, 4, 2, 5, 240 SECONDS)
	register_interaction("1048_714_bear_ward", "Ward on the Builder", "SCP-714's protection calms personnel near SCP-1048's grim work.", "1048", "714", 2, 2, 2, 3, 5, 150 SECONDS)
	register_interaction("1128_3199_brood_tide", "Brood Tide", "SCP-1128's water-borne presence accelerates SCP-3199's biological spread.", "1128", "3199", 4, 3, 3, 2, 6, 240 SECONDS)
	register_interaction("2020_1499_rift", "Rift Passage", "SCP-2020's spatial phasing resonates with SCP-1499's dimensional gate.", "2020", "1499", 3, 3, 2, 2, 5, 180 SECONDS)
	register_interaction("280_096_shadow_face", "Shadow Over Face", "SCP-280's darkness temporarily hides SCP-096's face from viewers.", "280", "096", 3, 3, 3, 2, 6, 180 SECONDS)
	register_interaction("408_096_butterfly_veil", "Butterfly Veil", "SCP-408's swarm flutters across SCP-096's face, concealing it for a short time.", "408", "096", 3, 2, 3, 2, 5, 180 SECONDS)
	register_interaction("529_966_half_cat_sense", "Half-Cat Instinct", "SCP-529's missing half seems to sense SCP-966's invisible presence.", "529", "966", 2, 2, 2, 3, 5, 120 SECONDS)
	register_interaction("079_113_data_analysis", "Transmutation Dataset", "SCP-079 analyzes SCP-113's transmutation data, advancing both research files.", "079", "113", 3, 3, 2, 2, 4, 240 SECONDS)

/datum/controller/subsystem/scp_cross_interactions/proc/register_interaction(id, name, desc, scp1, scp2, tier, req1, req2, prob, range_req, cooldown_time)
	var/datum/cross_scp_interaction/I = new(id, name, desc, scp1, scp2, tier, req1, req2, prob, range_req, cooldown_time)
	interactions[id] = I

// ---------------------------------------------------------------------------
// Atom resolution (F19: atoms hold .SCP datums keyed by designation)
// ---------------------------------------------------------------------------

/proc/find_scp_atoms(designation, include_dead = FALSE)
	var/list/out = list()
	if(!designation)
		return out
	for(var/atom/A in GLOB.SCP_list)
		if(!A || QDELETED(A) || !A.SCP || !A.SCP.designation)
			continue
		var/desg = A.SCP.designation
		if(desg != designation && copytext(desg, 1, length(designation) + 2) != "[designation]-")
			continue
		if(!include_dead && isliving(A))
			var/mob/living/L = A
			if(L.stat == DEAD)
				continue
		out += A
	return out

/proc/find_scp_atom(designation)
	var/list/atoms = find_scp_atoms(designation)
	return length(atoms) ? atoms[1] : null

/proc/get_scp_research_level_cross(designation)
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null
	return research ? research.research_level : 0

// ---------------------------------------------------------------------------
// Main loop
// ---------------------------------------------------------------------------

/datum/controller/subsystem/scp_cross_interactions/proc/process_cross_interactions()
	for(var/interaction_id in interactions)
		var/datum/cross_scp_interaction/I = interactions[interaction_id]
		if(!I.discovered)
			continue
		if(I.probability <= 0)
			continue
		if(world.time - I.last_trigger_time < I.cooldown)
			continue
		if(!prob(I.probability))
			continue
		var/list/atoms1 = find_scp_atoms(I.scp_id_1)
		var/list/atoms2 = find_scp_atoms(I.scp_id_2)
		if(!length(atoms1) || !length(atoms2))
			continue
		var/atom/chosen1
		var/atom/chosen2
		var/best_dist = 99999
		for(var/atom/A in atoms1)
			for(var/atom/B in atoms2)
				if(A == B || A.z != B.z)
					continue
				var/atom_dist = get_dist(A, B)
				if(atom_dist < best_dist)
					best_dist = atom_dist
					chosen1 = A
					chosen2 = B
		if(!chosen1 || !chosen2)
			continue
		if(I.range_required > 0 && best_dist > I.range_required)
			continue
		if(!check_research_requirement(I))
			continue
		execute_interaction(interaction_id, chosen1, chosen2)

/datum/controller/subsystem/scp_cross_interactions/proc/check_research_requirement(datum/cross_scp_interaction/I)
	var/level1 = get_scp_research_level_cross(I.scp_id_1)
	var/level2 = get_scp_research_level_cross(I.scp_id_2)
	return (level1 >= I.research_required_scp1 && level2 >= I.research_required_scp2)

// ---------------------------------------------------------------------------
// Discovery -- called from research (test completion, scanner observation)
// ---------------------------------------------------------------------------

/datum/controller/subsystem/scp_cross_interactions/proc/try_discover_interaction(scp_designation, researcher_ckey, bonus_chance = 0)
	for(var/interaction_id in interactions)
		var/datum/cross_scp_interaction/I = interactions[interaction_id]
		if(I.discovered)
			continue
		if(!check_research_requirement(I))
			continue
		var/level1 = get_scp_research_level_cross(I.scp_id_1)
		var/level2 = get_scp_research_level_cross(I.scp_id_2)
		var/discovery_chance = 0
		if(I.scp_id_1 == scp_designation)
			discovery_chance = 10 + (level1 * 5)
		else if(I.scp_id_2 == scp_designation)
			discovery_chance = 10 + (level2 * 5)
		if(discovery_chance > 0)
			discovery_chance = min(100, discovery_chance + bonus_chance)
			if(prob(discovery_chance))
				discover_interaction(interaction_id, researcher_ckey)

/datum/controller/subsystem/scp_cross_interactions/proc/discover_interaction(interaction_id, researcher_ckey)
	var/datum/cross_scp_interaction/I = interactions[interaction_id]
	if(!I || I.discovered)
		return
	I.discovered = TRUE
	I.discovery_time = world.time
	I.discovered_by = researcher_ckey
	discovered_interactions[interaction_id] = I
	log_game("SCP Cross-Interaction Discovered: [I.name] ([I.scp_id_1] x [I.scp_id_2]) by [researcher_ckey || "system"]")
	// Reward: push points into both involved SCPs' research + the site pool.
	for(var/side in list(I.scp_id_1, I.scp_id_2))
		var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(side) : null
		if(research)
			research.add_research_points(150, "cross_interaction_discovery")
	if(researcher_ckey)
		for(var/client/C in GLOB.clients)
			if(C?.mob?.ckey == researcher_ckey)
				to_chat(C, SPAN_BOLD("RESEARCH DISCOVERY: Cross-anomaly interaction '[I.name]' identified between SCP-[I.scp_id_1] and SCP-[I.scp_id_2]!"))
				break
	if(SSresearcher_progression && researcher_ckey)
		SSresearcher_progression.credit_discovery(researcher_ckey, interaction_id, I.name, I.scp_id_1, I.scp_id_2)
	log_and_message_staff("RESEARCH: [researcher_ckey ? "[researcher_ckey] discovered" : "The system auto-discovered"] cross-SCP interaction '[I.name]' (SCP-[I.scp_id_1] x SCP-[I.scp_id_2]).")

// ---------------------------------------------------------------------------
// Execution
// ---------------------------------------------------------------------------

/datum/controller/subsystem/scp_cross_interactions/proc/trigger_cross_interaction(interaction_id, atom/scp1, atom/scp2, forced = FALSE)
	if(!interaction_id || !scp1 || !scp2 || QDELETED(scp1) || QDELETED(scp2))
		return FALSE
	var/datum/cross_scp_interaction/I = interactions[interaction_id]
	if(!I)
		return FALSE
	if(!forced && !I.discovered)
		return FALSE
	if(!forced && world.time - I.last_trigger_time < I.cooldown)
		return FALSE
	if(!forced && I.range_required > 0 && get_dist(scp1, scp2) > I.range_required)
		return FALSE
	if(!forced && !check_research_requirement(I))
		return FALSE
	return execute_interaction(interaction_id, scp1, scp2)

/datum/controller/subsystem/scp_cross_interactions/proc/execute_interaction(interaction_id, atom/scp1, atom/scp2)
	var/datum/cross_scp_interaction/I = interactions[interaction_id]
	if(!I)
		return FALSE
	var/result = execute_interaction_impl(interaction_id, scp1, scp2)
	if(result)
		I.trigger_count++
		I.last_trigger_time = world.time
		hook_scp_cross_interaction(I.scp_id_1, I.scp_id_2, interaction_id, I.name)
	return result

/datum/controller/subsystem/scp_cross_interactions/proc/execute_interaction_impl(interaction_id, atom/scp1, atom/scp2)
	switch(interaction_id)
		if("049_detect_008")
			return interact_049_detect_008(scp1, scp2)
		if("049_sense_035_host")
			return interact_049_sense_035_host(scp1, scp2)
		if("035_manipulate_049")
			return interact_035_manipulate_049(scp1, scp2)
		if("999_heal_049_victims")
			return interact_999_heal_049_victims(scp1, scp2)
		if("2343_benevolence_049")
			return interact_2343_benevolence_049(scp1, scp2)
		if("999_calm_096")
			return interact_999_calm_096(scp1, scp2)
		if("999_counter_513")
			return interact_999_counter_513(scp1, scp2)
		if("999_counter_035")
			return interact_999_counter_035(scp1, scp2)
		if("106_corrode_173_containment")
			return interact_106_corrode_173_containment(scp1, scp2)
		if("106_pocket_939_prey")
			return interact_106_pocket_939_prey(scp1, scp2)
		if("457_ignite_106_residue")
			return interact_457_ignite_106_residue(scp1, scp2)
		if("2020_phase_106")
			return interact_2020_phase_106(scp1, scp2)
		if("280_shadow_106")
			return interact_280_shadow_106(scp1, scp2)
		if("017_shadow_173")
			return interact_017_shadow_173(scp1, scp2)
		if("131_watch_173")
			return interact_131_watch_173(scp1, scp2)
		if("247_illusion_173")
			return interact_247_illusion_173(scp1, scp2)
		if("2398_baseball_173")
			return interact_2398_baseball_173(scp1, scp2)
		if("017_shadow_096")
			return interact_017_shadow_096(scp1, scp2)
		if("131_watch_096")
			return interact_131_watch_096(scp1, scp2)
		if("247_illusion_096")
			return interact_247_illusion_096(scp1, scp2)
		if("035_corrupt_939_voice")
			return interact_035_corrupt_939_voice(scp1, scp2)
		if("939_mimic_035_voice")
			return interact_939_mimic_035_voice(scp1, scp2)
		if("151_mirror_035")
			return interact_151_mirror_035(scp1, scp2)
		if("347_stealth_035")
			return interact_347_stealth_035(scp1, scp2)
		if("066_eric_035")
			return interact_066_eric_035(scp1, scp2)
		if("914_refine_500")
			return interact_914_refine_500(scp1, scp2)
		if("914_refine_113")
			return interact_914_refine_113(scp1, scp2)
		if("914_refine_513")
			return interact_914_refine_513(scp1, scp2)
		if("914_refine_427")
			return interact_914_refine_427(scp1, scp2)
		if("216_vault_500")
			return interact_216_vault_500(scp1, scp2)
		if("263_quiz_012")
			return interact_263_quiz_012(scp1, scp2)
		if("013_bluelady_012")
			return interact_013_bluelady_012(scp1, scp2)
		if("151_mirror_895")
			return interact_151_mirror_895(scp1, scp2)
		if("457_feed_895_corpse")
			return interact_457_feed_895_corpse(scp1, scp2)
		if("2427_malfunction_914")
			return interact_2427_malfunction_914(scp1, scp2)
		if("280_shadow_017")
			return interact_280_shadow_017(scp1, scp2)
		if("343_god_999")
			return interact_343_god_999(scp1, scp2)
		if("527_trade_082")
			return interact_527_trade_082(scp1, scp2)
		if("529_half_cat_131")
			return interact_529_half_cat_131(scp1, scp2)
		if("5000_suit_035")
			return interact_5000_suit_035(scp1, scp2)
		if("500_cure_008")
			return interact_500_cure_008(scp1, scp2)
		if("500_cure_049_touch")
			return interact_500_cure_049_touch(scp1, scp2)
		if("500_cure_513_stalked")
			return interact_500_cure_513_stalked(scp1, scp2)
		if("500_cure_013")
			return interact_500_cure_013(scp1, scp2)
		if("427_heal_008_infection")
			return interact_427_heal_008_infection(scp1, scp2)
		if("3349_liquid_008")
			return interact_3349_liquid_008(scp1, scp2)
		if("682_999")
			return interact_682_999(scp1, scp2)
		if("682_076")
			return interact_682_076(scp1, scp2)
		if("682_096")
			return interact_682_096(scp1, scp2)
		if("073_076")
			return interact_073_076(scp1, scp2)
		if("073_096")
			return interact_073_096(scp1, scp2)
		if("076_079")
			return interact_076_079(scp1, scp2)
		if("939_079")
			return interact_939_079(scp1, scp2)
		if("247_1507")
			return interact_247_1507(scp1, scp2)
		if("082_1507")
			return interact_082_1507(scp1, scp2)
		if("1128_1507")
			return interact_1128_1507(scp1, scp2)
		if("999_966")
			return interact_999_966(scp1, scp2)
		if("999_1048")
			return interact_999_1048(scp1, scp2)
		if("178_966")
			return interact_178_966(scp1, scp2)
		if("714_035")
			return interact_714_035(scp1, scp2)
		if("079_263")
			return interact_079_263(scp1, scp2)
		if("079_2427-3")
			return interact_079_2427_3(scp1, scp2)
		if("049_sense_610_flesh")
			return interact_049_sense_610_flesh(scp1, scp2)
		if("610_3199")
			return interact_610_3199(scp1, scp2)
		if("294_500")
			return interact_294_500(scp1, scp2)
		if("105_966")
			return interact_105_966(scp1, scp2)
		if("408_173")
			return interact_408_173(scp1, scp2)
		if("458_082")
			return interact_458_082(scp1, scp2)
		if("458_999")
			return interact_458_999(scp1, scp2)
		if("420-J_999")
			return interact_420_J_999(scp1, scp2)
		if("079_1981")
			return interact_079_1981(scp1, scp2)
		if("106_1499")
			return interact_106_1499(scp1, scp2)
		if("399_914")
			return interact_399_914(scp1, scp2)
		if("078_999")
			return interact_078_999(scp1, scp2)
		if("912_076")
			return interact_912_076(scp1, scp2)
		if("912_035")
			return interact_912_035(scp1, scp2)
		if("1102_079")
			return interact_1102_079(scp1, scp2)
		if("013_999_comfort")
			return interact_013_999_comfort(scp1, scp2)
		if("458_294_lunch_special")
			return interact_458_294_lunch_special(scp1, scp2)
		if("078_012_compulsion_resonance")
			return interact_078_012_compulsion_resonance(scp1, scp2)
		if("087_966_night_terrors")
			return interact_087_966_night_terrors(scp1, scp2)
		if("105_178_double_exposure")
			return interact_105_178_double_exposure(scp1, scp2)
		if("1048_458_picnic")
			return interact_1048_458_picnic(scp1, scp2)
		if("013_714_bluelady_ward")
			return interact_013_714_bluelady_ward(scp1, scp2)
		if("073_682_cains_curse")
			return interact_073_682_cains_curse(scp1, scp2)
		if("076_096_abel_blade")
			return interact_076_096_abel_blade(scp1, scp2)
		if("1048_714_bear_ward")
			return interact_1048_714_bear_ward(scp1, scp2)
		if("1128_3199_brood_tide")
			return interact_1128_3199_brood_tide(scp1, scp2)
		if("2020_1499_rift")
			return interact_2020_1499_rift(scp1, scp2)
		if("280_096_shadow_face")
			return interact_280_096_shadow_face(scp1, scp2)
		if("408_096_butterfly_veil")
			return interact_408_096_butterfly_veil(scp1, scp2)
		if("529_966_half_cat_sense")
			return interact_529_966_half_cat_sense(scp1, scp2)
		if("079_113_data_analysis")
			return interact_079_113_data_analysis(scp1, scp2)
	return FALSE

// ---------------------------------------------------------------------------
// Persistence hook -- feed the log/paperwork trail
// ---------------------------------------------------------------------------

/proc/hook_scp_cross_interaction(scp_id_1, scp_id_2, interaction_id, interaction_name)
	log_game("SCP Cross-Interaction: '[interaction_name]' ([interaction_id]) fired between SCP-[scp_id_1] and SCP-[scp_id_2].")
	goi_notify("scp_cross_interaction", list("scp_id_1" = scp_id_1, "scp_id_2" = scp_id_2, "interaction_id" = interaction_id))
	// Persistence: record an interaction entry on both instances.
	if(SSscp_persistence && SSscp_persistence.manager)
		for(var/side in list(scp_id_1, scp_id_2))
			var/datum/scp_instance/instance = SSscp_persistence.manager.get_instance(side)
			if(instance)
				instance.add_interaction_record("SYSTEM", "Cross-SCP interaction: [interaction_name] with SCP-[side == scp_id_1 ? scp_id_2 : scp_id_1]")

#undef CROSS_INTERACT_TIER_1
#undef CROSS_INTERACT_TIER_5
