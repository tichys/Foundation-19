GLOBAL_LIST_INIT(artifact_core_origins, list(
	"ancient" = /datum/artifact_core_origin/ancient,
	"martian" = /datum/artifact_core_origin/martian,
	"wizard" = /datum/artifact_core_origin/wizard,
	"eldritch" = /datum/artifact_core_origin/eldritch,
	"precursor" = /datum/artifact_core_origin/precursor
))

GLOBAL_LIST_EMPTY(anomalous_artifacts)

/proc/get_artifact_core_origin(origin_name)
	var/origin_path = GLOB.artifact_core_origins[origin_name]
	if(!ispath(origin_path, /datum/artifact_core_origin))
		return null
	return new origin_path()

/proc/get_artifact_core_origin_names()
	var/list/names = list()
	for(var/origin_type in subtypesof(/datum/artifact_core_origin))
		names += initial(origin_type:type_name)
	return names

/proc/get_artifact_core_type_names()
	var/list/names = list()
	for(var/core_type in subtypesof(/datum/artifact_core))
		names += initial(core_type:type_name)
	return names

/proc/get_artifact_core_trigger_names()
	var/list/names = list()
	for(var/trigger_type in subtypesof(/datum/artifact_core_trigger))
		names += initial(trigger_type:type_name)
	return names

/proc/get_artifact_core_fault_names()
	var/list/names = list()
	for(var/fault_type in subtypesof(/datum/artifact_core_fault))
		names += initial(fault_type:type_name)
	return names

/proc/get_artifact_core_spawnpool()
	var/static/list/pool = null
	if(pool)
		return pool
	pool = list()
	for(var/core_type in subtypesof(/datum/artifact_core))
		var/weight = initial(core_type:rarity_weight)
		if(weight > 0)
			pool[core_type] = weight
	return pool

/datum/artifact_core_origin
	var/name = "unknown"
	var/type_name = "Unknown"
	var/list/adjectives = list("strange")
	var/list/nouns_large = list("object")
	var/list/nouns_small = list("object")
	var/list/touch_descriptors = list("Its surface gives no clear clues.")
	var/scramblechance = 10
	var/destruction_text = "falls apart into dust."
	var/list/fault_types = list()
	var/list/activation_sounds = list()
	var/list/deactivation_sounds = list()
	var/impact_reaction_one = 1
	var/impact_reaction_two = 1
	var/heat_reaction_one = 1
	var/heat_reaction_two = "NONE"
	var/xray_absorption = 10
	var/fx_red_min = 80
	var/fx_red_max = 220
	var/fx_green_min = 80
	var/fx_green_max = 220
	var/fx_blue_min = 80
	var/fx_blue_max = 220
	var/fx_alpha_min = 60
	var/fx_alpha_max = 140
	var/nofx = FALSE

/datum/artifact_core_origin/proc/generate_name()
	return "[capitalize(pick(adjectives))] [pick(nouns_small)]"

/datum/artifact_core_origin/proc/post_setup(obj/O)
	return

/datum/artifact_core_origin/ancient
	name = "ancient"
	type_name = "Ancient"
	adjectives = list("stone-worn", "etched", "angular", "humming", "patinated")
	nouns_large = list("monolith", "slab", "pillar", "mechanism")
	nouns_small = list("relic", "implement", "device")
	touch_descriptors = list("Its surface is cool and rough with age.", "Faint grooves cover the surface.")
	destruction_text = "cracks apart into crumbling fragments."
	activation_sounds = list('sounds/machines/chime.ogg')
	deactivation_sounds = list('sounds/machines/buzz-two.ogg')
	fault_types = list(
		/datum/artifact_core_fault/burn = 10,
		/datum/artifact_core_fault/irradiate = 10,
		/datum/artifact_core_fault/shutdown = 10,
		/datum/artifact_core_fault/zap = 10,
		/datum/artifact_core_fault/explode = 2,
		/datum/artifact_core_fault/creepy_whispers = 15
	)
	fx_red_min = 60
	fx_red_max = 180
	fx_green_min = 60
	fx_green_max = 180
	fx_blue_min = 90
	fx_blue_max = 220

/datum/artifact_core_origin/martian
	name = "martian"
	type_name = "Organic"
	adjectives = list("slick", "pulsing", "veined", "damp", "fleshy")
	nouns_large = list("growth", "mass", "sac", "organ")
	nouns_small = list("nodule", "gland", "cyst")
	touch_descriptors = list("It feels warm and unsettlingly soft.", "The surface twitches beneath your fingers.")
	destruction_text = "bursts into a pool of foul-smelling fluid."
	activation_sounds = list('sounds/machines/buzz-two.ogg')
	deactivation_sounds = list('sounds/machines/hiss.ogg')
	fault_types = list(
		/datum/artifact_core_fault/burn = 10,
		/datum/artifact_core_fault/irradiate = 15,
		/datum/artifact_core_fault/shutdown = 8,
		/datum/artifact_core_fault/zap = 8,
		/datum/artifact_core_fault/explode = 3,
		/datum/artifact_core_fault/creepy_whispers = 12
	)
	fx_red_min = 120
	fx_red_max = 255
	fx_green_min = 40
	fx_green_max = 160
	fx_blue_min = 40
	fx_blue_max = 140

/datum/artifact_core_origin/wizard
	name = "wizard"
	type_name = "Crystalline"
	adjectives = list("faceted", "glittering", "translucent", "resonant", "prismatic")
	nouns_large = list("crystal", "geode", "spire", "shard")
	nouns_small = list("gem", "prism", "shard")
	touch_descriptors = list("It feels strangely warm and glassy.", "A faint chord rings out as you touch it.")
	destruction_text = "shatters into glittering dust."
	activation_sounds = list('sounds/machines/chime.ogg')
	deactivation_sounds = list('sounds/effects/sparks1.ogg')
	fault_types = list(
		/datum/artifact_core_fault/burn = 12,
		/datum/artifact_core_fault/irradiate = 8,
		/datum/artifact_core_fault/shutdown = 10,
		/datum/artifact_core_fault/warp = 12,
		/datum/artifact_core_fault/explode = 3,
		/datum/artifact_core_fault/zap = 8
	)
	fx_red_min = 160
	fx_red_max = 255
	fx_green_min = 140
	fx_green_max = 255
	fx_blue_min = 180
	fx_blue_max = 255

/datum/artifact_core_origin/eldritch
	name = "eldritch"
	type_name = "Eldritch"
	scramblechance = 25
	adjectives = list("whispering", "wrong", "fanged", "skittering", "mottled")
	nouns_large = list("idol", "totem", "relic", "effigy")
	nouns_small = list("charm", "token", "trinket")
	touch_descriptors = list("Looking at it too long makes your eyes ache.", "You hear a faint wet clicking as you touch it.")
	destruction_text = "folds inward with a wet tearing sound."
	activation_sounds = list('sounds/machines/hiss.ogg')
	deactivation_sounds = list('sounds/machines/hiss.ogg')
	fault_types = list(
		/datum/artifact_core_fault/burn = 10,
		/datum/artifact_core_fault/irradiate = 12,
		/datum/artifact_core_fault/shutdown = 10,
		/datum/artifact_core_fault/warp = 15,
		/datum/artifact_core_fault/zap = 10,
		/datum/artifact_core_fault/murder = 1,
		/datum/artifact_core_fault/explode = 2,
		/datum/artifact_core_fault/creepy_whispers = 25
	)
	fx_red_min = 120
	fx_red_max = 220
	fx_green_min = 20
	fx_green_max = 120
	fx_blue_min = 80
	fx_blue_max = 200

/datum/artifact_core_origin/precursor
	name = "precursor"
	type_name = "Precursor"
	adjectives = list("smooth", "segmented", "gleaming", "geometric", "alloyed")
	nouns_large = list("construct", "mechanism", "relic", "device")
	nouns_small = list("module", "component", "core")
	touch_descriptors = list("The metal feels unnaturally smooth.", "Fine seams shift nearly imperceptibly under your hand.")
	destruction_text = "implodes silently into fine dust."
	activation_sounds = list('sounds/effects/fastbeep.ogg')
	deactivation_sounds = list('sounds/machines/buzz-two.ogg')
	fault_types = list(
		/datum/artifact_core_fault/burn = 8,
		/datum/artifact_core_fault/irradiate = 10,
		/datum/artifact_core_fault/shutdown = 12,
		/datum/artifact_core_fault/zap = 12,
		/datum/artifact_core_fault/explode = 4,
		/datum/artifact_core_fault/creepy_whispers = 8
	)
	fx_red_min = 110
	fx_red_max = 200
	fx_green_min = 150
	fx_green_max = 255
	fx_blue_min = 150
	fx_blue_max = 255

/datum/artifact_core_trigger
	var/type_name = "Unknown Trigger"
	var/stimulus_required = null
	var/do_amount_check = TRUE
	var/stimulus_amount = null
	var/stimulus_type = ">="
	var/hint_range = 0
	var/hint_prob = 33

/datum/artifact_core_trigger/proc/stimulus_matches(strength)
	if(!do_amount_check)
		return TRUE
	switch(stimulus_type)
		if(">=")
			return strength >= stimulus_amount
		if("<=")
			return strength <= stimulus_amount
		if("==")
			return strength == stimulus_amount
	return FALSE

/datum/artifact_core_trigger/proc/check_hint(strength)
	if(!do_amount_check || !hint_range || !isnum(stimulus_amount))
		return FALSE
	if(abs(strength - stimulus_amount) <= hint_range)
		return prob(hint_prob)
	return FALSE

/datum/artifact_core_trigger/force
	type_name = "Physical Force"
	stimulus_required = "force"
	hint_range = 20
	hint_prob = 75

/datum/artifact_core_trigger/force/New()
	..()
	stimulus_amount = rand(3, 30)

/datum/artifact_core_trigger/heat
	type_name = "Heat"
	stimulus_required = "heat"
	hint_range = 20

/datum/artifact_core_trigger/heat/New()
	..()
	stimulus_amount = rand(320, 400)

/datum/artifact_core_trigger/cold
	type_name = "Cold"
	stimulus_required = "heat"
	stimulus_type = "<="
	hint_range = 20

/datum/artifact_core_trigger/cold/New()
	..()
	stimulus_amount = rand(200, 300)

/datum/artifact_core_trigger/radiation
	type_name = "Radiation"
	stimulus_required = "radiate"
	hint_range = 2
	hint_prob = 75

/datum/artifact_core_trigger/radiation/New()
	..()
	stimulus_type = pick(">=", "<=")
	stimulus_amount = rand(1, 10)

/datum/artifact_core_trigger/electric
	type_name = "Electricity"
	stimulus_required = "elec"
	hint_range = 500
	hint_prob = 66

/datum/artifact_core_trigger/electric/New()
	..()
	stimulus_type = pick(">=", "<=")
	stimulus_amount = rand(5, 5000)

/datum/artifact_core_trigger/carbon_touch
	type_name = "Carbon Touch"
	stimulus_required = "carbtouch"
	do_amount_check = FALSE

/datum/artifact_core_trigger/silicon_touch
	type_name = "Silicon Touch"
	stimulus_required = "silitouch"
	do_amount_check = FALSE

/datum/artifact_core_trigger/data
	type_name = "Data"
	stimulus_required = "data"
	do_amount_check = FALSE

/datum/artifact_core_fault
	var/type_name = "Malfunction"
	var/add_message = "makes a strange noise."
	var/trigger_prob = 5
	var/halt_loop = FALSE
	var/datum/artifact_core/holder = null

/datum/artifact_core_fault/proc/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(!O || !user || user.stat == DEAD)
		return TRUE
	return FALSE

/datum/artifact_core_fault/burn
	type_name = "Thermal Discharge"
	add_message = "gives off a sudden wave of heat."
	trigger_prob = 8

/datum/artifact_core_fault/burn/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_DANGER("\The [cosmeticSource] spits a jet of flame at [user]!"))
	playsound(T || O, 'sounds/effects/Explosion1.ogg', 35, 1)
	user.adjustFireLoss(15)

/datum/artifact_core_fault/irradiate
	type_name = "Radiation Leak"
	add_message = "hums with an eerie green light."
	trigger_prob = 8

/datum/artifact_core_fault/irradiate/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	to_chat(user, SPAN_WARNING("A wave of nausea washes over you."))
	user.rad_act(20)

/datum/artifact_core_fault/shutdown
	type_name = "Auto-Shutdown"
	add_message = "dims for a moment."
	trigger_prob = 10
	halt_loop = TRUE

/datum/artifact_core_fault/shutdown/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_DANGER("\The [O] powers down abruptly!"))
	playsound(T || O, 'sounds/machines/buzz-two.ogg', 60, 1)
	O.artifact_deactivate()

/datum/artifact_core_fault/warp
	type_name = "Spatial Displacement"
	add_message = "blurs at the edges."
	trigger_prob = 12

/datum/artifact_core_fault/warp/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	var/turf/destination = get_random_turf_in_range(O, 8, 2)
	if(!destination)
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_DANGER("\The [cosmeticSource] warps [user] away!"))
	playsound(T || O, 'sounds/effects/fastbeep.ogg', 60, 1)
	user.forceMove(destination)

/datum/artifact_core_fault/zap
	type_name = "Electrical Arc"
	add_message = "spits a brief arc of electricity."
	trigger_prob = 7

/datum/artifact_core_fault/zap/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_DANGER("\The [cosmeticSource] shocks [user] with an arc of electricity!"))
	var/datum/effect/effect/system/spark_spread/sparks = new /datum/effect/effect/system/spark_spread()
	sparks.set_up(4, 1, get_turf(user))
	sparks.start()
	playsound(T || O, 'sounds/effects/sparks1.ogg', 60, 1)
	user.electrocute_act(25, O)

/datum/artifact_core_fault/murder
	type_name = "Vaporization"
	add_message = "buzzes with barely-contained energy."
	trigger_prob = 1
	halt_loop = TRUE

/datum/artifact_core_fault/murder/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_DANGER("<b>\The [cosmeticSource] utterly annihilates [user]!</b>"))
	playsound(T || O, 'sounds/effects/Explosion1.ogg', 50, 1)
	user.gib()

/datum/artifact_core_fault/explode
	type_name = "Catastrophic Failure"
	add_message = "shudders violently."
	trigger_prob = 1
	halt_loop = TRUE

/datum/artifact_core_fault/explode/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_DANGER("\The [cosmeticSource] suddenly explodes!"))
	explosion(T, 0, 1, 2, 4)
	O.artifact_destroyed()

/datum/artifact_core_fault/creepy_whispers
	type_name = "Disturbing Messages"
	add_message = "mutters something under its breath."
	trigger_prob = 25
	var/list/messages = list(
		"it is watching you",
		"you should not have come here",
		"the walls are listening",
		"we remember your name",
		"this place is not safe",
		"it is already too late",
		"you brought this with you",
		"do not look behind you"
	)

/datum/artifact_core_fault/creepy_whispers/deploy(obj/machinery/anomalous_artifact/O, mob/living/user, atom/cosmeticSource)
	if(..())
		return
	if(user.stat == DEAD)
		return
	to_chat(user, SPAN_WARNING("<i>[pick(messages)]</i>"))

/datum/artifact_core
	var/associated_object = /obj/machinery/anomalous_artifact
	var/rarity_weight = 100
	var/type_name = "Unknown Artifact"
	var/datum/artifact_core_origin/origin
	var/datum/artifact_core_origin/apparent_origin
	var/list/valid_origins = list("ancient", "martian", "wizard", "eldritch", "precursor")
	var/internal_name = null
	var/list/used_names = list()
	var/obj/machinery/anomalous_artifact/holder
	var/activated = FALSE
	var/automatic_activation = FALSE
	var/activ_sound = null
	var/activ_text = null
	var/deact_sound = null
	var/deact_text = null
	var/list/faults = list()
	var/list/fault_types = list()
	var/list/fault_blacklist = list()
	var/list/triggers = list()
	var/list/valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch,
		/datum/artifact_core_trigger/data
	)
	var/min_triggers = 1
	var/max_triggers = 1
	var/hint_text = "emits a faint noise."
	var/examine_hint = null
	var/health = 100
	var/max_health = 100
	var/list/react_mpct = list(0, 0)
	var/list/react_elec = list(0.1, 0, 0)
	var/list/react_heat = list(1, "NONE")
	var/list/react_xray = list(10, 100, 100, 11, "NONE")
	var/list/touch_descriptors = list()
	var/image/fx_image = null

/datum/artifact_core/proc/post_setup()
	if(origin)
		origin.post_setup(holder)

/datum/artifact_core/proc/may_activate(obj/O)
	return TRUE

/datum/artifact_core/proc/effect_activate(obj/machinery/anomalous_artifact/O)
	if(!O)
		return TRUE
	O.add_fingerprint(usr)
	log_game("artifact [type_name] activated at [O.x],[O.y],[O.z].")
	return FALSE

/datum/artifact_core/proc/effect_deactivate(obj/machinery/anomalous_artifact/O)
	if(!O)
		return TRUE
	O.add_fingerprint(usr)
	log_game("artifact [type_name] deactivated at [O.x],[O.y],[O.z].")
	return FALSE

/datum/artifact_core/proc/effect_process(obj/machinery/anomalous_artifact/O)
	if(!O)
		return TRUE
	return FALSE

/datum/artifact_core/proc/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(!O || !user)
		return TRUE
	O.add_fingerprint(user)
	return FALSE

/datum/artifact_core/proc/get_trigger_by_string(string)
	if(!istext(string))
		return null
	for(var/datum/artifact_core_trigger/AT in triggers)
		if(AT.stimulus_required == string)
			return AT
	return null

/datum/artifact_core/proc/get_trigger_by_path(path)
	if(!ispath(path))
		return null
	for(var/datum/artifact_core_trigger/AT in triggers)
		if(AT.type == path)
			return AT
	return null

/datum/artifact_core/proc/get_rarity_modifier()
	return rarity_weight ? 0.995 ** rarity_weight : 0.2

/datum/artifact_core/proc/show_fx(obj/machinery/anomalous_artifact/O)
	if(!O || !origin)
		return
	if(!fx_image)
		fx_image = image(O.icon, O.icon_state)
		fx_image.layer = ABOVE_OBJ_LAYER
		fx_image.blend_mode = BLEND_ADD
		fx_image.color = rgb(rand(origin.fx_red_min, origin.fx_red_max), rand(origin.fx_green_min, origin.fx_green_max), rand(origin.fx_blue_min, origin.fx_blue_max))
		fx_image.alpha = rand(origin.fx_alpha_min, origin.fx_alpha_max)
	else
		fx_image.icon_state = O.icon_state
	O.add_overlay(fx_image)

/datum/artifact_core/proc/hide_fx(obj/machinery/anomalous_artifact/O)
	if(O && fx_image)
		O.cut_overlay(fx_image)

/datum/artifact_core/art
	type_name = "Inert Art Piece"
	rarity_weight = 500
	min_triggers = 0
	max_triggers = 0
	valid_triggers = list()

/datum/artifact_core/healer_bio
	type_name = "Single Target Healer"
	rarity_weight = 350
	valid_origins = list("martian", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch
	)
	activ_text = "begins to pulse softly."
	deact_text = "ceases pulsing."
	react_xray = list(11, 70, 90, 9, "NONE")
	var/heal_amt = 20
	var/field_range = 0
	var/recharge_time = 0
	var/recharging = FALSE

/datum/artifact_core/healer_bio/New()
	..()
	react_heat[2] = "SURFACE DAMAGE DETECTED"
	if(prob(20))
		field_range = rand(3, 10)
	heal_amt = rand(5, 75)
	recharge_time = rand(1, 10) * 10
	if(prob(5))
		recharge_time = 0

/datum/artifact_core/healer_bio/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(..())
		return
	if(!user)
		return
	var/turf/T = get_turf(O)
	if(recharging)
		to_chat(user, SPAN_WARNING("The artifact pulses briefly but nothing happens."))
		return
	if(recharge_time > 0)
		recharging = TRUE
	if(T)
		T.visible_message(SPAN_NOTICE("<b>[O]</b> emits a wave of energy!"))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.HealDamage("All", heal_amt, heal_amt)
		O.artifact_fault_used(H)
		to_chat(H, SPAN_NOTICE("Soothing energy flows through your body."))
	if(field_range > 0 && T)
		for(var/mob/living/carbon/human/H in range(field_range, T))
			if(H == user)
				continue
			H.HealDamage("All", heal_amt, heal_amt)
			O.artifact_fault_used(H)
			to_chat(H, SPAN_NOTICE("Waves of soothing energy wash over you."))
	if(recharge_time > 0)
		addtimer(CALLBACK(src, PROC_REF(finish_recharge), O), recharge_time)

/datum/artifact_core/healer_bio/proc/finish_recharge(obj/O)
	recharging = FALSE
	if(QDELETED(O))
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_NOTICE("<b>[O]</b> becomes energized."))

/datum/artifact_core/forcefield_gen
	type_name = "Forcefield Generator"
	rarity_weight = 450
	valid_origins = list("wizard", "eldritch", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch
	)
	activ_text = "unfolds a shimmering barrier around itself!"
	deact_text = "lets its barrier collapse!"
	react_xray = list(13, 60, 95, 11, "NONE")
	var/cooldown = 0
	var/field_radius = 3
	var/field_time = 0
	var/next_activate = 0
	var/field_color = "#66ccff"
	var/field_token = 0
	var/list/obj/effect/energy_field/created_fields = list()

/datum/artifact_core/forcefield_gen/New()
	..()
	field_radius = rand(2, 6)
	field_time = rand(15, 60) SECONDS
	cooldown = rand(10, 60) SECONDS
	field_color = rgb(rand(80, 255), rand(80, 255), rand(80, 255))

/datum/artifact_core/forcefield_gen/may_activate(obj/machinery/anomalous_artifact/O)
	if(!..())
		return FALSE
	if(world.time < next_activate)
		if(O)
			O.visible_message(SPAN_WARNING("\The [O] pulses weakly but nothing happens!"))
		return FALSE
	return TRUE

/datum/artifact_core/forcefield_gen/effect_activate(obj/machinery/anomalous_artifact/O)
	if(..())
		return
	if(!O)
		return
	O.anchored = TRUE
	field_token++
	var/this_token = field_token
	spawn_fields(get_turf(O))
	addtimer(CALLBACK(src, PROC_REF(end_field), O, this_token), field_time)

/datum/artifact_core/forcefield_gen/effect_deactivate(obj/machinery/anomalous_artifact/O)
	if(..())
		return
	if(!O)
		return
	field_token++
	O.anchored = FALSE
	clear_fields()
	next_activate = world.time + cooldown

/datum/artifact_core/forcefield_gen/effect_process(obj/machinery/anomalous_artifact/O)
	if(..())
		return
	for(var/obj/effect/energy_field/F in created_fields)
		if(QDELETED(F))
			continue
		if(F.strength < 1)
			F.Strengthen(0.15)
		else if(F.strength < 5)
			F.Strengthen(0.25)

/datum/artifact_core/forcefield_gen/proc/spawn_fields(turf/T)
	if(!T)
		return
	for(var/dx = -field_radius to field_radius)
		for(var/dy = -field_radius to field_radius)
			if(max(abs(dx), abs(dy)) != field_radius)
				continue
			var/turf/F_turf = locate(T.x + dx, T.y + dy, T.z)
			if(!F_turf)
				continue
			var/obj/effect/energy_field/F = new(F_turf)
			F.strength = 1
			F.density = TRUE
			F.anchored = TRUE
			F.color = field_color
			F.set_invisibility(0)
			created_fields += F

/datum/artifact_core/forcefield_gen/proc/clear_fields()
	for(var/obj/effect/energy_field/F in created_fields)
		if(!QDELETED(F))
			qdel(F)
	created_fields.Cut()

/datum/artifact_core/forcefield_gen/proc/end_field(obj/machinery/anomalous_artifact/O, token)
	if(token != field_token)
		return
	if(!QDELETED(O))
		O.artifact_deactivate()

/datum/artifact_core/teleporter
	type_name = "Spatial Translocator"
	rarity_weight = 300
	valid_origins = list("precursor", "wizard", "eldritch")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/carbon_touch
	)
	activ_text = "begins to hum with displaced air."
	deact_text = "falls silent."
	react_xray = list(12, 85, 90, 10, "NONE")
	var/teleport_range = 20
	var/list/mob/living/teleporting = list()

/datum/artifact_core/teleporter/New()
	..()
	teleport_range = rand(10, 50)

/datum/artifact_core/teleporter/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(..())
		return
	try_teleport(user, get_turf(O))

/datum/artifact_core/teleporter/proc/try_teleport(mob/living/M, turf/center)
	if(!M || !center || (M in teleporting))
		return
	if(prob(30))
		to_chat(M, SPAN_NOTICE("A brief tingling sensation passes over you."))
		return
	to_chat(M, SPAN_WARNING("You feel a strange tug as space folds around you!"))
	teleporting += M
	addtimer(CALLBACK(src, PROC_REF(do_teleport), M, center), rand(1, 3) SECONDS)

/datum/artifact_core/teleporter/proc/do_teleport(mob/living/M, turf/center)
	teleporting -= M
	if(QDELETED(M) || !center)
		return
	var/turf/destination = get_random_turf_in_range(center, teleport_range, 5)
	if(!destination)
		return
	var/datum/effect/effect/system/spark_spread/sparks = new /datum/effect/effect/system/spark_spread()
	sparks.set_up(3, 0, get_turf(M))
	sparks.start()
	M.forceMove(destination)
	sparks = new /datum/effect/effect/system/spark_spread()
	sparks.set_up(3, 0, destination)
	sparks.start()
	to_chat(M, SPAN_WARNING("You are displaced by a sudden force!"))

/obj/machinery/anomalous_artifact
	name = "anomalous artifact"
	desc = "You can't even begin to guess what this is for."
	icon = 'icons/obj/xenoarchaeology.dmi'
	icon_state = "ano00"
	density = TRUE
	anchored = FALSE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = TRUE
	var/associated_datum = /datum/artifact_core/art
	var/datum/artifact_core/artifact_core
	var/being_used = FALSE
	var/weakref/attached_form

/obj/machinery/anomalous_artifact/Initialize()
	. = ..()
	GLOB.anomalous_artifacts += src
	setup_artifact()

/obj/machinery/anomalous_artifact/Destroy()
	GLOB.anomalous_artifacts -= src
	var/obj/item/paper/artifact_form/F = resolve_form()
	if(F)
		F.detach_from_artifact()
	attached_form = null
	artifact_deactivate()
	if(artifact_core)
		cut_overlay(artifact_core.fx_image)
		qdel(artifact_core)
		artifact_core = null
	return ..()

/obj/machinery/anomalous_artifact/proc/resolve_form()
	if(!attached_form)
		return null
	var/obj/item/paper/artifact_form/F = attached_form.resolve()
	if(!istype(F))
		attached_form = null
		return null
	return F

/obj/machinery/anomalous_artifact/examine(mob/user)
	. = ..()
	if(artifact_core && artifact_core.examine_hint && isobserver(user))
		. += SPAN_NOTICE(artifact_core.examine_hint)
	var/obj/item/paper/artifact_form/F = resolve_form()
	if(F)
		. += SPAN_NOTICE("An artifact analysis form is attached to it.")

/obj/machinery/anomalous_artifact/proc/setup_artifact(force_origin = null, force_type = null)
	if(artifact_core)
		cut_overlay(artifact_core.fx_image)
		qdel(artifact_core)
		artifact_core = null
	var/datum/artifact_core/A
	if(ispath(force_type, /datum/artifact_core))
		A = new force_type()
	else
		A = new associated_datum()
	artifact_core = A
	A.holder = src
	var/origin_name = istext(force_origin) ? force_origin : pick(A.valid_origins)
	var/datum/artifact_core_origin/O = get_artifact_core_origin(origin_name)
	if(!O)
		O = get_artifact_core_origin("ancient")
	A.origin = O
	var/datum/artifact_core_origin/App = O
	if(prob(O.scramblechance))
		var/list/other_names = list()
		for(var/origin_key in GLOB.artifact_core_origins)
			if(origin_key != origin_name)
				other_names += origin_key
		if(length(other_names))
			App = get_artifact_core_origin(pick(other_names))
	if(!App)
		App = O
	A.apparent_origin = App
	name = "[pick(App.adjectives)] [pick(App.nouns_large)]"
	desc = "You can't even begin to guess what this is for."
	icon_state = "ano[rand(0, 13)]0"
	A.touch_descriptors |= App.touch_descriptors
	A.internal_name = O.generate_name()
	A.used_names[App.type_name] = A.internal_name
	A.fault_types = list()
	for(var/fault_path in O.fault_types)
		if(fault_path in A.fault_blacklist)
			continue
		A.fault_types[fault_path] = O.fault_types[fault_path]
	A.activ_sound = length(O.activation_sounds) ? pick(O.activation_sounds) : null
	A.deact_sound = length(O.deactivation_sounds) ? pick(O.deactivation_sounds) : null
	A.react_mpct = list(O.impact_reaction_one, O.impact_reaction_two)
	A.react_heat = list(O.heat_reaction_one, O.heat_reaction_two)
	A.react_xray[1] = O.xray_absorption
	develop_artifact_fault(10)
	var/trigger_amount = rand(A.min_triggers, A.max_triggers)
	var/list/available_triggers = A.valid_triggers.Copy()
	while(trigger_amount > 0 && length(available_triggers))
		trigger_amount--
		var/trigger_path = pick(available_triggers)
		available_triggers -= trigger_path
		var/datum/artifact_core_trigger/AT = new trigger_path()
		A.triggers += AT
	A.post_setup()
	if(A.automatic_activation)
		artifact_activate()

/obj/machinery/anomalous_artifact/Process()
	if(artifact_core && artifact_core.activated)
		artifact_core.effect_process(src)

/obj/machinery/anomalous_artifact/attack_hand(mob/living/user)
	if(!user)
		return
	artifact_touched(user)
	return TRUE

/obj/machinery/anomalous_artifact/attack_robot(mob/living/user)
	return attack_hand(user)

/obj/machinery/anomalous_artifact/attackby(obj/item/W, mob/user)
	if(!user || !W)
		return ..()
	if(istype(W, /obj/item/paper/artifact_form))
		var/obj/item/paper/artifact_form/F = W
		F.attach_to_artifact(src, user)
		return TRUE
	if(isMultitool(W))
		user.visible_message(SPAN_NOTICE("\The [user] passes \the [W] over \the [src]."))
		artifact_stimulus("elec", 1000)
		return TRUE
	if(isWelder(W))
		user.visible_message(SPAN_NOTICE("\The [user] applies heat from \the [W] to \the [src]."))
		artifact_stimulus("heat", 400)
		return TRUE
	if(W.force)
		artifact_stimulus("force", W.force)
	return TRUE

/obj/machinery/anomalous_artifact/bullet_act(obj/item/projectile/P)
	if(P)
		var/impact = P.damage ? P.damage : 10
		artifact_stimulus("force", impact)
		sense_impact_pads(impact)
	return 0

/obj/machinery/anomalous_artifact/proc/sense_impact_pads(damage)
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/obj/machinery/artifact_test_apparatus/impact_pad/P in T)
		P.sense_impact(src, damage)

/obj/machinery/anomalous_artifact/emp_act()
	artifact_stimulus("elec", 800)
	artifact_stimulus("radiate", 3)

/obj/machinery/anomalous_artifact/ex_act(severity)
	switch(severity)
		if(1)
			artifact_stimulus("force", 200)
			artifact_stimulus("heat", 500)
			artifact_take_damage(60)
		if(2)
			artifact_stimulus("force", 75)
			artifact_stimulus("heat", 450)
			artifact_take_damage(35)
		if(3)
			artifact_stimulus("force", 25)
			artifact_stimulus("heat", 380)
			artifact_take_damage(15)

/obj/machinery/anomalous_artifact/proc/artifact_stimulus(stimtype, strength = 0)
	if(!stimtype || !artifact_core || !artifact_core.origin)
		return
	var/datum/artifact_core/A = artifact_core
	var/turf/T = get_turf(src)
	switch(A.origin.name)
		if("martian")
			if(stimtype == "force" && strength >= 30)
				if(T)
					T.visible_message(SPAN_ALERT("\The [src] actually looks hurt by the impact!"))
				develop_artifact_fault(33)
				artifact_take_damage(strength / 1.5)
			if(stimtype == "elec" && strength >= 3000)
				if(prob(10) && T)
					T.visible_message(SPAN_ALERT("\The [src] twitches violently!"))
				artifact_take_damage(strength / 1000)
			if(stimtype == "radiate" && strength >= 6)
				develop_artifact_fault(50)
				if(strength >= 9)
					develop_artifact_fault(75)
				artifact_take_damage(strength * 1.25)
		if("wizard")
			if(stimtype == "force" && strength >= 20)
				if(T)
					T.visible_message(SPAN_ALERT("\The [src] cracks and splinters!"))
				develop_artifact_fault(80)
				artifact_take_damage(strength * 1.5)
	if(!artifact_core || A.activated)
		return
	for(var/datum/artifact_core_trigger/AT in A.triggers)
		if(A.activated)
			break
		if(AT.stimulus_required != stimtype)
			continue
		if(AT.stimulus_matches(strength))
			artifact_activate()
		else if(AT.check_hint(strength) && istext(A.hint_text) && T)
			T.visible_message(SPAN_NOTICE("<b>\The [src]</b> [A.hint_text]"))
			break

/obj/machinery/anomalous_artifact/proc/artifact_touched(mob/living/user)
	if(!artifact_core || !user)
		return
	if(isAI(user) || isobserver(user))
		return
	if(get_dist(user, src) > 1)
		return
	var/datum/artifact_core/A = artifact_core
	artifact_stimulus(issilicon(user) ? "silitouch" : "carbtouch", 1)
	artifact_stimulus("force", 1)
	user.visible_message(SPAN_NOTICE("\The [user] touches \the [src]."))
	if(length(A.touch_descriptors))
		to_chat(user, pick(A.touch_descriptors))
	else
		to_chat(user, "You can't really tell how it feels.")
	if(A.activated)
		A.effect_touch(src, user)

/obj/machinery/anomalous_artifact/proc/artifact_activate()
	if(!artifact_core)
		return
	var/datum/artifact_core/A = artifact_core
	if(A.activated)
		return
	if(length(A.triggers) < 1 && !A.automatic_activation)
		return
	if(!A.may_activate(src))
		return
	if(A.activ_sound)
		playsound(src, A.activ_sound, 100, 1)
	if(A.activ_text)
		var/turf/T = get_turf(src)
		if(T)
			T.visible_message(SPAN_NOTICE("<b>\The [src] [A.activ_text]</b>"))
	A.activated = TRUE
	if(!A.origin || !A.origin.nofx)
		A.show_fx(src)
	else
		icon_state += "fx"
	A.effect_activate(src)

/obj/machinery/anomalous_artifact/proc/artifact_deactivate()
	if(!artifact_core)
		return
	var/datum/artifact_core/A = artifact_core
	if(!A.activated)
		return
	if(A.deact_sound)
		playsound(src, A.deact_sound, 100, 1)
	if(A.deact_text)
		var/turf/T = get_turf(src)
		if(T)
			T.visible_message(SPAN_NOTICE("<b>\The [src] [A.deact_text]</b>"))
	A.activated = FALSE
	if(!A.origin || !A.origin.nofx)
		A.hide_fx(src)
	else
		icon_state = replacetext(icon_state, "fx", "")
	A.effect_deactivate(src)

/obj/machinery/anomalous_artifact/proc/artifact_take_damage(dmg_amount)
	if(!artifact_core || !isnum(dmg_amount))
		return
	var/datum/artifact_core/A = artifact_core
	A.health = clamp(A.health - dmg_amount, 0, A.max_health)
	if(A.health <= 0)
		artifact_destroyed()

/obj/machinery/anomalous_artifact/proc/artifact_destroyed()
	if(!artifact_core)
		return
	var/datum/artifact_core/A = artifact_core
	var/turf/T = get_turf(src)
	if(T)
		if(A.origin)
			T.visible_message(SPAN_DANGER("<b>\The [src] [A.origin.destruction_text]</b>"))
		else
			T.visible_message(SPAN_DANGER("<b>\The [src] falls apart!</b>"))
	artifact_deactivate()
	log_game("artifact [A.type_name] destroyed at [x],[y],[z].")
	qdel(src)

/obj/machinery/anomalous_artifact/proc/develop_artifact_fault(faultprob, messageprob = 5)
	if(!artifact_core || !isnum(faultprob))
		return
	var/datum/artifact_core/A = artifact_core
	if(A.origin && A.origin.name == "eldritch")
		faultprob *= 2
	faultprob = clamp(faultprob, 0, 100)
	if(prob(faultprob) && length(A.fault_types))
		var/fault_path = pickweight(A.fault_types)
		if(ispath(fault_path, /datum/artifact_core_fault))
			var/datum/artifact_core_fault/F = new fault_path()
			F.holder = A
			A.faults += F
			if(A.activated && prob(messageprob))
				var/turf/T = get_turf(src)
				if(T)
					T.visible_message(SPAN_NOTICE("\The [name] [F.add_message]"))

/obj/machinery/anomalous_artifact/proc/artifact_fault_used(mob/living/user, atom/cosmeticSource = null)
	if(!artifact_core)
		return
	var/datum/artifact_core/A = artifact_core
	if(!length(A.faults))
		return
	if(!cosmeticSource)
		cosmeticSource = src
	for(var/datum/artifact_core_fault/F in A.faults)
		if(prob(F.trigger_prob))
			F.deploy(src, user, cosmeticSource)
			if(F.halt_loop)
				break

/proc/spawn_anomalous_artifact(atom/T, force_origin = null, force_type = null)
	if(!T)
		return
	var/turf/location = get_turf(T)
	if(!location)
		return
	var/datum/artifact_core/picked = force_type
	if(!ispath(picked, /datum/artifact_core))
		picked = pickweight(get_artifact_core_spawnpool())
	if(!ispath(picked, /datum/artifact_core))
		picked = /datum/artifact_core/art
	var/obj_type = initial(picked.associated_object)
	var/obj/machinery/anomalous_artifact/A = new obj_type(location)
	A.setup_artifact(force_origin, picked)
	return A


/datum/artifact_core/heatwave
	type_name = "Heat Surge"
	rarity_weight = 365
	valid_origins = list("ancient", "eldritch", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch,
		/datum/artifact_core_trigger/heat
	)
	activ_text = "erupts into a column of roaring flame!"
	deact_text = "smothers its flames."
	react_xray = list(12, 35, 85, 5, "POROUS")
	examine_hint = "It is covered in very conspicuous scorched markings."
	var/fire_range = 4
	var/temperature = 7000
	var/recharge_time = 20 SECONDS
	var/next_burst = 0

/datum/artifact_core/heatwave/New()
	..()
	fire_range = rand(2, 6)
	temperature = rand(4000, 8900)
	if(prob(25))
		fire_range = rand(2, 10)
		temperature = rand(1000, 10000)
	recharge_time = rand(10, 30) SECONDS

/datum/artifact_core/heatwave/may_activate(obj/machinery/anomalous_artifact/O)
	if(!..())
		return FALSE
	if(world.time < next_burst)
		if(O)
			O.visible_message(SPAN_WARNING("\The [O] shudders but nothing happens!"))
		return FALSE
	return TRUE

/datum/artifact_core/heatwave/effect_activate(obj/machinery/anomalous_artifact/O)
	if(..())
		return
	var/turf/T = get_turf(O)
	if(!T)
		return
	O.visible_message(SPAN_DANGER("<b>\The [O] erupts into a huge column of flames!</b>"))
	playsound(T, 'sounds/effects/Explosion1.ogg', 60, 1)
	for(var/turf/affected in range(fire_range, T))
		affected.hotspot_expose(max(temperature, 700), 200)
	for(var/mob/living/L in range(fire_range, T))
		L.adjust_fire_stacks(3)
		L.IgniteMob()
		shake_camera(L, 5, 4)
	next_burst = world.time + recharge_time
	addtimer(CALLBACK(src, PROC_REF(finish_burst), O), 3 SECONDS)

/datum/artifact_core/heatwave/proc/finish_burst(obj/machinery/anomalous_artifact/O)
	if(!QDELETED(O))
		O.artifact_deactivate()

/datum/artifact_core/lamp
	type_name = "Light Emitter"
	rarity_weight = 450
	valid_origins = list("martian", "wizard", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch
	)
	activ_text = "begins to emit a steady light!"
	deact_text = "goes dark and quiet."
	react_xray = list(10, 90, 90, 11, "NONE")
	var/light_brightness = 1
	var/light_range = 6
	var/light_color = "#ffffff"

/datum/artifact_core/lamp/New()
	..()
	light_brightness = max(0.5, rand(5, 10) / 10)
	light_range = rand(4, 9)
	light_color = rgb(rand(80, 255), rand(80, 255), rand(80, 255))

/datum/artifact_core/lamp/effect_activate(obj/machinery/anomalous_artifact/O)
	if(..())
		return
	if(!O)
		return
	O.anchored = TRUE
	O.set_light(light_brightness, 1, light_range, l_color = light_color)
	playsound(O, 'sounds/machines/chime.ogg', 40, 1)

/datum/artifact_core/lamp/effect_deactivate(obj/machinery/anomalous_artifact/O)
	if(..())
		return
	if(!O)
		return
	O.anchored = FALSE
	O.set_light(0)
	playsound(O, 'sounds/machines/buzz-two.ogg', 40, 1)

/datum/artifact_core/injector
	type_name = "Reagent Injector"
	rarity_weight = 350
	valid_origins = list("ancient", "martian", "eldritch", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch
	)
	activ_text = "opens up, revealing an array of strange needles!"
	deact_text = "closes itself up."
	react_xray = list(8, 60, 75, 11, "SEGMENTED")
	var/list/reagent_types = list()
	var/injection_amount = 10
	var/recharge_time = 0
	var/recharging = FALSE

/datum/artifact_core/injector/New()
	..()
	injection_amount = rand(3, 25)
	recharge_time = rand(10, 60) SECONDS
	if(prob(10))
		recharge_time = 0

/datum/artifact_core/injector/post_setup()
	..()
	var/list/medicine_pool = list(
		/datum/reagent/medicine/bicaridine,
		/datum/reagent/medicine/kelotane,
		/datum/reagent/medicine/dylovene,
		/datum/reagent/medicine/dexalin,
		/datum/reagent/medicine/inaprovaline,
		/datum/reagent/medicine/tricordrazine,
		/datum/reagent/medicine/stimulant
	)
	var/list/toxin_pool = list(
		/datum/reagent/toxin,
		/datum/reagent/toxin/chlorine,
		/datum/reagent/toxin/phoron,
		/datum/reagent/toxin/plasticide,
		/datum/reagent/medicine/painkiller/tramadol,
		/datum/reagent/medicine/antidepressant/paroxetine,
		/datum/reagent/ethanol/vodka
	)
	var/list/ancient_pool = list(
		/datum/reagent/medicine/hyronalin,
		/datum/reagent/medicine/dexalin,
		/datum/reagent/medicine/alkysine,
		/datum/reagent/medicine/stimulant,
		/datum/reagent/toxin/plasticide,
		/datum/reagent/toxin/chlorine
	)
	var/list/pool = medicine_pool + toxin_pool
	if(origin)
		switch(origin.name)
			if("martian")
				pool = medicine_pool
			if("eldritch")
				pool = toxin_pool
			if("ancient")
				pool = ancient_pool
	reagent_types = list()
	var/loops = rand(1, 3)
	while(loops > 0)
		loops--
		reagent_types += pick(pool)

/datum/artifact_core/injector/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(..())
		return
	if(!user || !iscarbon(user))
		return
	var/mob/living/carbon/C = user
	if(!C.reagents || !length(reagent_types))
		return
	if(recharging)
		to_chat(C, SPAN_WARNING("\The [O] clicks but nothing happens."))
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_ALERT("\The [O] jabs [user] with a needle and injects something!"))
	playsound(T || O, 'sounds/effects/fastbeep.ogg', 40, 1)
	for(var/reagent_type in reagent_types)
		if(QDELETED(C) || !C.reagents)
			break
		C.reagents.add_reagent(reagent_type, injection_amount)
	O.artifact_fault_used(C)
	if(recharge_time > 0)
		recharging = TRUE
		addtimer(CALLBACK(src, PROC_REF(finish_recharge), O), recharge_time)

/datum/artifact_core/injector/proc/finish_recharge(obj/machinery/anomalous_artifact/O)
	recharging = FALSE
	if(!QDELETED(O))
		var/turf/T = get_turf(O)
		if(T)
			T.visible_message(SPAN_NOTICE("<b>\The [O]</b> fills its needles again."))

/datum/artifact_core/flinger
	type_name = "Launcher"
	rarity_weight = 350
	valid_origins = list("martian", "precursor", "wizard", "eldritch", "ancient")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch
	)
	activ_text = "begins to build tension."
	deact_text = "relaxes."
	react_xray = list(11, 70, 90, 9, "FIBROUS")
	var/fling_range = 1
	var/throw_speed = 3
	var/recharge_time = 10 SECONDS
	var/recharging = FALSE
	var/random_dir_every_time = TRUE

/datum/artifact_core/flinger/New()
	..()
	fling_range = rand(1, 15)
	if(prob(25))
		random_dir_every_time = FALSE
	recharge_time = rand(1, 10) SECONDS
	if(prob(5))
		recharge_time = 0

/datum/artifact_core/flinger/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(..())
		return
	if(!user || !isturf(user.loc))
		return
	if(recharging)
		to_chat(user, SPAN_NOTICE("\The [O] twitches, but nothing else happens."))
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_NOTICE("<b>\The [O]</b> lunges!"))
	playsound(T || O, 'sounds/effects/fastbeep.ogg', 50, 1)
	var/throw_dir = get_dir(O, user)
	if(random_dir_every_time || !throw_dir)
		throw_dir = pick(GLOB.cardinal)
	var/turf/target = get_edge_target_turf(user, throw_dir)
	if(target)
		user.throw_at(target, fling_range, throw_speed)
	O.artifact_fault_used(user)
	if(recharge_time > 0)
		recharging = TRUE
		addtimer(CALLBACK(src, PROC_REF(tension_again), O), recharge_time)

/datum/artifact_core/flinger/proc/tension_again(obj/machinery/anomalous_artifact/O)
	recharging = FALSE
	if(!QDELETED(O))
		var/turf/T = get_turf(O)
		if(T)
			T.visible_message(SPAN_NOTICE("<b>\The [O]</b> tenses up again!"))

/datum/artifact_core/recaller
	type_name = "Recaller"
	rarity_weight = 450
	valid_origins = list("wizard", "eldritch", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch
	)
	react_xray = list(15, 75, 90, 3, "ANOMALOUS")
	var/recall_delay = 10 SECONDS
	var/list/pending_recalls = list()

/datum/artifact_core/recaller/New()
	..()
	recall_delay = rand(5, 60) SECONDS

/datum/artifact_core/recaller/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(..())
		return
	if(!user || !ismob(user))
		return
	var/weakref/user_ref = weakref(user)
	if(!user_ref || (user_ref in pending_recalls))
		return
	pending_recalls += user_ref
	to_chat(user, SPAN_WARNING("You feel a strange pull at your core."))
	var/turf/T = get_turf(O)
	playsound(T || O, 'sounds/effects/fastbeep.ogg', 40, 1)
	O.artifact_fault_used(user)
	addtimer(CALLBACK(src, PROC_REF(recall_mob), user_ref, weakref(O)), recall_delay)

/datum/artifact_core/recaller/proc/recall_mob(weakref/user_ref, weakref/artifact_ref)
	pending_recalls -= user_ref
	if(QDELETED(src) || !user_ref)
		return
	var/mob/living/M = user_ref.resolve()
	var/obj/machinery/anomalous_artifact/O = artifact_ref ? artifact_ref.resolve() : null
	if(!istype(M) || !istype(O) || !activated || QDELETED(O) || O.artifact_core != src)
		return
	var/turf/T = get_turf(O)
	if(!T)
		return
	M.visible_message(SPAN_ALERT("<b>\The [M]</b> is suddenly pulled through space!"))
	playsound(M, 'sounds/effects/fastbeep.ogg', 50, 1)
	M.forceMove(T)
	O.artifact_fault_used(M)

/datum/artifact_core/mutator
	type_name = "Mutagenic Field"
	rarity_weight = 200
	valid_origins = list("martian", "wizard", "eldritch", "precursor")
	valid_triggers = list(
		/datum/artifact_core_trigger/force,
		/datum/artifact_core_trigger/electric,
		/datum/artifact_core_trigger/heat,
		/datum/artifact_core_trigger/radiation,
		/datum/artifact_core_trigger/carbon_touch,
		/datum/artifact_core_trigger/silicon_touch
	)
	activ_text = "begins glowing with an eerie light!"
	deact_text = "falls dark and quiet."
	react_xray = list(10, 90, 80, 10, "NONE")
	var/mutation_granted = null
	var/mutation_time = 0
	var/recharge_time = 30 SECONDS
	var/ready = TRUE
	var/list/mutation_pool = list(
		MUTATION_XRAY,
		MUTATION_COLD_RESISTANCE,
		MUTATION_LASER,
		MUTATION_HEAL,
		MUTATION_SPACERES,
		MUTATION_CLUMSY,
		MUTATION_HULK
	)

/datum/artifact_core/mutator/New()
	..()
	mutation_granted = pick(mutation_pool)
	mutation_time = rand(30, 180) SECONDS
	if(prob(5))
		mutation_time = 0
	recharge_time = rand(30, 120) SECONDS
	if(prob(5))
		recharge_time = 0

/datum/artifact_core/mutator/effect_touch(obj/machinery/anomalous_artifact/O, mob/living/user)
	if(..())
		return
	if(!user || !ishuman(user) || !ready || !mutation_granted)
		return
	if(mutation_granted in user.mutations)
		to_chat(user, SPAN_NOTICE("You already feel altered by \the [O]."))
		return
	var/turf/T = get_turf(O)
	if(T)
		T.visible_message(SPAN_ALERT("<b>\The [O]</b> envelops [user] in a strange light!"))
	playsound(T || O, 'sounds/effects/fastbeep.ogg', 50, 1)
	user.mutations.Add(mutation_granted)
	user.update_mutations()
	O.artifact_fault_used(user)
	ready = FALSE
	var/weakref/user_ref = weakref(user)
	var/this_mutation = mutation_granted
	var/effect_time = mutation_time > 0 ? mutation_time : rand(60, 300) SECONDS
	addtimer(CALLBACK(src, PROC_REF(remove_mutation), user_ref, this_mutation), effect_time)
	if(recharge_time > 0)
		addtimer(CALLBACK(src, PROC_REF(glow_again), O), recharge_time)

/datum/artifact_core/mutator/proc/remove_mutation(weakref/user_ref, mutation_id)
	var/mob/living/M = user_ref ? user_ref.resolve() : null
	if(!istype(M))
		return
	M.mutations.Remove(mutation_id)
	M.update_mutations()
	if(M.client)
		to_chat(M, SPAN_NOTICE("The strange alteration fades from your body."))

/datum/artifact_core/mutator/proc/glow_again(obj/machinery/anomalous_artifact/O)
	ready = TRUE
	if(!QDELETED(O) && activated)
		var/turf/T = get_turf(O)
		if(T)
			T.visible_message(SPAN_NOTICE("<b>\The [O]</b> begins to glow again."))


/obj/item/paper/artifact_form
	name = "artifact analysis form"
	desc = "A standardized form for classifying anomalous artifacts, with a strip of adhesive on the back."
	show_title = FALSE
	var/artifact_origin = ""
	var/artifact_type = ""
	var/artifact_triggers = ""
	var/artifact_faults = ""
	var/artifact_details = ""
	var/list/crossed = list()
	var/last_analysis = 0
	var/last_analysis_errors = ""
	var/weakref/attached_artifact

/obj/item/paper/artifact_form/Destroy()
	detach_from_artifact()
	return ..()

/obj/item/paper/artifact_form/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/pen))
		add_fingerprint(user)
		tgui_interact(user)
		return TRUE
	return ..()

/obj/item/paper/artifact_form/attack_self(mob/living/user)
	if(user.a_intent == I_HURT)
		return ..()
	tgui_interact(user)
	return TRUE

/obj/item/paper/artifact_form/proc/resolve_artifact()
	if(!attached_artifact)
		return null
	var/obj/machinery/anomalous_artifact/O = attached_artifact.resolve()
	if(!istype(O))
		attached_artifact = null
		return null
	return O

/obj/item/paper/artifact_form/proc/attach_to_artifact(obj/machinery/anomalous_artifact/O, mob/user)
	if(!O || !user)
		return FALSE
	if(resolve_artifact() == O)
		to_chat(user, SPAN_NOTICE("\The [src] is already attached to \the [O]."))
		return FALSE
	if(resolve_artifact())
		detach_from_artifact()
	attached_artifact = weakref(O)
	O.attached_form = weakref(src)
	user.visible_message(
		SPAN_NOTICE("\The [user] sticks \the [src] onto \the [O]."),
		SPAN_NOTICE("You stick \the [src] onto \the [O]."))
	check_artifact_vars()
	return TRUE

/obj/item/paper/artifact_form/proc/detach_from_artifact()
	var/obj/machinery/anomalous_artifact/O = resolve_artifact()
	if(O)
		O.attached_form = null
	attached_artifact = null

/obj/item/paper/artifact_form/proc/trigger_required(datum/artifact_core/A)
	if(!A || A.automatic_activation)
		return FALSE
	if(length(A.triggers))
		return TRUE
	return A.max_triggers > 0

/obj/item/paper/artifact_form/proc/check_artifact_vars()
	var/obj/machinery/anomalous_artifact/O = resolve_artifact()
	last_analysis = 0
	last_analysis_errors = ""
	if(!O || !O.artifact_core)
		return FALSE
	var/datum/artifact_core/A = O.artifact_core
	var/list/errors = list()
	if(A.origin && A.origin.type_name == artifact_origin)
		last_analysis++
	else
		errors += "origin"
	if(A.type_name == artifact_type)
		last_analysis++
	else
		errors += "type"
	if(trigger_required(A))
		var/matched_trigger = FALSE
		for(var/datum/artifact_core_trigger/T in A.triggers)
			if(T.type_name == artifact_triggers)
				matched_trigger = TRUE
				break
		if(matched_trigger)
			last_analysis++
		else
			errors += "trigger"
	else
		last_analysis++
	last_analysis_errors = errors.Join(", ")
	if(artifact_origin)
		for(var/origin_key in GLOB.artifact_core_origins)
			var/datum/artifact_core_origin/OR = get_artifact_core_origin(origin_key)
			if(!OR || OR.type_name != artifact_origin)
				continue
			if(!A.used_names[artifact_origin])
				A.used_names[artifact_origin] = OR.generate_name()
			O.SetName(A.used_names[artifact_origin])
			break
	return last_analysis

/obj/item/paper/artifact_form/tgui_interact(mob/user, datum/tgui/ui)
	if(isclient(user))
		var/client/C = user
		user = C.mob
	if(!user)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ArtifactForm", name)
		ui.open()

/obj/item/paper/artifact_form/tgui_data(mob/user)
	var/list/data = list()
	var/obj/machinery/anomalous_artifact/O = resolve_artifact()
	var/obj/item/active = user ? user.get_active_hand() : null
	data["origins"] = get_artifact_core_origin_names()
	data["types"] = get_artifact_core_type_names()
	data["triggers"] = get_artifact_core_trigger_names()
	data["artifact_origin"] = artifact_origin
	data["artifact_type"] = artifact_type
	data["artifact_triggers"] = artifact_triggers
	data["artifact_faults"] = artifact_faults
	data["artifact_details"] = artifact_details
	data["crossed"] = crossed
	data["has_pen"] = isghost(user) || istype(active, /obj/item/pen)
	data["attached"] = O ? TRUE : FALSE
	data["attached_name"] = O ? O.name : ""
	data["last_analysis"] = last_analysis
	data["last_analysis_errors"] = last_analysis_errors
	return data

/obj/item/paper/artifact_form/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	var/mob/user = usr
	if(!user)
		return TRUE
	var/obj/item/active = user.get_active_hand()
	if(!isghost(user) && !istype(active, /obj/item/pen))
		to_chat(user, SPAN_WARNING("You need a pen to write on \the [src]."))
		return TRUE
	switch(action)
		if("origin")
			var/new_origin = params["value"]
			if(!(new_origin in get_artifact_core_origin_names()))
				return TRUE
			if(artifact_origin == new_origin)
				artifact_origin = ""
				crossed += new_origin
			else
				crossed -= new_origin
				artifact_origin = new_origin
		if("type")
			var/new_type = params["value"]
			if(!(new_type in get_artifact_core_type_names()))
				return TRUE
			if(artifact_type == new_type)
				artifact_type = ""
				crossed += new_type
			else
				crossed -= new_type
				artifact_type = new_type
		if("trigger")
			var/new_trigger = params["value"]
			if(!(new_trigger in get_artifact_core_trigger_names()))
				return TRUE
			if(artifact_triggers == new_trigger)
				artifact_triggers = ""
				crossed += new_trigger
			else
				crossed -= new_trigger
				artifact_triggers = new_trigger
		if("fault")
			artifact_faults = sanitize(params["value"], MAX_PAPER_MESSAGE_LEN)
		if("detail")
			artifact_details = sanitize(params["value"], MAX_PAPER_MESSAGE_LEN)
		if("detach")
			detach_from_artifact()
		else
			return FALSE
	add_fingerprint(user)
	check_artifact_vars()
	return TRUE


/client/proc/spawn_artifact()
	set name = "Spawn Anomalous Artifact"
	set category = "Admin"
	set desc = "Spawn a new anomalous artifact at your location."
	if(!check_rights(R_ADMIN) || !mob)
		return
	var/turf/T = get_turf(mob)
	if(!T)
		return
	var/type_choice = tgui_input_list(mob, "Choose an artifact type:", "Spawn Anomalous Artifact", list("Random") + get_artifact_core_type_names())
	if(!type_choice)
		return
	var/origin_choice = tgui_input_list(mob, "Choose an artifact origin:", "Spawn Anomalous Artifact", list("Random") + get_artifact_core_origin_names())
	if(!origin_choice)
		return
	var/force_type = null
	if(type_choice != "Random")
		for(var/core_type in subtypesof(/datum/artifact_core))
			if(initial(core_type:type_name) == type_choice)
				force_type = core_type
				break
	var/force_origin = null
	if(origin_choice != "Random")
		for(var/origin_key in GLOB.artifact_core_origins)
			var/datum/artifact_core_origin/OR = get_artifact_core_origin(origin_key)
			if(OR && OR.type_name == origin_choice)
				force_origin = origin_key
				break
	var/obj/machinery/anomalous_artifact/A = spawn_anomalous_artifact(T, force_origin, force_type)
	if(!A)
		to_chat(mob, SPAN_WARNING("Failed to spawn an artifact."))
		return
	var/datum/artifact_core/AC = A.artifact_core
	var/type_label = AC ? AC.type_name : "unknown"
	log_and_message_staff("ARTIFACT: [ckey] spawned [type_label] at [A.x],[A.y],[A.z] ([origin_choice]).")
	to_chat(mob, SPAN_NOTICE("Spawned [A.name] ([type_label], origin [origin_choice] at [A.x],[A.y],[A.z])."))

/client/proc/artifact_controller()
	set name = "Artifact Controller"
	set category = "Admin"
	set desc = "Inspect and manipulate anomalous artifacts in the world."
	if(!check_rights(R_ADMIN) || !mob)
		return
	while(TRUE)
		var/list/entries = list()
		var/list/artifact_map = list()
		for(var/obj/machinery/anomalous_artifact/A in GLOB.anomalous_artifacts)
			if(QDELETED(A))
				continue
			var/datum/artifact_core/AC = A.artifact_core
			var/type_part = ""
			if(AC)
				type_part = " ([AC.type_name])"
			var/active_part = ""
			if(AC && AC.activated)
				active_part = " - ACTIVE"
			var/label = "[A.name][type_part] at [A.x],[A.y],[A.z][active_part]"
			if(artifact_map[label])
				label = "[label] ([REF(A)])"
			entries += label
			artifact_map[label] = A
		if(!length(entries))
			to_chat(mob, SPAN_NOTICE("No anomalous artifacts exist."))
			return
		entries += "Cancel"
		var/choice = tgui_input_list(mob, "Select an artifact:", "Artifact Controller", entries)
		if(!choice || choice == "Cancel")
			return
		var/obj/machinery/anomalous_artifact/A = artifact_map[choice]
		if(!A || QDELETED(A))
			continue
		handle_artifact_action(A)

/client/proc/handle_artifact_action(obj/machinery/anomalous_artifact/A)
	var/list/actions = list("View Details", "Activate", "Deactivate", "Damage 25", "Destroy", "Teleport To Me", "Spawn Analysis Form", "Cancel")
	var/action = tgui_input_list(mob, "Action on [A.name]:", "Artifact Controller", actions)
	if(!action || action == "Cancel")
		return
	log_and_message_staff("ARTIFACT: [ckey] used Artifact Controller action '[action]' on [A.name] at [A.x],[A.y],[A.z].")
	switch(action)
		if("View Details")
			var/datum/artifact_core/AC = A.artifact_core
			if(!AC)
				to_chat(mob, SPAN_NOTICE("\The [A] has no artifact datum."))
				return
			var/catalogued = AC.internal_name ? AC.internal_name : "uncatalogued"
			var/origin_label = AC.origin ? AC.origin.type_name : "unknown"
			var/origin_key_label = AC.origin ? AC.origin.name : "?"
			var/apparent_label = AC.apparent_origin ? AC.apparent_origin.type_name : "unknown"
			var/active_label = AC.activated ? "yes" : "no"
			var/auto_label = AC.automatic_activation ? "yes" : "no"
			var/out = "<b>Artifact details:</b> [AC.type_name] ([catalogued])<br>"
			out += "True origin: [origin_label] ([origin_key_label]); apparent: [apparent_label]<br>"
			out += "Health: [AC.health]/[AC.max_health]; activated: [active_label]; automatic: [auto_label]<br>"
			out += "Triggers: "
			if(length(AC.triggers))
				var/list/trigger_names = list()
				for(var/datum/artifact_core_trigger/T in AC.triggers)
					var/amount_label = T.do_amount_check ? " [T.stimulus_amount]" : ""
					trigger_names += "[T.type_name] ([T.stimulus_required], [T.stimulus_type][amount_label])"
				out += trigger_names.Join("; ")
			else
				out += "none"
			out += "<br>Faults: "
			if(length(AC.faults))
				var/list/fault_names = list()
				for(var/datum/artifact_core_fault/F in AC.faults)
					fault_names += F.type_name
				out += fault_names.Join("; ")
			else
				out += "none"
			to_chat(mob, SPAN_NOTICE(out))
		if("Activate")
			var/was_active = A.artifact_core && A.artifact_core.activated
			A.artifact_activate()
			if(A.artifact_core && A.artifact_core.activated && !was_active)
				to_chat(mob, SPAN_NOTICE("\The [A] is now active."))
			else if(!was_active)
				to_chat(mob, SPAN_WARNING("\The [A] refused to activate (no trigger, on cooldown, or already active)."))
		if("Deactivate")
			A.artifact_deactivate()
			to_chat(mob, SPAN_NOTICE("\The [A] has been deactivated."))
		if("Damage 25")
			A.artifact_take_damage(25)
			if(!QDELETED(A))
				to_chat(mob, SPAN_NOTICE("\The [A] has been damaged. Remaining integrity: [A.artifact_core ? A.artifact_core.health : 0]."))
		if("Destroy")
			if(!QDELETED(A))
				A.artifact_destroyed()
			to_chat(mob, SPAN_NOTICE("\The [A] has been destroyed."))
		if("Teleport To Me")
			var/turf/T = get_turf(mob)
			if(T && !QDELETED(A))
				A.anchored = FALSE
				A.forceMove(T)
				to_chat(mob, SPAN_NOTICE("\The [A] has been moved to your location."))
		if("Spawn Analysis Form")
			var/turf/T = get_turf(A)
			if(T)
				new /obj/item/paper/artifact_form(T)
				to_chat(mob, SPAN_NOTICE("Spawned an artifact analysis form at [A.x],[A.y],[A.z]."))


/obj/machinery/artifact_test_apparatus
	name = "artifact test apparatus"
	desc = "A device designed to expose anomalous artifacts to controlled stimuli."
	icon = 'icons/obj/xenoarchaeology.dmi'
	icon_state = "xenoarch_scanner"
	anchored = TRUE
	density = FALSE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = TRUE
	var/last_reading = ""
	var/last_strength = null

/obj/machinery/artifact_test_apparatus/proc/get_targets()
	var/list/targets = list()
	var/turf/T = get_turf(src)
	if(!T)
		return targets
	for(var/obj/machinery/anomalous_artifact/A in T)
		if(!QDELETED(A) && A.artifact_core)
			targets += A
	return targets

/obj/machinery/artifact_test_apparatus/proc/has_targets(mob/user)
	if(length(get_targets()))
		return TRUE
	if(user)
		to_chat(user, SPAN_WARNING("No anomalous artifact is placed on \the [src]."))
	return FALSE

/obj/machinery/artifact_test_apparatus/interface_interact(mob/user)
	interact_with(user)
	return TRUE

/obj/machinery/artifact_test_apparatus/proc/interact_with(mob/user)
	return

/obj/machinery/artifact_test_apparatus/examine(mob/user)
	. = ..()
	if(!isnull(last_strength))
		. += SPAN_NOTICE("Last test strength: [last_strength].")
	if(last_reading)
		. += SPAN_NOTICE("Last reading: [last_reading]")

/obj/machinery/artifact_test_apparatus/impact_pad
	name = "impact sensor pad"
	desc = "A floor pad that measures the physical reactions of artifacts placed on it and can deliver a calibrated strike."
	color = "#cc9966"
	var/last_impact = 0

/obj/machinery/artifact_test_apparatus/impact_pad/interact_with(mob/user)
	if(!has_targets(user))
		return
	var/list/options = list("Measure impact response", "Strike (5)", "Strike (20)", "Strike (50)", "Strike (100)", "Cancel")
	var/choice = tgui_input_list(user, "Select an action:", "Impact Pad", options)
	if(!choice || choice == "Cancel")
		return
	if(choice == "Measure impact response")
		measure(user)
		return
	var/strength = 0
	switch(choice)
		if("Strike (5)")
			strength = 5
		if("Strike (20)")
			strength = 20
		if("Strike (50)")
			strength = 50
		if("Strike (100)")
			strength = 100
	if(strength <= 0)
		return
	apply_strike(user, strength)

/obj/machinery/artifact_test_apparatus/impact_pad/proc/apply_strike(mob/user, strength)
	if(!has_targets(user))
		return
	var/turf/T = get_turf(src)
	if(T)
		T.visible_message(SPAN_NOTICE("\The [src] delivers a sharp mechanical blow!"))
	playsound(T || src, 'sounds/items/Deconstruct.ogg', 50, 1)
	last_strength = strength
	last_impact = strength
	for(var/obj/machinery/anomalous_artifact/A in get_targets())
		A.artifact_stimulus("force", strength)
	measure(user)

/obj/machinery/artifact_test_apparatus/impact_pad/proc/get_impact_reading(datum/artifact_core/AC, force)
	var/amplitude = force * AC.react_mpct[1]
	var/frequency = force * AC.react_mpct[2]
	if(frequency != 0 && length(AC.faults))
		var/fault_pad = max(1, round(length(AC.faults) / 2))
		frequency += rand(fault_pad, length(AC.faults) * 2)
	if(AC.origin && AC.origin.name == "eldritch" && prob(25))
		amplitude *= 5
		frequency *= 5
	return "vibration amplitude [amplitude], frequency [frequency]"

/obj/machinery/artifact_test_apparatus/impact_pad/proc/measure(mob/user)
	var/list/targets = get_targets()
	if(!length(targets))
		return
	var/obj/machinery/anomalous_artifact/A = targets[1]
	if(!A || !A.artifact_core)
		return
	var/datum/artifact_core/AC = A.artifact_core
	var/strength = last_strength ? last_strength : 10
	last_reading = get_impact_reading(AC, strength)
	to_chat(user, SPAN_NOTICE("\The [src] reports: [last_reading]"))

/obj/machinery/artifact_test_apparatus/impact_pad/proc/sense_impact(obj/machinery/anomalous_artifact/A, damage)
	if(!A || !A.artifact_core)
		return
	last_impact = damage
	last_strength = damage
	var/datum/artifact_core/AC = A.artifact_core
	last_reading = get_impact_reading(AC, damage)
	var/turf/T = get_turf(src)
	if(T)
		T.visible_message(SPAN_NOTICE("\The [src] reports: [last_reading]"))

/obj/machinery/artifact_test_apparatus/electrobox
	name = "electrobox"
	desc = "A grounded cage that exposes artifacts to a controlled electrical discharge and measures their reaction."
	color = "#99ccff"
	var/list/strengths = list(5, 50, 250, 1000, 2500, 5000)

/obj/machinery/artifact_test_apparatus/electrobox/interact_with(mob/user)
	if(!has_targets(user))
		return
	var/choice = tgui_input_list(user, "Select discharge strength:", "Electrobox", strengths)
	if(!choice)
		return
	var/turf/T = get_turf(src)
	if(T)
		T.visible_message(SPAN_ALERT("\The [src] crackles and discharges [choice] watts!"))
	var/datum/effect/effect/system/spark_spread/sparks = new /datum/effect/effect/system/spark_spread()
	sparks.set_up(4, 1, T || get_turf(src))
	sparks.start()
	playsound(T || src, 'sounds/effects/sparks1.ogg', 60, 1)
	last_strength = choice
	var/list/targets = get_targets()
	for(var/obj/machinery/anomalous_artifact/A in targets)
		A.artifact_stimulus("elec", choice)
	var/obj/machinery/anomalous_artifact/A = length(targets) ? targets[1] : null
	if(A && A.artifact_core)
		var/datum/artifact_core/AC = A.artifact_core
		var/current = choice * AC.react_elec[1]
		var/capacity = AC.react_elec[2]
		var/interference = AC.react_elec[3]
		if(AC.origin && AC.origin.name == "eldritch" && prob(25))
			interference += rand(-7, 7)
		last_reading = "current [current], capacity [capacity], interference [interference]"
		to_chat(user, SPAN_NOTICE("\The [src] reports: [last_reading]"))

/obj/machinery/artifact_test_apparatus/xray
	name = "x-ray scanner"
	desc = "Performs radiography on an artifact placed on it, revealing its internal structure, while exposing it to a low dose of radiation."
	color = "#99ff99"

/obj/machinery/artifact_test_apparatus/xray/interact_with(mob/user)
	if(!has_targets(user))
		return
	var/strength = tgui_input_number(user, "Select radiation strength (1-10):", "X-Ray Scanner", 1, 10, 1)
	if(!strength)
		return
	strength = clamp(round(strength), 1, 10)
	last_strength = strength * 10
	scan(user, strength)

/obj/machinery/artifact_test_apparatus/xray/proc/scan(mob/user, rad_strength)
	var/list/targets = get_targets()
	if(!length(targets))
		return
	var/obj/machinery/anomalous_artifact/A = targets[1]
	var/datum/artifact_core/AC = A.artifact_core
	if(!AC)
		return
	var/turf/T = get_turf(src)
	if(T)
		T.visible_message(SPAN_NOTICE("\The [src] hums as it scans \the [A]."))
	playsound(T || src, 'sounds/machines/chime.ogg', 50, 1)
	var/density = AC.react_xray[1]
	var/consistency = AC.react_xray[2]
	var/integrity = AC.react_xray[3]
	var/responsive = AC.react_xray[4]
	var/features = AC.react_xray[5]
	if(AC.origin)
		switch(AC.origin.name)
			if("eldritch")
				if(prob(33))
					var/rv = rand(2, 6)
					if(prob(50))
						density *= rv
					else
						density /= rv
				if(prob(6))
					density = TRUE
				if(prob(20))
					consistency *= rand(2, 6)
				if(prob(33))
					var/iv = rand(2, 4)
					if(prob(50))
						integrity *= iv
					else
						integrity /= iv
				if(prob(33))
					responsive += rand(-2, 2)
				if(prob(6))
					features = "ERROR"
			if("martian")
				consistency = min(consistency, 85)
				integrity = min(integrity, 80)
				responsive -= 3
				features += ", ORGANIC"
	integrity -= 7 * length(AC.faults)
	var/response_label = "NO RESPONSE"
	if(responsive <= rad_strength)
		response_label = "WEAK RESPONSE"
	if(AC.get_trigger_by_string("radiate"))
		if(response_label == "WEAK RESPONSE")
			response_label = "POWERFUL RESPONSE"
		else
			response_label = "STRONG RESPONSE"
	var/integrity_label = "[integrity]"
	if(integrity < 0)
		integrity_label = "< 1"
	last_reading = "density [density], consistency [consistency], integrity [integrity_label], response [response_label], traits [features]"
	to_chat(user, SPAN_NOTICE("\The [src] reports: [last_reading]"))
	A.artifact_stimulus("radiate", rad_strength)

/obj/machinery/artifact_test_apparatus/heater
	name = "heater plate"
	desc = "A heated plate that exposes artifacts to controlled temperatures and measures their thermal response."
	color = "#ff9966"
	var/min_temp = 200
	var/max_temp = 1000

/obj/machinery/artifact_test_apparatus/heater/interact_with(mob/user)
	if(!has_targets(user))
		return
	var/temp = tgui_input_number(user, "Select target temperature in Kelvin ([min_temp] - [max_temp]):", "Heater Plate", 310, max_temp, min_temp)
	if(!temp)
		return
	temp = clamp(round(temp), min_temp, max_temp)
	last_strength = temp
	var/turf/T = get_turf(src)
	if(T)
		T.visible_message(SPAN_NOTICE("\The [src] glows cherry-red as it heats to [temp] K."))
	playsound(T || src, 'sounds/effects/fastbeep.ogg', 35, 1)
	var/list/targets = get_targets()
	for(var/obj/machinery/anomalous_artifact/A in targets)
		A.artifact_stimulus("heat", temp)
	var/obj/machinery/anomalous_artifact/A = length(targets) ? targets[1] : null
	if(A && A.artifact_core)
		var/datum/artifact_core/AC = A.artifact_core
		var/resonance = "none detected"
		for(var/datum/artifact_core_trigger/AT in AC.triggers)
			if(AT.stimulus_required == "heat" && AT.check_hint(temp))
				resonance = "faint resonance"
				break
		last_reading = "thermal response [AC.react_heat[1]] ([AC.react_heat[2]]), [resonance]"
		to_chat(user, SPAN_NOTICE("\The [src] reports: [last_reading]"))

/obj/machinery/artifact_test_apparatus/gas_sensor
	name = "gas sensor"
	desc = "A floor sensor that reports the composition and temperature of the air around an artifact."
	color = "#9999ff"

/obj/machinery/artifact_test_apparatus/gas_sensor/interact_with(mob/user)
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/datum/gas_mixture/air = T.return_air()
	if(!air)
		to_chat(user, SPAN_WARNING("\The [src] cannot read the atmosphere here."))
		return
	var/total_moles = max(air.total_moles, 1)
	var/list/parts = list()
	for(var/gas_id in list(GAS_OXYGEN, GAS_NITROGEN, GAS_CO2, GAS_PHORON))
		var/amount = air.gas[gas_id]
		if(isnum(amount) && amount > 0)
			parts += "[gas_id] [round(100 * amount / total_moles, 0.1)]%"
	var/out = "pressure [round(air.return_pressure(), 0.1)] kPa, temperature [round(air.temperature, 0.1)] K"
	if(length(parts))
		out += ", composition [parts.Join(", ")]"
	last_reading = out
	to_chat(user, SPAN_NOTICE("\The [src] reports: [last_reading]"))

/obj/machinery/artifact_test_apparatus/laser_emitter
	name = "laser emitter"
	desc = "Emits a calibrated laser beam for testing artifact responses. Point it at an artifact or a laser receiver."
	color = "#ff6666"
	var/max_strength = 5

/obj/machinery/artifact_test_apparatus/laser_emitter/interact_with(mob/user)
	var/strength = tgui_input_number(user, "Select laser strength (1-[max_strength]):", "Laser Emitter", 1, max_strength, 1)
	if(!strength)
		return
	strength = clamp(round(strength), 1, max_strength)
	fire_laser(user, strength)

/obj/machinery/artifact_test_apparatus/laser_emitter/proc/fire_laser(mob/user, strength)
	last_strength = strength
	var/turf/current = get_turf(src)
	if(!current)
		return
	var/turf/T = get_step(current, dir)
	if(!T)
		to_chat(user, SPAN_WARNING("\The [src] has nothing to aim at."))
		return
	to_chat(user, SPAN_NOTICE("\The [src] fires a laser beam at strength [strength]."))
	playsound(current, 'sounds/effects/sparks1.ogg', 45, 1)
	var/turf/T_hit = T
	var/tiles = 0
	var/attenuated = FALSE
	while(T_hit && tiles < 12)
		tiles++
		var/hit_something = FALSE
		for(var/obj/machinery/anomalous_artifact/A in T_hit)
			if(!A.artifact_core)
				continue
			hit_something = TRUE
			var/heat_strength = 310 + (strength * 200)
			A.artifact_stimulus("heat", heat_strength)
			attenuated = TRUE
		for(var/obj/machinery/artifact_test_apparatus/laser_receiver/R in T_hit)
			R.receive_beam(user, strength, attenuated)
			return
		if(T_hit.density && !hit_something)
			break
		if(hit_something && prob(50 + strength * 10))
			break
		T_hit = get_step(T_hit, dir)
	if(!attenuated && T_hit)
		to_chat(user, SPAN_NOTICE("The beam hits \the [T_hit] and dissipates."))

/obj/machinery/artifact_test_apparatus/laser_receiver
	name = "laser receiver"
	desc = "Catches a laser beam and analyses how it was changed since emission."
	color = "#ff99ff"

/obj/machinery/artifact_test_apparatus/laser_receiver/proc/receive_beam(mob/user, strength, attenuated)
	last_strength = strength
	if(attenuated)
		last_reading = "beam strength [strength], detected obstruction along the beam path"
	else
		last_reading = "beam strength [strength], clean signal"
	var/turf/T = get_turf(src)
	if(T)
		T.visible_message(SPAN_NOTICE("\The [src] reports: [last_reading]"))
	if(user)
		to_chat(user, SPAN_NOTICE("\The [src] reports: [last_reading]"))
