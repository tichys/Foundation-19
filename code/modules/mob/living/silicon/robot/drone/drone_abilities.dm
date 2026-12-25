// DRONE ABILITIES
/mob/living/silicon/robot/drone/verb/set_mail_tag()
	set name = "Set Mail Tag"
	set desc = "Tag yourself for delivery through the disposals system."
	set category = "Silicon Commands"

	var/new_tag = input("Select the desired destination.", "Set Mail Tag", null) as null|anything in GLOB.tagger_locations

	if(!new_tag)
		mail_destination = ""
		return

	to_chat(src, SPAN_NOTICE("You configure your internal beacon, tagging yourself for delivery to '[new_tag]'."))
	mail_destination = new_tag

	//Auto flush if we use this verb inside a disposal chute.
	var/obj/machinery/disposal/D = src.loc
	if(istype(D))
		to_chat(src, SPAN_NOTICE("\The [D] acknowledges your signal."))
		D.flush_count = D.flush_every_ticks

	return

/mob/living/silicon/robot/drone/MouseDrop(atom/over_object)
	var/mob/living/carbon/H = over_object

	if(istype(H) && Adjacent(H) && (usr == H) && (H.a_intent == "grab") && hat && !(H.l_hand && H.r_hand))
		H.put_in_hands(hat)
		H.visible_message(SPAN_DANGER("\The [H] removes \the [src]'s [hat]."))
		hat = null
		update_icons()
		return

	return ..()

/datum/spell/aoe_turf/conjure/swarmer
	name = "Self Replication"
	desc = "This ability constructs a standard swarmer shell that may activate at some point."
	charge_max = 5 MINUTES
	spell_flags = 0
	invocation = "none"
	invocation_type = INVOKE_NONE
	range = 0
	spell_cost = 0
	mana_cost = 0
	override_base = "wiz"
	summon_type = list(/obj/structure/ghost_pod/ghost_activated/swarm_drone/event)
	hud_state = "swarm_replicate"
	cast_sound = null

/datum/spell/aoe_turf/conjure/swarmer/gunner
	name = "Generate Gunner"
	desc = "This spell constructs a gunner swarmer shell that may activate at some point."
	charge_type = SPELL_CHARGES
	charge_max = 1
	summon_type = list(/obj/structure/ghost_pod/ghost_activated/swarm_drone/event/gunner)

/datum/spell/aoe_turf/conjure/swarmer/melee
	name = "Generate Impaler"
	desc = "This spell constructs an impaler swarmer shell that may activate at some point."
	charge_type = SPELL_CHARGES
	charge_max = 1
	summon_type = list(/obj/structure/ghost_pod/ghost_activated/swarm_drone/event/melee)

/datum/spell/aoe_turf/conjure/forcewall/swarm
	name = "Null-Field"
	desc = "Create a bubble of null-point energy."
	summon_type = list(/obj/effect/forcefield/swarm)
	duration = 30 SECONDS
	charge_max = 60 SECONDS
	spell_flags = 0
	range = 0
	spell_cost = 0
	mana_cost = 0
	override_base = "wiz"
	hud_state = "swarm_barricade"
	cast_sound = null

/datum/spell/aoe_turf/conjure/zeropointwell
	name = "Zero-Point Well"
	desc = "This ability constructs a standard zero-point energy well, capable of charging nearby swarmers."
	charge_max = 120 SECONDS
	spell_flags = 0
	invocation = "none"
	invocation_type = INVOKE_NONE
	range = 0
	spell_cost = 0
	mana_cost = 0
	override_base = "wiz"
	summon_type = list(/obj/structure/cult/pylon/swarm/zp_well)
	hud_state = "swarm_zeropoint"
	cast_sound = null

/datum/spell/aoe_turf/conjure/zeropointbarricade
	name = "Zero-Point Barricade"
	desc = "This ability constructs a standard zero-point energy wall, used to create a secure passageway for allies, and a bastion for defense."
	charge_max = 120 SECONDS
	spell_flags = 0
	invocation = "none"
	invocation_type = INVOKE_NONE
	range = 0
	spell_cost = 0
	mana_cost = 0
	override_base = "wiz"
	summon_type = list(/obj/structure/cult/pylon/swarm/defender)
	hud_state = "swarm_barricade"
	cast_sound = null

/datum/spell/aoe_turf/random_blink/swarm
	name = "Warp"
	desc = "Your null-point drive jaunts you to a new location."
	charge_max = 5 MINUTES
	spell_flags = Z2NOCAST | IGNOREDENSE
	invocation = "none"
	invocation_type = INVOKE_NONE
	range = 10
	inner_radius = 5
	spell_cost = 0
	mana_cost = 0
	override_base = "wiz"
	hud_state = "swarm_warp"
	cast_sound = null