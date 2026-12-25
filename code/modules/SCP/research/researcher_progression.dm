GLOBAL_LIST_INIT(researcher_xp_thresholds, list(0, 300, 800, 1500, 2500, 4000, 6000))

/datum/researcher_specialization
	var/id
	var/name = "Unspecialized"
	var/description = "No specialization chosen."
	var/list/test_bonus = list()
	var/test_xp_mult = 1
	var/discovery_xp_mult = 1
	var/fabrication_cost_mult = 0
	var/project_credit_mult = 0
	var/project_xp_mult = 0
	var/insight_progress_bonus = 0
	var/safety_recovery_mult = 0
	var/dclass_duration_mult = 0

/datum/researcher_specialization/proc/get_test_multiplier(test_type)
	if(!test_type)
		return 1
	return 1 + (test_bonus[test_type] || 0)

/datum/researcher_specialization/proc/get_bonus_text()
	var/list/labels = list(
		"observation" = "Observation",
		"passive" = "Passive",
		"interaction" = "Interaction",
		"dclass" = "Class-D",
		"crosstest" = "Cross-Test",
	)
	var/list/parts = list()
	for(var/test_type in test_bonus)
		parts += "[labels[test_type] || test_type] tests +[round(test_bonus[test_type] * 100)]%"
	if(test_xp_mult != 1)
		parts += "All test XP +[round((test_xp_mult - 1) * 100)]%"
	if(discovery_xp_mult != 1)
		parts += "Discovery XP +[round((discovery_xp_mult - 1) * 100)]%"
	if(fabrication_cost_mult > 0)
		parts += "Fabrication cost -[round(fabrication_cost_mult * 100)]%"
	if(project_credit_mult > 0)
		parts += "Project contribution +[round(project_credit_mult * 100)]%"
	if(project_xp_mult > 0)
		parts += "Project XP +[round(project_xp_mult * 100)]%"
	if(insight_progress_bonus > 0)
		parts += "Insight progress +[round(insight_progress_bonus * 100)]%"
	if(safety_recovery_mult > 0)
		parts += "Safety recovery +[round(safety_recovery_mult * 100)]%"
	if(dclass_duration_mult > 0)
		parts += "D-Class request window +[round(dclass_duration_mult * 100)]%"
	if(!parts.len)
		parts += "No direct bonus"
	return jointext(parts, ", ")

/datum/researcher_specialization/proc/get_data()
	return list(
		"id" = id,
		"name" = name,
		"description" = description,
		"bonus_text" = get_bonus_text(),
	)

/datum/researcher_specialization/anomalous_biology
	id = "anomalous_biology"
	name = "Anomalous Biology"
	description = "Hands-on xenobiology and live-subject work. Class-D exposures and direct interaction yield more research data."
	test_bonus = list("dclass" = 0.3, "interaction" = 0.15)

/datum/researcher_specialization/memetic_science
	id = "memetic_science"
	name = "Memetic Science"
	description = "Cognitohazard discipline and observation. Remote observation and passive study yield more data, and discoveries are especially valuable."
	test_bonus = list("observation" = 0.3, "passive" = 0.15)
	discovery_xp_mult = 1.2

/datum/researcher_specialization/containment_engineering
	id = "containment_engineering"
	name = "Containment Engineering"
	description = "Field containment and applied countermeasures. Interaction and cross-anomaly tests yield more data."
	test_bonus = list("interaction" = 0.25, "crosstest" = 0.2)

/datum/researcher_specialization/theoretical_analysis
	id = "theoretical_analysis"
	name = "Theoretical Analysis"
	description = "Pure theory and cross-anomaly study. All fieldwork grants more XP, and documented discoveries are worth substantially more."
	test_xp_mult = 1.2
	discovery_xp_mult = 1.5

/datum/researcher_specialization/field_research
	id = "field_research"
	name = "Field Research"
	description = "Aggressive cross-testing across anomalies. Cross-tests are your specialty and earn the largest data yield."
	test_bonus = list("crosstest" = 0.3, "dclass" = 0.1)
	discovery_xp_mult = 1.1

/datum/researcher_specialization/countermeasure_engineering
	id = "countermeasure_engineering"
	name = "Countermeasure Engineering"
	description = "Applied countermeasure development. Fabricated containment equipment costs less site research to produce."
	fabrication_cost_mult = 0.25
	test_bonus = list("passive" = 0.1)

/datum/researcher_specialization/project_administration
	id = "project_administration"
	name = "Project Administration"
	description = "Large-scale research coordination. Contributions to site projects count for more and project completion awards extra XP."
	project_credit_mult = 0.15
	project_xp_mult = 0.1

/datum/researcher_specialization/insight_analysis
	id = "insight_analysis"
	name = "Insight Analysis"
	description = "Pattern synthesis across anomalous phenomena. Field discoveries and insight research progress faster."
	insight_progress_bonus = 0.25
	discovery_xp_mult = 1.25

/datum/researcher_specialization/ethics_officer
	id = "ethics_officer"
	name = "Ethics Officer"
	description = "Research ethics and subject welfare. Safe procedures restore more site safety, and D-Class requests remain open longer."
	safety_recovery_mult = 0.5
	dclass_duration_mult = 0.25
	test_bonus = list("observation" = 0.15)

/datum/researcher_profile
	var/ckey
	var/specialization_id
	var/xp = 0
	var/tests_completed = 0
	var/points_contributed = 0
	var/round_active = FALSE
	var/list/first_contacts = list()
	var/list/credited_discoveries = list()
	var/list/xp_log = list()

/datum/researcher_profile/New(profile_ckey)
	ckey = profile_ckey

/datum/researcher_profile/proc/get_level()
	var/list/thresholds = GLOB.researcher_xp_thresholds
	var/level = 1
	for(var/i in 1 to thresholds.len)
		if(xp >= thresholds[i])
			level = i
	return level

/datum/researcher_profile/proc/get_next_level_xp()
	var/list/thresholds = GLOB.researcher_xp_thresholds
	var/level = get_level()
	if(level >= thresholds.len)
		return xp
	return thresholds[level + 1]

/datum/researcher_profile/proc/is_max_level()
	return get_level() >= GLOB.researcher_xp_thresholds.len

/datum/researcher_profile/proc/get_rank_name()
	var/list/names = list("Research Assistant", "Associate Researcher", "Researcher", "Senior Researcher", "Principal Researcher", "Lead Researcher", "Director of Research")
	return names[clamp(get_level(), 1, names.len)]

/datum/researcher_profile/proc/serialize()
	return list(
		"specialization_id" = specialization_id,
		"xp" = xp,
		"tests_completed" = tests_completed,
		"points_contributed" = points_contributed,
		"first_contacts" = first_contacts,
		"credited_discoveries" = credited_discoveries,
	)

/datum/researcher_profile/proc/deserialize(list/data)
	if(!data)
		return
	specialization_id = data["specialization_id"]
	xp = data["xp"] || 0
	tests_completed = data["tests_completed"] || 0
	points_contributed = data["points_contributed"] || 0
	if(islist(data["first_contacts"]))
		first_contacts = data["first_contacts"]
	if(islist(data["credited_discoveries"]))
		credited_discoveries = data["credited_discoveries"]

SUBSYSTEM_DEF(researcher_progression)
	name = "Researcher Progression"
	flags = SS_NO_FIRE
	var/list/datum/researcher_profile/profiles = list()
	var/list/datum/researcher_specialization/specializations = list()

/datum/controller/subsystem/researcher_progression/Initialize()
	initialize_specializations()
	load_profiles()
	return ..()

/datum/controller/subsystem/researcher_progression/proc/initialize_specializations()
	specializations = list()
	for(var/spec_type in typesof(/datum/researcher_specialization))
		if(spec_type == /datum/researcher_specialization)
			continue
		var/datum/researcher_specialization/spec = new spec_type
		if(!spec.id)
			continue
		specializations[spec.id] = spec

/datum/controller/subsystem/researcher_progression/proc/get_profile(the_ckey)
	if(!the_ckey)
		return null
	if(!profiles[the_ckey])
		profiles[the_ckey] = new /datum/researcher_profile(the_ckey)
	return profiles[the_ckey]

/datum/controller/subsystem/researcher_progression/proc/get_specialization(spec_id)
	if(!spec_id)
		return null
	return specializations[spec_id]

/datum/controller/subsystem/researcher_progression/proc/can_change_specialization(the_ckey, spec_id)
	if(!specializations[spec_id])
		return "That specialization is unavailable."
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return "No researcher profile found."
	if(profile.specialization_id == spec_id)
		return null
	if(profile.specialization_id && profile.round_active)
		return "Specializations are locked for the rest of this round once research begins."
	return null

/datum/controller/subsystem/researcher_progression/proc/set_specialization(the_ckey, spec_id)
	if(!specializations[spec_id])
		return FALSE
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return FALSE
	if(profile.specialization_id == spec_id)
		return TRUE
	if(profile.specialization_id && profile.round_active)
		return FALSE
	profile.specialization_id = spec_id
	var/datum/researcher_specialization/spec = specializations[spec_id]
	log_game("Researcher Progression: [the_ckey] adopted specialization [spec.name].")
	return TRUE

/datum/controller/subsystem/researcher_progression/proc/reset_round_state()
	for(var/profile_ckey in profiles)
		var/datum/researcher_profile/profile = profiles[profile_ckey]
		if(profile)
			profile.round_active = FALSE

/datum/controller/subsystem/researcher_progression/proc/get_test_multiplier(the_ckey, test_type)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 1
	var/mult = 1
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	if(spec)
		mult *= spec.get_test_multiplier(test_type)
	mult *= 1 + (profile.get_level() - 1) * 0.02
	return min(mult, 2)

/datum/controller/subsystem/researcher_progression/proc/get_rank_perks_data(the_ckey)
	var/datum/researcher_profile/profile = the_ckey ? get_profile(the_ckey) : null
	var/level = profile ? profile.get_level() : 0
	var/list/perks = list(
		list("level" = 2, "name" = "Associate Researcher", "perk" = "Procedure duration -10%"),
		list("level" = 3, "name" = "Researcher", "perk" = "First-contact XP +25%"),
		list("level" = 4, "name" = "Senior Researcher", "perk" = "D-Class request window +25%"),
		list("level" = 5, "name" = "Principal Researcher", "perk" = "Project contribution +5%"),
		list("level" = 6, "name" = "Lead Researcher", "perk" = "Project contributor XP +10%"),
		list("level" = 7, "name" = "Director of Research", "perk" = "Discovery XP +25%"),
	)
	for(var/list/perk in perks)
		perk["active"] = level >= perk["level"] ? TRUE : FALSE
	return perks

/datum/controller/subsystem/researcher_progression/proc/get_procedure_duration_mult(the_ckey)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(profile && profile.get_level() >= 2)
		return 0.9
	return 1

/datum/controller/subsystem/researcher_progression/proc/get_project_credit_mult(the_ckey)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 1
	var/mult = 1
	if(profile.get_level() >= 5)
		mult += 0.05
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	if(spec)
		mult += spec.project_credit_mult
	return mult

/datum/controller/subsystem/researcher_progression/proc/get_project_xp_mult(the_ckey)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 1
	var/mult = 1
	if(profile.get_level() >= 6)
		mult += 0.10
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	if(spec)
		mult += spec.project_xp_mult
	return mult

/datum/controller/subsystem/researcher_progression/proc/get_fabrication_discount_bonus(the_ckey)
	if(!the_ckey)
		return 0
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 0
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	return spec ? spec.fabrication_cost_mult : 0

/datum/controller/subsystem/researcher_progression/proc/get_insight_progress_bonus(the_ckey)
	if(!the_ckey)
		return 0
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 0
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	return spec ? spec.insight_progress_bonus : 0

/datum/controller/subsystem/researcher_progression/proc/get_safety_recovery_mult(the_ckey)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 1
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	return 1 + (spec ? spec.safety_recovery_mult : 0)

/datum/controller/subsystem/researcher_progression/proc/get_dclass_duration_mult(the_ckey)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 1
	var/mult = 1
	if(profile.get_level() >= 4)
		mult += 0.25
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	if(spec)
		mult += spec.dclass_duration_mult
	return mult

/datum/controller/subsystem/researcher_progression/proc/get_discovery_xp_mult(the_ckey)
	if(!the_ckey)
		return 1
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 1
	var/mult = 1
	if(profile.get_level() >= 7)
		mult += 0.25
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	if(spec)
		mult *= spec.discovery_xp_mult
	return mult

/datum/controller/subsystem/researcher_progression/proc/award_xp(datum/researcher_profile/profile, amount, source)
	if(!profile || amount <= 0)
		return
	profile.round_active = TRUE
	var/old_level = profile.get_level()
	profile.xp += amount
	profile.xp_log += list(list("source" = source, "amount" = amount, "time" = station_time_timestamp()))
	if(profile.xp_log.len > 50)
		profile.xp_log.Cut(1, 2)
	var/new_level = profile.get_level()
	if(new_level > old_level)
		var/client/C = GLOB.ckey_directory[profile.ckey]
		if(C?.mob)
			to_chat(C.mob, SPAN_NOTICE("<b>Research Rank Up:</b> You are now [profile.get_rank_name()] (Level [new_level])."))
		log_game("Researcher Progression: [profile.ckey] advanced to level [new_level] ([profile.get_rank_name()]).")

/datum/controller/subsystem/researcher_progression/proc/register_test(mob/tester, designation, test_type, points)
	if(!tester?.ckey)
		return 0
	var/datum/researcher_profile/profile = get_profile(tester.ckey)
	profile.tests_completed++
	profile.points_contributed += (points || 0)
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	var/xp_gain = round(20 * (spec ? spec.test_xp_mult : 1))
	if(designation && !(designation in profile.first_contacts))
		profile.first_contacts += designation
		var/first_contact_xp = 50
		if(profile.get_level() >= 3)
			first_contact_xp = round(first_contact_xp * 1.25)
		xp_gain += first_contact_xp
		to_chat(tester, SPAN_NOTICE("<b>First Contact:</b> SCP-[designation] logged to your research record. +[first_contact_xp] XP."))
	award_xp(profile, xp_gain, "test:[test_type]")
	return xp_gain

/datum/controller/subsystem/researcher_progression/proc/credit_insight_discovery(the_ckey, trigger_id)
	if(!the_ckey || !trigger_id)
		return 0
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!profile)
		return 0
	var/discovery_id = "insight:[trigger_id]"
	if(discovery_id in profile.credited_discoveries)
		return 0
	profile.credited_discoveries += discovery_id
	var/xp_gain = round(100 * get_discovery_xp_mult(the_ckey))
	award_xp(profile, xp_gain, "discovery:[trigger_id]")
	return xp_gain

/datum/controller/subsystem/researcher_progression/proc/credit_discovery(the_ckey, interaction_id, interaction_name, scp1, scp2)
	if(!the_ckey || !interaction_id)
		return
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	if(!(interaction_id in profile.credited_discoveries))
		profile.credited_discoveries += interaction_id
	var/xp_gain = round(100 * get_discovery_xp_mult(the_ckey))
	award_xp(profile, xp_gain, "discovery:[interaction_id]")

/datum/controller/subsystem/researcher_progression/proc/get_ui_data(the_ckey)
	var/datum/researcher_profile/profile = get_profile(the_ckey)
	var/datum/researcher_specialization/spec = get_specialization(profile.specialization_id)
	var/list/options = list()
	for(var/spec_id in specializations)
		var/datum/researcher_specialization/S = specializations[spec_id]
		options += list(S.get_data())
	return list(
		"specialization" = profile.specialization_id,
		"specialization_name" = spec ? spec.name : "Unassigned",
		"xp" = profile.xp,
		"level" = profile.get_level(),
		"rank" = profile.get_rank_name(),
		"next_level_xp" = profile.get_next_level_xp(),
		"max_level" = profile.is_max_level(),
		"tests_completed" = profile.tests_completed,
		"points_contributed" = profile.points_contributed,
		"round_active" = profile.round_active,
		"first_contacts" = profile.first_contacts.len,
		"discoveries" = profile.credited_discoveries.len,
		"spec_options" = options,
		"rank_perks" = get_rank_perks_data(the_ckey),
	)

/datum/controller/subsystem/researcher_progression/proc/save_profiles()
	var/list/out = list()
	for(var/profile_ckey in profiles)
		var/datum/researcher_profile/profile = profiles[profile_ckey]
		out[profile_ckey] = profile.serialize()
	var/list/data = list("profiles" = out)
	var/result = rustg_file_write(json_encode(data), "data/researcher_progression.json")
	if(result && result != "ok" && result != "true")
		log_game("Researcher Progression: save error [result]")

/datum/controller/subsystem/researcher_progression/proc/load_profiles()
	var/filename = "data/researcher_progression.json"
	if(!fexists(filename))
		return
	var/raw = file2text(filename)
	if(!raw || !rustg_json_is_valid(raw))
		return
	var/list/data = json_decode(raw)
	if(!data)
		return
	var/list/raw_profiles = data["profiles"] || list()
	for(var/profile_ckey in raw_profiles)
		var/datum/researcher_profile/profile = get_profile(profile_ckey)
		profile.deserialize(raw_profiles[profile_ckey])
	log_game("Researcher Progression: loaded [raw_profiles.len] player records")

/datum/controller/subsystem/researcher_progression/Shutdown()
	save_profiles()
	return ..()
