#define CELL_TIER_BASIC 1
#define CELL_TIER_REINFORCED 2
#define CELL_TIER_ADVANCED 3
#define CELL_TIER_EXPERIMENTAL 4

SUBSYSTEM_DEF(containment_upgrades)
	name = "Containment Upgrades"
	flags = SS_NO_FIRE

	var/list/cell_upgrades = list()
	var/list/upgrade_log = list()
	var/total_upgrades_installed = 0

/datum/controller/subsystem/containment_upgrades/proc/get_cell_tier(scp_id)
	if(!cell_upgrades[scp_id])
		return CELL_TIER_BASIC
	return cell_upgrades[scp_id]["tier"] || CELL_TIER_BASIC

/datum/controller/subsystem/containment_upgrades/proc/install_upgrade(scp_id, upgrade_type, mob/living/carbon/human/installer)
	if(!scp_id || !upgrade_type || !ishuman(installer))
		return FALSE
	if(!cell_upgrades[scp_id])
		cell_upgrades[scp_id] = list("tier" = CELL_TIER_BASIC, "upgrades" = list(), "breach_reduction" = 0, "integrity_bonus" = 0)
	var/list/cell = cell_upgrades[scp_id]
	if(upgrade_type in cell["upgrades"])
		to_chat(installer, SPAN_WARNING("This cell already has [upgrade_type] installed."))
		return FALSE
	var/tier = get_upgrade_tier(upgrade_type)
	if(tier > CELL_TIER_BASIC && tier <= cell["tier"])
		to_chat(installer, SPAN_WARNING("This cell already has upgrades at or above this tier."))
		return FALSE
	var/cost = get_upgrade_cost(upgrade_type)
	if(!GLOB.scp_research_director || !GLOB.scp_research_director.spend_points(cost))
		to_chat(installer, SPAN_WARNING("Not enough site research points to install [upgrade_type] ([cost] required, [GLOB.scp_research_director ? GLOB.scp_research_director.get_pool() : 0] available)."))
		return FALSE
	cell["upgrades"] += list(upgrade_type)
	switch(upgrade_type)
		if("reinforced_walls")
			cell["tier"] = max(cell["tier"], CELL_TIER_REINFORCED)
			cell["breach_reduction"] += 15
			cell["integrity_bonus"] += 10
		if("scranton_lining")
			cell["tier"] = max(cell["tier"], CELL_TIER_ADVANCED)
			cell["breach_reduction"] += 25
			cell["integrity_bonus"] += 20
		if("reality_anchor")
			cell["tier"] = max(cell["tier"], CELL_TIER_EXPERIMENTAL)
			cell["breach_reduction"] += 40
			cell["integrity_bonus"] += 30
		if("signal_jammer")
			cell["breach_reduction"] += 10
		if("emp_hardening")
			cell["breach_reduction"] += 10
			cell["integrity_bonus"] += 5
		if("cognitohazard_filter")
			cell["breach_reduction"] += 5
		if("bio_containment_seal")
			cell["breach_reduction"] += 10
		if("thermal_regulator")
			cell["integrity_bonus"] += 10
	cell["breach_reduction"] = min(cell["breach_reduction"], 80)
	cell["integrity_bonus"] = min(cell["integrity_bonus"], 50)
	total_upgrades_installed++
	upgrade_log += list(list(
		"scp_id" = scp_id,
		"upgrade" = upgrade_type,
		"installer" = installer.real_name,
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	if(length(upgrade_log) > 200)
		upgrade_log.Cut(1, 50)
	to_chat(installer, SPAN_NOTICE("[upgrade_type] installed for SCP-[scp_id] (-[cost] research points). Breach reduction: [cell["breach_reduction"]]%. Integrity bonus: [cell["integrity_bonus"]]%."))
	return TRUE

/datum/controller/subsystem/containment_upgrades/proc/get_upgrade_cost(upgrade_type)
	switch(upgrade_type)
		if("reinforced_walls")
			return 150
		if("scranton_lining")
			return 300
		if("reality_anchor")
			return 600
		if("signal_jammer")
			return 100
		if("emp_hardening")
			return 100
		if("cognitohazard_filter")
			return 120
		if("bio_containment_seal")
			return 120
		if("thermal_regulator")
			return 80
	return 0

/datum/controller/subsystem/containment_upgrades/proc/get_installed_upgrades(scp_id)
	if(!cell_upgrades[scp_id])
		return list()
	return cell_upgrades[scp_id]["upgrades"] || list()

/datum/controller/subsystem/containment_upgrades/proc/get_upgrade_tier(upgrade_type)
	switch(upgrade_type)
		if("reinforced_walls")
			return CELL_TIER_REINFORCED
		if("scranton_lining")
			return CELL_TIER_ADVANCED
		if("reality_anchor")
			return CELL_TIER_EXPERIMENTAL
	return CELL_TIER_BASIC

/datum/controller/subsystem/containment_upgrades/proc/get_breach_reduction(scp_id)
	if(!cell_upgrades[scp_id])
		return 0
	return cell_upgrades[scp_id]["breach_reduction"] || 0

/datum/controller/subsystem/containment_upgrades/proc/get_integrity_bonus(scp_id)
	if(!cell_upgrades[scp_id])
		return 0
	return cell_upgrades[scp_id]["integrity_bonus"] || 0

/datum/computer_file/program/containment_upgrades
	filename = "containment_upgrades"
	filedesc = "Containment Upgrades"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Install hardened containment-cell upgrades per SCP to reduce breach probability."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_SCIENCE_LVL1
	tgui_id = "ContainmentUpgrades"

/datum/computer_file/program/containment_upgrades/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/cells = list()
	for(var/atom/A in GLOB.SCP_list)
		if(!A.SCP || !A.SCP.designation)
			continue
		var/datum/scp/SCPD = A.SCP
		cells += list(list(
			"scp_id" = SCPD.designation,
			"tier" = SScontainment_upgrades.get_cell_tier(SCPD.designation),
			"breach_reduction" = SScontainment_upgrades.get_breach_reduction(SCPD.designation),
			"integrity_bonus" = SScontainment_upgrades.get_integrity_bonus(SCPD.designation),
			"installed" = SScontainment_upgrades.get_installed_upgrades(SCPD.designation),
		))
	var/list/upgrade_list = list()
	for(var/id in list("reinforced_walls", "scranton_lining", "reality_anchor", "signal_jammer", "emp_hardening", "cognitohazard_filter", "bio_containment_seal", "thermal_regulator"))
		upgrade_list += list(list(
			"id" = id,
			"cost" = SScontainment_upgrades.get_upgrade_cost(id),
			"tier" = SScontainment_upgrades.get_upgrade_tier(id),
		))
	data["cells"] = cells
	data["upgrades"] = upgrade_list
	data["points"] = GLOB.scp_research_director ? GLOB.scp_research_director.get_pool() : 0
	return data

/datum/computer_file/program/containment_upgrades/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SCIENCE_LVL1 in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Science access."))
		return TRUE
	if(action == "install")
		SScontainment_upgrades.install_upgrade(params["scp_id"], params["upgrade"], H)
		. = TRUE
	return TRUE
