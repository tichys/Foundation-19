/mob/living/scp/scp080
	dextrous = FALSE
	name = "vague shadow"
	desc = "A vaguely humanoid patch of impenetrable darkness. The air around it is freezing."
	icon = 'icons/SCP/scp-080.dmi'
	icon_state = "scp_080"
	real_name = "SCP-080"
	persistence_id = "SCP-080"
	status_flags = 0
	max_scp_health = 200
	scp_health = 200
	ai_enabled = TRUE
	density = FALSE
	see_in_dark = 8
	see_invisible = SEE_INVISIBLE_LEVEL_ONE

	var/shadow_strength = 100
	var/max_shadow_strength = 100
	var/shadow_regen_rate = 2
	var/shadow_drain_rate = 5
	var/absorption_count = 0
	var/cold_range = 5

	var/engulf_cooldown = 0
	var/engulf_cooldown_time = 3 SECONDS
	var/engulf_windup = 3 SECONDS
	var/next_shadow_strike = 0
	var/mob/living/engulfing

	var/light_damage_threshold = 0.4
	var/light_damage_rate = 3
	var/dark_heal_rate = 1

	var/dim_lights_range = 6
	var/dim_lights_interval = 10 SECONDS
	var/next_dim_lights = 0

	var/phase_cooldown = 0
	var/dim_lights_action_cooldown = 0
	var/shadow_form_cooldown = 0
	var/shadow_form_active = FALSE

	var/datum/action/innate/scp080_shadow_form/shadow_form_action
	var/datum/action/innate/scp080_dim_lights/dim_lights_action
	var/datum/action/innate/scp080_shadow_step/shadow_step_action
	var/datum/action/innate/scp080_engulf/engulf_action

/mob/living/scp/scp080/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "the shadow", SCP_EUCLID, "080", SCP_PLAYABLE)
	SCP.min_time = 15 MINUTES
	SCP.min_playercount = 8
	shadow_form_action = new(src)
	shadow_form_action.Grant(src)
	dim_lights_action = new(src)
	dim_lights_action.Grant(src)
	shadow_step_action = new(src)
	shadow_step_action.Grant(src)
	engulf_action = new(src)
	engulf_action.Grant(src)
	shadow_form_active = TRUE
	set_invisibility(INVISIBILITY_LEVEL_ONE)

/mob/living/scp/scp080/Destroy()
	QDEL_NULL(shadow_form_action)
	QDEL_NULL(dim_lights_action)
	QDEL_NULL(shadow_step_action)
	QDEL_NULL(engulf_action)
	QDEL_NULL(SCP)
	engulfing = null
	return ..()

/mob/living/scp/scp080/Life()
	. = ..()
	if(stat == DEAD)
		return
	if(!client && !scp_can_run_autonomous_ai(src))
		return
	process_light_weakness()
	process_cold_aura()
	process_shadow_strength()
	process_dim_lights()

/mob/living/scp/scp080/proc/process_light_weakness()
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/lum = T.get_lumcount()
	if(lum >= light_damage_threshold)
		adjust_scp_health(-light_damage_rate)
		if(prob(15))
			visible_message(SPAN_WARNING("[src] writhes as the light burns its form!"))
	else
		if(scp_health < max_scp_health)
			adjust_scp_health(dark_heal_rate)

/mob/living/scp/scp080/proc/process_cold_aura()
	for(var/mob/living/carbon/human/H in range(cold_range, src))
		if(H == src || H.stat == DEAD)
			continue
		H.bodytemperature = max(0, H.bodytemperature - 15)
		if(prob(10))
			to_chat(H, SPAN_WARNING("An unnatural cold seeps into your bones."))

/mob/living/scp/scp080/proc/process_shadow_strength()
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/lum = T.get_lumcount()
	if(lum < 0.2)
		shadow_strength = min(max_shadow_strength, shadow_strength + shadow_regen_rate)
	else if(lum >= light_damage_threshold)
		shadow_strength = max(0, shadow_strength - shadow_drain_rate)

/mob/living/scp/scp080/proc/process_dim_lights()
	if(world.time < next_dim_lights)
		return
	next_dim_lights = world.time + dim_lights_interval
	for(var/obj/machinery/light/L in range(dim_lights_range, src))
		if(L.on)
			L.on = FALSE
			L.visible_message(SPAN_WARNING("[L] flickers and dims!"))

/mob/living/scp/scp080/proc/toggle_shadow_form()
	if(world.time < shadow_form_cooldown)
		return
	shadow_form_cooldown = world.time + 3 SECONDS
	shadow_form_active = !shadow_form_active
	if(shadow_form_active)
		set_invisibility(INVISIBILITY_LEVEL_ONE)
		to_chat(src, SPAN_NOTICE("You slip into the shadows, your form vanishing from sight."))
	else
		set_invisibility(0)
		to_chat(src, SPAN_NOTICE("You coalesce back into view."))

/mob/living/scp/scp080/proc/ability_dim_lights()
	if(world.time < dim_lights_action_cooldown)
		to_chat(src, SPAN_WARNING("The darkness will not answer yet."))
		return
	dim_lights_action_cooldown = world.time + dim_lights_interval
	for(var/obj/machinery/light/L in range(dim_lights_range, src))
		if(L.on)
			L.on = FALSE
			L.visible_message(SPAN_WARNING("[L] gutters and dies!"))
	to_chat(src, SPAN_NOTICE("You drink the light from the room, feeding the dark."))

/mob/living/scp/scp080/proc/ability_shadow_step()
	if(world.time < phase_cooldown)
		to_chat(src, SPAN_WARNING("You cannot slip through the shadows yet."))
		return
	var/list/turf/dark_turfs = list()
	for(var/turf/T in range(4, src))
		if(T.density || T.get_lumcount() >= 0.2)
			continue
		if(locate(/mob/living) in T)
			continue
		dark_turfs += T
	if(!length(dark_turfs))
		to_chat(src, SPAN_WARNING("There is nowhere dark enough to slip away to."))
		return
	phase_cooldown = world.time + 8 SECONDS
	forceMove(pick(dark_turfs))
	to_chat(src, SPAN_NOTICE("You slip through the shadows to another patch of darkness."))

/mob/living/scp/scp080/proc/ability_engulf()
	if(world.time < engulf_cooldown)
		to_chat(src, SPAN_WARNING("You are not ready to engulf again."))
		return
	var/list/mob/living/targets = list()
	for(var/mob/living/L in range(1, src))
		if(L == src || L.stat == DEAD || L.SCP)
			continue
		targets += L
	if(!length(targets))
		to_chat(src, SPAN_WARNING("There is nothing close enough to engulf."))
		return
	var/mob/living/target = targets[1]
	if(length(targets) > 1 && client)
		target = tgui_input_list(src, "Who will you engulf?", "Engulf", targets)
	if(!target || QDELETED(target))
		return
	INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living/scp/scp080, shadow_engulf_target), target)

/mob/living/scp/scp080/Move(NewLoc, Dir = 0, step_x = 0, step_y = 0)
	if(stat == DEAD)
		return FALSE
	var/turf/target_turf = get_turf(NewLoc)
	if(target_turf && target_turf.density)
		var/turf/current = get_turf(src)
		if(current && current.get_lumcount() < 0.2)
			return shadow_phase_move(target_turf)
		return FALSE
	return ..()

/mob/living/scp/scp080/proc/shadow_phase_move(turf/simulated/wall/target)
	var/dir_to = get_dir(src, target)
	var/list/exit_turfs = list()
	var/turf/current = target
	for(var/i in 1 to 8)
		var/turf/check = get_step(current, dir_to)
		if(!check)
			break
		if(istype(check, /turf/simulated/wall))
			current = check
			exit_turfs += current
		else if(istype(check, /turf/open))
			exit_turfs += check
			break
		else
			break
	if(length(exit_turfs))
		var/turf/exit = exit_turfs[length(exit_turfs)]
		src.visible_message(SPAN_WARNING("[src] sinks through the wall!"))
		forceMove(exit)
		return TRUE
	return FALSE

/mob/living/scp/scp080/UnarmedAttack(atom/A)
	if(!istype(A, /mob/living))
		return ..()
	var/mob/living/L = A
	if(L == src || L.stat == DEAD || L.SCP)
		return ..()
	if(world.time < next_shadow_strike)
		return
	next_shadow_strike = world.time + 1.5 SECONDS
	apply_damage_type(L, rand(5, 9), DAMAGE_ABSTRACT_ANOMALOUS)
	L.bodytemperature = max(0, L.bodytemperature - 25)
	if(ishuman(L))
		var/mob/living/carbon/human/H = L
		H.adjust_sanity(-3, "scp080_strike")
	visible_message(SPAN_DANGER("[src]'s shadowy grasp rakes [L], searing them with numbing cold!"), SPAN_DANGER("Freezing darkness claws at you!"))

/mob/living/scp/scp080/proc/shadow_engulf_target(mob/living/target)
	if(!target || QDELETED(target) || engulfing || target == src || target.SCP || target.stat == DEAD)
		return
	if(engulf_cooldown > world.time)
		return
	engulfing = target
	engulf_cooldown = world.time + engulf_cooldown_time
	src.visible_message(SPAN_DANGER("[src]'s form bleeds over [target], swallowing them in freezing darkness!"), SPAN_DANGER("The shadow wraps around you like freezing ink!"))
	for(var/i in 1 to 6)
		if(!engulfing || !target || QDELETED(target))
			break
		if(target.stat == DEAD)
			break
		if(get_dist(src, target) > 1)
			src.visible_message(SPAN_WARNING("[target] tears free of the darkness!"), SPAN_WARNING("You wrench free of the shadow's grip!"))
			break
		var/turf/T = get_turf(target)
		if(T && T.get_lumcount() >= light_damage_threshold)
			src.visible_message(SPAN_WARNING("Light floods the area and [src] recoils, releasing [target]!"))
			break
		apply_damage_type(target, 4 + (i * 3), DAMAGE_ABSTRACT_ANOMALOUS)
		target.bodytemperature = max(0, target.bodytemperature - 20)
		if(ishuman(target))
			var/mob/living/carbon/human/TH = target
			TH.adjust_sanity(-(3 + i), "scp080_engulf")
		if(prob(25))
			to_chat(target, SPAN_DANGER("The cold dark gnaws at your senses!"))
		sleep(1 SECOND)
	if(engulfing == target && target && !QDELETED(target) && target.stat == DEAD)
		consume_to_ash(target)
	engulfing = null

/mob/living/scp/scp080/proc/consume_to_ash(mob/living/target)
	target.visible_message(SPAN_USERDANGER("[target] is swallowed whole by [src], consumed into the dark!"), SPAN_USERDANGER("The shadow consumes you utterly!"))
	absorption_count++
	hook_scp_combat(target, "080", 100, 0)
	hook_scp_interaction("080", target, "engulf")
	scp_award_research("080", 25, "combat")
	var/turf/T = get_turf(target)
	if(target.stat != DEAD)
		target.death(FALSE)
	if(T)
		var/obj/effect/decal/cleanable/ash/A = new /obj/effect/decal/cleanable/ash(T)
		A.visible_message(SPAN_DANGER("Only a small pile of ash remains where [target] once stood."))
	if(ismob(target))
		var/mob/M = target
		M.ghostize(TRUE)
		qdel(target)

/mob/living/scp/scp080/scp_death()
	visible_message(SPAN_DANGER("[src] dissolves into wisps of shadow!"))
	hook_scp_recontainment("080", list("method" = "neutralization"))
	..()

/mob/living/scp/scp080/examine(mob/user)
	. = ..()
	. += SPAN_WARNING("A vaguely humanoid shadow figure. It seems to absorb the light around it, and the air is unnaturally cold.")
	if(absorption_count > 0)
		. += SPAN_DANGER("It has consumed [absorption_count] victim\s.")

/mob/living/scp/scp080/get_status_tab_items()
	. = ..()
	. += "Shadow Strength: [round(shadow_strength)]/[max_shadow_strength]"
	. += "Absorption Count: [absorption_count]"
	var/turf/T = get_turf(src)
	if(T)
		var/lum = round(T.get_lumcount() * 100, 1)
		. += "Local Light Level: [lum]%"

/datum/action/innate/scp080_shadow_form
	name = "Shadow Form"
	desc = "Fade into the dark, becoming invisible to normal sight."
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "blink"

/datum/action/innate/scp080_shadow_form/Activate()
	var/mob/living/scp/scp080/S = owner
	if(istype(S))
		S.toggle_shadow_form()

/datum/action/innate/scp080_dim_lights
	name = "Devour Light"
	desc = "Snuff out the lights around you, deepening the shadows."
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "genetic_view"

/datum/action/innate/scp080_dim_lights/Activate()
	var/mob/living/scp/scp080/S = owner
	if(istype(S))
		S.ability_dim_lights()

/datum/action/innate/scp080_shadow_step
	name = "Shadow Step"
	desc = "Slip through the darkness to another patch of shadow nearby."
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "jaunt"

/datum/action/innate/scp080_shadow_step/Activate()
	var/mob/living/scp/scp080/S = owner
	if(istype(S))
		S.ability_shadow_step()

/datum/action/innate/scp080_engulf
	name = "Engulf"
	desc = "Consume a nearby victim utterly, leaving only ash."
	action_type = AB_INNATE
	button_icon = 'icons/hud/actions.dmi'
	button_icon_state = "gib"

/datum/action/innate/scp080_engulf/Activate()
	var/mob/living/scp/scp080/S = owner
	if(istype(S))
		S.ability_engulf()
