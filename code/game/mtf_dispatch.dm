// MTF registry: the catalog of selectable task forces for the dispatch UI.
// Each entry pairs a display name with the outfit datum its operatives wear,
// the antag role text shown to joiners, and optional flavor.

// Associative registry: typepath -> instantiated datum. Consumers do
// GLOB.mtf_task_forces[typepath] to fetch the instance directly.
GLOBAL_LIST_INIT(mtf_task_forces, list(
	/datum/mtf_task_force/epsilon_11 = new /datum/mtf_task_force/epsilon_11,
	/datum/mtf_task_force/epsilon_11_assault = new /datum/mtf_task_force/epsilon_11_assault,
	/datum/mtf_task_force/eta_10 = new /datum/mtf_task_force/eta_10,
	/datum/mtf_task_force/beta_7 = new /datum/mtf_task_force/beta_7,
	/datum/mtf_task_force/epsilon_9 = new /datum/mtf_task_force/epsilon_9,
	/datum/mtf_task_force/nu_7 = new /datum/mtf_task_force/nu_7,
	/datum/mtf_task_force/alpha_1 = new /datum/mtf_task_force/alpha_1,
	/datum/mtf_task_force/omega_1 = new /datum/mtf_task_force/omega_1,
))

/datum/mtf_task_force
	/// Codename shown in the dispatch UI, e.g. "Epsilon-11 'Nine-Tailed Fox'"
	var/name = "MTF"
	/// Short blurb shown in the UI.
	var/description = "A Foundation task force."
	/// Outfit worn by every member (leader and operatives).
	var/outfit_type = /decl/hierarchy/outfit/mtf/epsilon_11/agent
	/// Leader outfit; falls back to outfit_type when null.
	var/leader_outfit_type = null
	/// Antag role text assigned to joiners.
	var/role_text = "MTF Operative"
	var/role_text_leader = "MTF Team Leader"
	/// Task-force specific welcome line appended to the standard greeting.
	var/welcome_text = null
	/// Flavored text used in the dispatch announcement.
	var/announce_text = "a Mobile Task Force"

/datum/mtf_task_force/proc/get_outfit(is_leader)
	var/type = is_leader ? (leader_outfit_type || outfit_type) : outfit_type
	return outfits_decls_by_type_[type]

/datum/mtf_task_force/proc/get_role(is_leader)
	return is_leader ? role_text_leader : role_text

// Epsilon-11 "Nine-Tailed Fox" -- the site's standard response element.
/datum/mtf_task_force/epsilon_11
	name = "Epsilon-11 \"Nine-Tailed Fox\""
	description = "Standard site response task force. Balanced infantry element for recontainment operations."
	outfit_type = /decl/hierarchy/outfit/mtf/epsilon_11/agent
	leader_outfit_type = /decl/hierarchy/outfit/mtf/epsilon_11/leader
	role_text = "MTF Epsilon-11 Agent"
	role_text_leader = "MTF Epsilon-11 Team Leader"
	announce_text = "Mobile Task Force Epsilon-11 \"Nine-Tailed Fox\""
	welcome_text = "You are an operative of MTF Epsilon-11. Recontain the anomalies, restore order, leave the politics to the O5 Council."

// Epsilon-11 specialization loadouts (same unit, different kits).
/datum/mtf_task_force/epsilon_11_assault
	name = "Epsilon-11 \"Nine-Tailed Fox\" (Breacher Kit)"
	description = "Epsilon-11 with breacher/medic/pointman kits — heavy entry package for fortified anomalies."
	outfit_type = /decl/hierarchy/outfit/mtf/epsilon_11/breacher
	leader_outfit_type = /decl/hierarchy/outfit/mtf/epsilon_11/leader
	role_text = "MTF Epsilon-11 Breacher"
	role_text_leader = "MTF Epsilon-11 Team Leader"
	announce_text = "Mobile Task Force Epsilon-11 (heavy entry element)"
	welcome_text = "You are a breacher of MTF Epsilon-11. Open what is shut. Clear what is held."

/datum/mtf_task_force/eta_10
	name = "Eta-10 \"See No Evil\""
	description = "Non-standard anomaly specialists. Optics and C4 — suited to cognitohazard and stealth work."
	outfit_type = /decl/hierarchy/outfit/mtf/eta_10
	role_text = "MTF Eta-10 Operative"
	role_text_leader = "MTF Eta-10 Commander"
	announce_text = "Mobile Task Force Eta-10 \"See No Evil\""
	welcome_text = "You are an operative of MTF Eta-10. What you cannot see cannot hurt you — what you hear is already close."

/datum/mtf_task_force/beta_7
	name = "Beta-7 \"Maz Hatters\""
	description = "Hazmat-trained task force for chemical, biological and radiological anomalies."
	outfit_type = /decl/hierarchy/outfit/mtf/beta_7
	role_text = "MTF Beta-7 Operative"
	role_text_leader = "MTF Beta-7 Commander"
	announce_text = "Mobile Task Force Beta-7 \"Maz Hatters\""
	welcome_text = "You are an operative of MTF Beta-7. Seal it, scrub it, burn what will not scrub."

/datum/mtf_task_force/epsilon_9
	name = "Epsilon-9 \"Fire-eaters\""
	description = "Fire-response element. Incendiaries and smoke — built to burn anomalous outbreaks out."
	outfit_type = /decl/hierarchy/outfit/mtf/epsilon_9
	role_text = "MTF Epsilon-9 Operative"
	role_text_leader = "MTF Epsilon-9 Commander"
	announce_text = "Mobile Task Force Epsilon-9 \"Fire-eaters\""
	welcome_text = "You are an operative of MTF Epsilon-9. Where there is anomalous fire, you are the extinguisher."

/datum/mtf_task_force/nu_7
	name = "Nu-7 \"Hammer Down\""
	description = "Battalion-strength combat element. Heavy armor and cluster munitions for site-loss scenarios."
	outfit_type = /decl/hierarchy/outfit/mtf/nu_7
	role_text = "MTF Nu-7 Operative"
	role_text_leader = "MTF Nu-7 Commander"
	announce_text = "Mobile Task Force Nu-7 \"Hammer Down\""
	welcome_text = "You are an operative of MTF Nu-7. If the site cannot be saved, the site cannot be left standing."

/datum/mtf_task_force/alpha_1
	name = "Alpha-1 \"Red Right Hand\""
	description = "The O5 Council's elite detail. Send for infiltrators, rogue elements, and delicate work."
	outfit_type = /decl/hierarchy/outfit/mtf/alpha_1
	role_text = "MTF Alpha-1 Operative"
	role_text_leader = "MTF Alpha-1 Commander"
	announce_text = "Mobile Task Force Alpha-1 \"Red Right Hand\""
	welcome_text = "You answer to the O5 Council alone. The site staff will not know you were there."

/datum/mtf_task_force/omega_1
	name = "Omega-1 \"Laws Left Hand\""
	description = "Internal tribunal enforcement. Batons and cuffs — sent when Foundation personnel are the anomaly."
	outfit_type = /decl/hierarchy/outfit/mtf/omega1
	role_text = "MTF Omega-1 Enforcement"
	role_text_leader = "MTF Omega-1 Commander"
	announce_text = "Mobile Task Force Omega-1 \"Laws Left Hand\""
	welcome_text = "You are the Law's Left Hand. Foundation personnel are not above containment."
