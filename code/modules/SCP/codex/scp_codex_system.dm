

#define CODEX_LOCKED 0
#define CODEX_BASIC 1
#define CODEX_DETAILED 2
#define CODEX_FULL 3

/datum/codex_entry
	var/id
	var/name = "Unknown"
	var/classification = "Unknown"
	var/description = "DATA NOT YET COLLECTED"
	var/lore = "ADDITIONAL DATA CLASSIFIED"
	var/containment_procedures = "CONTAINMENT PROTOCOLS UNKNOWN"
	var/threat_level = "UNKNOWN"

// ---------------------------------------------------------------------------

/datum/codex_manager
	var/list/datum/codex_entry/entries = list()
	// ckey -> entry_id -> unlock level
	var/list/player_codexes = list()

/datum/codex_manager/New()
	initialize_entries()

/datum/codex_manager/proc/initialize_entries()
	entries["173"] = new /datum/codex_entry/scp173
	entries["096"] = new /datum/codex_entry/scp096
	entries["106"] = new /datum/codex_entry/scp106
	entries["049"] = new /datum/codex_entry/scp049
	entries["999"] = new /datum/codex_entry/scp999
	entries["035"] = new /datum/codex_entry/scp035
	entries["457"] = new /datum/codex_entry/scp457
	entries["939"] = new /datum/codex_entry/scp939
	entries["914"] = new /datum/codex_entry/scp914
	entries["113"] = new /datum/codex_entry/scp113
	entries["500"] = new /datum/codex_entry/scp500
	entries["294"] = new /datum/codex_entry/scp294
	entries["012"] = new /datum/codex_entry/scp012
	entries["151"] = new /datum/codex_entry/scp151
	entries["216"] = new /datum/codex_entry/scp216
	entries["066"] = new /datum/codex_entry/scp066
	entries["082"] = new /datum/codex_entry/scp082
	entries["912"] = new /datum/codex_entry/scp912
	entries["343"] = new /datum/codex_entry/scp343
	entries["247"] = new /datum/codex_entry/scp247
	entries["1507"] = new /datum/codex_entry/scp1507
	entries["131"] = new /datum/codex_entry/scp131
	entries["263"] = new /datum/codex_entry/scp263
	entries["347"] = new /datum/codex_entry/scp347
	entries["527"] = new /datum/codex_entry/scp527
	entries["513"] = new /datum/codex_entry/scp513
	entries["895"] = new /datum/codex_entry/scp895
	entries["XXXX"] = new /datum/codex_entry/scpXXXX
	entries["017"] = new /datum/codex_entry/scp017
	entries["078"] = new /datum/codex_entry/scp078
	entries["080"] = new /datum/codex_entry/scp080
	entries["087"] = new /datum/codex_entry/scp087
	entries["105"] = new /datum/codex_entry/scp105
	entries["1048"] = new /datum/codex_entry/scp1048
	entries["1128"] = new /datum/codex_entry/scp1128
	entries["1471"] = new /datum/codex_entry/scp1471
	entries["1499"] = new /datum/codex_entry/scp1499
	entries["1981"] = new /datum/codex_entry/scp1981
	entries["3199"] = new /datum/codex_entry/scp3199
	entries["458"] = new /datum/codex_entry/scp458
	entries["714"] = new /datum/codex_entry/scp714
	entries["966"] = new /datum/codex_entry/scp966
	entries["280"] = new /datum/codex_entry/scp280
	entries["073"] = new /datum/codex_entry/scp073
	entries["076"] = new /datum/codex_entry/scp076
	entries["178"] = new /datum/codex_entry/scp178
	entries["408"] = new /datum/codex_entry/scp408
	entries["008"] = new /datum/codex_entry/scp008
	entries["013"] = new /datum/codex_entry/scp013
	entries["427"] = new /datum/codex_entry/scp427
	entries["529"] = new /datum/codex_entry/scp529
	entries["2020"] = new /datum/codex_entry/scp2020
	entries["2343"] = new /datum/codex_entry/scp2343
	entries["2398"] = new /datum/codex_entry/scp2398
	entries["2427-3"] = new /datum/codex_entry/scp2427_3
	entries["3008"] = new /datum/codex_entry/scp3008
	entries["3349"] = new /datum/codex_entry/scp3349
	entries["420-J"] = new /datum/codex_entry/scp420j
	entries["5000"] = new /datum/codex_entry/scp5000
	entries["399"] = new /datum/codex_entry/scp399
	entries["1102-RU"] = new /datum/codex_entry/scp1102

// Global entry point -- any system can report a discovery.
/proc/codex_discover(ckey, designation, level = CODEX_BASIC, source = "unknown", mob/discoverer = null)
	if(!SSscp_codex || !SSscp_codex.manager)
		return FALSE
	return SSscp_codex.manager.unlock_entry_for_player(ckey, designation, level, source, discoverer)

/datum/codex_manager/proc/get_player_codex(ckey)
	if(!(ckey in player_codexes))
		player_codexes[ckey] = list()
	return player_codexes[ckey]

/datum/codex_manager/proc/unlock_entry_for_player(ckey, designation, level = CODEX_BASIC, source = "unknown", mob/discoverer = null)
	if(!ckey || !entries[designation])
		return FALSE
	var/player_state = get_player_codex(ckey)[designation] || CODEX_LOCKED
	if(player_state >= level)
		return FALSE
	get_player_codex(ckey)[designation] = level
	log_game("Codex: Player [ckey] unlocked SCP-[designation] to level [level] via [source]")
	return TRUE

/datum/codex_manager/proc/get_player_progress(ckey)
	var/list/progress = list()
	var/unlocked = 0
	for(var/desg in entries)
		var/state = get_player_codex(ckey)[desg] || CODEX_LOCKED
		if(state > CODEX_LOCKED)
			unlocked++
	progress["unlocked"] = unlocked
	progress["total"] = entries.len
	return progress

/datum/codex_manager/proc/get_entry_display(ckey, designation)
	if(!entries[designation])
		return null
	var/datum/codex_entry/entry = entries[designation]
	var/state = get_player_codex(ckey)[designation] || CODEX_LOCKED
	var/list/data = list(
		"id" = entry.id,
		"name" = state >= CODEX_BASIC ? entry.name : "SCP-???",
		"classification" = state >= CODEX_BASIC ? entry.classification : "UNKNOWN",
		"threat_level" = state >= CODEX_BASIC ? entry.threat_level : "UNKNOWN",
		"unlock_state" = state,
		"description" = state >= CODEX_DETAILED ? entry.description : "DATA NOT YET COLLECTED",
		"containment_procedures" = state >= CODEX_FULL ? entry.containment_procedures : "CONTAINMENT PROTOCOLS CLASSIFIED",
		"lore" = state >= CODEX_FULL ? entry.lore : "ADDITIONAL DATA CLASSIFIED"
	)
	var/next_unlock = "Fully documented."
	switch(state)
		if(CODEX_LOCKED)
			next_unlock = "Examine, scan or research SCP-[entry.id] to begin your dossier."
		if(CODEX_BASIC)
			next_unlock = "Complete a procedure or observation to unlock Detailed data."
		if(CODEX_DETAILED)
			next_unlock = "Reach Basic research tier and complete a procedure to unlock containment procedures and lore."
	data["next_unlock"] = next_unlock
	if(state >= CODEX_DETAILED)
		var/list/extra = list()
		if(GLOB.scp_research_tracker)
			var/datum/scp_research/R = GLOB.scp_research_tracker.get_research(designation)
			if(R)
				extra += "Research tier: [R.research_level]."
				extra += "Containment rating: [R.containment_rating]."
				extra += "Recorded breaches: [R.times_breached]."
				extra += "Current status: [R.containment_status == SCP_BREACHED ? "BREACHED" : "CONTAINED"]."
		if(SSscp_personality)
			var/list/traits = SSscp_personality.get_traits_data(designation)
			if(islist(traits) && length(traits))
				extra += "Behavioral anomalies on record: [length(traits)]."
		if(SSbreach_aftermath)
			for(var/id in SSbreach_aftermath.active_aftermaths)
				var/list/a = SSbreach_aftermath.active_aftermaths[id]
				if(a["scp_id"] == designation)
					extra += "ACTIVE AFTERMATH: structural damage [a["structural_damage"]], contamination [a["contamination_level"]], casualties [a["personnel_casualties"]]."
					break
		if(length(extra))
			data["description"] = "[data["description"]]<br><br><b>Live Dossier:</b> [jointext(extra, " ")]"
	return data

/datum/codex_manager/proc/get_list_data(ckey)
	var/list/out = list()
	for(var/desg in entries)
		var/list/d = get_entry_display(ckey, desg)
		out += list(d)
	return out

// ---------------------------------------------------------------------------
// Codex entry content (Foundation-19 SCPs)

/datum/codex_entry/scp173
	id = "173"
	name = "SCP-173"
	classification = "Euclid"
	description = "A concrete sculpture that moves when unobserved. Extremely hostile when moving."
	containment_procedures = "Maintain direct line of sight at all times. Never enter containment alone. Blink in coordinated teams."
	threat_level = "High"
	lore = "Believed to be of anomalous origin. First contained in 1993. Responsible for multiple containment breaches."

/datum/codex_entry/scp096
	id = "096"
	name = "SCP-096"
	classification = "Euclid"
	description = "A tall humanoid that becomes violently enraged when its face is viewed."
	containment_procedures = "Keep face covered at all times. Do not allow visual contact with facial features."
	threat_level = "Extreme"
	lore = "Origin unknown. Capable of pursuit across any distance once triggered."

/datum/codex_entry/scp106
	id = "106"
	name = "SCP-106"
	classification = "Keter"
	description = "A corroded elderly humanoid that passes through matter and drags victims into a pocket dimension."
	containment_procedures = "Containment requires constant monitoring. Femur breaker protocol for recontainment."
	threat_level = "Keter"
	lore = "Its motives are unknown. Its domain defies conventional mapping."

/datum/codex_entry/scp049
	id = "049"
	name = "SCP-049"
	classification = "Euclid"
	description = "A plague doctor humanoid that seeks to 'cure' the Pestilence, converting victims into 049-2 instances."
	containment_procedures = "Standard humanoid containment. All interaction recorded. No surgical instruments permitted."
	threat_level = "Euclid"
	lore = "Cooperative in interviews. Obsessed with a disease only it can perceive."

/datum/codex_entry/scp999
	id = "999"
	name = "SCP-999"
	classification = "Safe"
	description = "A friendly orange slime that induces euphoria on contact. Zero hostile potential."
	containment_procedures = "Free play permitted. Feed twice daily. Do not expose to SCP-682."
	threat_level = "None"
	lore = "Site morale asset. Possibly the most beloved anomaly on-site."

/datum/codex_entry/scp035
	id = "035"
	name = "SCP-035"
	classification = "Keter"
	description = "A porcelain comedy mask that possesses any human who wears it, corroding the host over time."
	containment_procedures = "Sealed in a locked containment box. Two guards minimum at all times."
	threat_level = "Keter"
	lore = "Highly intelligent and persuasive. Has escaped multiple times through manipulation alone."

/datum/codex_entry/scp457
	id = "457"
	name = "SCP-457"
	classification = "Keter"
	description = "A sentient flame that grows by consuming fuel. Spreads if uncontained."
	containment_procedures = "Fuel-starved containment chamber. Absolute prohibition of flammables in the chamber."
	threat_level = "Keter"
	lore = "Reacts to fuel sources within line of sight. Grows exponentially when fed."

/datum/codex_entry/scp939
	id = "939"
	name = "SCP-939"
	classification = "Keter"
	description = "Eyeless pack predators that hunt by sound and mimic the voices of their victims."
	containment_procedures = "Sound-dampened chamber. Min-20 personnel for containment operations."
	threat_level = "Keter"
	lore = "Blind. Their lure is the voices of the dead."

/datum/codex_entry/scp914
	id = "914"
	name = "SCP-914"
	classification = "Safe"
	description = "A massive clockwork refinement machine with settings from Rough to Very Fine."
	containment_procedures = "Operation requires Level 3 science clearance. No living input permitted."
	threat_level = "None (indirect)"
	lore = "Output unpredictability is the primary hazard. Documented recipes remain incomplete."

/datum/codex_entry/scp113
	id = "113"
	name = "SCP-113"
	classification = "Safe"
	description = "A red quartz object that swaps the sex of whoever touches it with bare skin."
	containment_procedures = "Handle with insulated gloves only. Bare-hand contact triggers transmutation."
	threat_level = "Low"
	lore = "Repeated exposures carry compounding risk of fatal transformation."

/datum/codex_entry/scp500
	id = "500"
	name = "SCP-500"
	classification = "Safe"
	description = "A pill bottle containing pills that cure all known diseases and anomalous afflictions."
	containment_procedures = "Pills are irreplaceable. Dispensation requires dual Level 3 authorization."
	threat_level = "None"
	lore = "Finite supply. Every pill spent is a pill gone forever."

/datum/codex_entry/scpXXXX
	id = "XXXX"
	name = "SCP-XXXX"
	classification = "Safe"
	description = "Twelve grams of an anomalous Cannabis Sativa strain in a resealable plastic bag labeled 'A taste of the divine'. Ingestion by any route induces roughly ten hours of Christian-themed psychosis in the subject."
	containment_procedures = "Stored in a standard OCL1x1x1 containment locker in cold storage. The magnetic key is held by the current Containment Overseer. Testing is to be done monthly at most, and only half a gram per test subject. Burning the herb indoors is prohibited. Chief Researcher Goddard is not to be allowed access to SCP-XXXX within or without a test."
	threat_level = "Low"
	lore = "Recovered from The Church of St. Fiacre after the congregation sang 'Angels We Have Heard On High' for six hours straight. An MTF operative was affected despite being entirely deaf. Subjects report the guidance of a Christian religious figure - the prophet Jesus, the prophet Moses, God the Father, God the Son, God the Holy Spirit, The Godhead, or American rapper Jelly Roll. Subjects do not stand by any statements made during the effects of SCP-XXXX."

/datum/codex_entry/scp294
	id = "294"
	name = "SCP-294"
	classification = "Safe"
	description = "A coffee machine that dispenses any liquid requested by name."
	containment_procedures = "Level 2 access. Do not request unknown or dangerous substances."
	threat_level = "Low"
	lore = "Requests beyond liquids have... consequences."

/datum/codex_entry/scp012
	id = "012"
	name = "SCP-012"
	classification = "Euclid"
	description = "An incomplete musical composition written in blood that compels viewers to complete it with their own flesh."
	containment_procedures = "Sealed in a locked safe. Memetic handlers only."
	threat_level = "Euclid"
	lore = "Recovered from a dig site. The composition is mathematically impossible."

/datum/codex_entry/scp151
	id = "151"
	name = "SCP-151"
	classification = "Safe"
	description = "A painting that induces the sensation of drowning in those who view it."
	containment_procedures = "Keep covered. Uncover only for authorized viewing sessions."
	threat_level = "Low"
	lore = "The water in the painting is deeper than the frame."

/datum/codex_entry/scp216
	id = "216"
	name = "SCP-216"
	classification = "Safe"
	description = "A safe with a combination lock whose interior contains different objects per combination."
	containment_procedures = "Standard secure storage. Log all combinations used."
	threat_level = "Low"
	lore = "Dimensional interior mapping is an ongoing research priority."

/datum/codex_entry/scp066
	id = "066"
	name = "SCP-066"
	classification = "Euclid"
	description = "A mass of yarn that plays music and occasionally produces a deafening tone."
	containment_procedures = "Soundproof containment. Noise events are site-wide audio hazards."
	threat_level = "Euclid"
	lore = "It says 'Eric'. We do not know who Eric is."

/datum/codex_entry/scp082
	id = "082"
	name = "SCP-082"
	classification = "Euclid"
	description = "A friendly giant with an appetite for human flesh -- cheerful until he's hungry."
	containment_procedures = "Apartment-suite containment with regular meals. Never let him go hungry."
	threat_level = "Euclid"
	lore = "Sociable and polite. Requests that you call him 'Fernand'."

/datum/codex_entry/scp912
	id = "912"
	name = "SCP-912"
	classification = "Safe"
	description = "A disembodied SWAT armor that enforces law enforcement protocols autonomously."
	containment_procedures = "Standard storage. Do not present it with perceived criminal activity."
	threat_level = "Low"
	lore = "It believes it is a police officer. It is extremely committed to this."

/datum/codex_entry/scp343
	id = "343"
	name = "SCP-343"
	classification = "Safe"
	description = "A elderly man claiming to be God. Reality-defying capabilities, appears uncontainable."
	containment_procedures = "Open containment. He stays because he wishes to. Be polite."
	threat_level = "Unknown"
	lore = "Walked through the containment wall. We no longer try."

/datum/codex_entry/scp247
	id = "247"
	name = "SCP-247"
	classification = "Euclid"
	description = "A Bengal tiger that appears to all human observers as an innocent house cat."
	containment_procedures = "Feeding via remote systems. Personnel are NOT to enter the enclosure."
	threat_level = "Euclid"
	lore = "Non-human observers (cameras) see the truth. Cameras do not un-see it for you. It purrs and accepts affection before it strikes."

/datum/codex_entry/scp1507
	id = "1507"
	name = "SCP-1507"
	classification = "Euclid"
	description = "Thirty pink plastic lawn flamingos that move and behave like living flamingos, without ever vocalizing."
	containment_procedures = "Open-air enclosure. Only PoI-1507 or a recorded handler voice may safely approach; keep instances out of the rain."
	threat_level = "Euclid"
	lore = "Territorial and fiercely protective of their handler. Their plastic beaks and wings are sharp enough to have stabbed a man to death."

/datum/codex_entry/scp131
	id = "131"
	name = "SCP-131"
	classification = "Safe"
	description = "Two friendly teardrop-shaped eye pods that bond with personnel and warn of danger."
	containment_procedures = "Free roaming permitted. They know where the eyes should be."
	threat_level = "None"
	lore = "They stare unblinking at SCP-173 when its friend is nearby. Somehow, this helps."

/datum/codex_entry/scp263
	id = "263"
	name = "SCP-263"
	classification = "Euclid"
	description = "A game show television that punishes incorrect answers."
	containment_procedures = "Research chamber only. Do not answer wrong."
	threat_level = "Euclid"
	lore = "The show must go on."

/datum/codex_entry/scp347
	id = "347"
	name = "SCP-347"
	classification = "Euclid"
	description = "An invisible woman. Contentment-based containment -- social interaction keeps her home."
	containment_procedures = "Regular conversation visits. Low contentment leads to wandering."
	threat_level = "Low"
	lore = "Known as 'Claude Rains'. Thermal imaging partially reveals her."

/datum/codex_entry/scp527
	id = "527"
	name = "SCP-527"
	classification = "Safe"
	description = "Mr. Fish -- an ordinary man with a fish head. Entirely cooperative."
	containment_procedures = "Standard humanoid apartment. He prefers the kitchen."
	threat_level = "None"
	lore = "He would like you to know that he is, in fact, Mr. Fish."

/datum/codex_entry/scp513
	id = "513"
	name = "SCP-513"
	classification = "Euclid"
	description = "A cowbell whose ringing summons a gaunt stalker that torments the hearer."
	containment_procedures = "Soundproof containment. Accidental ringing is a site-wide emergency."
	threat_level = "Euclid"
	lore = "Once you hear it, it is already behind you."

/datum/codex_entry/scp895
	id = "895"
	name = "SCP-895"
	classification = "Euclid"
	description = "An oak coffin that projects horrific imagery through camera feeds near it."
	containment_procedures = "No cameras in or near the containment room. Off-camera handling only."
	threat_level = "Euclid"
	lore = "The images worsen with exposure. Do not watch."

// ---------------------------------------------------------------------------
// Subsystem + persistence

SUBSYSTEM_DEF(scp_codex)
	name = "SCP Codex"
	flags = SS_NO_FIRE
	var/datum/codex_manager/manager

/datum/controller/subsystem/scp_codex/Initialize()
	manager = new
	load_codex()
	return ..()

/datum/controller/subsystem/scp_codex/proc/load_codex()
	var/filename = "data/scp_codex.json"
	if(!fexists(filename))
		return
	var/json_data = file2text(filename)
	if(!rustg_json_is_valid(json_data))
		return
	var/list/data = json_decode(json_data)
	if(data && data["player_codexes"])
		manager.player_codexes = data["player_codexes"]
	log_game("Codex: loaded [manager.player_codexes.len] player codex records")

/datum/controller/subsystem/scp_codex/proc/save_codex()
	var/list/data = list("player_codexes" = manager.player_codexes)
	var/result = rustg_file_write(json_encode(data), "data/scp_codex.json")
	if(result && result != "ok" && result != "true") // rust_g returns "" on success in the shipped dll build
		log_game("Codex: save error [result]")

/datum/controller/subsystem/scp_codex/Shutdown()
	save_codex()
	return ..()

// Convenience hooks called from research systems.
/proc/codex_on_first_examine(mob/examinee, designation)
	if(!examinee?.ckey || !SSscp_codex?.manager)
		return
	SSscp_codex.manager.unlock_entry_for_player(examinee.ckey, designation, CODEX_BASIC, "visual observation", examinee)

/proc/codex_on_test(designation, mob/researcher, level = CODEX_DETAILED)
	if(!researcher?.ckey || !SSscp_codex?.manager)
		return
	SSscp_codex.manager.unlock_entry_for_player(researcher.ckey, designation, level, "controlled testing", researcher)

/proc/codex_on_breach(designation, mob/witness)
	if(!SSscp_codex?.manager)
		return
	if(witness?.ckey)
		SSscp_codex.manager.unlock_entry_for_player(witness.ckey, designation, CODEX_BASIC, "breach observation", witness)

// ---------------------------------------------------------------------------
// Additional anomaly codex entries (Phase 3 coverage)
// ---------------------------------------------------------------------------

/datum/codex_entry/scp017
	id = "017"
	name = "SCP-017"
	classification = "Keter"
	description = "A shadow-like entity that animates clothing and consumes living matter on contact."
	containment_procedures = "Keep the chamber brightly lit with no shadowed alcoves. Light-based containment is mandatory."
	threat_level = "Keter"
	lore = "Manifests as a dark, shambling void when unobserved in shadow. Bright light disrupts its form."

/datum/codex_entry/scp078
	id = "078"
	name = "SCP-078"
	classification = "Euclid"
	description = "An anomalous neon sign that exerts a subtle compulsion on those who read it."
	containment_procedures = "Store unpowered in a sealed containment locker. Exposure time is limited for test subjects."
	threat_level = "Low"
	lore = "Its message changes depending on the observer's state of mind. Prolonged viewing deepens the compulsion."

/datum/codex_entry/scp080
	id = "080"
	name = "SCP-080"
	classification = "Euclid"
	description = "A living shadow that stalks personnel in darkness."
	containment_procedures = "Maintain continuous illumination in the containment zone and keep backup lighting powered."
	threat_level = "High"
	lore = "It shows no activity under direct light and uses darkness to reposition. Behavior in deep shadow remains dangerous."

/datum/codex_entry/scp087
	id = "087"
	name = "SCP-087"
	classification = "Euclid"
	description = "An endless stairwell that descends far beyond the structure's physical limits, inhabited by an unidentified entity."
	containment_procedures = "Restrict entry to authorized exploration teams. Maintain audio monitoring and minimum team size."
	threat_level = "High"
	lore = "Descending personnel report a distant voice and anomalous noises. Depths beyond the entry landing remain unmapped."

/datum/codex_entry/scp105
	id = "105"
	name = "SCP-105"
	classification = "Safe"
	description = "A set of photographs and a camera that can capture and reveal anomalous subjects otherwise hidden from view."
	containment_procedures = "Keep camera and photographs in standard containment. Photographic testing requires research supervision."
	threat_level = "None"
	lore = "Its images can show traces and entities that are not visible to the naked eye, making it a valuable research tool."

/datum/codex_entry/scp1048
	id = "1048"
	name = "SCP-1048"
	classification = "Keter"
	description = "A teddy bear that constructs hostile copies of itself and attacks personnel."
	containment_procedures = "Contain in a sealed, monitored chamber. Burn or destroy any copies found on-site immediately."
	threat_level = "Keter"
	lore = "Copies escalate in complexity and aggression. The original displays distressing awareness of its own construction."

/datum/codex_entry/scp1128
	id = "1128"
	name = "SCP-1128"
	classification = "Euclid"
	description = "A hostile aquatic entity that manifests through water and drags victims into an anomalous space."
	containment_procedures = "Prevent any exposure to open water. Personnel working near water sources must be monitored."
	threat_level = "High"
	lore = "Its presence is suggested by disturbances in water; direct observation is discouraged. No complete map of affected waters exists."

/datum/codex_entry/scp1471
	id = "1471"
	name = "SCP-1471"
	classification = "Euclid"
	description = "A mobile application that manifests a canine figure and induces escalating psychological effects on users."
	containment_procedures = "All copies of the application are to be deleted. Devices containing it are confiscated and destroyed."
	threat_level = "Medium"
	lore = "The figure appears in the user's environment and becomes more prevalent over time. Psychological toll is significant."

/datum/codex_entry/scp1499
	id = "1499"
	name = "SCP-1499"
	classification = "Euclid"
	description = "A gas mask that transports the wearer to a hostile alternate dimension while worn."
	containment_procedures = "Store in a locked containment box. Personnel must not wear the mask without authorization and monitoring."
	threat_level = "High"
	lore = "The alternate environment is desolate and occupied by hostile entities. Return is possible only by removing the mask."

/datum/codex_entry/scp1981
	id = "1981"
	name = "SCP-1981"
	classification = "Euclid"
	description = "An anomalous video tape of a public address that alters its content and affects viewers with reality-bending phenomena."
	containment_procedures = "Store in a shielded video containment unit. Viewing requires Level 3 authorization and observation."
	threat_level = "High"
	lore = "The speech mutates between viewings and describes events as they occur. Prolonged viewing risks local reality damage."

/datum/codex_entry/scp3199
	id = "3199"
	name = "SCP-3199"
	classification = "Keter"
	description = "A sapient biological entity capable of rapid reproduction and aggressive expansion."
	containment_procedures = "Keep chambers sealed and incinerate all biological material. Under no circumstances allow eggs to mature."
	threat_level = "Extreme"
	lore = "Its reproductive cycle is fast and difficult to interrupt. Containment failures escalate rapidly."

/datum/codex_entry/scp458
	id = "458"
	name = "SCP-458"
	classification = "Safe"
	description = "A pizza box that produces a fresh, customized pizza on demand."
	containment_procedures = "Standard safe-class containment. No special restrictions; food safety testing is unnecessary."
	threat_level = "None"
	lore = "The pizza produced is always exactly what the opener desires. Morale asset for long shifts."

/datum/codex_entry/scp714
	id = "714"
	name = "SCP-714"
	classification = "Safe"
	description = "A jade ring that grants the wearer resistance to anomalous psychological and memetic influence."
	containment_procedures = "Store in standard containment. Wearing requires research approval during cognitohazard tests."
	threat_level = "None"
	lore = "Wearers report mental clarity and resistance to compulsion. Removing it after prolonged wear is disorienting."

/datum/codex_entry/scp966
	id = "966"
	name = "SCP-966"
	classification = "Euclid"
	description = "Predatory humanoids that are invisible to normal vision and drain the vitality of sleeping victims."
	containment_procedures = "Contain in low-visibility cells with thermal monitoring. Personnel must use thermal optics for detection."
	threat_level = "High"
	lore = "They are blind and hunt by heat and other senses. Victims suffer severe sleep deprivation and decline."

/datum/codex_entry/scp280
	id = "280"
	name = "SCP-280"
	classification = "Keter"
	description = "A dark mass that stalks and attacks personnel, using darkness as concealment."
	containment_procedures = "Keep the containment zone brightly lit and monitor for sudden shadow formation."
	threat_level = "Keter"
	lore = "Its body presents as a shifting dark shape. Light-based countermeasures are the primary defense."

/datum/codex_entry/scp073
	id = "073"
	name = "SCP-073"
	classification = "Euclid"
	description = "A cooperative cybernetic humanoid whose presence harms living things around him."
	containment_procedures = "Assign in monitored areas away from essential personnel. Handle with caution due to harmful anomalies."
	threat_level = "Low (indirect)"
	lore = "He is polite and helpful, but plants wither and living tissue suffers near him. He does not intend harm."

/datum/codex_entry/scp076
	id = "076"
	name = "SCP-076"
	classification = "Keter"
	description = "A sarcophagus containing a sealed humanoid entity that awakens periodically as a lethal combatant."
	containment_procedures = "Keep the sarcophagus sealed and isolated. Any activation triggers immediate lethal response planning."
	threat_level = "Keter"
	lore = "The entity is ancient, extremely strong and highly skilled in combat. It does not negotiate."

/datum/codex_entry/scp178
	id = "178"
	name = "SCP-178"
	classification = "Euclid"
	description = "A pair of 3D glasses that makes the wearer perceive hostile entities that affect them."
	containment_procedures = "Store in a sealed container. Do not wear without supervision; remove immediately if entities appear."
	threat_level = "Medium"
	lore = "The entities are invisible without the glasses but cause real harm to wearers and those nearby."

/datum/codex_entry/scp408
	id = "408"
	name = "SCP-408"
	classification = "Euclid"
	description = "A swarm of anomalous illusory butterflies that conceals or distorts what lies beneath."
	containment_procedures = "Contain in a sealed chamber; avoid visual fixation and photograph through filtered optics."
	threat_level = "Medium"
	lore = "The swarm responds to attention and can obscure nearby objects or anomalies from observation."

// ---------------------------------------------------------------------------
// Additional anomaly codex entries (remaining coverage)
// ---------------------------------------------------------------------------

/datum/codex_entry/scp008
	id = "008"
	name = "SCP-008"
	classification = "Euclid"
	description = "A highly infectious prion disease that turns infected humans into aggressive, mindless carriers."
	containment_procedures = "Strict BSL containment and incineration of infected remains. No direct exposure permitted."
	threat_level = "Extreme"
	lore = "Infection is effectively incurable by conventional means. Amnestic and suppressive treatments only slow it."

/datum/codex_entry/scp013
	id = "013"
	name = "SCP-013"
	classification = "Safe"
	description = "A brand of cigarettes whose smoke induces vivid visions of a woman in blue and an overwhelming sense of loss."
	containment_procedures = "Store in standard safe containment. Test subjects are monitored for persistent hallucinations."
	threat_level = "Low"
	lore = "Smokers describe the same blue-dressed woman and recall a life they never lived."

/datum/codex_entry/scp427
	id = "427"
	name = "SCP-427"
	classification = "Safe"
	description = "A silver locket that emits a restorative field when worn or opened, but gradually transforms long-term users."
	containment_procedures = "Limit wearer exposure and monitor for physical transformation. Discontinue use at the first signs."
	threat_level = "Medium"
	lore = "The locket heals wounds and extends stamina, but its hunger grows with every use."

/datum/codex_entry/scp529
	id = "529"
	name = "SCP-529"
	classification = "Safe"
	description = "The front half of a cat that remains alive and mobile; its rear half is entirely absent."
	containment_procedures = "Standard safe containment with enrichment. Handle gently and avoid startling."
	threat_level = "None"
	lore = "Despite its impossible anatomy, it behaves like an affectionate and curious domestic cat."

/datum/codex_entry/scp2020
	id = "2020"
	name = "SCP-2020"
	classification = "Euclid"
	description = "A sapient anomalous humanoid with an unusual relationship to spatial phasing and local reality."
	containment_procedures = "Maintain monitored containment and restrict movement through reinforced zones."
	threat_level = "Medium"
	lore = "Its presence can produce spatial distortions and interference with other anomalies."

/datum/codex_entry/scp2343
	id = "2343"
	name = "SCP-2343"
	classification = "Safe"
	description = "A calm, benevolent humanoid whose presence exerts a soothing effect on nearby anomalies and personnel."
	containment_procedures = "Cooperative containment. Staff may interact with supervision due to its calming influence."
	threat_level = "None"
	lore = "Its origins are unknown, but its presence repeatedly reduces aggression in other anomalies."

/datum/codex_entry/scp2398
	id = "2398"
	name = "SCP-2398"
	classification = "Safe"
	description = "A wooden baseball bat that can strike anomalous entities with disproportionate force."
	containment_procedures = "Standard safe containment. Use against anomalies only with research authorization."
	threat_level = "Low"
	lore = "The branded letters on the bat never wear away, and its swings seem to find their mark."

/datum/codex_entry/scp2427_3
	id = "2427-3"
	name = "SCP-2427-3"
	classification = "Euclid"
	description = "A mechanical spider-like entity that spreads corruption through machinery and electronic systems."
	containment_procedures = "Isolate from networked equipment and contain in a mechanically simple chamber."
	threat_level = "High"
	lore = "Its influence causes malfunctions in nearby devices and can confuse research machinery."

/datum/codex_entry/scp3008
	id = "3008"
	name = "SCP-3008"
	classification = "Euclid"
	description = "A retail store whose interior extends into an endless, hostile dimension after closing."
	containment_procedures = "Restrict entry and monitor the storefront perimeter. Missing persons near the site are flagged."
	threat_level = "High"
	lore = "Trapped staff report endless aisles, hostile staff-like entities and an impossible night cycle."

/datum/codex_entry/scp3349
	id = "3349"
	name = "SCP-3349"
	classification = "Euclid"
	description = "An anomalous chemical or biological agent that spreads through liquids and reacts dangerously with other pathogens."
	containment_procedures = "Store isolated from water supplies and chemical stores. Handle with full protective equipment."
	threat_level = "High"
	lore = "Its interaction with other anomalous agents can produce accelerated contamination."

/datum/codex_entry/scp420j
	id = "420-J"
	name = "SCP-420-J"
	classification = "Safe"
	description = "A strain of cannabis with mild anomalous psychoactive properties."
	containment_procedures = "Standard safe containment. Consumption testing requires research approval."
	threat_level = "None"
	lore = "The strain produces exaggerated euphoria and mild perceptual distortion, but no lasting harm."

/datum/codex_entry/scp5000
	id = "5000"
	name = "SCP-5000"
	classification = "Safe"
	description = "An advanced total-exclusion harness that shields the wearer from hostile anomalous influence."
	containment_procedures = "Secure containment with restricted access. Testing of its shielding requires Level 3 authorization."
	threat_level = "None"
	lore = "Its construction is far beyond Foundation engineering; the harness resists several forms of anomaly control."

/datum/codex_entry/scp399
	id = "399"
	name = "SCP-399"
	classification = "Euclid"
	description = "A ring that allows limited manipulation of atomic and molecular structure."
	containment_procedures = "Store in a locked containment case. Wearer use requires strict supervision and clearance."
	threat_level = "High"
	lore = "Its power is constrained by the user's concentration and knowledge. Misuse can destabilize nearby matter."

/datum/codex_entry/scp1102
	id = "1102-RU"
	name = "SCP-1102-RU"
	classification = "Safe"
	description = "An old plastic carrying case whose interior volume is impossibly larger than its exterior geometry."
	containment_procedures = "Standard safe containment. Do not attempt to store personnel or active anomalies without authorization."
	threat_level = "Low"
	lore = "Objects placed inside remain accessible even when the case is closed, and its space seems to shift."
