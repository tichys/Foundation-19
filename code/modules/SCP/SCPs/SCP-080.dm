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

	var/shadow_strength = 100
	var/max_shadow_strength = 100
	var/shadow_regen_rate = 2
	var/shadow_drain_rate = 5
	var/absorption_count = 0
	var/cold_range = 5

	var/engulf_cooldown = 0
	var/engulf_cooldown_time = 3 SECONDS
	var/engulf_windup = 3 SECONDS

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

/mob/living/scp/scp080/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "the shadow", SCP_EUCLID, "080")

/mob/living/scp/scp080/Destroy()
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/scp080/Life()
	. = ..()
	if(stat == DEAD)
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
	if(L.stat == DEAD)
		return ..()
	shadow_engulf_target(L)

/mob/living/scp/scp080/proc/shadow_engulf_target(mob/living/target)
	if(!target || engulf_cooldown > world.time)
		return
	engulf_cooldown = world.time + engulf_cooldown_time
	src.visible_message(SPAN_DANGER("[src] reaches toward [target], shadows coiling around them!"), SPAN_DANGER("You reach for [target]!"))
	if(!do_after(src, engulf_windup, target))
		engulf_cooldown = 0
		return
	if(!(target in view(1, src)) || target.stat == DEAD)
		engulf_cooldown = 0
		return
	target.visible_message(SPAN_USERDANGER("[target] is swallowed whole by [src]!"), SPAN_USERDANGER("The shadow consumes you utterly!"))
	target.death(FALSE)
	absorption_count++
	hook_scp_combat(target, "080", 100, 0)
	hook_scp_breach("080", src)
	hook_scp_interaction("080", target, "engulf")
	scp_award_research("080", 25, "combat")
	var/obj/effect/decal/cleanable/ash/A = new /obj/effect/decal/cleanable/ash(get_turf(target))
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
