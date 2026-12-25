// Site-wide SCP research web - replaces the old 5-tier tech tree.
//
// The web is a directed graph of three node types:
//  - CAPABILITY: bought with the site research pool; grants mechanical
//    bonuses (research multiplier, sanity resist, containment floor,
//    catalog item unlocks).
//  - INSIGHT: gated on a discovery TRIGGER (an event that must have
//    happened at least once this site's lifetime), then bought with
//    points like any node. Insights persist across rounds and never decay.
//  - COUNTERMEASURE: tied to a specific SCP's research level - buying
//    requires both the pool cost and that SCP's research tier.
//
// Prerequisites are a list of AND-branches: list(list("a","b"), list("c"))
// means (A AND B) OR (C). A node is unlockable when any branch is fully
// satisfied. This is what makes the web a web - multiple routes to the
// same destination survive a bad round.
//
// Layout: tier is gone. Depth is computed from the prerequisite graph and
// sent to the frontend as column coordinates (layout_x), with nodes in a
// column stacked by category (layout_y).

// TECH_TYPE_* node-type defines live in code/__defines/SCP.dm so every
// research file sees them regardless of dme include order.

#define TECH_CATEGORY_CONTAINMENT "Containment"
#define TECH_CATEGORY_MEDICAL "Medical"
#define TECH_CATEGORY_ENGINEERING "Engineering"
#define TECH_CATEGORY_COGNITIVE "Cognitive"
#define TECH_CATEGORY_ANALYTICAL "Analytical"
#define TECH_CATEGORY_INSIGHT "Insight"

// Card grid geometry (sent to the frontend; cards are 118x54 px).
#define TECH_CARD_WIDTH  118
#define TECH_CARD_HEIGHT 54
#define TECH_COL_SPACING 150
#define TECH_ROW_SPACING 64

/datum/scp_tech_node
	var/node_id
	var/name
	var/description
	var/node_type = TECH_TYPE_CAPABILITY
	var/category = TECH_CATEGORY_CONTAINMENT
	var/research_cost = 100
	var/base_research_cost = 100
	var/decayed = FALSE
	/// OR of AND-branches: list(list("a","b"), list("c")) = (A AND B) OR (C)
	var/list/prerequisite_branches = list()
	var/unlocked = FALSE
	var/unlocked_by
	var/unlock_time
	/// For insights: has the discovery trigger fired? Set via mark_insight().
	var/insight_discovered = FALSE
	var/insight_discovered_by
	/// Hint shown for unlocked insights / in the detail panel.
	var/insight_hint
	var/insight_trigger
	/// For countermeasure nodes: SCP designation that must reach cm_tier.
	var/cm_scp_designation
	/// Required research level (tier) of cm_scp_designation.
	var/cm_tier = 0
	// Mechanical bonuses applied on unlock (cumulative site-wide):
	var/bonus_research_multiplier = 0
	var/bonus_sanity_resist = 0
	var/bonus_containment_floor = 0
	var/list/unlock_catalog = list()
	/// Generic numeric effect flags keyed by effect id (see get_effect_lines).
	var/list/effects = list()
	// Computed layout (columns = graph depth, rows = stacked category order)
	var/layout_x = 0
	var/layout_y = 0

/datum/scp_tech_node/New(node_id, node_name, node_desc, node_category, cost, list/prereq_branches, node_type = TECH_TYPE_CAPABILITY)
	src.node_id = node_id
	name = node_name
	description = node_desc
	category = node_category
	research_cost = cost
	base_research_cost = cost
	if(prereq_branches)
		prerequisite_branches = prereq_branches
	src.node_type = node_type

/datum/scp_tech_node/proc/get_effect_lines()
	var/list/lines = list()
	if(bonus_research_multiplier > 0)
		lines += "Site research multiplier +[round(bonus_research_multiplier * 100)]%"
	if(bonus_sanity_resist > 0)
		lines += "Sanity resistance +[round(bonus_sanity_resist * 100)]%"
	if(bonus_containment_floor > 0)
		lines += "Containment floor +[bonus_containment_floor]%"
	if(length(unlock_catalog))
		var/list/names = list()
		for(var/typepath in unlock_catalog)
			var/item_name = unlock_catalog[typepath]
			names += item_name
		lines += "Catalog: [jointext(names, ", ")]"
	for(var/key in effects)
		var/value = effects[key]
		switch(key)
			if("verify_speed")
				lines += "Verification scan cooldown -[round(value * 100)]%"
			if("project_rate")
				lines += "Project contribution +[round(value * 100)]%"
			if("project_xp")
				lines += "Project contributor XP +[round(value * 100)]%"
			if("saferoom_autonomy")
				lines += "Saferooms auto-seal on high alert"
			if("containment_stress")
				lines += "Containment stress gain -[round(value * 100)]%"
			if("recontainment_speed")
				lines += "Recontainment device cycles [round(value * 100)]% faster"
			if("sanity_recovery")
				lines += "Sanity recovery +[round(value * 100)]%"
			if("trait_reveal")
				lines += "Scanner trait identification guaranteed"
			if("cognitohazard_resist")
				lines += "Cognitohazard exposure -[round(value * 100)]%"
			if("insight_progress")
				lines += "Insight discovery requirements -[round(value * 100)]%"
			if("fabrication_cost")
				lines += "Catalog fabrication cost/cooldown -[round(value * 100)]%"
			if("countermeasure_cost")
				lines += "Countermeasure fabrication cost/cooldown -[round(value * 100)]%"
			if("deconstruction_bonus")
				lines += "Item deconstruction research yield +[round(value * 100)]%"
			else
				lines += "[key]: [value]"
	return lines

/datum/scp_tech_node/proc/can_satisfy_prerequisites(datum/scp_tech_tree/tree)
	if(!length(prerequisite_branches))
		return TRUE
	for(var/list/branch in prerequisite_branches)
		var/branch_ok = TRUE
		for(var/prereq_id in branch)
			var/datum/scp_tech_node/prereq = tree.nodes[prereq_id]
			if(!prereq || !prereq.unlocked)
				branch_ok = FALSE
				break
		if(branch_ok)
			return TRUE
	return FALSE

/datum/scp_tech_node/proc/get_missing_prerequisites(datum/scp_tech_tree/tree)
	// Returns the cheapest unsatisfied branch (for UI "missing:" display).
	var/list/best_missing
	var/best_len = 999
	for(var/list/branch in prerequisite_branches)
		var/list/missing = list()
		for(var/prereq_id in branch)
			var/datum/scp_tech_node/prereq = tree.nodes[prereq_id]
			if(!prereq || !prereq.unlocked)
				missing += list(list("id" = prereq_id, "name" = prereq ? prereq.name : prereq_id))
		if(length(missing) < best_len)
			best_len = length(missing)
			best_missing = missing
	return best_missing || list()

/datum/scp_tech_node/proc/is_unlockable(datum/scp_tech_tree/tree, available_points, datum/scp_research/research)
	if(unlocked)
		return FALSE
	if(insight_discovered < (node_type == TECH_TYPE_INSIGHT))
		return FALSE
	if(available_points < research_cost)
		return FALSE
	if(!can_satisfy_prerequisites(tree))
		return FALSE
	if(node_type == TECH_TYPE_COUNTERMEASURE && cm_scp_designation)
		var/datum/scp_research/research_cm = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(cm_scp_designation) : null
		if(!research_cm || research_cm.research_level < cm_tier)
			return FALSE
	return TRUE

/datum/scp_tech_tree
	var/list/datum/scp_tech_node/nodes = list()
	var/list/unlocked_nodes = list()
	var/list/discovered_insights = list()	// node_id -> ckey of discoverer
	var/list/insight_progress = list()		// trigger_id -> list("current"=x, "target"=y)
	var/total_spent = 0
	var/list/layout_cache = null

/datum/scp_tech_tree/proc/initialize()
	register_tech_nodes()
	compute_layout()

/datum/scp_tech_tree/proc/register_tech_nodes()
	// def = list(id, name, desc, category, cost, prereq_branches, node_type, bonus, extra)
	// prereq_branches = list(list("a","b"), list("c")) = (A AND B) OR (C); empty = root
	// node_type omitted = capability; bonus = list("research"=x, "sanity"=x, "floor"=x, "catalog"=list(type=name))
	// extra = list("cm_scp"="513", "cm_tier"=3, "insight_hint"="...", "insight_trigger"="...")
	var/list/tech_defs = list(
		// ---------------- ANALYTICAL - the engine branch ----------------
		list("observational_basics", "Observational Basics", "Standard anomaly observation methodology. The foundation of all research.", TECH_CATEGORY_ANALYTICAL, 50, null, null, list("research" = 0.05)),
		list("field_methodology", "Field Methodology", "Structured in-field data collection procedures.", TECH_CATEGORY_ANALYTICAL, 150, list(list("observational_basics")), null, list("research" = 0.10)),
		list("pattern_recognition", "Anomaly Pattern Recognition", "Predictive modeling for SCP behavior.", TECH_CATEGORY_ANALYTICAL, 400, list(list("field_methodology")), null, list("research" = 0.15)),
		list("predictive_modeling", "Predictive Modeling", "Forward simulation of anomaly activity windows.", TECH_CATEGORY_ANALYTICAL, 900, list(list("pattern_recognition")), null, list("research" = 0.15)),
		list("insight_breach_forensics", "Breach Forensics", "Post-breach site analysis yields anomalous residue data.", TECH_CATEGORY_ANALYTICAL, 300, list(list("pattern_recognition")), TECH_TYPE_INSIGHT, list("research" = 0.10), list("insight_trigger" = "breach_forensics", "insight_hint" = "Analyze a post-breach containment zone (containment stress work after a breach).")),
		list("cross_anomaly_theory", "Cross-Anomaly Theory", "Formal framework for inter-anomaly interactions.", TECH_CATEGORY_ANALYTICAL, 700, list(list("pattern_recognition")), null, list("research" = 0.10)),
		list("insight_temporal_anomaly", "Temporal Anomaly Study", "Observed reality-tampering demands formal study.", TECH_CATEGORY_ANALYTICAL, 500, list(list("cross_anomaly_theory")), TECH_TYPE_INSIGHT, null, list("insight_trigger" = "temporal_anomaly", "insight_hint" = "Witness SCP-079 seize a facility subsystem or a reality-displaced event.")),
		list("automated_telemetry", "Automated Telemetry", "Live zone integrity feeds to all research consoles.", TECH_CATEGORY_ANALYTICAL, 1200, list(list("field_methodology")), null, list("verify_speed" = 0.5, "catalog" = list(/obj/item/device/scp_containment_meter/advanced = "Advanced Containment Status Meter"))),
		list("data_consensus", "Data Consensus Protocols", "Cross-team validation accelerates projects.", TECH_CATEGORY_ANALYTICAL, 2000, list(list("predictive_modeling", "automated_telemetry")), null, list("project_rate" = 0.2)),
		list("project_overwatch", "Project Overwatch", "Global anomaly monitoring network.", TECH_CATEGORY_ANALYTICAL, 2500, list(list("predictive_modeling"), list("cross_anomaly_theory")), null, list("research" = 0.15, "project_xp" = 0.25)),

		// ---------------- CONTAINMENT ----------------
		list("basic_containment", "Basic Containment Protocols", "Standard containment procedures for Safe-class objects.", TECH_CATEGORY_CONTAINMENT, 50, null, null, list("floor" = 5)),
		list("improved_containment", "Improved Containment", "Enhanced containment for Euclid-class objects.", TECH_CATEGORY_CONTAINMENT, 200, list(list("basic_containment")), null, list("floor" = 5)),
		list("containment_reinforcement", "Containment Reinforcement", "Reinforced containment for Keter-class objects.", TECH_CATEGORY_CONTAINMENT, 500, list(list("improved_containment")), null, list("floor" = 10)),
		list("containment_engineering", "Containment Engineering", "Purpose-built containment systems.", TECH_CATEGORY_CONTAINMENT, 500, list(list("improved_containment")), null, list("floor" = 5)),
		list("keter_protocols", "Keter-Class Protocols", "Maximum security containment procedures.", TECH_CATEGORY_CONTAINMENT, 1500, list(list("containment_reinforcement"), list("containment_engineering")), null, list("floor" = 10)),
		list("insight_breach_psychology", "Breach Psychology", "Rapid recontainment data reveals behavioral patterns.", TECH_CATEGORY_CONTAINMENT, 400, list(list("keter_protocols")), TECH_TYPE_INSIGHT, null, list("insight_trigger" = "breach_psychology", "insight_hint" = "Recontain a breached SCP within five minutes of the breach.")),
		list("apollyon_theory", "Apollyon Containment Theory", "Theoretical XK-class prevention strategies.", TECH_CATEGORY_CONTAINMENT, 5000, list(list("keter_protocols", "reality_anchor_theory")), null, list("floor" = 15)),
		list("saferoom_autonomy", "Saferoom Autonomy", "Saferoom doors respond to site alert timelines automatically.", TECH_CATEGORY_CONTAINMENT, 800, list(list("containment_engineering")), null, list("saferoom_autonomy" = 1)),
		list("mobile_containment", "Mobile Containment Units", "Portable containment stabilizers reinforce containment across the site.", TECH_CATEGORY_CONTAINMENT, 1000, list(list("containment_engineering")), null, list("floor" = 10)),
		list("insight_failure_analysis", "Containment Failure Analysis", "Multi-breach rounds are a data bonanza.", TECH_CATEGORY_CONTAINMENT, 300, list(list("improved_containment")), TECH_TYPE_INSIGHT, list("floor" = 5), list("insight_trigger" = "failure_analysis", "insight_hint" = "Survive a round with three or more containment breaches.")),
		list("stress_dampening", "Stress Dampening", "Refined interaction protocols preserve chamber integrity.", TECH_CATEGORY_CONTAINMENT, 600, list(list("containment_engineering")), null, list("containment_stress" = 0.25)),
		list("rapid_response_protocol", "Rapid Response Protocol", "Recontainment hardware cycles faster on a duty cycle.", TECH_CATEGORY_CONTAINMENT, 1500, list(list("keter_protocols")), null, list("recontainment_speed" = 0.3)),

		// ---------------- MEDICAL ----------------
		list("anomalous_medicine", "Anomalous Medicine", "Treatment protocols for anomalous exposure.", TECH_CATEGORY_MEDICAL, 50, null, null, list("catalog" = list(/obj/item/reagent_containers/hypospray/autoinjector = "Anomalous Exposure Autoinjector"))),
		list("pathogen_identification", "Pathogen Identification", "Rapid identification and classification of Foundation pathogens.", TECH_CATEGORY_MEDICAL, 75, null, null, list("catalog" = list(/obj/item/reagent_containers/glass/bottle = "Diagnostic Reagent Sample"))),
		list("anomalous_surgery", "Anomalous Surgery", "Surgical techniques for anomalous conditions.", TECH_CATEGORY_MEDICAL, 200, list(list("anomalous_medicine")), null, list("catalog" = list(/obj/item/reagent_containers/glass/bottle/inaprovaline = "Surgical Stabilizer Solution"))),
		list("bsl3_protocols", "BSL-3 Containment Protocols", "High-containment laboratory procedures for dangerous pathogens.", TECH_CATEGORY_MEDICAL, 250, list(list("pathogen_identification")), null, list("catalog" = list(/obj/item/reagent_containers/spray/sterilizine = "BSL-3 Sterilant Spray"))),
		list("anomalous_virology", "Anomalous Virology", "Study of SCP-derived and reality-altering pathogens.", TECH_CATEGORY_MEDICAL, 250, list(list("pathogen_identification", "observational_basics")), null, list("catalog" = list(/obj/item/reagent_containers/pill/antitox = "Broad-Spectrum Antiviral"))),
		list("bsl4_containment", "BSL-4 Maximum Containment", "Full biocontainment with double-door decon and isolated HVAC.", TECH_CATEGORY_MEDICAL, 600, list(list("bsl3_protocols"), list("anomalous_virology")), null, list("catalog" = list(/obj/item/clothing/suit/bio_suit = "BSL-4 Biohazard Suit"))),
		list("amnestics_production", "Amnestics Production", "On-site amnestics manufacturing capability.", TECH_CATEGORY_MEDICAL, 500, list(list("anomalous_surgery", "cognitive_shielding")), null, list("catalog" = list(/obj/item/reagent_containers/pill/methylphenidate = "Class-A Amnestic Regimen"))),
		list("anomalous_cure_synthesis", "Anomalous Cure Synthesis", "Targeted countermeasure development for anomalous pathogens.", TECH_CATEGORY_MEDICAL, 600, list(list("anomalous_virology", "anomalous_surgery")), null, list("catalog" = list(/obj/item/reagent_containers/glass/bottle/antitoxin = "Anomalous Exposure Cure Batch"))),
		list("bioweapon_countermeasures", "Anomalous Bioweapon Countermeasures", "Large-scale countermeasures for weaponized anomalous pathogens.", TECH_CATEGORY_MEDICAL, 1500, list(list("bsl4_containment", "anomalous_cure_synthesis")), null, list("catalog" = list(/obj/item/storage/box/masks = "Early-Response Respirator Kit"))),
		list("insight_resurrection_pathology", "Resurrection Pathology", "The 'Cure' transforms tissue - and transformation can be interrupted.", TECH_CATEGORY_MEDICAL, 700, list(list("anomalous_virology")), TECH_TYPE_INSIGHT, list("catalog" = list(/obj/item/reagent_containers/glass/bottle/antitoxin = "049 Cure Antidote (Prototype)")), list("insight_trigger" = "resurrection_pathology", "insight_hint" = "Witness SCP-049's cure process run to completion on a body.")),
		list("xk_biodefense", "XK-Class Biodefense Protocol", "Ultimate biodefense against existential anomalous pathogen threats.", TECH_CATEGORY_MEDICAL, 5000, list(list("bioweapon_countermeasures", "apollyon_theory")), null, list("sanity" = 0.05, "catalog" = list(/obj/item/storage/box/autoinjectors = "XK-Class Exposure Response Kit"))),
		list("insight_939_vocal_cords", "939 Vocal Anatomy", "Learned vocalizations imply a structural basis for mimicry.", TECH_CATEGORY_MEDICAL, 400, list(list("pathogen_identification")), TECH_TYPE_INSIGHT, null, list("insight_trigger" = "n939_vocal_cords", "insight_hint" = "SCP-939 must learn three or more distinct voices.")),

		// ---------------- COGNITIVE ----------------
		list("cognitive_shielding", "Cognitive Hazard Shielding", "Basic memetic and cognitive hazard protection.", TECH_CATEGORY_COGNITIVE, 200, list(list("observational_basics")), null, list("sanity" = 0.10)),
		list("memetic_countermeasures", "Memetic Countermeasures", "Advanced counter-memetic equipment.", TECH_CATEGORY_COGNITIVE, 500, list(list("cognitive_shielding")), null, list("sanity" = 0.10)),
		list("telekill_alloy", "Telekill Alloy Research", "Psychic shielding alloy development.", TECH_CATEGORY_COGNITIVE, 1500, list(list("memetic_countermeasures")), null, list("sanity" = 0.05, "catalog" = list(/obj/item/stack/material/telekill/ten = "Telekill Alloy (10 sheets)"))),
		list("insight_cognitohazard_inoculation", "Cognitohazard Inoculation", "Survived full cognitohazard-induced insanity - immunity data recovered.", TECH_CATEGORY_COGNITIVE, 600, list(list("cognitive_shielding")), TECH_TYPE_INSIGHT, list("sanity" = 0.05), list("insight_trigger" = "cognitohazard_inoculation", "insight_hint" = "A staff member must reach full insanity and then recover.")),
		list("mnemonics_training", "Mnemonics Training", "Memory-anchoring techniques resist amnestic fog.", TECH_CATEGORY_COGNITIVE, 400, list(list("cognitive_shielding")), null, null),
		list("insight_013_neural_mapping", "013 Neural Mapping", "Repeated nebulizer use yields a neural pathway atlas.", TECH_CATEGORY_COGNITIVE, 500, list(list("mnemonics_training")), TECH_TYPE_INSIGHT, null, list("insight_trigger" = "o013_neural_mapping", "insight_hint" = "Use the Amnestic Nebulizer on three or more subjects.")),
		list("dream_analysis", "Dream Analysis", "Structured rest protocols in secure zones aid recovery.", TECH_CATEGORY_COGNITIVE, 900, list(list("cognitive_shielding")), null, list("sanity_recovery" = 0.25)),
		list("hume_profiling", "Hume Profiling", "Portable hume readings reveal psychological resilience.", TECH_CATEGORY_COGNITIVE, 1200, list(list("dream_analysis", "telekill_alloy")), null, list("trait_reveal" = 1)),
		list("anti_memetic_writing", "Anti-Memetic Notation", "Self-erasing records defeat self-erasing hazards.", TECH_CATEGORY_COGNITIVE, 2000, list(list("telekill_alloy", "memetic_countermeasures")), null, list("cognitohazard_resist" = 0.25)),
		list("noosphere_model", "Noosphere Model", "A unifying theory of the cognitive substrate.", TECH_CATEGORY_COGNITIVE, 3000, list(list("hume_profiling", "project_overwatch")), null, list("sanity" = 0.10, "insight_progress" = 0.25)),

		// ---------------- ENGINEERING ----------------
		list("containment_systems", "Containment Systems", "Instrumented containment hardware and monitoring.", TECH_CATEGORY_ENGINEERING, 150, null, null, list("catalog" = list(/obj/item/device/scp_containment_meter = "Containment Meter", /obj/item/scp_sample_kit = "SCP Specimen Collection Kit"))),
		list("fire_suppression_grid", "Fire Suppression Grid", "Automated heat-and-flame triggered sprinkler fixtures for high-risk zones.", TECH_CATEGORY_ENGINEERING, 350, list(list("containment_systems")), null, list("catalog" = list(/obj/machinery/fire_retardant_sprinkler = "Fire-Retardant Sprinkler (Flat-Pack)"))),
		list("insight_anomalous_materials", "Anomalous Materials", "Deconstructed anomaly derivatives hold structural secrets.", TECH_CATEGORY_ENGINEERING, 300, list(list("containment_systems")), TECH_TYPE_INSIGHT, list("deconstruction_bonus" = 0.5), list("insight_trigger" = "anomalous_materials", "insight_hint" = "Deconstruct an SCP-derived item at the research console.")),
		list("reality_anchor_theory", "Reality Anchor Theory", "Theoretical framework for reality stabilization.", TECH_CATEGORY_ENGINEERING, 1500, list(list("containment_systems")), null, list("sanity" = 0.10)),
		list("scranton_prototype", "Scranton Field Prototype", "Deployable reality anchors stabilize a whole zone.", TECH_CATEGORY_ENGINEERING, 3000, list(list("reality_anchor_theory", "noosphere_model")), null, list("floor" = 10, "catalog" = list(/obj/item/device/scp_scranton_anchor = "Scranton Reality Anchor"))),
		list("telekill_forging", "Telekill Forging", "Weaponized telekill alloy machining.", TECH_CATEGORY_ENGINEERING, 1800, list(list("telekill_alloy"), list("insight_anomalous_materials")), null, list("catalog" = list(/obj/item/device/scp_memetic_scrubber = "Telekill Stabilizer Array", /obj/item/clothing/head/helmet/telekill = "Telekill Helmet", /obj/item/clothing/suit/armor/vest/telekill = "Telekill Vest", /obj/structure/telekill_barrier = "Telekill Barrier", /obj/item/storage/box/telekill_kit = "Telekill Response Kit"))),
		list("insight_anomaly_residual_charge", "Anomaly Residual Charge", "Repeated scanner exposure builds a measurable charge profile.", TECH_CATEGORY_ENGINEERING, 250, list(list("containment_systems")), TECH_TYPE_INSIGHT, null, list("insight_trigger" = "anomaly_residual_charge", "insight_hint" = "Accumulate fifteen scanner observations on anomalies.")),
		list("fabrication_automation", "Fabrication Automation", "Automated research fabricator tooling.", TECH_CATEGORY_ENGINEERING, 1000, list(list("containment_systems")), null, list("fabrication_cost" = 0.5)),
		list("countermeasure_mass_production", "Countermeasure Mass Production", "Countermeasure fabrication costs are halved.", TECH_CATEGORY_ENGINEERING, 2200, list(list("fabrication_automation", "telekill_forging")), null, list("countermeasure_cost" = 0.5)),

		// ---------------- COUNTERMEASURES ----------------
		list("cm_113_insulated_gloves", "Countermeasure: Insulated Gloves", "Insulated containment gloves, keyed to SCP-113 protocols.", TECH_CATEGORY_CONTAINMENT, 100, list(list("containment_systems")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "113", "cm_tier" = 2)),
		list("cm_347_thermal_goggles", "Countermeasure: Thermal Goggles", "Thermal imaging goggles for SCP-347 tracking.", TECH_CATEGORY_CONTAINMENT, 100, list(list("containment_systems")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "347", "cm_tier" = 2)),
		list("thermal_optics_integration", "Thermal Optics Integration", "Thermal imaging optics feed anomaly signatures into containment scanners.", TECH_CATEGORY_CONTAINMENT, 100, list(list("containment_systems")), null, list("verify_speed" = 0.25)),
		list("cm_013_nebulizer", "Countermeasure: Amnestic Nebulizer", "Amnestic nebulizer restock, per SCP-013 protocols.", TECH_CATEGORY_MEDICAL, 150, list(list("anomalous_medicine")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "013", "cm_tier" = 2)),
		list("cm_049_filter_mask", "Countermeasure: Plague-Doctor Filter Mask", "Sealed full-face filter mask denying SCP-049 bare-skin contact.", TECH_CATEGORY_MEDICAL, 150, list(list("anomalous_medicine")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "049", "cm_tier" = 2)),
		list("cm_682_regen_inhibitor", "Countermeasure: Regeneration Inhibitor", "Pressurized cellular inhibitor that temporarily suppresses SCP-682 regeneration.", TECH_CATEGORY_MEDICAL, 300, list(list("trauma_mitigation")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "682", "cm_tier" = 3)),
		list("cm_513_dampener", "Countermeasure: Acoustic Dampener", "Telekill-lined earpieces against SCP-513's bell.", TECH_CATEGORY_COGNITIVE, 250, list(list("cognitive_shielding")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "513", "cm_tier" = 3)),
		list("cm_017_280_grenade", "Countermeasure: Photonic Grenade", "Photonic ordnance for shadow-type anomalies.", TECH_CATEGORY_CONTAINMENT, 250, list(list("keter_protocols")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "017", "cm_tier" = 3)),
		list("cm_012_895_151_scrubber", "Countermeasure: Memetic Scrubber", "Memetic scrubber restock for cognitohazard SCPs.", TECH_CATEGORY_COGNITIVE, 250, list(list("memetic_countermeasures")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "012", "cm_tier" = 3)),
		list("cm_066_stabilizer", "Countermeasure: Harmonic Stabilizer", "Harmonic stabilizer per SCP-066 protocols.", TECH_CATEGORY_MEDICAL, 250, list(list("anomalous_medicine")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "066", "cm_tier" = 3)),
		list("cm_939_mimic_scrambler", "Countermeasure: Mimic Scrambler", "Voice-scrambling collar defeats SCP-939 mimicry.", TECH_CATEGORY_COGNITIVE, 400, list(list("insight_939_vocal_cords")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "939", "cm_tier" = 4)),
		list("cm_106_corrosion_coating", "Countermeasure: Corrosion-Resistant Lining", "Chamber lining resistant to SCP-106's corrosion.", TECH_CATEGORY_ENGINEERING, 500, list(list("insight_breach_forensics")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "106", "cm_tier" = 4)),
		list("cm_096_scramble_goggles", "Countermeasure: SCRAMBLE Goggles", "Experimental SCRAMBLE optics prevent visual contact with SCP-096's face.", TECH_CATEGORY_COGNITIVE, 300, list(list("cognitive_shielding")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "096", "cm_tier" = 3)),
		list("cm_035_memetic_scrubber", "Countermeasure: Memetic Scrubber", "Memetic scrubber restock for SCP-035's psychological influence.", TECH_CATEGORY_COGNITIVE, 250, list(list("memetic_countermeasures")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "035", "cm_tier" = 3)),
		list("cm_966_thermal_optics", "Countermeasure: 966 Thermal Optics", "Thermal optics tuned to SCP-966's heat signature.", TECH_CATEGORY_CONTAINMENT, 100, list(list("containment_systems")), TECH_TYPE_COUNTERMEASURE, null, list("cm_scp" = "966", "cm_tier" = 2)),

		// ---------------- ADDITIONAL CAPABILITY NODES ----------------
		list("peer_review_boards", "Peer Review Boards", "Structured cross-checking of procedures improves data quality.", TECH_CATEGORY_ANALYTICAL, 300, list(list("field_methodology")), null, list("research" = 0.05)),
		list("trauma_mitigation", "Trauma Mitigation Protocols", "Field stabilization routines reduce anomalous exposure shock.", TECH_CATEGORY_MEDICAL, 300, list(list("anomalous_medicine")), null, list("sanity" = 0.05)),
		list("signal_analysis", "Signal Analysis Suite", "Decoding anomalous transmissions reveals usable patterns.", TECH_CATEGORY_COGNITIVE, 350, list(list("cognitive_shielding")), null, list("research" = 0.05)),
		list("prototype_machining", "Prototype Machining", "Rapid fabrication of experimental containment prototypes.", TECH_CATEGORY_ENGINEERING, 450, list(list("containment_systems")), null, list("research" = 0.05, "catalog" = list(/obj/item/device/scp_anomaly_scanner/advanced = "Advanced Anomalous Object Scanner"))),
	)

	for(var/list/def in tech_defs)
		var/node_type = (length(def) > 6 && def[7]) ? def[7] : TECH_TYPE_CAPABILITY
		var/datum/scp_tech_node/node = new(def[1], def[2], def[3], def[4], def[5], (length(def) > 5 ? def[6] : null), node_type)
		if(length(def) > 7 && def[8])
			var/list/bonus = def[8]
			for(var/bonus_key in bonus)
				switch(bonus_key)
					if("research")
						node.bonus_research_multiplier = bonus[bonus_key]
					if("sanity")
						node.bonus_sanity_resist = bonus[bonus_key]
					if("floor")
						node.bonus_containment_floor = bonus[bonus_key]
					if("catalog")
						node.unlock_catalog = bonus[bonus_key]
					else
						node.effects[bonus_key] = bonus[bonus_key]
		if(length(def) > 8 && def[9])
			var/list/extra = def[9]
			node.cm_scp_designation = extra["cm_scp"]
			node.cm_tier = extra["cm_tier"] || 0
			node.insight_hint = extra["insight_hint"]
			node.insight_trigger = extra["insight_trigger"]
		nodes[node.node_id] = node

// Layout: depth-first column assignment. A node's column = 1 + max column
// of all its prerequisite nodes (0 for roots). Rows are assigned within a
// column grouped by category so colors cluster.
/datum/scp_tech_tree/proc/compute_layout()
	layout_cache = list()
	// 1. depth
	var/depths = list()
	var/changed = TRUE
	var/guard = 0
	while(changed && guard++ < 20)
		changed = FALSE
		for(var/node_id in nodes)
			var/datum/scp_tech_node/node = nodes[node_id]
			var/depth = 1
			for(var/list/branch in node.prerequisite_branches)
				for(var/prereq_id in branch)
					var/d = depths[prereq_id]
					if(d && d + 1 > depth)
						depth = d + 1
					else if(!d)
						depth = max(depth, 2)
			if(depths[node_id] != depth)
				depths[node_id] = depth
				changed = TRUE
	// 2. per-column stacking
	var/list/col_counts = list()
	for(var/node_id in nodes)
		var/datum/scp_tech_node/node = nodes[node_id]
		var/depth = depths[node_id] || 1
		node.layout_x = TECH_COL_SPACING * (depth - 1) + 10
		col_counts["[depth]"] = (col_counts["[depth]"] || 0) + 1
		node.layout_y = TECH_ROW_SPACING * (col_counts["[depth]"] - 1) + 10

/datum/scp_tech_tree/proc/get_node(node_id)
	return nodes[node_id]

/datum/scp_tech_tree/proc/can_unlock(node_id, available_points)
	var/datum/scp_tech_node/node = nodes[node_id]
	if(!node || node.unlocked)
		return FALSE
	return node.is_unlockable(src, available_points)

/datum/scp_tech_tree/proc/unlock_node(node_id, researcher_ckey)
	var/datum/scp_tech_node/node = nodes[node_id]
	if(!node || node.unlocked)
		return FALSE
	var/paid_cost = node.research_cost
	node.unlocked = TRUE
	node.unlocked_by = researcher_ckey
	node.unlock_time = world.time
	node.decayed = FALSE
	node.research_cost = node.base_research_cost
	unlocked_nodes[node_id] = node
	total_spent += paid_cost
	return TRUE

/datum/scp_tech_tree/proc/insight_default_target(trigger_id)
	var/static/list/default_targets = list(
		"anomaly_residual_charge" = 15,
		"o013_neural_mapping" = 3,
		"n939_vocal_cords" = 3,
		"failure_analysis" = 3,
	)
	return default_targets[trigger_id] || 1

/datum/scp_tech_tree/proc/record_insight_progress(trigger_id, current, target)
	if(!trigger_id || !target || target <= 0)
		return FALSE
	if(current < 0)
		current = 0
	var/list/entry = insight_progress[trigger_id]
	if(!entry)
		entry = list("current" = 0, "target" = target)
		insight_progress[trigger_id] = entry
	entry["target"] = target
	if(current > entry["current"])
		entry["current"] = current
	if(entry["current"] >= target)
		entry["current"] = target
		return TRUE
	return FALSE

/// Insight discovery: marks the trigger as fired. The insight NODE still
/// costs points - discovery only makes it purchasable. Persisted forever.
/datum/scp_tech_tree/proc/mark_insight_discovered(trigger_id, discoverer_ckey)
	discovered_insights[trigger_id] = discoverer_ckey
	var/list/entry = insight_progress[trigger_id]
	if(!entry)
		entry = list("current" = 1, "target" = 1)
		insight_progress[trigger_id] = entry
	else
		if(!entry["target"])
			entry["target"] = 1
		entry["current"] = max(entry["current"], entry["target"])
	var/target_node_id = insight_trigger_to_node(trigger_id)
	if(!target_node_id)
		return FALSE
	var/datum/scp_tech_node/node = nodes[target_node_id]
	if(!node || node.node_type != TECH_TYPE_INSIGHT || node.insight_discovered)
		return FALSE
	node.insight_discovered = TRUE
	node.insight_discovered_by = discoverer_ckey
	return TRUE

/// Maps insight trigger ids to their node ids (kept adjacent to the defs).
/datum/scp_tech_tree/proc/insight_trigger_to_node(trigger_id)
	var/static/list/trigger_to_node = list(
		"breach_forensics" = "insight_breach_forensics",
		"breach_psychology" = "insight_breach_psychology",
		"failure_analysis" = "insight_failure_analysis",
		"temporal_anomaly" = "insight_temporal_anomaly",
		"resurrection_pathology" = "insight_resurrection_pathology",
		"n939_vocal_cords" = "insight_939_vocal_cords",
		"cognitohazard_inoculation" = "insight_cognitohazard_inoculation",
		"o013_neural_mapping" = "insight_013_neural_mapping",
		"anomalous_materials" = "insight_anomalous_materials",
		"anomaly_residual_charge" = "insight_anomaly_residual_charge",
	)
	return trigger_to_node[trigger_id]

/datum/scp_tech_tree/proc/has_insight_discovery(trigger_id)
	return !isnull(discovered_insights[trigger_id])

// Aggregated site bonuses.
/datum/scp_tech_tree/proc/get_effect_total(effect_key)
	if(!effect_key)
		return 0
	var/total = 0
	for(var/node_id in unlocked_nodes)
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		if(node && node.effects && node.effects[effect_key])
			total += node.effects[effect_key]
	return total

/datum/scp_tech_tree/proc/get_research_multiplier()
	. = 1.0
	for(var/node_id in unlocked_nodes)
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		. += node.bonus_research_multiplier
	return min(., 1.7)

/datum/scp_tech_tree/proc/get_sanity_resist()
	. = 0
	for(var/node_id in unlocked_nodes)
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		. += node.bonus_sanity_resist
	return min(., 0.45)

/datum/scp_tech_tree/proc/get_containment_floor()
	. = 0
	for(var/node_id in unlocked_nodes)
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		. += node.bonus_containment_floor
	return min(., 60)

/datum/scp_tech_tree/proc/get_catalog_items()
	. = list()
	for(var/node_id in unlocked_nodes)
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		for(var/typepath in node.unlock_catalog)
			if(!(typepath in .))
				.[typepath] = node.unlock_catalog[typepath]
	return .

/// Round-end decay: a round ending with an unrecontained Keter breach
/// degrades one random unlocked capability node in a breached SCP's
/// category (goes back to locked, half cost on re-purchase). Insights
/// and countermeasure nodes never decay.
/datum/scp_tech_tree/proc/apply_round_decay(designation)
	var/datum/scp_research/research = GLOB.scp_research_tracker ? GLOB.scp_research_tracker.get_research(designation) : null
	if(!research)
		return null
	var/datum/scp/parent = research.parent
	if(!parent || parent.classification != "Keter")
		return null
	var/list/candidates = list()
	var/list/fallback = list()
	var/target_category = node_category_for_designation(designation)
	for(var/node_id in unlocked_nodes.Copy())
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		if(!node || !node.unlocked || node.node_type != TECH_TYPE_CAPABILITY)
			continue
		fallback += node
		if(node.category == target_category)
			candidates += node
	if(!length(candidates))
		candidates = fallback
	if(!length(candidates))
		return null
	var/datum/scp_tech_node/victim = pick(candidates)
	var/refund = victim.research_cost
	victim.unlocked = FALSE
	victim.unlocked_by = null
	victim.unlock_time = 0
	victim.decayed = TRUE
	victim.research_cost = round(victim.base_research_cost / 2)
	unlocked_nodes.Remove(victim.node_id)
	total_spent = max(0, total_spent - refund)
	return victim

/datum/scp_tech_tree/proc/node_category_for_designation(designation)
	var/static/list/designation_categories = list(
		"008" = TECH_CATEGORY_MEDICAL,
		"013" = TECH_CATEGORY_COGNITIVE,
		"012" = TECH_CATEGORY_COGNITIVE,
		"035" = TECH_CATEGORY_COGNITIVE,
		"049" = TECH_CATEGORY_MEDICAL,
		"066" = TECH_CATEGORY_COGNITIVE,
		"079" = TECH_CATEGORY_ENGINEERING,
		"096" = TECH_CATEGORY_COGNITIVE,
		"106" = TECH_CATEGORY_CONTAINMENT,
		"113" = TECH_CATEGORY_MEDICAL,
		"151" = TECH_CATEGORY_COGNITIVE,
		"173" = TECH_CATEGORY_CONTAINMENT,
		"216" = TECH_CATEGORY_ENGINEERING,
		"247" = TECH_CATEGORY_COGNITIVE,
		"294" = TECH_CATEGORY_ENGINEERING,
		"427" = TECH_CATEGORY_MEDICAL,
		"457" = TECH_CATEGORY_ENGINEERING,
		"500" = TECH_CATEGORY_MEDICAL,
		"513" = TECH_CATEGORY_COGNITIVE,
		"610" = TECH_CATEGORY_MEDICAL,
		"682" = TECH_CATEGORY_CONTAINMENT,
		"895" = TECH_CATEGORY_COGNITIVE,
		"914" = TECH_CATEGORY_ENGINEERING,
		"939" = TECH_CATEGORY_COGNITIVE,
		"966" = TECH_CATEGORY_COGNITIVE,
		"999" = TECH_CATEGORY_MEDICAL,
		"1048" = TECH_CATEGORY_MEDICAL,
		"1507" = TECH_CATEGORY_COGNITIVE,
		"2427-3" = TECH_CATEGORY_ENGINEERING,
		"3199" = TECH_CATEGORY_MEDICAL,
	)
	return designation_categories[designation] || TECH_CATEGORY_CONTAINMENT

/datum/scp_tech_tree/proc/get_all_nodes_data()
	var/list/result = list()
	for(var/node_id in nodes)
		var/datum/scp_tech_node/node = nodes[node_id]
		var/list/progress = node.insight_trigger ? insight_progress[node.insight_trigger] : null
		var/progress_current = progress ? (progress["current"] || 0) : 0
		var/progress_target = progress ? (progress["target"] || 0) : (node.insight_trigger ? insight_default_target(node.insight_trigger) : 0)
		result += list(list(
			"id" = node.node_id,
			"name" = (node.node_type == TECH_TYPE_INSIGHT && !node.insight_discovered) ? "UNRESEARCHED PHENOMENON" : node.name,
			"description" = (node.node_type == TECH_TYPE_INSIGHT && !node.insight_discovered) ? node.insight_hint : node.description,
			"node_type" = node.node_type,
			"category" = node.category,
			"cost" = node.research_cost,
			"prerequisite_branches" = node.prerequisite_branches,
			"unlocked" = node.unlocked,
			"unlocked_by" = node.unlocked_by,
			"decayed" = node.decayed,
			"insight_discovered" = node.insight_discovered,
			"insight_hint" = node.insight_hint,
			"insight_trigger" = node.insight_trigger,
			"progress_current" = progress_current,
			"progress_target" = progress_target,
			"cm_scp" = node.cm_scp_designation,
			"cm_tier" = node.cm_tier,
			"effects" = node.get_effect_lines(),
			"x" = node.layout_x,
			"y" = node.layout_y,
		))
	return result

/datum/scp_tech_tree/proc/serialize()
	var/list/unlocked = list()
	for(var/node_id in unlocked_nodes)
		var/datum/scp_tech_node/node = unlocked_nodes[node_id]
		if(!node || !node.unlocked)
			continue
		unlocked += list(list("id" = node_id, "by" = node.unlocked_by, "time" = node.unlock_time))
	var/list/decayed = list()
	for(var/node_id in nodes)
		var/datum/scp_tech_node/node = nodes[node_id]
		if(!node || node.unlocked || !node.decayed)
			continue
		decayed += list(list("id" = node_id, "cost" = node.research_cost))
	return list(
		"unlocked" = unlocked,
		"total_spent" = total_spent,
		"insights" = discovered_insights.Copy(),
		"insight_progress" = insight_progress.Copy(),
		"decayed" = decayed,
	)

/datum/scp_tech_tree/proc/deserialize(list/data)
	if(!data)
		return
	for(var/entry in (data["unlocked"] || list()))
		var/node_id = entry["id"]
		var/datum/scp_tech_node/node = nodes[node_id]
		if(node && !node.unlocked)
			node.unlocked = TRUE
			node.unlocked_by = entry["by"]
			node.unlock_time = entry["time"]
			node.decayed = FALSE
			node.research_cost = node.base_research_cost
			unlocked_nodes[node_id] = node
	for(var/entry in (data["decayed"] || list()))
		var/node_id = entry["id"]
		var/datum/scp_tech_node/node = nodes[node_id]
		if(node && !node.unlocked)
			node.decayed = TRUE
			node.research_cost = entry["cost"] || round(node.base_research_cost / 2)
	for(var/trigger_id in (data["insights"] || list()))
		discovered_insights[trigger_id] = data["insights"][trigger_id]
		var/target_node_id = insight_trigger_to_node(trigger_id)
		if(target_node_id)
			var/datum/scp_tech_node/node = nodes[target_node_id]
			if(node && node.node_type == TECH_TYPE_INSIGHT)
				node.insight_discovered = TRUE
	for(var/trigger_id in (data["insight_progress"] || list()))
		var/list/entry = data["insight_progress"][trigger_id]
		if(islist(entry))
			insight_progress[trigger_id] = list("current" = entry["current"] || 0, "target" = entry["target"] || 0)
	total_spent = data["total_spent"] || 0
