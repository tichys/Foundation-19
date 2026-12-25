GLOBAL_DATUM_INIT(ert, /datum/antagonist/ert, new)

/datum/antagonist/ert
	id = MODE_ERT
	role_text = "MTF Nine-Tailed Fox - Epsilon-11 Agent"
	role_text_plural = "MTF Nine-Tailed Fox - Epsilon-11 Agents"
	welcome_text = "As Agent of the Epsilon-11 taskforce, you only answer to your leader, nobody else."
	antag_text = "You are an <b>anti</b> antagonist! Within the rules, \
		try to save the site and its inhabitants from the ongoing crisis. \
		Try to make sure other players have <i>fun</i>! If you are confused or at a loss, always adminhelp, \
		and before taking extreme actions, please try to also contact the administration! \
		Think through your actions and make the roleplay immersive! <b>Please remember all \
		rules aside from those without explicit exceptions apply to the MTF.</b>"
	leader_welcome_text = "You shouldn't see this"
	landmark_id = "Response Team"
	id_type = /obj/item/card/id/mtf

	flags = ANTAG_OVERRIDE_JOB | ANTAG_HAS_LEADER | ANTAG_CHOOSE_NAME | ANTAG_RANDOM_EXCEPTED
	antaghud_indicator = "hudloyalist"

	hard_cap = 5
	hard_cap_round = 7
	initial_spawn_req = 5
	initial_spawn_target = 7
	show_objectives_on_creation = 0 //we are not antagonists, we do not need the antagonist shpiel/objectives
	var/reason = ""
	var/datum/mtf_squad/squad = null

/datum/antagonist/ert/create_default(mob/source)
	var/mob/living/carbon/human/M = ..()
	if(istype(M)) M.age = rand(25,45)

/datum/antagonist/ert/New()
	..()
	leader_welcome_text = "As leader of Mobile Task Force Epsilon-11, you answer only to the O5 Council, and have authority to override the Site staff where it is necessary to achieve your mission goals. It is recommended that you attempt to cooperate with the site staff where possible, however."
//	ert = src

/datum/antagonist/ert/greet(datum/mind/player)
	if(!..())
		return
	to_chat(player.current, "The Mobile Task Force works for the O5 Council; your job is to contain loose SCPs and eliminate infiltrators. There is a code red alert at [station_name()], you are tasked to go and fix the problem.")
	// Task-force specific flavor for the dispatched unit.
	if(dispatched_mtf && dispatched_mtf.welcome_text)
		to_chat(player.current, SPAN_CLASS("antagdesc", dispatched_mtf.welcome_text))
	to_chat(player.current, "You should first gear up and discuss a plan with your team. More members may be joining, don't move out before you're ready.")
	if(GLOB.ert.squad)
		to_chat(player.current, "Open the MTF verb tab for squad status and directives; the squad leader can set formation, objective, engagement protocol and engage/extract orders.")

/datum/antagonist/ert/equip(mob/living/carbon/human/player)

	//Special radio setup
	player.add_language(LANGUAGE_ENGLISH)
	// The dispatched task force decides the loadout; defaults to Epsilon-11.
	var/datum/mtf_task_force/mtf = dispatched_mtf
	if(!mtf)
		mtf = GLOB.mtf_task_forces[/datum/mtf_task_force/epsilon_11]
	// The first joiner is the team leader (ANTAG_HAS_LEADER sets leader
	// before equip runs via add_antagonist -> create_antagonist).
	var/is_leader = (player.mind == leader)
	var/decl/hierarchy/outfit/outfit = mtf.get_outfit(is_leader)
	if(outfit)
		dressup_human(player, outfit, TRUE)
	else
		dressup_human(player, outfit_by_type(/decl/hierarchy/outfit/mtf/epsilon_11/agent), TRUE)
	// Match antag role text and ID assignment to the dispatched task force.
	var/role = mtf.get_role(is_leader)
	player.mind.assigned_role = role
	player.mind.role_alt_title = null
	player.mind.special_role = role
	role_text = role
	var/obj/item/card/id/W = player.GetIdCard()
	if(W)
		W.assignment = role
		player.set_id_info(W)
	if(!GLOB.ert.squad && dispatched_mtf)
		reset_mtf_squad(dispatched_mtf, reason)
	if(GLOB.ert.squad && player.mind)
		GLOB.ert.squad.add_member(player.mind, is_leader)
	return 1
