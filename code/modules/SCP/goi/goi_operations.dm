GLOBAL_DATUM_INIT(goi_manager, /datum/goi_manager, new)

/datum/goi_manager
	var/relations = list(
		FACTION_GOC = -50,
		FACTION_CHAOS_INSURGENCY = -60,
		FACTION_SERPENT_HAND = -50,
		FACTION_UIU = -45,
		FACTION_MC_D = -20,
		FACTION_GOLDBACKER_REINZ = -15,
	)

/datum/goi_manager/proc/get_relation(group)
	return relations[group] || 0

/datum/goi_manager/proc/adjust_relation(group, amount)
	if(!group || !amount)
		return get_relation(group)
	relations[group] = clamp(get_relation(group) + amount, -100, 100)
	log_game("GOI relations: [group] now [relations[group]].")
	return relations[group]

/datum/goi_manager/proc/is_hostile(group)
	return get_relation(group) <= -40

/datum/goi_manager/proc/get_hostile_groups()
	var/list/out = list()
	for(var/group in relations)
		if(is_hostile(group))
			out += group
	return out

/datum/goi_manager/proc/pick_hostile_group()
	var/list/hostile = get_hostile_groups()
	return length(hostile) ? pick(hostile) : null

/client/proc/goi_adjust_relations()
	set name = "GOI: Adjust Relations"
	set category = "Admin"
	set desc = "Adjust Foundation relations with a Group of Interest."

	if(!check_rights(R_ADMIN))
		return
	var/list/options = list()
	for(var/group in GLOB.goi_manager.relations)
		options["[group] (current [GLOB.goi_manager.get_relation(group)])"] = group
	var/choice = input(usr, "Group of Interest:", "GOI Relations") as null|anything in options
	if(!choice)
		return
	var/group = options[choice]
	var/amount = input(usr, "Change by (negative = more hostile):", "GOI Relations", 0) as null|num
	if(isnull(amount))
		return
	var/new_value = GLOB.goi_manager.adjust_relation(group, round(amount))
	to_chat(usr, SPAN_NOTICE("[group] relations are now [new_value]."))

/client/proc/goi_force_interference()
	set name = "GOI: Force Interference"
	set category = "Admin"
	set desc = "Trigger a GOI sabotage event against site containment."

	if(!check_rights(R_ADMIN))
		return
	var/datum/foundation_event/goi_sabotage/event = null
	for(var/datum/foundation_event/candidate in SSfoundation_events.available_events)
		if(istype(candidate, /datum/foundation_event/goi_sabotage))
			event = candidate
			break
	if(!event)
		to_chat(usr, SPAN_WARNING("GOI interference event unavailable."))
		return
	var/confirm = tgui_alert(usr, "Trigger GOI interference? This will damage a random SCP's containment integrity.", "GOI Interference", list("Trigger", "Cancel"))
	if(confirm != "Trigger")
		return
	SSfoundation_events.start_event(event, TRUE)
	to_chat(usr, SPAN_NOTICE("Triggered GOI interference event."))


GLOBAL_DATUM_INIT(goi_squad, /datum/antagonist/goi_squad, new)
var/global/goi_dispatch_active = FALSE

/datum/antagonist/goi_squad
	id = "goi_squad"
	role_text = "Chaos Insurgency Operative"
	role_text_plural = "Chaos Insurgency Operatives"
	welcome_text = "You are an operative of the Chaos Insurgency. Seize anomalous material and disrupt Foundation operations."
	antag_text = "You are an antagonist. Disrupt Foundation operations and seize anomalous material, but keep it fun for the crew. Follow the rules and adminhelp if unsure."
	landmark_id = "Response Team"
	id_type = /obj/item/card/id/chaos
	var/group = FACTION_CHAOS_INSURGENCY
	flags = ANTAG_OVERRIDE_JOB | ANTAG_HAS_LEADER | ANTAG_CHOOSE_NAME | ANTAG_RANDOM_EXCEPTED
	hard_cap = 5
	hard_cap_round = 6
	initial_spawn_req = 1
	initial_spawn_target = 3
	show_objectives_on_creation = 0

/datum/antagonist/goi_squad/greet(datum/mind/player)
	if(!..())
		return
	if(group == FACTION_GOC)
		to_chat(player.current, "You are an operative of the Global Occult Coalition. Destroy the parathreats and deny the Foundation their materials.")
	else if(group == FACTION_UIU)
		to_chat(player.current, "You are a field agent of the Unusual Incidents Unit. Secure the anomaly, contain the incident, and keep it quiet.")
	else if(group == FACTION_SERPENT_HAND)
		to_chat(player.current, "You are an adept of the Serpent's Hand. Free the anomalies from Foundation captivity and slip back into the shadows.")
	else
		to_chat(player.current, "You are an operative of the Chaos Insurgency. Seize anomalous material and disrupt Foundation operations.")
	to_chat(player.current, "Gear up with your team before moving out. Do not take needless risks; your handlers expect a return.")
	to_chat(player.current, "You should first gear up and discuss a plan with your team. More members may be joining, don't move out before you're ready.")

/datum/antagonist/goi_squad/equip(mob/living/carbon/human/player)
	player.add_language(LANGUAGE_ENGLISH)
	var/is_leader = (player.mind == leader)
	var/outfit_path
	var/role
	switch(group)
		if(FACTION_GOC)
			outfit_path = is_leader ? /decl/hierarchy/outfit/goi/goc/leader : /decl/hierarchy/outfit/goi/goc/soldier
			role = is_leader ? "GOC Strike Leader" : "GOC Strike Operative"
		if(FACTION_UIU)
			outfit_path = is_leader ? /decl/hierarchy/outfit/goi/uiu/leader : /decl/hierarchy/outfit/goi/uiu/agent
			role = is_leader ? "UIU Field Team Lead" : "UIU Field Agent"
		if(FACTION_SERPENT_HAND)
			outfit_path = is_leader ? /decl/hierarchy/outfit/goi/serpents_hand/leader : /decl/hierarchy/outfit/goi/serpents_hand/adept
			role = is_leader ? "Serpent's Hand Cell Leader" : "Serpent's Hand Adept"
		else
			outfit_path = is_leader ? /decl/hierarchy/outfit/chaos/leader : /decl/hierarchy/outfit/chaos/soldier
			role = is_leader ? "Chaos Insurgency Cell Leader" : "Chaos Insurgency Operative"
	var/decl/hierarchy/outfit/outfit = outfit_by_type(outfit_path)
	if(outfit)
		dressup_human(player, outfit, TRUE)
	if(group == FACTION_CHAOS_INSURGENCY)
		setup_uplink_source(player, DEFAULT_TELECRYSTAL_AMOUNT)
	player.mind.assigned_role = role
	player.mind.role_alt_title = null
	player.mind.special_role = role
	role_text = role
	role_text_plural = "[role]s"
	var/obj/item/card/id/W = player.GetIdCard()
	if(W)
		W.assignment = role
		player.set_id_info(W)
	return 1

/proc/goi_dispatch_squad(group, reason = "")
	if(!group)
		group = GLOB.goi_manager.pick_hostile_group()
	if(!group)
		return FALSE
	if(goi_dispatch_active || send_emergency_team)
		return FALSE
	goi_dispatch_active = TRUE
	GLOB.goi_squad.group = group
	priority_announcement.Announce("Security reports an unidentified armed group converging on the facility. All personnel to defensive stations.", "Perimeter Breach", 'sounds/effects/siren.ogg')
	log_game("GOI squad dispatched: [group][reason ? " ([reason])" : ""].")
	spawn(5 MINUTES)
		goi_dispatch_active = FALSE
		if(GLOB.goi_squad)
			GLOB.goi_squad.group = null
	return TRUE

/client/verb/join_goi_squad()
	set name = "Join Group of Interest Squad"
	set category = "IC"

	if(!MayRespawn(1))
		to_chat(usr, SPAN_WARNING("You cannot join the GOI squad at this time."))
		return
	if(!goi_dispatch_active)
		to_chat(usr, "No GOI squad is currently inbound.")
		return
	if(!isghost(usr) && !isnewplayer(usr))
		to_chat(usr, "You need to be an observer or new player to use this.")
		return
	if(!GLOB.goi_squad)
		return
	if(GLOB.goi_squad.current_antagonists.len >= GLOB.goi_squad.hard_cap)
		to_chat(usr, "The GOI squad is already full!")
		return
	GLOB.goi_squad.create_default(usr)

/client/proc/goi_force_incursion()
	set name = "GOI: Force Incursion"
	set category = "Admin"
	set desc = "Dispatch a hostile GOI incursion squad to the site."

	if(!check_rights(R_ADMIN))
		return
	if(!goi_dispatch_squad(GLOB.goi_manager.pick_hostile_group(), "admin"))
		to_chat(usr, SPAN_WARNING("Unable to dispatch a GOI squad (no hostile group, or one is already active)."))
		return
	to_chat(usr, SPAN_NOTICE("GOI incursion squad dispatched."))


/obj/item/card/id/goc
	name = "GOC operative ID"
	desc = "A United Nations Global Occult Coalition identification card, bearing the coalition seal. It marks the holder as a deployed operative."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/goc/lead
	name = "GOC strike leader ID"
	desc = "A United Nations Global Occult Coalition identification card issued to a strike team leader."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/goc
	uniform = /obj/item/clothing/under/rank/security/goc
	suit = /obj/item/clothing/suit/armor/vest/scp/medarmor
	head = /obj/item/clothing/head/beret/goc
	mask = /obj/item/clothing/mask/gas/goc
	glasses = /obj/item/clothing/glasses/night
	gloves = /obj/item/clothing/gloves/tactical
	shoes = /obj/item/clothing/shoes/tactical
	l_ear = /obj/item/device/radio/headset/heads/goc
	id_type = /obj/item/card/id/goc
	hierarchy_type = /decl/hierarchy/outfit/goi/goc
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/goc/soldier
	name = "GOC Strike Operative"
	suit_store = /obj/item/gun/projectile/scp/automatic/ak47
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/scp/ak = 3, /obj/item/grenade/smokebomb = 1)

/decl/hierarchy/outfit/goi/goc/leader
	name = "GOC Strike Leader"
	head = /obj/item/clothing/head/beret/goc/lead
	id_type = /obj/item/card/id/goc/lead
	suit_store = /obj/item/gun/projectile/scp/automatic/ak47
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/scp/ak = 5, /obj/item/grenade/smokebomb = 1)

/obj/item/card/id/uiu
	name = "UIU field agent ID"
	desc = "An FBI Unusual Incidents Unit identification card. It marks the holder as a federal field agent."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/uiu/lead
	name = "UIU field lead ID"
	desc = "An FBI Unusual Incidents Unit identification card issued to a field team lead."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/uiu
	uniform = /obj/item/clothing/under/rank/civilian/uiu
	suit = /obj/item/clothing/suit/uiucoat
	head = /obj/item/clothing/head/fedora
	gloves = /obj/item/clothing/gloves/tactical
	shoes = /obj/item/clothing/shoes/tactical
	l_ear = /obj/item/device/radio/headset/heads/uiu
	id_type = /obj/item/card/id/uiu
	hierarchy_type = /decl/hierarchy/outfit/goi/uiu
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/uiu/agent
	name = "UIU Field Agent"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/grenade/flashbang = 1)

/decl/hierarchy/outfit/goi/uiu/leader
	name = "UIU Field Team Lead"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	id_type = /obj/item/card/id/uiu/lead
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/grenade/flashbang = 2)

/obj/item/card/id/serpents_hand
	name = "Serpent's Hand ID"
	desc = "A hand-written identification card bearing the sigil of the Serpent's Hand. It marks the holder as one of the Free Port's agents."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/serpents_hand/lead
	name = "Serpent's Hand cell leader ID"
	desc = "A hand-written identification card bearing the sigil of the Serpent's Hand, issued to a cell leader."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/serpents_hand
	uniform = /obj/item/clothing/under/color/black
	suit = /obj/item/clothing/suit/wizrobe
	head = /obj/item/clothing/head/wizard
	shoes = /obj/item/clothing/shoes/sandal
	l_ear = /obj/item/device/radio/headset
	l_hand = /obj/item/material/knife/combat
	id_type = /obj/item/card/id/serpents_hand
	hierarchy_type = /decl/hierarchy/outfit/goi/serpents_hand
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/serpents_hand/adept
	name = "Serpent's Hand Adept"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1)

/decl/hierarchy/outfit/goi/serpents_hand/leader
	name = "Serpent's Hand Cell Leader"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	id_type = /obj/item/card/id/serpents_hand/lead
	backpack_contents = list(/obj/item/storage/box/ifak = 1)

/obj/item/card/id/mcd
	name = "MC&D recovery ID"
	desc = "A discreet corporate identification card issued to Marshall, Carter and Dark field personnel."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/mcd/lead
	name = "MC&D recovery lead ID"
	desc = "A discreet corporate identification card issued to a Marshall, Carter and Dark recovery lead."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/mcd
	uniform = /obj/item/clothing/under/suit_jacket/really_black
	suit = /obj/item/clothing/suit/armor/vest/scp/medarmor
	glasses = /obj/item/clothing/glasses/sunglasses
	gloves = /obj/item/clothing/gloves/tactical
	shoes = /obj/item/clothing/shoes/laceup
	l_ear = /obj/item/device/radio/headset/heads/mcd
	id_type = /obj/item/card/id/mcd
	hierarchy_type = /decl/hierarchy/outfit/goi/mcd
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/mcd/agent
	name = "MC&D Recovery Agent"
	suit_store = /obj/item/gun/projectile/scp/pistol/silenced
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/c45m = 2, /obj/item/grenade/smokebomb = 1)

/decl/hierarchy/outfit/goi/mcd/leader
	name = "MC&D Recovery Lead"
	suit_store = /obj/item/gun/projectile/scp/pistol/silenced
	back = /obj/item/storage/backpack/rucksack
	id_type = /obj/item/card/id/mcd/lead
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/c45m = 3, /obj/item/grenade/smokebomb = 1)

/obj/item/card/id/gr
	name = "Goldbaker-Reinz security ID"
	desc = "A corporate identification card issued to Goldbaker-Reinz loss prevention personnel."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/gr/lead
	name = "Goldbaker-Reinz security lead ID"
	desc = "A corporate identification card issued to a Goldbaker-Reinz loss prevention lead."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/gr
	uniform = /obj/item/clothing/under/scp/suittie
	suit = /obj/item/clothing/suit/armor/vest/scp/medarmor
	glasses = /obj/item/clothing/glasses/sunglasses
	gloves = /obj/item/clothing/gloves/tactical
	shoes = /obj/item/clothing/shoes/laceup
	l_ear = /obj/item/device/radio/headset/heads/grcl
	id_type = /obj/item/card/id/gr
	hierarchy_type = /decl/hierarchy/outfit/goi/gr
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/gr/agent
	name = "Goldbaker-Reinz Loss Prevention Agent"
	suit_store = /obj/item/gun/projectile/scp/pistol/m1911
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/scp/m1911 = 2, /obj/item/grenade/flashbang = 1)

/decl/hierarchy/outfit/goi/gr/leader
	name = "Goldbaker-Reinz Loss Prevention Lead"
	suit_store = /obj/item/gun/projectile/scp/pistol/m1911
	back = /obj/item/storage/backpack/rucksack
	id_type = /obj/item/card/id/gr/lead
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/scp/m1911 = 3, /obj/item/grenade/flashbang = 1)


GLOBAL_LIST_EMPTY(goi_objective_pool_cache)

/proc/get_goi_objective_pool(group)
	if(!group)
		return list()
	var/list/cached = GLOB.goi_objective_pool_cache[group]
	if(!isnull(cached))
		return cached
	var/list/pool = list()
	for(var/type in subtypesof(/datum/goi_objective))
		var/datum/goi_objective/O = new type()
		if(!O.id || O.id == "objective")
			qdel(O)
			continue
		var/weight = O.faction_weights[group]
		if(isnum(weight) && weight > 0)
			pool[type] = weight
		qdel(O)
	GLOB.goi_objective_pool_cache[group] = pool
	return pool

/datum/goi_objective
	var/id = "objective"
	var/name = "Directive"
	var/description = ""
	var/target = 1
	var/progress = 0
	var/completed = FALSE
	var/reward_favour = 5
	var/reward_relation = 1
	var/procurement = FALSE
	var/list/faction_weights = list(
		FACTION_GOC = 1,
		FACTION_UIU = 1,
		FACTION_MC_D = 1,
		FACTION_GOLDBACKER_REINZ = 1
	)
	var/list/event_keys = list()
	var/list/required_event_types = null
	var/designation_filter = null
	var/summary_filter = null
	var/require_actor_group = FALSE
	var/min_depth = null
	var/value_key = null

/datum/goi_objective/proc/is_procurement()
	return procurement

/datum/goi_objective/proc/get_progress_text()
	return "[progress]/[target]"

/datum/goi_objective/proc/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	return

/datum/goi_objective/proc/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	return

/datum/goi_objective/proc/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	return

/datum/goi_objective/proc/on_goi_event(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, event_key, list/data)
	if(completed || !(event_key in event_keys))
		return
	if(!islist(data))
		data = list()
	if(designation_filter && data["designation"] != designation_filter)
		return
	if(summary_filter && data["summary"] != summary_filter)
		return
	if(min_depth != null)
		var/event_depth = data["depth"]
		if(!isnum(event_depth) || event_depth < min_depth)
			return
	if(required_event_types && length(required_event_types))
		var/event_type = data["event_type"]
		var/type_matched = FALSE
		for(var/req_type in required_event_types)
			if(ispath(event_type, req_type))
				type_matched = TRUE
				break
		if(!type_matched)
			return
	if(require_actor_group)
		var/mob/actor = data["actor"]
		if(!actor || ss.get_mob_group(actor, TRUE) != state.group)
			return
	if(value_key)
		var/value = data[value_key]
		if(!isnum(value) || value <= 0)
			return
		add_progress(ss, state, value)
	else
		add_progress(ss, state, 1)

/datum/goi_objective/proc/add_progress(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, amount = 1)
	if(completed || !ss || !state || !isnum(amount) || amount <= 0)
		return
	progress = min(target, progress + amount)
	if(progress >= target)
		completed = TRUE
		ss.complete_objective(state.group, src)

/datum/goi_objective/proc/try_turn_in(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, obj/item/I, mob/living/carbon/human/user)
	return FALSE

/datum/goi_objective/procurement
	procurement = TRUE
	var/list/accepted_types = list()

/datum/goi_objective/procurement/try_turn_in(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, obj/item/I, mob/living/carbon/human/user)
	if(completed || !I)
		return FALSE
	var/matched = FALSE
	for(var/item_path in accepted_types)
		if(istype(I, item_path))
			matched = TRUE
			break
	if(!matched)
		return FALSE
	if(istype(I, /obj/item/stack))
		var/obj/item/stack/stack = I
		if(!stack.use(1))
			return FALSE
	else
		qdel(I)
	add_progress(ss, state, 1)
	return TRUE

/datum/goi_objective/research_points
	var/starting_points = 0

/datum/goi_objective/research_points/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_points = GLOB.scp_research_director ? GLOB.scp_research_director.total_points_earned : 0

/datum/goi_objective/research_points/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_points = GLOB.scp_research_director ? GLOB.scp_research_director.total_points_earned : 0

/datum/goi_objective/research_points/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed)
		return
	var/current = GLOB.scp_research_director ? GLOB.scp_research_director.total_points_earned : 0
	var/delta = max(0, current - starting_points)
	if(delta >= target)
		completed = TRUE
		progress = target
		ss.complete_objective(state.group, src)
		return
	progress = delta

/datum/goi_objective/research_points/research_support
	id = "research_support"
	name = "Research Support"
	description = "Support the site's research efforts by helping the research pool earn 60 points while you are on duty."
	target = 60
	reward_favour = 5
	reward_relation = 1
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 2, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/research_points/research_grant
	id = "research_grant"
	name = "Research Grant"
	description = "Direct a major research push: earn 120 site research points while you are on duty."
	target = 120
	reward_favour = 7
	reward_relation = 2
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 3)

/datum/goi_objective/reputation_growth
	var/department = "Supply"
	var/starting_value = 0

/datum/goi_objective/reputation_growth/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_value = SSdepartment_reputation ? SSdepartment_reputation.get_reputation(department) : 0

/datum/goi_objective/reputation_growth/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_value = SSdepartment_reputation ? SSdepartment_reputation.get_reputation(department) : 0

/datum/goi_objective/reputation_growth/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !SSdepartment_reputation)
		return
	var/current = SSdepartment_reputation.get_reputation(department)
	var/delta = max(0, current - starting_value)
	if(delta >= target)
		completed = TRUE
		progress = target
		ss.complete_objective(state.group, src)
		return
	progress = delta

/datum/goi_objective/reputation_growth/supply_growth
	id = "supply_growth"
	name = "Supply Growth"
	description = "Improve the site's Logistics standing: raise Supply department reputation by 5 while you are on duty."
	department = "Supply"
	target = 5
	reward_favour = 5
	reward_relation = 1
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 4)

/datum/goi_objective/department_liaison
	id = "department_liaison"
	name = "Department Liaison"
	description = "Strengthen interdepartmental relations: raise any department's reputation by 5 while you are on duty."
	target = 5
	reward_favour = 4
	reward_relation = 1
	var/list/start_values = list()

/datum/goi_objective/department_liaison/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	start_values = list()
	if(SSdepartment_reputation)
		for(var/dept in SSdepartment_reputation.department_reputation)
			start_values[dept] = SSdepartment_reputation.department_reputation[dept]

/datum/goi_objective/department_liaison/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(!SSdepartment_reputation)
		return
	start_values = list()
	for(var/dept in SSdepartment_reputation.department_reputation)
		start_values[dept] = SSdepartment_reputation.department_reputation[dept]

/datum/goi_objective/department_liaison/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !SSdepartment_reputation)
		return
	var/best_delta = 0
	for(var/dept in SSdepartment_reputation.department_reputation)
		var/start = start_values[dept]
		if(!isnum(start))
			continue
		var/delta = SSdepartment_reputation.department_reputation[dept] - start
		if(delta > best_delta)
			best_delta = delta
	if(best_delta >= target)
		completed = TRUE
		progress = target
		ss.complete_objective(state.group, src)
		return
	progress = best_delta

/datum/goi_objective/morale_growth
	id = "morale_officer"
	name = "Morale Officer"
	description = "Keep up site spirits: raise facility morale by 5 while you are on duty."
	target = 5
	reward_favour = 5
	reward_relation = 1
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 2, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 3)
	var/starting_morale = 0

/datum/goi_objective/morale_growth/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_morale = SSfacility_morale ? SSfacility_morale.global_morale : 0

/datum/goi_objective/morale_growth/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_morale = SSfacility_morale ? SSfacility_morale.global_morale : 0

/datum/goi_objective/morale_growth/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !SSfacility_morale)
		return
	var/delta = max(0, SSfacility_morale.global_morale - starting_morale)
	if(delta >= target)
		completed = TRUE
		progress = target
		ss.complete_objective(state.group, src)
		return
	progress = delta

/datum/goi_objective/containment_hold
	id = "site_stabilization"
	name = "Site Stabilization"
	description = "Hold the line: keep containment integrity above 85 percent with no active breaches for a total of 5 minutes while on duty."
	target = 300
	reward_favour = 7
	reward_relation = 2
	faction_weights = list(FACTION_GOC = 3, FACTION_UIU = 3, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)
	var/held_seconds = 0

/datum/goi_objective/containment_hold/get_progress_text()
	return "[round(held_seconds)]/[target] seconds"

/datum/goi_objective/containment_hold/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	held_seconds = 0
	progress = 0

/datum/goi_objective/containment_hold/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !SScontainment_integrity)
		return
	var/breaches = SSintensity_director ? SSintensity_director.get_active_breach_count() : 0
	if(SScontainment_integrity.overall_integrity >= 85 && breaches == 0)
		held_seconds += ss.wait / (1 SECONDS)
		progress = min(target, held_seconds)
		if(held_seconds >= target)
			completed = TRUE
			ss.complete_objective(state.group, src)
	else
		held_seconds = 0
		progress = 0

/datum/goi_objective/containment_recovery
	id = "containment_recovery"
	name = "Containment Recovery"
	description = "If containment integrity drops below 50 percent, help bring it back to at least 75 percent while you are on duty."
	target = 1
	reward_favour = 7
	reward_relation = 2
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)
	var/seen_low = FALSE

/datum/goi_objective/containment_recovery/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(SScontainment_integrity && SScontainment_integrity.overall_integrity < 50)
		seen_low = TRUE

/datum/goi_objective/containment_recovery/get_progress_text()
	var/integrity = SScontainment_integrity ? round(SScontainment_integrity.overall_integrity) : 0
	if(seen_low)
		return "restore containment integrity to 75% (currently [integrity]%)"
	return "await containment integrity below 50% (currently [integrity]%)"

/datum/goi_objective/containment_recovery/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !SScontainment_integrity)
		return
	var/integrity = SScontainment_integrity.overall_integrity
	if(integrity < 50)
		seen_low = TRUE
		return
	if(seen_low && integrity >= 75)
		completed = TRUE
		progress = 1
		ss.complete_objective(state.group, src)

/datum/goi_objective/security_reached
	var/min_level_path = /decl/security_level/code_red

/datum/goi_objective/security_reached/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed)
		return
	var/decl/security_state/security_state = scp_get_security_state()
	if(!security_state)
		return
	var/decl/security_level/min_level = decls_repository.get_decl(min_level_path)
	if(min_level && security_state.current_security_level_is_same_or_higher_than(min_level))
		completed = TRUE
		progress = 1
		ss.complete_objective(state.group, src)

/datum/goi_objective/security_reached/crisis_posting
	id = "crisis_posting"
	name = "Crisis Posting"
	description = "Stand your post during a site emergency: remain on duty when the site reaches Code Red or higher."
	target = 1
	reward_favour = 5
	reward_relation = 1
	min_level_path = /decl/security_level/code_red
	faction_weights = list(FACTION_GOC = 3, FACTION_UIU = 3, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/security_reached/code_black_vigil
	id = "code_black_vigil"
	name = "Code Black Vigil"
	description = "Remain on duty through a catastrophic emergency when the site reaches Code Black or Code Pitch Black."
	target = 1
	reward_favour = 7
	reward_relation = 2
	min_level_path = /decl/security_level/code_black
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/security_deescalation
	id = "deescalation"
	name = "De-escalation"
	description = "Help return the site to normal operations: remain on duty through Code Red or higher and then see the alert return below Code Red."
	target = 1
	reward_favour = 6
	reward_relation = 2
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 4, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)
	var/seen_crisis = FALSE

/datum/goi_objective/security_deescalation/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	var/decl/security_state/security_state = scp_get_security_state()
	if(!security_state)
		return
	var/decl/security_level/red_level = decls_repository.get_decl(/decl/security_level/code_red)
	if(red_level && security_state.current_security_level_is_same_or_higher_than(red_level))
		seen_crisis = TRUE

/datum/goi_objective/security_deescalation/get_progress_text()
	return seen_crisis ? "await alert level below Code Red" : "await Code Red or higher, then de-escalation"

/datum/goi_objective/security_deescalation/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed)
		return
	var/decl/security_state/security_state = scp_get_security_state()
	if(!security_state)
		return
	var/decl/security_level/red_level = decls_repository.get_decl(/decl/security_level/code_red)
	if(!red_level)
		return
	if(security_state.current_security_level_is_same_or_higher_than(red_level))
		seen_crisis = TRUE
		return
	if(seen_crisis)
		completed = TRUE
		progress = 1
		ss.complete_objective(state.group, src)

/datum/goi_objective/containment_support
	id = "containment_support"
	name = "Containment Support"
	description = "Assist site security: remain on duty while an alertable anomaly is recontained."
	target = 1
	reward_favour = 6
	reward_relation = 2
	event_keys = list("scp_recontained")
	faction_weights = list(FACTION_GOC = 4, FACTION_UIU = 4, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/contained_crisis
	id = "contained_crisis"
	name = "Contained Crisis"
	description = "Help weather a major incident: remain on duty while two anomalies are recontained."
	target = 2
	reward_favour = 8
	reward_relation = 2
	event_keys = list("scp_recontained")
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/parathreat_termination
	id = "parathreat_termination"
	name = "Parathreat Termination"
	description = "Ensure a persistent threat is neutralized: one anomaly is terminated while you are on duty."
	target = 1
	reward_favour = 6
	reward_relation = 2
	event_keys = list("scp_terminated")
	faction_weights = list(FACTION_GOC = 4, FACTION_UIU = 2, FACTION_MC_D = 1)

/datum/goi_objective/goi_interference_response
	id = "goi_interference_response"
	name = "GOI Interference Response"
	description = "Remain on duty through a hostile Group of Interest sabotage or incursion operation."
	target = 1
	reward_favour = 6
	reward_relation = 2
	event_keys = list("foundation_event_completed")
	required_event_types = list(/datum/foundation_event/goi_sabotage, /datum/foundation_event/goi_incursion)
	faction_weights = list(FACTION_GOC = 4, FACTION_UIU = 4, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/crisis_event_response
	id = "crisis_event_response"
	name = "Crisis Event Response"
	description = "Stay alert during a site-wide incident: remain on duty through any Foundation event."
	target = 1
	reward_favour = 4
	reward_relation = 1
	event_keys = list("foundation_event_completed")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/breach_aftermath_aid
	id = "breach_aftermath_aid"
	name = "Breach Aftermath Aid"
	description = "Assist with recovery after a breach: perform structural repair or decontamination work on an active breach aftermath, or be present in the same area while repairs are underway."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("aftermath_repair", "aftermath_decon")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/breach_aftermath_aid/on_goi_event(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, event_key, list/data)
	if(completed || !(event_key in event_keys))
		return
	if(!islist(data))
		data = list()
	var/mob/actor = data["actor"]
	if(actor && ss.get_mob_group(actor, TRUE) == state.group)
		add_progress(ss, state, 1)
		return
	var/area/target_area = data["area"]
	if(!target_area && istype(actor))
		target_area = get_area(actor)
	if(!target_area)
		return
	var/mob/living/carbon/human/rep = ss.get_rep_mob(state.group)
	if(rep && !QDELETED(rep) && rep.stat != DEAD && get_area(rep) == target_area)
		add_progress(ss, state, 1)

/datum/goi_objective/combat_support
	id = "combat_support"
	name = "Combat Support"
	description = "Support hostile action against an anomaly: deal or take 20 points of SCP combat damage as a representative or deployed team member."
	target = 20
	reward_favour = 5
	reward_relation = 1
	event_keys = list("scp_combat")
	value_key = "damage"
	require_actor_group = TRUE
	faction_weights = list(FACTION_GOC = 4, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/experiment_oversight
	id = "experiment_oversight"
	name = "Experiment Oversight"
	description = "Observe the site's research progress: an SCP experiment occurs while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("scp_experiment")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/research_assistance
	id = "research_assistance"
	name = "Research Assistance"
	description = "Encourage scientific work: two SCP research actions occur while you are on duty."
	target = 2
	reward_favour = 4
	reward_relation = 1
	event_keys = list("scp_research")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/research_tier_up
	id = "research_tier_up"
	name = "Advanced Understanding"
	description = "Further the site's understanding of an anomaly: any SCP research advances a tier while you are on duty."
	target = 1
	reward_favour = 6
	reward_relation = 2
	event_keys = list("scp_research_tier_up")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 2, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 2)
	var/list/starting_levels = list()

/datum/goi_objective/research_tier_up/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	snapshot_levels()

/datum/goi_objective/research_tier_up/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	snapshot_levels()

/datum/goi_objective/research_tier_up/proc/snapshot_levels()
	starting_levels = list()
	if(!GLOB.scp_research_tracker)
		return
	for(var/key in GLOB.scp_research_tracker.research_datums)
		var/datum/scp_research/R = GLOB.scp_research_tracker.research_datums[key]
		if(R)
			starting_levels[key] = R.research_level

/datum/goi_objective/research_tier_up/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !GLOB.scp_research_tracker)
		return
	for(var/key in GLOB.scp_research_tracker.research_datums)
		var/datum/scp_research/R = GLOB.scp_research_tracker.research_datums[key]
		if(!R)
			continue
		if(R.research_level > (starting_levels[key] || 0))
			add_progress(ss, state, 1)
			return

/datum/goi_objective/tech_advancement
	id = "tech_advancement"
	name = "Tech Advancement"
	description = "Back a breakthrough: unlock one research tech node while you are on duty."
	target = 1
	reward_favour = 7
	reward_relation = 2
	event_keys = list("tech_unlocked")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 3)
	var/starting_unlocked = 0

/datum/goi_objective/tech_advancement/on_start(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_unlocked = (GLOB.scp_research_director && GLOB.scp_research_director.tech_tree) ? length(GLOB.scp_research_director.tech_tree.unlocked_nodes) : 0

/datum/goi_objective/tech_advancement/on_rep_absent(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	starting_unlocked = (GLOB.scp_research_director && GLOB.scp_research_director.tech_tree) ? length(GLOB.scp_research_director.tech_tree.unlocked_nodes) : 0

/datum/goi_objective/tech_advancement/poll(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state)
	if(completed || !GLOB.scp_research_director || !GLOB.scp_research_director.tech_tree)
		return
	if(length(GLOB.scp_research_director.tech_tree.unlocked_nodes) > starting_unlocked)
		add_progress(ss, state, 1)

/datum/goi_objective/anomaly_cleanup
	id = "anomaly_cleanup"
	name = "Anomaly Cleanup"
	description = "Protect site personnel: one environmental anomaly is neutralized while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("anomaly_neutralized")
	faction_weights = list(FACTION_GOC = 4, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/anomaly_harvest
	id = "anomaly_harvest"
	name = "Anomaly Harvest"
	description = "Secure an anomalous resource: harvest one anomaly core while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("anomaly_core_harvested")
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/artifact_study
	id = "artifact_study"
	name = "Artifact Study"
	description = "Document the unknown: complete one anomaly analyser report on an anomalous artifact while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("artifact_analysed")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 2, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/scp914_trial
	id = "scp914_trial"
	name = "Clockworks Trial"
	description = "Test the limits of the machine: perform two SCP-914 refinements while you are on duty."
	target = 2
	reward_favour = 4
	reward_relation = 1
	event_keys = list("scp914_refinement")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/cross_anomaly_trial
	id = "cross_anomaly_trial"
	name = "Cross-Anomaly Trial"
	description = "Observe an interaction between anomalies: one SCP cross-interaction occurs while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("scp_cross_interaction")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/field_observation
	id = "field_observation"
	name = "Field Observation"
	description = "Gather field data: two SCP observation events occur while you are on duty."
	target = 2
	reward_favour = 4
	reward_relation = 1
	event_keys = list("scp_observation")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 2, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/anomaly_dialogue
	id = "anomaly_dialogue"
	name = "Anomaly Dialogue"
	description = "Open a channel: one SCP communication event occurs while you are on duty."
	target = 1
	reward_favour = 4
	reward_relation = 1
	event_keys = list("scp_communication")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 3, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/anomaly_care
	id = "anomaly_care"
	name = "Anomaly Care"
	description = "See to the well-being of an anomaly: one SCP care action occurs while you are on duty."
	target = 1
	reward_favour = 4
	reward_relation = 1
	event_keys = list("scp_care")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 3, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/stairwell_descent
	id = "stairwell_descent"
	name = "Stairwell Descent"
	description = "Investigate the stairwell: enter SCP-087 while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("scp_exploration")
	designation_filter = "087"
	min_depth = 1
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/stairwell_deep_survey
	id = "stairwell_deep_survey"
	name = "Stairwell Deep Survey"
	description = "Push deeper into SCP-087: reach depth 5 while you are on duty."
	target = 1
	reward_favour = 7
	reward_relation = 2
	event_keys = list("scp_exploration")
	designation_filter = "087"
	min_depth = 5
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/infinite_interior
	id = "infinite_interior"
	name = "Infinite Interior"
	description = "Survey the endless store: explore SCP-3008 while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("scp_exploration")
	designation_filter = "3008"
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/mirror_world_visit
	id = "mirror_world_visit"
	name = "Mirror World Visit"
	description = "Experience the other side: explore SCP-1499 while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("scp_interaction")
	designation_filter = "1499"
	summary_filter = "exploration"
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/supply_contract
	id = "supply_contract"
	name = "Supply Contract"
	description = "Facilitate site logistics: one supply contract is signed while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("supply_contract_signed")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 3)

/datum/goi_objective/contract_broker
	id = "contract_broker"
	name = "Contract Broker"
	description = "Expand the site's supplier network: two supply contracts are signed while you are on duty."
	target = 2
	reward_favour = 6
	reward_relation = 2
	event_keys = list("supply_contract_signed")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 3)

/datum/goi_objective/trade_accepted
	id = "trade_accepted"
	name = "Trade Accepted"
	description = "Keep goods moving: one Trading Post offer is accepted while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("trading_offer_accepted")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 3)

/datum/goi_objective/market_activity
	id = "market_activity"
	name = "Market Activity"
	description = "Stimulate the site market: two Trading Post offers are accepted while you are on duty."
	target = 2
	reward_favour = 6
	reward_relation = 2
	event_keys = list("trading_offer_accepted")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/export_market
	id = "export_market"
	name = "Export Market"
	description = "Move surplus goods: the site exports 100 credits worth of goods through the export scanner while you are on duty."
	target = 100
	reward_favour = 5
	reward_relation = 1
	event_keys = list("export_sale")
	value_key = "value"
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 3)

/datum/goi_objective/chem_request_fulfilled
	id = "chem_request_fulfilled"
	name = "Chemistry Request Fulfilled"
	description = "Support site chemistry: one chemistry request is marked fulfilled while you are on duty."
	target = 1
	reward_favour = 5
	reward_relation = 1
	event_keys = list("chem_request_fulfilled")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/station_goal_contributor
	id = "station_goal_contributor"
	name = "Station Goal Contributor"
	description = "See the site's primary objective through: the site objective completes while you are on duty."
	target = 1
	reward_favour = 7
	reward_relation = 2
	event_keys = list("station_goal_completed")
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/procurement/cigar_requisition
	id = "cigar_requisition"
	name = "Cigar Requisition"
	description = "Turn in 2 sealed cigar or cigarette packs for delegation use."
	target = 2
	reward_favour = 3
	reward_relation = 1
	accepted_types = list(/obj/item/storage/fancy/cigarettes, /obj/item/storage/fancy/cigar)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/procurement/premium_tobacco
	id = "premium_tobacco"
	name = "Premium Tobacco"
	description = "Turn in 2 premium cigars for the delegation's private stock."
	target = 2
	reward_favour = 4
	reward_relation = 1
	accepted_types = list(/obj/item/clothing/mask/smokable/cigarette/cigar)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/procurement/liquor_delivery
	id = "liquor_delivery"
	name = "Liquor Delivery"
	description = "Turn in 2 bottles of champagne, cognac, special whiskey, or wine for client hospitality."
	target = 2
	reward_favour = 4
	reward_relation = 1
	accepted_types = list(
		/obj/item/reagent_containers/food/drinks/bottle/champagne,
		/obj/item/reagent_containers/food/drinks/bottle/cognac,
		/obj/item/reagent_containers/food/drinks/bottle/specialwhiskey,
		/obj/item/reagent_containers/food/drinks/bottle/wine
	)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/procurement/field_medical_kit
	id = "field_medical_kit"
	name = "Field Medical Kit"
	description = "Turn in 1 standard, advanced, combat, or stabilization first-aid kit for field operations."
	target = 1
	reward_favour = 5
	reward_relation = 1
	accepted_types = list(
		/obj/item/storage/firstaid/regular,
		/obj/item/storage/firstaid/adv,
		/obj/item/storage/firstaid/combat,
		/obj/item/storage/firstaid/stab
	)
	faction_weights = list(FACTION_GOC = 3, FACTION_UIU = 3, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/procurement/medical_supplies
	id = "medical_supplies"
	name = "Medical Supplies"
	description = "Turn in 2 medical stacks of gauze or ointment for the delegation's medical stock."
	target = 2
	reward_favour = 4
	reward_relation = 1
	accepted_types = list(/obj/item/stack/medical)
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/procurement/coffee_donuts
	id = "coffee_donuts"
	name = "Coffee and Donuts"
	description = "Turn in 2 donuts to keep the delegation's field staff going."
	target = 2
	reward_favour = 4
	reward_relation = 1
	accepted_types = list(/obj/item/reagent_containers/food/snacks/donut)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 3, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/procurement/working_lunch
	id = "working_lunch"
	name = "Working Lunch"
	description = "Turn in 1 prepared meal, such as a burger, for a working lunch with corporate partners."
	target = 1
	reward_favour = 4
	reward_relation = 1
	accepted_types = list(/obj/item/reagent_containers/food/snacks/burger)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 3)

/datum/goi_objective/procurement/anomalous_sample
	id = "anomalous_sample"
	name = "Anomalous Sample"
	description = "Turn in 1 harvested anomaly core as a research and brokerage sample."
	target = 1
	reward_favour = 6
	reward_relation = 2
	accepted_types = list(/obj/item/anomaly_core)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 3, FACTION_GOLDBACKER_REINZ = 1)

/datum/goi_objective/procurement/field_ammunition
	id = "field_ammunition"
	name = "Field Ammunition"
	description = "Turn in 2 ammunition magazines for the delegation's security detail."
	target = 2
	reward_favour = 3
	reward_relation = 1
	accepted_types = list(/obj/item/ammo_magazine)
	faction_weights = list(FACTION_GOC = 2, FACTION_UIU = 2, FACTION_MC_D = 2, FACTION_GOLDBACKER_REINZ = 2)

/datum/goi_objective/procurement/goi_communique
	id = "goi_communique"
	name = "GOI Communique"
	description = "Turn in 1 printed GOI Communique form for the diplomatic record."
	target = 1
	reward_favour = 4
	reward_relation = 1
	accepted_types = list(/obj/item/paper/foundation/goi_communique)
	faction_weights = list(FACTION_GOC = 1, FACTION_UIU = 1, FACTION_MC_D = 1, FACTION_GOLDBACKER_REINZ = 1)


/datum/goi_asset
	var/id = ""
	var/name = "Asset"
	var/description = ""
	var/list/groups = list()
	var/cost = 1
	var/tier = "Luxury"
	var/category = "Luxury"
	var/min_security_path = null
	var/block_delta = FALSE
	var/cooldown = 0
	var/max_per_round = 3
	var/quantity = 1
	var/list/item_types = list()

/datum/goi_asset/proc/get_security_name()
	if(!min_security_path)
		return ""
	var/decl/security_level/L = decls_repository.get_decl(min_security_path)
	if(!L)
		return ""
	return capitalize(L.name)

/datum/goi_asset/proc/get_items_for_group(group)
	return item_types

/datum/goi_asset/proc/is_security_locked(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, group)
	if(!min_security_path)
		return FALSE
	if(state && istype(src, /datum/goi_asset/deployment) && state.sec_override_until > world.time)
		return FALSE
	var/decl/security_state/security_state = scp_get_security_state()
	var/decl/security_level/min_level = decls_repository.get_decl(min_security_path)
	return (security_state && min_level && !security_state.current_security_level_is_same_or_higher_than(min_level))

/datum/goi_asset/proc/get_block_reason(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, group, mob/living/carbon/human/user)
	if(!(group in groups))
		return "This asset is not available to your group."
	if(block_delta && scp_security_is(SEC_LEVEL_DELTA))
		return "Asset requests are unavailable under Code Delta."
	if(is_security_locked(ss, state, group))
		return "Requires [get_security_name()] or higher (current: [capitalize(scp_current_security_tag())])."
	if(state.favour < cost)
		return "Not enough favour ([state.favour]/[cost])."
	var/used = state.asset_purchases[id] || 0
	if(used >= max_per_round)
		return "Requisition limit reached for this shift ([max_per_round])."
	if(cooldown > 0)
		var/last_used = state.asset_last_used[id] || 0
		if(world.time < last_used + cooldown)
			var/remaining = round((last_used + cooldown - world.time) / (1 SECONDS))
			return "On cooldown for [remaining]s."
	return null

/datum/goi_asset/proc/deliver(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, mob/living/carbon/human/user, force = FALSE)
	if(!user || !istype(user, /mob/living/carbon/human))
		return FALSE
	var/turf/T = get_turf(user)
	if(!T)
		return FALSE
	var/list/available = get_items_for_group(state.group)
	if(!length(available))
		return FALSE
	for(var/i in 1 to quantity)
		var/item_path = pick(available)
		var/obj/item/I = new item_path(T)
		if(!user.put_in_hands(I))
			I.dropInto(T)
	to_chat(user, SPAN_NOTICE("Requisition delivered: [name]."))
	return TRUE

/datum/goi_asset/proc/get_ui_data(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, group, mob/living/carbon/human/user)
	var/used = state.asset_purchases[id] || 0
	var/last_used = state.asset_last_used[id] || 0
	var/cooldown_left = 0
	if(cooldown > 0 && world.time < last_used + cooldown)
		cooldown_left = round((last_used + cooldown - world.time) / (1 SECONDS))
	var/reason = get_block_reason(ss, state, group, user)
	return list(
		"id" = id,
		"name" = name,
		"description" = description,
		"category" = category,
		"tier" = tier,
		"cost" = cost,
		"used" = used,
		"max_per_round" = max_per_round,
		"cooldown_left" = cooldown_left,
		"security_required" = get_security_name(),
		"available" = isnull(reason),
		"reason" = reason,
		"can_request_override" = (istype(src, /datum/goi_asset/deployment) && is_security_locked(ss, state, group)),
		"override_seconds_left" = max(0, round((state.sec_override_until - world.time) / (1 SECONDS)))
	)

/datum/goi_asset/luxury_cigar_pack
	id = "luxury_cigar_pack"
	name = "Cigar Pack"
	description = "A sealed pack of cigars for the delegation's private use."
	cost = 2
	max_per_round = 3
	item_types = list(/obj/item/storage/fancy/cigar)
	groups = list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ)

/datum/goi_asset/premium_cigars
	id = "premium_cigars"
	name = "Premium Cigars"
	description = "Two hand-rolled premium cigars from the delegation's private reserve."
	cost = 3
	max_per_round = 2
	quantity = 2
	item_types = list(/obj/item/clothing/mask/smokable/cigarette/cigar/cohiba, /obj/item/clothing/mask/smokable/cigarette/cigar/havana)
	groups = list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ)

/datum/goi_asset/premium_liquor
	id = "premium_liquor"
	name = "Premium Liquor"
	description = "A bottle of premium liquor for client meetings and quiet evenings."
	cost = 3
	max_per_round = 2
	item_types = list(
		/obj/item/reagent_containers/food/drinks/bottle/specialwhiskey,
		/obj/item/reagent_containers/food/drinks/bottle/cognac,
		/obj/item/reagent_containers/food/drinks/bottle/champagne
	)
	groups = list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ)

/datum/goi_asset/field_ammunition
	id = "field_ammunition"
	name = "Ammunition Resupply"
	description = "Two spare magazines matching the delegation's sidearms."
	cost = 3
	max_per_round = 3
	quantity = 2
	tier = "Field Supplies"
	category = "Field Supplies"
	groups = list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ)

/datum/goi_asset/field_ammunition/get_items_for_group(group)
	switch(group)
		if(FACTION_GOC)
			return list(/obj/item/ammo_magazine/scp/usp45)
		if(FACTION_UIU)
			return list(/obj/item/ammo_magazine/scp/mk9)
		if(FACTION_MC_D)
			return list(/obj/item/ammo_magazine/c45m)
		if(FACTION_GOLDBACKER_REINZ)
			return list(/obj/item/ammo_magazine/scp/m1911)
	return item_types

/datum/goi_asset/smoke_grenade
	id = "smoke_grenade"
	name = "Smoke Grenade"
	description = "A smoke grenade for discrete movement or crowd control."
	cost = 2
	max_per_round = 3
	tier = "Field Supplies"
	category = "Field Supplies"
	item_types = list(/obj/item/grenade/smokebomb)
	groups = list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ)

/datum/goi_asset/flashbang
	id = "flashbang"
	name = "Flashbang"
	description = "A flashbang for non-lethal room clearing."
	cost = 2
	max_per_round = 3
	tier = "Field Supplies"
	category = "Field Supplies"
	item_types = list(/obj/item/grenade/flashbang)
	groups = list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ)

/datum/goi_asset/deployment
	category = "Field Team Deployment"
	tier = "Field Team"
	cost = 8
	min_security_path = /decl/security_level/code_red
	block_delta = TRUE
	cooldown = 10 MINUTES
	max_per_round = 2
	var/max_members = 3
	var/join_window = 2 MINUTES
	var/leader_outfit = null
	var/member_outfit = null
	var/leader_id_type = null
	var/member_id_type = null
	var/leader_role = "Team Leader"
	var/member_role = "Team Member"
	var/welcome_text = ""
	var/announcement_text = ""

/datum/goi_asset/deployment/get_block_reason(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, group, mob/living/carbon/human/user)
	. = ..()
	if(.)
		return
	if(ss.has_active_deployment(group))
		return "Your group already has a field team deployment active."
	if(length(ss.active_deployments) >= ss.max_active_deployments)
		return "The maximum number of active GOI deployments has been reached."

/datum/goi_asset/deployment/deliver(datum/controller/subsystem/goi_operations/ss, datum/goi_faction_state/state, mob/living/carbon/human/user, force = FALSE)
	if(!user || !istype(user, /mob/living/carbon/human))
		return FALSE
	var/datum/goi_asset_deployment/D = new(src, state.group, user)
	if(!D.begin(ss, user, force))
		qdel(D)
		return FALSE
	return TRUE

/datum/goi_asset/deployment/goc_strike_team
	id = "goc_strike_team"
	name = "GOC Strike Team"
	description = "Request a GOC strike team to deploy to your position: one leader and up to three operatives."
	groups = list(FACTION_GOC)
	cost = 10
	max_members = 4
	leader_outfit = /decl/hierarchy/outfit/goi/goc/leader
	member_outfit = /decl/hierarchy/outfit/goi/goc/soldier
	leader_id_type = /obj/item/card/id/goc/lead
	member_id_type = /obj/item/card/id/goc
	leader_role = "GOC Strike Leader"
	member_role = "GOC Strike Operative"
	welcome_text = "Your GOC strike team has been deployed at the request of your ambassador. Assist them, neutralize parathreats, and coordinate with your leader."
	announcement_text = "A GOC strike team has been authorized for deployment on site."

/datum/goi_asset/deployment/uiu_field_team
	id = "uiu_field_team"
	name = "UIU Field Team"
	description = "Request a UIU field team to deploy to your position: one lead and up to two agents."
	groups = list(FACTION_UIU)
	cost = 8
	max_members = 3
	leader_outfit = /decl/hierarchy/outfit/goi/uiu/leader
	member_outfit = /decl/hierarchy/outfit/goi/uiu/agent
	leader_id_type = /obj/item/card/id/uiu/lead
	member_id_type = /obj/item/card/id/uiu
	leader_role = "UIU Field Team Lead"
	member_role = "UIU Field Agent"
	welcome_text = "Your UIU field team has been deployed at the request of your liaison. Secure the incident, keep it quiet, and coordinate with your team lead."
	announcement_text = "A UIU field team has been authorized for deployment on site."

/datum/goi_asset/deployment/mcd_recovery_team
	id = "mcd_recovery_team"
	name = "MC&D Recovery Team"
	description = "Request an MC&D recovery team to deploy to your position: one lead and up to two recovery agents."
	groups = list(FACTION_MC_D)
	cost = 8
	max_members = 3
	leader_outfit = /decl/hierarchy/outfit/goi/mcd/leader
	member_outfit = /decl/hierarchy/outfit/goi/mcd/agent
	leader_id_type = /obj/item/card/id/mcd/lead
	member_id_type = /obj/item/card/id/mcd
	leader_role = "MC&D Recovery Lead"
	member_role = "MC&D Recovery Agent"
	welcome_text = "Your MC&D recovery team has been deployed at the request of your liaison. Secure valuable assets, protect the delegation, and coordinate with your team lead."
	announcement_text = "An MC&D recovery team has been authorized for deployment on site."

/datum/goi_asset/deployment/gr_loss_prevention_team
	id = "gr_loss_prevention_team"
	name = "Goldbaker-Reinz Loss Prevention Team"
	description = "Request a Goldbaker-Reinz loss prevention team to deploy to your position: one lead and up to two agents."
	groups = list(FACTION_GOLDBACKER_REINZ)
	cost = 8
	max_members = 3
	leader_outfit = /decl/hierarchy/outfit/goi/gr/leader
	member_outfit = /decl/hierarchy/outfit/goi/gr/agent
	leader_id_type = /obj/item/card/id/gr/lead
	member_id_type = /obj/item/card/id/gr
	leader_role = "Goldbaker-Reinz Loss Prevention Lead"
	member_role = "Goldbaker-Reinz Loss Prevention Agent"
	welcome_text = "Your Goldbaker-Reinz loss prevention team has been deployed at the request of your liaison. Protect corporate interests, recover assets, and coordinate with your team lead."
	announcement_text = "A Goldbaker-Reinz loss prevention team has been authorized for deployment on site."


/proc/goi_rep_job_title(group)
	switch(group)
		if(FACTION_UIU)
			return "Unusual Incidents Unit Liaison"
		if(FACTION_MC_D)
			return "Marshall, Carter, and Dark Liaison"
		if(FACTION_GOLDBACKER_REINZ)
			return "Goldbaker-Reinz Liaison"
	return "Global Occult Coalition Representative"

/datum/goi_asset_deployment
	var/asset_id = ""
	var/name = "GOI Field Team"
	var/group = null
	var/datum/goi_asset/deployment/template = null
	var/weakref/sponsor_ref = null
	var/turf/spawn_turf = null
	var/started_at = 0
	var/expires_at = 0
	var/max_members = 3
	var/joining = TRUE
	var/ended = FALSE
	var/paid = FALSE
	var/list/joined_members = list()

/datum/goi_asset_deployment/New(datum/goi_asset/deployment/template_type, new_group, mob/living/carbon/human/sponsor)
	template = template_type
	group = new_group
	if(template)
		asset_id = template.id
		name = template.name
		max_members = max(1, template.max_members)
	sponsor_ref = sponsor ? weakref(sponsor) : null
	started_at = world.time
	var/join_window = template ? template.join_window : 2 MINUTES
	expires_at = started_at + join_window
	joined_members = list()

/datum/goi_asset_deployment/proc/find_spawn_turf(mob/living/carbon/human/sponsor)
	var/turf/base = sponsor ? get_turf(sponsor) : null
	if(!base)
		var/atom/landmark = locate("start*Global Occult Coalition Representative")
		base = get_turf(landmark)
	if(!base)
		return null
	if(!base.density && !istype(base, /turf/space))
		return base
	for(var/turf/T in range(2, base))
		if(!T.density && !istype(T, /turf/space))
			return T
	return base

/datum/goi_asset_deployment/proc/begin(datum/controller/subsystem/goi_operations/ss, mob/living/carbon/human/sponsor, force = FALSE)
	if(!ss || !template || ended)
		return FALSE
	if(!force && ss.has_active_deployment(group))
		return FALSE
	spawn_turf = find_spawn_turf(sponsor)
	if(!spawn_turf)
		return FALSE
	paid = !force
	ss.active_deployments += src
	var/area/A = get_area(spawn_turf)
	var/area_name = A ? A.name : "the site"
	if(template.announcement_text)
		priority_announcement.Announce("[template.announcement_text] Location: [area_name].", "[group] Field Deployment")
	log_game("GOI Operations: [group] deployment [asset_id] opened at [area_name] ([spawn_turf.x],[spawn_turf.y],[spawn_turf.z]).")
	ss.record_event(ss.get_state(group), "[name] deployment authorized.")
	notify_ghosts()
	ss.update_ui()
	return TRUE

/datum/goi_asset_deployment/proc/resolve_sponsor()
	if(!sponsor_ref)
		return null
	var/mob/living/carbon/human/S = sponsor_ref.resolve()
	return istype(S) ? S : null

/datum/goi_asset_deployment/proc/get_member_count()
	var/count = 0
	var/list/remaining = list()
	for(var/weakref/W in joined_members)
		var/mob/M = W.resolve()
		if(istype(M) && !QDELETED(M))
			count++
			remaining += W
	joined_members = remaining
	return count

/datum/goi_asset_deployment/proc/get_live_member_count()
	var/count = 0
	for(var/weakref/W in joined_members)
		var/mob/M = W.resolve()
		if(istype(M) && !QDELETED(M) && M.stat != DEAD)
			count++
	return count

/datum/goi_asset_deployment/proc/is_member(mob/M)
	if(!M)
		return FALSE
	for(var/weakref/W in joined_members)
		var/mob/other = W.resolve()
		if(other == M)
			return TRUE
	return FALSE

/datum/goi_asset_deployment/proc/should_close()
	return joining && world.time >= expires_at

/datum/goi_asset_deployment/proc/notify_ghosts()
	if(!spawn_turf)
		return
	var/job_title = goi_rep_job_title(group)
	for(var/mob/O in GLOB.player_list)
		if(!O.client)
			continue
		if(!isobserver(O) && !isnewplayer(O))
			continue
		if(!O.MayRespawn())
			continue
		if(jobban_isbanned(O, job_title))
			continue
		var/link = "<a href='byond://?src=\ref[src];join=1'>(Join)</a>"
		var/follow = isobserver(O) ? ghost_follow_link(spawn_turf, O) : ""
		var/area/area_ref = get_area(spawn_turf)
		var/location_text = area_ref ? area_ref.name : "the site"
		var/suffix = ""
		if(length(follow))
			suffix = " ([follow])"
		to_chat(O, SPAN_NOTICE("A [name] for [group] has been requested at [location_text]. [link][suffix]"))

/datum/goi_asset_deployment/Topic(href, href_list)
	if(..())
		return
	if(href_list["join"])
		if(!usr)
			return
		try_join(usr, TRUE)

/datum/goi_asset_deployment/proc/try_join(mob/candidate, feedback = TRUE)
	if(!candidate)
		return FALSE
	if(ended || !joining)
		if(feedback)
			to_chat(candidate, SPAN_WARNING("That deployment is no longer accepting personnel."))
		return FALSE
	if(world.time >= expires_at)
		close_joining("Join window expired.")
		if(feedback)
			to_chat(candidate, SPAN_WARNING("That deployment's join window has closed."))
		return FALSE
	if(get_member_count() >= max_members)
		close_joining("Team full.")
		if(feedback)
			to_chat(candidate, SPAN_WARNING("That team is already full."))
		return FALSE
	if(!isobserver(candidate) && !isnewplayer(candidate))
		if(feedback)
			to_chat(candidate, SPAN_WARNING("You need to be an observer or new player to join a GOI field team."))
		return FALSE
	if(!candidate.MayRespawn())
		if(feedback)
			to_chat(candidate, SPAN_WARNING("You cannot join a GOI field team right now."))
		return FALSE
	var/job_title = goi_rep_job_title(group)
	if(jobban_isbanned(candidate, job_title))
		if(feedback)
			to_chat(candidate, SPAN_WARNING("You are banned from this GOI role."))
		return FALSE
	if(!template || !spawn_turf)
		return FALSE
	var/is_leader = (get_member_count() == 0)
	var/outfit_path = is_leader ? template.leader_outfit : template.member_outfit
	var/id_path = is_leader ? template.leader_id_type : template.member_id_type
	var/role = is_leader ? template.leader_role : template.member_role
	if(!outfit_path || !id_path)
		return FALSE
	var/candidate_key = candidate.ckey
	if(!candidate_key)
		return FALSE
	var/mob/living/carbon/human/H = new(spawn_turf)
	H.ckey = candidate_key
	if(!H.mind)
		H.mind = new /datum/mind(candidate_key)
		H.mind.current = H
	var/decl/hierarchy/outfit/outfit = outfit_by_type(outfit_path)
	if(outfit)
		dressup_human(H, outfit, TRUE)
	H.add_language(LANGUAGE_ENGLISH)
	H.job = role
	if(H.mind)
		H.mind.assigned_role = role
		H.mind.role_alt_title = null
		H.mind.special_role = role
	var/obj/item/card/id/W = H.GetIdCard()
	if(W)
		W.assignment = role
		H.set_id_info(W)
	joined_members += weakref(H)
	var/sponsor_name = "your GOI representative"
	var/mob/living/carbon/human/sponsor_mob = resolve_sponsor()
	if(sponsor_mob)
		sponsor_name = sponsor_mob.real_name
	to_chat(H, SPAN_NOTICE("<b>You are a [role] of [group].</b>"))
	to_chat(H, SPAN_NOTICE(template.welcome_text))
	to_chat(H, SPAN_NOTICE("Report to [sponsor_name] and coordinate with your team. Follow the rules and adminhelp if unsure."))
	if(is_leader)
		to_chat(H, SPAN_NOTICE("You are the team leader. Up to [max_members - 1] more team members may join shortly."))
	playsound(H, 'sounds/machines/chime.ogg', 40, 1)
	log_game("GOI Operations: [key_name(H)] joined [group] deployment [asset_id] as [role].")
	if(SSgoi_operations)
		var/datum/goi_faction_state/S = SSgoi_operations.get_state(group)
		if(S)
			SSgoi_operations.record_event(S, "[role] joined [name] deployment.")
		SSgoi_operations.update_ui()
	if(get_member_count() >= max_members)
		close_joining("Team full.")
	return TRUE

/datum/goi_asset_deployment/proc/close_joining(reason = "Join window expired.")
	if(!joining)
		return
	joining = FALSE
	var/datum/controller/subsystem/goi_operations/ss = SSgoi_operations
	log_game("GOI Operations: [group] deployment [asset_id] closed joining ([reason]).")
	if(get_member_count() <= 0)
		if(paid && ss)
			var/datum/goi_faction_state/S = ss.get_state(group)
			if(S && template)
				ss.add_favour(group, template.cost, "deployment refund [asset_id]")
				ss.record_event(S, "[name] deployment expired with no personnel; favour refunded.")
		end_deployment(reason)

/datum/goi_asset_deployment/proc/end_deployment(reason = "Deployment ended.")
	if(ended)
		return
	joining = FALSE
	ended = TRUE
	var/datum/controller/subsystem/goi_operations/ss = SSgoi_operations
	if(ss)
		ss.active_deployments -= src
		ss.update_ui()
	log_game("GOI Operations: [group] deployment [asset_id] ended ([reason]).")
	joined_members.Cut()


GLOBAL_LIST_INIT(goi_playable_groups, list(FACTION_GOC, FACTION_UIU, FACTION_MC_D, FACTION_GOLDBACKER_REINZ))

/proc/goi_notify(event_key, list/data = null)
	if(SSgoi_operations)
		SSgoi_operations.notify_event(event_key, data)

/proc/goi_group_for_job(datum/job/J)
	if(!J)
		return null
	if(istype(J, /datum/job/goirep/uiu))
		return FACTION_UIU
	if(istype(J, /datum/job/goirep/mcd))
		return FACTION_MC_D
	if(istype(J, /datum/job/goirep/gr))
		return FACTION_GOLDBACKER_REINZ
	if(istype(J, /datum/job/goirep))
		return FACTION_GOC
	return null

/proc/goi_group_for_mob(mob/living/carbon/human/H)
	if(!istype(H) || !H.mind)
		return null
	var/datum/job/J = H.mind.assigned_job
	if(!J && H.mind.assigned_role)
		J = SSjobs.get_by_title(H.mind.assigned_role)
	return goi_group_for_job(J)

/datum/goi_faction_state
	var/group
	var/favour = 2
	var/max_favour = 40
	var/datum/goi_objective/active_objective = null
	var/directive_started_at = 0
	var/sec_override_until = 0
	var/override_request_at = 0
	var/list/completed_objectives = list()
	var/completed_count = 0
	var/max_completed = 4
	var/last_objective_id = null
	var/list/asset_purchases = list()
	var/list/asset_last_used = list()
	var/list/recent_events = list()

/datum/goi_faction_state/New(new_group)
	group = new_group

SUBSYSTEM_DEF(goi_operations)
	name = "GOI Operations"
	wait = 10 SECONDS
	flags = SS_BACKGROUND
	var/list/datum/goi_faction_state/faction_states = list()
	var/list/datum/goi_asset_deployment/active_deployments = list()
	var/list/datum/goi_asset/asset_catalog = list()
	var/list/asset_catalog_by_id = list()
	var/round_active = FALSE
	var/max_active_deployments = 4
	var/directive_reroll_time = 20 MINUTES

/datum/controller/subsystem/goi_operations/Initialize()
	. = ..()
	build_asset_catalog()
	if(SSticker)
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(on_roundstart)))
	return

/datum/controller/subsystem/goi_operations/proc/build_asset_catalog()
	asset_catalog = list()
	asset_catalog_by_id = list()
	for(var/type in subtypesof(/datum/goi_asset))
		var/datum/goi_asset/A = new type()
		if(!A.id)
			continue
		asset_catalog += A
		asset_catalog_by_id[A.id] = A

/datum/controller/subsystem/goi_operations/proc/on_roundstart()
	reset_round_state()
	round_active = TRUE

/datum/controller/subsystem/goi_operations/proc/reset_round_state()
	for(var/datum/goi_asset_deployment/D in active_deployments.Copy())
		D.end_deployment("Round reset.")
	active_deployments.Cut()
	faction_states = list()
	for(var/group in GLOB.goi_playable_groups)
		faction_states[group] = new /datum/goi_faction_state(group)
	round_active = FALSE

/datum/controller/subsystem/goi_operations/proc/get_state(group)
	if(!group)
		return null
	var/datum/goi_faction_state/S = faction_states[group]
	if(!S)
		S = new /datum/goi_faction_state(group)
		faction_states[group] = S
	return S

/datum/controller/subsystem/goi_operations/proc/get_rep_mob(group)
	if(!group || !GLOB.player_list)
		return null
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(QDELETED(H) || H.stat == DEAD || !H.mind)
			continue
		if(goi_group_for_mob(H) == group)
			return H
	return null

/datum/controller/subsystem/goi_operations/proc/has_active_rep(group)
	return !isnull(get_rep_mob(group))

/datum/controller/subsystem/goi_operations/proc/get_mob_group(mob/M, include_assets = FALSE)
	if(!M)
		return null
	if(ishuman(M))
		var/rep_group = goi_group_for_mob(M)
		if(rep_group)
			return rep_group
	if(include_assets)
		for(var/datum/goi_asset_deployment/D in active_deployments)
			if(D.is_member(M))
				return D.group
	return null

/datum/controller/subsystem/goi_operations/proc/get_asset_group(mob/M)
	for(var/datum/goi_asset_deployment/D in active_deployments)
		if(D.is_member(M))
			return D.group
	return null

/datum/controller/subsystem/goi_operations/proc/on_rep_equipped(mob/living/carbon/human/H)
	var/group = goi_group_for_mob(H)
	if(!group)
		return
	var/datum/goi_faction_state/S = get_state(group)
	if(!S.active_objective)
		if(S.completed_count < S.max_completed)
			assign_objective(group, null, H)
		return
	send_objective_briefing(H, S, S.active_objective, TRUE)

/datum/controller/subsystem/goi_operations/proc/assign_objective(group, forced_id = null, mob/living/carbon/human/notify_mob = null)
	var/datum/goi_faction_state/S = get_state(group)
	if(!S)
		return null
	if(S.completed_count >= S.max_completed && !forced_id)
		return null
	var/list/pool = get_goi_objective_pool(group)
	if(!length(pool))
		return null
	var/list/candidates = list()
	for(var/type in pool)
		var/objective_id = initial(type:id)
		if(forced_id)
			if(objective_id == forced_id)
				candidates[type] = pool[type]
			continue
		if(objective_id == S.last_objective_id)
			continue
		if(objective_id in S.completed_objectives)
			continue
		candidates[type] = pool[type]
	if(!length(candidates) && !forced_id)
		for(var/type in pool)
			if(initial(type:id) != S.last_objective_id)
				candidates[type] = pool[type]
	if(!length(candidates))
		for(var/type in pool)
			candidates[type] = pool[type]
	var/chosen_type = pickweight(candidates)
	if(!chosen_type)
		return null
	var/datum/goi_objective/O = new chosen_type()
	O.on_start(src, S)
	S.active_objective = O
	S.directive_started_at = world.time
	record_event(S, "Directive assigned: [O.name].")
	log_game("GOI Operations: assigned directive '[O.id]' ([O.name]) to [group].")
	var/mob/living/carbon/human/rep = notify_mob ? notify_mob : get_rep_mob(group)
	if(rep)
		send_objective_briefing(rep, S, O, FALSE)
	update_ui()
	return O

/datum/controller/subsystem/goi_operations/proc/send_objective_briefing(mob/living/carbon/human/H, datum/goi_faction_state/S, datum/goi_objective/O, is_current = FALSE)
	if(!H || QDELETED(H) || !O)
		return
	var/briefing_type = is_current ? "ACTIVE" : "ASSIGNED"
	to_chat(H, SPAN_NOTICE("<b>GOI DIRECTIVE [briefing_type]: [O.name]</b>"))
	to_chat(H, SPAN_NOTICE("[O.description]"))
	to_chat(H, SPAN_NOTICE("Objective: [O.get_progress_text()]. Reward: [O.reward_favour] favour."))
	if(O.is_procurement())
		to_chat(H, SPAN_NOTICE("Open your GOI Operations uplink and use 'Turn In Held Item' while holding the requested item."))
	else
		to_chat(H, SPAN_NOTICE("Open your GOI Operations uplink to track progress."))
	playsound(H, 'sounds/machines/chime.ogg', 30, 1)

/datum/controller/subsystem/goi_operations/proc/complete_objective(group, datum/goi_objective/O)
	var/datum/goi_faction_state/S = get_state(group)
	if(!S || !O || S.active_objective != O)
		return FALSE
	O.completed = TRUE
	S.active_objective = null
	S.completed_objectives += O.id
	S.completed_count++
	S.last_objective_id = O.id
	var/mob/living/carbon/human/rep = get_rep_mob(group)
	var/favour_gain = O.reward_favour
	add_favour(group, favour_gain, "directive [O.id]")
	if(O.reward_relation && GLOB.goi_manager)
		GLOB.goi_manager.adjust_relation(group, O.reward_relation)
	record_event(S, "Directive complete: [O.name] (+[favour_gain] favour).")
	log_game("GOI Operations: [group] completed directive '[O.id]' ([O.name]); favour +[favour_gain], relation +[O.reward_relation].")
	if(rep)
		to_chat(rep, SPAN_GOOD("<b>GOI DIRECTIVE COMPLETE: [O.name]</b>"))
		to_chat(rep, SPAN_GOOD("Awarded [favour_gain] favour and [O.reward_relation] relation."))
	if(S.completed_count >= S.max_completed)
		if(rep)
			to_chat(rep, SPAN_NOTICE("No further directives will be assigned this shift."))
		update_ui()
		return TRUE
	assign_objective(group, null, rep)
	update_ui()
	return TRUE

/datum/controller/subsystem/goi_operations/proc/add_favour(group, amount, source = "unknown")
	var/datum/goi_faction_state/S = get_state(group)
	if(!S || !isnum(amount))
		return 0
	var/old = S.favour
	S.favour = clamp(S.favour + round(amount), 0, S.max_favour)
	if(S.favour != old)
		record_event(S, "Favour [S.favour > old ? "+" : ""][S.favour - old] ([source]).")
	update_ui()
	return S.favour

/datum/controller/subsystem/goi_operations/proc/spend_favour(group, amount)
	var/datum/goi_faction_state/S = get_state(group)
	if(!S || !isnum(amount) || amount < 0)
		return FALSE
	if(S.favour < amount)
		return FALSE
	S.favour -= amount
	update_ui()
	return TRUE

/datum/controller/subsystem/goi_operations/proc/record_event(datum/goi_faction_state/S, message)
	if(!S || !message)
		return
	S.recent_events += list(list("time" = time2text(world.time, "hh:mm:ss"), "message" = message))
	if(length(S.recent_events) > 8)
		S.recent_events.Cut(1, length(S.recent_events) - 8)

/datum/controller/subsystem/goi_operations/proc/notify_event(event_key, list/data = null)
	if(!round_active || !SSticker || !SSticker.HasRoundStarted())
		return
	if(!event_key)
		return
	for(var/group in GLOB.goi_playable_groups)
		var/datum/goi_faction_state/S = get_state(group)
		if(!S || !S.active_objective)
			continue
		if(!has_active_rep(group))
			continue
		S.active_objective.on_goi_event(src, S, event_key, data)

/datum/controller/subsystem/goi_operations/fire()
	if(!SSticker || !SSticker.HasRoundStarted())
		return
	if(!round_active)
		round_active = TRUE
	for(var/group in GLOB.goi_playable_groups)
		var/datum/goi_faction_state/S = get_state(group)
		if(!S)
			continue
		if(!has_active_rep(group))
			if(S.active_objective)
				S.active_objective.on_rep_absent(src, S)
			continue
		if(!S.active_objective)
			if(S.completed_count < S.max_completed)
				assign_objective(group)
			continue
		S.active_objective.poll(src, S)
	for(var/datum/goi_asset_deployment/D in active_deployments.Copy())
		if(D.should_close())
			D.close_joining("Join window expired.")
		else if(!D.joining && D.get_live_member_count() <= 0)
			D.end_deployment("All team members down.")

/datum/controller/subsystem/goi_operations/proc/has_active_deployment(group)
	for(var/datum/goi_asset_deployment/D in active_deployments)
		if(!D.ended && D.group == group && (D.joining || D.get_live_member_count() > 0))
			return TRUE
	return FALSE

/datum/controller/subsystem/goi_operations/proc/has_member_group(mob/M)
	return !isnull(get_mob_group(M, TRUE))

/datum/controller/subsystem/goi_operations/proc/get_catalog_assets_for_group(group)
	var/list/out = list()
	for(var/datum/goi_asset/A in asset_catalog)
		if(group in A.groups)
			out += A
	return out

/datum/controller/subsystem/goi_operations/proc/request_asset(mob/living/carbon/human/H, group, asset_id)
	var/datum/goi_faction_state/S = get_state(group)
	var/datum/goi_asset/A = asset_catalog_by_id[asset_id]
	if(!S || !A || !(group in A.groups))
		to_chat(H, SPAN_WARNING("That asset is not available."))
		return FALSE
	var/reason = A.get_block_reason(src, S, group, H)
	if(reason)
		to_chat(H, SPAN_WARNING(reason))
		return FALSE
	if(!spend_favour(group, A.cost))
		to_chat(H, SPAN_WARNING("Not enough favour."))
		return FALSE
	var/ok = A.deliver(src, S, H)
	if(!ok)
		add_favour(group, A.cost, "refund [A.id]")
		to_chat(H, SPAN_WARNING("Requisition failed and favour was refunded."))
		return FALSE
	S.asset_purchases[A.id] = (S.asset_purchases[A.id] || 0) + 1
	S.asset_last_used[A.id] = world.time
	record_event(S, "Requisitioned [A.name] (-[A.cost] favour).")
	log_game("GOI Operations: [group] rep [key_name(H)] requisitioned asset '[A.id]' ([A.name]) for [A.cost] favour.")
	update_ui()
	return TRUE

/datum/controller/subsystem/goi_operations/proc/turn_in_held_item(mob/living/carbon/human/H, group)
	var/datum/goi_faction_state/S = get_state(group)
	if(!S || !S.active_objective)
		to_chat(H, SPAN_WARNING("You have no active directive."))
		return FALSE
	if(!S.active_objective.is_procurement())
		to_chat(H, SPAN_WARNING("Your current directive does not accept hand-ins."))
		return FALSE
	var/obj/item/I = H.get_active_hand()
	if(!I)
		to_chat(H, SPAN_WARNING("Hold the requested item in your active hand."))
		return FALSE
	if(!S.active_objective.try_turn_in(src, S, I, H))
		to_chat(H, SPAN_WARNING("That item is not what your directive requests."))
		return FALSE
	update_ui()
	return TRUE

/datum/controller/subsystem/goi_operations/proc/update_ui()
	if(SStgui)
		SStgui.update_uis(src)

/client/proc/goi_grant_favour()
	set name = "GOI: Grant Favour"
	set category = "Admin"
	set desc = "Grant or remove favour for a Group of Interest."
	if(!check_rights(R_ADMIN) || !mob)
		return
	var/group = tgui_input_list(mob, "Group of Interest:", "GOI Favour", GLOB.goi_playable_groups)
	if(!group)
		return
	var/amount = tgui_input_number(mob, "Favour change (negative removes):", "GOI Favour", 5, 40, -40)
	if(isnull(amount) || !isnum(amount))
		return
	var/new_value = SSgoi_operations.add_favour(group, round(amount), "admin")
	log_and_message_staff("GOI: [usr.ckey] adjusted [group] favour by [round(amount)] (now [new_value]).")
	to_chat(mob, SPAN_NOTICE("[group] favour is now [new_value]."))

/client/proc/goi_assign_objective()
	set name = "GOI: Assign Objective"
	set category = "Admin"
	set desc = "Force-assign a directive to a Group of Interest."
	if(!check_rights(R_ADMIN) || !mob)
		return
	var/group = tgui_input_list(mob, "Group of Interest:", "GOI Objective", GLOB.goi_playable_groups)
	if(!group)
		return
	var/list/pool = get_goi_objective_pool(group)
	var/list/options = list("Auto")
	var/list/id_map = list()
	for(var/type in pool)
		var/objective_id = initial(type:id)
		var/objective_name = initial(type:name)
		options += "[objective_name] ([objective_id])"
		id_map["[objective_name] ([objective_id])"] = objective_id
	var/choice = tgui_input_list(mob, "Select directive:", "GOI Objective", options)
	if(!choice)
		return
	var/forced_id = (choice == "Auto") ? null : id_map[choice]
	var/datum/goi_faction_state/S = SSgoi_operations.get_state(group)
	if(S.active_objective)
		SSgoi_operations.record_event(S, "Directive replaced by admin.")
		S.active_objective = null
	var/datum/goi_objective/O = SSgoi_operations.assign_objective(group, forced_id)
	if(!O)
		to_chat(mob, SPAN_WARNING("No eligible directive could be assigned."))
		return
	log_and_message_staff("GOI: [usr.ckey] assigned directive [O.id] to [group].")
	to_chat(mob, SPAN_NOTICE("Assigned directive [O.name] ([O.id]) to [group]."))

/client/proc/goi_complete_objective()
	set name = "GOI: Complete Objective"
	set category = "Admin"
	set desc = "Complete the active directive for a Group of Interest."
	if(!check_rights(R_ADMIN) || !mob)
		return
	var/group = tgui_input_list(mob, "Group of Interest:", "GOI Objective", GLOB.goi_playable_groups)
	if(!group)
		return
	var/datum/goi_faction_state/S = SSgoi_operations.get_state(group)
	if(!S || !S.active_objective)
		to_chat(mob, SPAN_WARNING("No active directive for [group]."))
		return
	var/datum/goi_objective/O = S.active_objective
	if(!SSgoi_operations.complete_objective(group, O))
		to_chat(mob, SPAN_WARNING("Unable to complete directive."))
		return
	log_and_message_staff("GOI: [usr.ckey] completed directive [O.id] for [group].")
	to_chat(mob, SPAN_NOTICE("Completed directive [O.name] for [group]."))

/client/proc/goi_reset_operations()
	set name = "GOI: Reset Operations"
	set category = "Admin"
	set desc = "Reset GOI favours, directives, cooldowns, and active deployments."
	if(!check_rights(R_ADMIN) || !mob)
		return
	if(tgui_alert(mob, "Reset all GOI operation state for this round?", "GOI Reset", list("Reset", "Cancel")) != "Reset")
		return
	SSgoi_operations.reset_round_state()
	SSgoi_operations.round_active = TRUE
	log_and_message_staff("GOI: [usr.ckey] reset GOI operations state.")
	to_chat(mob, SPAN_NOTICE("GOI operations state reset."))

/client/proc/goi_force_asset()
	set name = "GOI: Force Asset Deployment"
	set category = "Admin"
	set desc = "Force a specific GOI asset without favour or alert checks."
	if(!check_rights(R_ADMIN) || !mob)
		return
	var/group = tgui_input_list(mob, "Group of Interest:", "GOI Asset", GLOB.goi_playable_groups)
	if(!group)
		return
	var/list/assets = SSgoi_operations.get_catalog_assets_for_group(group)
	var/list/names = list()
	var/list/map = list()
	for(var/datum/goi_asset/A in assets)
		var/label = "[A.name] ([A.id], [A.cost] favour)"
		names += label
		map[label] = A
	if(!length(names))
		to_chat(mob, SPAN_WARNING("No assets available for [group]."))
		return
	var/choice = tgui_input_list(mob, "Select asset:", "GOI Asset", names)
	if(!choice)
		return
	var/datum/goi_asset/A = map[choice]
	var/datum/goi_faction_state/S = SSgoi_operations.get_state(group)
	if(!A.deliver(SSgoi_operations, S, mob, TRUE))
		to_chat(mob, SPAN_WARNING("Asset delivery failed."))
		return
	log_and_message_staff("GOI: [usr.ckey] force-delivered asset [A.id] for [group].")
	to_chat(mob, SPAN_NOTICE("Force-delivered [A.name] for [group]."))


/obj/item/device/goi_uplink
	name = "GOI liaison uplink"
	desc = "A secure encrypted terminal for communication with your Group of Interest."
	icon = 'icons/obj/device.dmi'
	icon_state = "eftpos"
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_DATA = 3, TECH_MAGNET = 2)

/obj/item/device/goi_uplink/attack_self(mob/user)
	open_uplink(user)
	return TRUE

/obj/item/device/goi_uplink/proc/open_uplink(mob/living/carbon/human/user)
	if(!ishuman(user))
		return
	if(!goi_group_for_mob(user))
		to_chat(user, SPAN_WARNING("This uplink is keyed to a Group of Interest representative."))
		return
	if(!SSgoi_operations)
		return
	SSgoi_operations.tgui_interact(user)

/mob/living/carbon/human/verb/goi_operations()
	set name = "GOI Operations"
	set category = "IC"
	set desc = "Open your Group of Interest liaison uplink."
	if(!goi_group_for_mob(src))
		to_chat(src, SPAN_WARNING("You are not a Group of Interest representative."))
		return
	if(!SSgoi_operations)
		return
	SSgoi_operations.tgui_interact(src)

/datum/controller/subsystem/goi_operations/tgui_state(mob/user)
	return GLOB.always_tgui_state

/datum/controller/subsystem/goi_operations/tgui_interact(mob/user, datum/tgui/ui)
	if(!ishuman(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "GoiOperations", "GOI Operations")
		ui.open()

/datum/controller/subsystem/goi_operations/tgui_data(mob/user)
	var/list/data = list()
	var/group = ishuman(user) ? goi_group_for_mob(user) : null
	if(!group)
		data["error"] = "Unknown liaison identity."
		return data
	var/datum/goi_faction_state/S = get_state(group)
	data["group"] = group
	data["relation"] = GLOB.goi_manager ? GLOB.goi_manager.get_relation(group) : 0
	data["favour"] = S.favour
	data["max_favour"] = S.max_favour
	data["completed_count"] = S.completed_count
	data["max_completed"] = S.max_completed
	data["security_tag"] = scp_current_security_tag()
	var/obj/item/held = ishuman(user) ? user.get_active_hand() : null
	data["held_item"] = held ? held.name : null
	data["objective"] = null
	if(S.active_objective)
		var/datum/goi_objective/O = S.active_objective
		var/percent = O.target > 0 ? clamp(round(O.progress / O.target * 100), 0, 100) : 0
		var/reroll_ready = S.directive_started_at > 0 && (world.time - S.directive_started_at) >= directive_reroll_time
		var/reroll_seconds = S.directive_started_at > 0 ? max(0, round((S.directive_started_at + directive_reroll_time - world.time) / (1 SECONDS))) : 0
		data["objective"] = list(
			"id" = O.id,
			"name" = O.name,
			"description" = O.description,
			"progress" = O.progress,
			"target" = O.target,
			"percent" = percent,
			"progress_text" = O.get_progress_text(),
			"reward_favour" = O.reward_favour,
			"reward_relation" = O.reward_relation,
			"procurement" = O.is_procurement(),
			"reroll_ready" = reroll_ready,
			"reroll_seconds" = reroll_seconds,
		)
	var/list/assets = list()
	for(var/datum/goi_asset/A in get_catalog_assets_for_group(group))
		assets += list(A.get_ui_data(src, S, group, user))
	data["assets"] = assets
	var/list/deployments = list()
	for(var/datum/goi_asset_deployment/D in active_deployments)
		if(D.group != group || D.ended)
			continue
		var/seconds_left = max(0, round((D.expires_at - world.time) / (1 SECONDS)))
		var/area/A = D.spawn_turf ? get_area(D.spawn_turf) : null
		deployments += list(list(
			"asset_id" = D.asset_id,
			"name" = D.name,
			"joining" = D.joining,
			"members" = D.get_member_count(),
			"max_members" = D.max_members,
			"seconds_left" = seconds_left,
			"location" = A ? A.name : "Unknown",
		))
	data["deployments"] = deployments
	data["events"] = S.recent_events.Copy()
	return data

/datum/controller/subsystem/goi_operations/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/group = goi_group_for_mob(H)
	if(!group)
		to_chat(H, SPAN_WARNING("You are not a Group of Interest representative."))
		return TRUE
	switch(action)
		if("request_override")
			var/datum/goi_faction_state/S = get_state(group)
			var/datum/goi_asset/A = asset_catalog_by_id[params["asset_id"]]
			if(!S || !A || !istype(A, /datum/goi_asset/deployment) || !(group in A.groups))
				to_chat(H, SPAN_WARNING("That deployment cannot be overridden."))
				return TRUE
			if(S.sec_override_until > world.time)
				to_chat(H, SPAN_NOTICE("A security override is already active for [round((S.sec_override_until - world.time) / (1 SECONDS))]s."))
				return TRUE
			if(world.time < S.override_request_at + 1 MINUTES)
				to_chat(H, SPAN_WARNING("You must wait before requesting another override."))
				return TRUE
			if(!A.is_security_locked(src, S, group))
				to_chat(H, SPAN_NOTICE("The security lock on [A.name] is not currently active."))
				return TRUE
			var/client/admin_client = null
			for(var/client/C in GLOB.admins)
				if(!C || !C.mob || !C.holder || !(C.holder.rights & R_ADMIN))
					continue
				if(C.is_afk())
					continue
				admin_client = C
				break
			if(!admin_client)
				to_chat(H, SPAN_WARNING("No active administrators are available to review the override request."))
				return TRUE
			S.override_request_at = world.time
			record_event(S, "[H.real_name] requested a security override for [A.name].")
			log_and_message_staff("GOI: [key_name(H)] requested a security override for [A.name] ([group]).")
			var/choice = tgui_alert(admin_client.mob, "[key_name(H)] ([group]) requests a security-lock override to deploy [A.name] at [capitalize(scp_current_security_tag())]. Allow?", "GOI Security Override Request", list("Allow", "Deny"))
			if(choice == "Allow")
				S.sec_override_until = world.time + 5 MINUTES
				record_event(S, "Security override authorized for [A.name] (5 minutes).")
				log_and_message_staff("GOI: [admin_client.ckey] authorized a security override for [H.real_name] ([group]) to deploy [A.name].")
				log_game("GOI Operations: [group] security override authorized by [admin_client.ckey] for [A.id] until [time2text(world.time + 5 MINUTES, "hh:mm:ss")].")
				to_chat(H, SPAN_NOTICE("An administrator authorized the security override for [A.name] (5 minutes)."))
			else
				record_event(S, "Security override request for [A.name] denied.")
				log_and_message_staff("GOI: [admin_client.ckey] denied a security override for [H.real_name] ([group]) to deploy [A.name].")
				to_chat(H, SPAN_WARNING("An administrator denied the security override for [A.name]."))
			update_ui()
			return TRUE
		if("reroll_directive")
			var/datum/goi_faction_state/S = get_state(group)
			if(!S || !S.active_objective)
				to_chat(H, SPAN_WARNING("You have no active directive to reroll."))
				return TRUE
			if(S.directive_started_at <= 0 || (world.time - S.directive_started_at) < directive_reroll_time)
				to_chat(H, SPAN_WARNING("The directive reroll timer has not elapsed yet."))
				return TRUE
			var/datum/goi_objective/old_objective = S.active_objective
			S.last_objective_id = old_objective.id
			S.active_objective = null
			S.directive_started_at = 0
			record_event(S, "Directive rerolled: [old_objective.name].")
			log_game("GOI Operations: [group] rerolled directive '[old_objective.id]' ([old_objective.name]).")
			var/datum/goi_objective/new_objective = assign_objective(group, null, H)
			if(!new_objective)
				to_chat(H, SPAN_WARNING("No replacement directive could be assigned."))
			return TRUE
		if("requisition")
			var/asset_id = params["asset_id"]
			if(asset_id)
				request_asset(H, group, asset_id)
			return TRUE
		if("turn_in")
			turn_in_held_item(H, group)
			return TRUE
		if("refresh")
			update_ui()
			return TRUE
	return FALSE
