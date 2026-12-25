/obj/item/scp173_blink_kit
	name = "SCP-173 Observation Kit"
	desc = "A kit containing eye drops and stimulants to help maintain visual contact with SCP-173."
	var/uses = 5

/obj/item/scp173_blink_kit/attack_self(mob/user)
	if(!ishuman(user))
		return
	if(uses <= 0)
		to_chat(user, SPAN_WARNING("The kit is empty."))
		return
	uses--
	var/mob/living/carbon/human/H = user
	H.adjustHalLoss(-30)
	to_chat(H, SPAN_NOTICE("You apply the eye drops and stimulants. Your eyes feel refreshed!"))
	H.set_drugginess(10)

/obj/machinery/scp073_pacification_field
	name = "Pacification Field Emitter"
	desc = "A device that suppresses SCP-073's damage reflection, allowing safe physical contact."
	density = TRUE
	anchored = TRUE
	var/scp_active = FALSE
	var/duration = 600
	var/cooldown = 0
	var/cooldown_time = 1200

/obj/machinery/scp073_pacification_field/attack_hand(mob/user)
	if(cooldown > world.time)
		to_chat(user, SPAN_WARNING("Emitter is recharging."))
		return
	if(!scp_active)
		scp_active = TRUE
		cooldown = world.time + cooldown_time
		visible_message(SPAN_NOTICE("[src] hums to life, projecting a pacification field!"))
		addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/scp073_pacification_field, deactivate)), duration)
	else
		to_chat(user, SPAN_WARNING("Already active."))

/obj/machinery/scp073_pacification_field/proc/deactivate()
	scp_active = FALSE
	visible_message(SPAN_NOTICE("[src] powers down, the pacification field fades."))

/obj/machinery/scp073_pacification_field/proc/is_active()
	return scp_active

/obj/machinery/scp427_reversal
	name = "SCP-427 Cellular Stabilizer"
	desc = "A medical device that can reverse early-stage SCP-427 transformation if applied before full conversion."
	density = TRUE
	anchored = TRUE
	var/cooldown = 0
	var/cooldown_time = 120 SECONDS

/obj/machinery/scp427_reversal/attack_hand(mob/user)
	if(!ishuman(user))
		return
	if(world.time < cooldown)
		to_chat(user, SPAN_WARNING("Device recharging."))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_MEDICAL in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Medical access."))
		return
	var/list/candidates = list()
	for(var/mob/living/carbon/human/target in range(1, src))
		candidates += target
	if(!length(candidates))
		to_chat(H, SPAN_WARNING("No subjects in range."))
		return
	var/mob/living/carbon/human/patient = input(H, "Select subject for cellular stabilization:", "Stabilizer") as null|anything in candidates
	if(!patient)
		return
	cooldown = world.time + cooldown_time
	patient.adjustBruteLoss(30)
	patient.adjustToxLoss(20)
	apply_damage_type(patient, 20, DAMAGE_CORE_BURN)
	to_chat(patient, SPAN_NOTICE("A soothing wave washes over you. Your cells feel stable again."))
	visible_message(SPAN_NOTICE("[src] stabilizes [patient]'s cellular structure."))
	hook_scp_recontainment("427", list(user, patient))

/obj/machinery/scp3199_cryo_unit
	name = "SCP-3199 Cryogenic Storage"
	desc = "A cryogenic unit capable of freezing SCP-3199 eggs to prevent hatching."
	density = TRUE
	anchored = TRUE

/obj/machinery/scp3199_cryo_unit/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/scp3199_egg))
		I.forceMove(src)
		visible_message(SPAN_NOTICE("[user] places the egg into the cryogenic storage unit."))
		var/obj/item/scp3199_egg/egg = I
		egg.hatching_cooldown = -1
		hook_scp_recontainment("3199", list(user))
		return
	return ..()

/obj/machinery/scp1471_memory_wipe
	name = "SCP-1471 Memetic Cleanser"
	desc = "A device that performs targeted memory alteration to remove SCP-1471's influence from affected subjects."
	density = TRUE
	anchored = TRUE
	var/cooldown = 0
	var/cooldown_time = 300 SECONDS

/obj/machinery/scp1471_memory_wipe/attack_hand(mob/user)
	if(!ishuman(user))
		return
	if(world.time < cooldown)
		to_chat(user, SPAN_WARNING("Device recharging."))
		return
	var/list/candidates = list()
	for(var/mob/living/carbon/human/H in range(1, src))
		candidates += H
	if(!length(candidates))
		to_chat(user, SPAN_WARNING("No subjects in range. Have them stand next to the device."))
		return
	var/mob/living/carbon/human/target = input(user, "Select subject for memetic cleansing:", "Memory Wipe") as null|anything in candidates
	if(!target)
		return
	cooldown = world.time + cooldown_time
	target.adjustBrainLoss(15)
	to_chat(target, SPAN_WARNING("A sharp pain lances through your skull! Your memories of... something... fade away."))
	visible_message(SPAN_NOTICE("[src] activates, cleansing [target]'s memetic contamination."))
	for(var/obj/item/device/scp1471/phone in target)
		phone.manifestation_level = max(0, phone.manifestation_level - 50)
		phone.view_count = max(0, phone.view_count - 5)
	for(var/obj/effect/scp1471_entity/entity in range(20, src))
		if(entity.target == target)
			qdel(entity)
	hook_scp_recontainment("1471", list(user, target))

/obj/machinery/scp682_containment_chamber
	name = "SCP-682 Containment Chamber Controls"
	desc = "Controls for the specialized containment chamber holding SCP-682. Includes hydrochloric acid dispensers."
	density = TRUE
	anchored = TRUE
	var/acid_cooldown = 0
	var/acid_cooldown_time = 600 SECONDS

/obj/machinery/scp682_containment_chamber/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SECURITY in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Security access."))
		return
	if(world.time < acid_cooldown)
		to_chat(H, SPAN_WARNING("Acid dispensers recharging."))
		return
	var/confirm = alert(H, "Deploy hydrochloric acid to SCP-682's containment area?", "Containment", "Deploy", "Cancel")
	if(confirm != "Deploy")
		return
	acid_cooldown = world.time + acid_cooldown_time
	priority_announcement.Announce("SCP-682 containment protocol activated. Deploying hydrochloric acid.", "CONTAINMENT")
	for(var/mob/living/scp/scp682/reptile in range(5, src))
		apply_damage_type(reptile, 150, DAMAGE_ABSTRACT_ACID)
		reptile.Stun(80)
		reptile.visible_message(SPAN_DANGER("Acid sprays over SCP-682! It thrashes in pain and is driven back!"))
		if(SSscp_persistence && SSscp_persistence.manager && SSscp_persistence.manager.scp_instances)
			var/datum/scp_instance/instance = SSscp_persistence.manager.scp_instances["682"]
			if(instance && instance.containment_status == SCP_STATUS_BREACHED)
				instance.containment_status = SCP_STATUS_CONTAINED
				instance.containment_health = 100
				SSscp_persistence.manager.active_breaches = max(0, SSscp_persistence.manager.active_breaches - 1)
	hook_scp_recontainment("682", list(user))
	priority_announcement.Announce("SCP-682 has been driven back to containment via acid deployment.", "CONTAINMENT")

/obj/machinery/scp1128_drain_valve
	name = "Emergency Water Drainage Valve"
	desc = "An emergency valve that drains water from the area, preventing SCP-1128 manifestation."
	density = TRUE
	anchored = TRUE
	var/active = FALSE
	var/drain_radius = 7
	var/cooldown = 0
	var/cooldown_time = 1800

/obj/machinery/scp1128_drain_valve/attack_hand(mob/user)
	if(cooldown > world.time)
		to_chat(user, SPAN_WARNING("Drain valve is on cooldown."))
		return
	if(!active)
		active = TRUE
		cooldown = world.time + cooldown_time
		visible_message(SPAN_NOTICE("[src] opens, draining water from the area!"))
		playsound(src, 'sounds/effects/slosh.ogg', 50, TRUE)
		drain_water()
		addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/machinery/scp1128_drain_valve, close_valve)), 300)
	else
		to_chat(user, SPAN_WARNING("Already draining."))

/obj/machinery/scp1128_drain_valve/proc/drain_water()
	for(var/turf/T in range(drain_radius, src))
		if(!istype(T, /turf/simulated/floor/beach/water) && !istype(T, /turf/simulated/floor/exoplanet/water))
			continue
		var/turf/N = T.ChangeTurf(/turf/simulated/floor)
		if(N)
			N.name = "damp floor"
			N.desc = "The floor is wet from recently drained water."
	hook_scp_recontainment("1128", list())

/obj/machinery/scp1128_drain_valve/proc/close_valve()
	active = FALSE
	visible_message(SPAN_NOTICE("[src] closes as the drainage completes."))

// ============================================================================
// SCP-017 PORTABLE LIGHT SUPPRESSOR

/obj/item/scp017_light_suppressor
	name = "Portable Light Suppressor"
	desc = "A device that absorbs photons in a small radius, creating a zone of absolute darkness for SCP-017 recontainment."
	icon = 'icons/obj/device.dmi'
	icon_state = "locator"
	w_class = ITEM_SIZE_SMALL
	var/active = FALSE
	var/range = 3
	var/battery = 100
	var/drain_rate = 2

/obj/item/scp017_light_suppressor/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/scp017_light_suppressor/attack_self(mob/user)
	if(!ishuman(user))
		return
	active = !active
	var/mob/living/carbon/human/H = user
	if(active)
		if(battery <= 0)
			active = FALSE
			to_chat(H, SPAN_WARNING("The light suppressor's battery is depleted."))
			return
		to_chat(H, SPAN_NOTICE("Light suppressor activated. Nearby light sources are being dampened."))
		START_PROCESSING(SSobj, src)
	else
		to_chat(H, SPAN_NOTICE("Light suppressor deactivated."))
		STOP_PROCESSING(SSobj, src)

/obj/item/scp017_light_suppressor/Process()
	if(!active || battery <= 0)
		if(active)
			var/mob/living/holder = istype(loc, /mob/living) ? loc : null
			if(holder)
				to_chat(holder, SPAN_WARNING("The light suppressor's battery dies."))
		active = FALSE
		STOP_PROCESSING(SSobj, src)
		return
	battery = max(0, battery - drain_rate)
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/obj/machinery/light/L in range(range, T))
		if(L.on && prob(60))
			L.seton(FALSE)
	for(var/mob/living/simple_animal/hostile/scp017/S in range(range, T))
		var/turf/ST = get_turf(S)
		if(ST && is_dark(ST, S.shadow_threshold))
			if(S.SCP && S.SCP.research && S.SCP.research.containment_status == SCP_BREACHED)
				S.SCP.research.set_containment_status(SCP_CONTAINED)
				hook_scp_recontained("017", S)
				visible_message(SPAN_NOTICE("The light suppressor forces SCP-017 back into the shadows."))
				priority_announcement.Announce("SCP-017 has been recontained via light suppression protocol.", "Containment Protocol")
			break

// ============================================================================
// SCP-939 PORTABLE SOUND LURE

/obj/item/scp939_sound_lure
	name = "SCP-939 Sonic Lure Device"
	desc = "A device that emits frequencies designed to attract and disorient SCP-939 instances."
	icon = 'icons/obj/device.dmi'
	icon_state = "locator"
	w_class = ITEM_SIZE_SMALL
	var/active = FALSE
	var/lure_range = 10
	var/battery = 100
	var/battery_drain = 5
	var/cooldown = 0
	var/cooldown_time = 30 SECONDS

/obj/item/scp939_sound_lure/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/scp939_sound_lure/attack_self(mob/user)
	if(!ishuman(user))
		return
	if(world.time < cooldown)
		to_chat(user, SPAN_WARNING("Device recharging."))
		return
	if(battery <= 0)
		to_chat(user, SPAN_WARNING("Battery depleted."))
		return
	var/mob/living/carbon/human/H = user
	active = !active
	cooldown = world.time + cooldown_time
	battery -= battery_drain
	if(active)
		to_chat(H, SPAN_NOTICE("You activate the sonic lure. It begins emitting a high-frequency pulse."))
		START_PROCESSING(SSobj, src)
	else
		to_chat(H, SPAN_NOTICE("You deactivate the sonic lure."))
		STOP_PROCESSING(SSobj, src)

/obj/item/scp939_sound_lure/Process()
	if(!active || battery <= 0)
		active = FALSE
		STOP_PROCESSING(SSobj, src)
		return
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/mob/living/simple_animal/hostile/scp939/S in range(lure_range, T))
		if(S.stat == DEAD)
			continue
		step_towards(S, T)
		if(get_dist(S, T) <= 1)
			S.Stun(40)
			S.visible_message(SPAN_WARNING("[S] staggers, disoriented by the sonic frequency!"))
			if(S.SCP && S.SCP.research && S.SCP.research.containment_status == SCP_BREACHED)
				S.SCP.research.set_containment_status(SCP_CONTAINED)
				hook_scp_recontained("939", S)
				priority_announcement.Announce("SCP-939 has been neutralized via sonic lure protocol.", "Containment Protocol")
			active = FALSE
			STOP_PROCESSING(SSobj, src)
			break
