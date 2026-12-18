GLOBAL_LIST_INIT(artifact_core_origins, list(
	"ancient" = /datum/artifact_core_origin/ancient,
	"martian" = /datum/artifact_core_origin/martian,
	"wizard" = /datum/artifact_core_origin/wizard,
	"eldritch" = /datum/artifact_core_origin/eldritch,
	"precursor" = /datum/artifact_core_origin/precursor
))

/proc/get_artifact_core_origin(origin_name)
	var/origin_path = GLOB.artifact_core_origins[origin_name]
	if(!ispath(origin_path, /datum/artifact_core_origin))
		return null
	return new origin_path()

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

/obj/machinery/anomalous_artifact/Initialize()
	. = ..()
	setup_artifact()

/obj/machinery/anomalous_artifact/Destroy()
	artifact_deactivate()
	if(artifact_core)
		cut_overlay(artifact_core.fx_image)
		qdel(artifact_core)
		artifact_core = null
	return ..()

/obj/machinery/anomalous_artifact/examine(mob/user)
	. = ..()
	if(artifact_core && artifact_core.examine_hint && isobserver(user))
		. += SPAN_NOTICE(artifact_core.examine_hint)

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
		artifact_stimulus("force", P.damage ? P.damage : 10)
	return 0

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
		picked = pickweight(list(
			/datum/artifact_core/art = 500,
			/datum/artifact_core/healer_bio = 350,
			/datum/artifact_core/forcefield_gen = 450,
			/datum/artifact_core/teleporter = 300
		))
	var/obj_type = initial(picked.associated_object)
	var/obj/machinery/anomalous_artifact/A = new obj_type(location)
	A.setup_artifact(force_origin, picked)
	return A
