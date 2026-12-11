#define SCP1128_PHASE_OBSERVE "observing"
#define SCP1128_PHASE_HAUNT "haunting"
#define SCP1128_PHASE_MANIFEST "manifested"

/mob/living/scp/scp1128
	dextrous = FALSE
	ai_enabled = TRUE
	name = "SCP-1128"
	desc = "An aquatic predator that manifests when its victims are submerged in water. Those who know of its existence become vulnerable."
	icon = 'icons/mob/simple_animal/carp.dmi'
	icon_state = "carp"
	real_name = "SCP-1128"
	persistence_id = "SCP-1128"

	var/manifestation_phase = SCP1128_PHASE_OBSERVE
	var/list/aware_victims = list()
	var/haunt_cooldown = 0
	var/manifest_cooldown = 0
	var/grab_cooldown = 0
	var/drown_damage = 15
	var/aura_range = 7
	var/list/water_turfs = list()

/mob/living/scp/scp1128/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "SCP-1128", SCP_EUCLID, "1128")
	max_scp_health = 250
	scp_health = max_scp_health
	invisibility = INVISIBILITY_OBSERVER
	alpha = 0
	density = FALSE

/mob/living/scp/scp1128/Destroy()
	aware_victims.Cut()
	QDEL_NULL(SCP)
	return ..()

/mob/living/scp/scp1128/Life()
	. = ..()
	if(stat == DEAD)
		return
	scan_for_water()
	process_victims()
	affect_water_sanity()

/mob/living/scp/scp1128/proc/is_water_turf(turf/T)
	if(!T)
		return FALSE
	return istype(T, /turf/simulated/floor/beach/water) || istype(T, /turf/simulated/floor/exoplanet/water)

/mob/living/scp/scp1128/proc/scan_for_water()
	water_turfs.Cut()
	for(var/turf/T in range(aura_range, src))
		if(is_water_turf(T))
			water_turfs += T

/mob/living/scp/scp1128/proc/process_victims()
	for(var/ckey in aware_victims)
		var/mob/living/carbon/human/H = get_mob_by_ckey(ckey)
		if(!H || H.stat == DEAD)
			continue
		var/in_water = is_water_turf(get_turf(H))
		if(in_water && manifestation_phase == SCP1128_PHASE_OBSERVE)
			manifestation_phase = SCP1128_PHASE_HAUNT
			begin_haunting(H)
		if(in_water && manifestation_phase == SCP1128_PHASE_HAUNT && prob(15))
			attempt_grab(H)

/mob/living/scp/scp1128/proc/begin_haunting(mob/living/carbon/human/victim)
	if(world.time < haunt_cooldown)
		return
	haunt_cooldown = world.time + 200
	to_chat(victim, SPAN_DANGER("You feel something moving beneath the water..."))
	playsound(victim, 'sounds/effects/slosh.ogg', 30, TRUE)
	if(victim.sanity)
		victim.sanity.add_trauma(TRAUMA_PSYCHOLOGICAL, 8)
	addtimer(CALLBACK(src, PROC_REF(attempt_manifest), victim), rand(100, 300))

/mob/living/scp/scp1128/proc/attempt_manifest(mob/living/carbon/human/victim)
	if(world.time < manifest_cooldown)
		return
	if(manifestation_phase == SCP1128_PHASE_MANIFEST)
		return
	manifestation_phase = SCP1128_PHASE_MANIFEST
	manifest_cooldown = world.time + 600
	containment_status = SCP_STATUS_BREACHED
	var/turf/T = get_turf(victim)
	if(T)
		forceMove(T)
	invisibility = 0
	alpha = 255
	density = TRUE
	visible_message(SPAN_DANGER("A massive aquatic horror erupts from the water!"))
	playsound(src, 'sounds/effects/slosh.ogg', 60, TRUE)
	hook_scp_breach("1128", src)
	addtimer(CALLBACK(src, PROC_REF(demanifest)), rand(300, 600))

/mob/living/scp/scp1128/proc/demanifest()
	manifestation_phase = SCP1128_PHASE_OBSERVE
	containment_status = SCP_STATUS_CONTAINED
	invisibility = INVISIBILITY_OBSERVER
	alpha = 0
	density = FALSE
	visible_message(SPAN_NOTICE("The aquatic horror sinks back beneath the water and vanishes."))

/mob/living/scp/scp1128/proc/attempt_grab(mob/living/carbon/human/victim)
	if(world.time < grab_cooldown)
		return
	if(manifestation_phase != SCP1128_PHASE_MANIFEST)
		return
	grab_cooldown = world.time + 100
	apply_damage_type(victim, drown_damage, DAMAGE_ABSTRACT_ANOMALOUS)
	victim.adjustOxyLoss(20)
	victim.visible_message(SPAN_DANGER("[src] drags [victim] beneath the water!"), SPAN_USERDANGER("Something grabs you from below and drags you under! You can't breathe!"))
	if(victim.sanity)
		victim.sanity.add_trauma(TRAUMA_SCP_EXPOSURE, 15)

/mob/living/scp/scp1128/proc/affect_water_sanity()
	for(var/ckey in aware_victims)
		var/mob/living/carbon/human/H = get_mob_by_ckey(ckey)
		if(!H || H.stat == DEAD)
			continue
		if(is_water_turf(get_turf(H)))
			H.adjust_sanity(-1, "scp1128_dread")

/mob/living/scp/scp1128/UnarmedAttack(atom/A)
	if(!ishuman(A))
		return ..()
	var/mob/living/carbon/human/H = A
	if(manifestation_phase != SCP1128_PHASE_MANIFEST)
		return
	apply_damage_type(H, 25, DAMAGE_ABSTRACT_ANOMALOUS)
	H.adjustOxyLoss(15)
	if(H.sanity)
		H.sanity.add_trauma(TRAUMA_SCP_EXPOSURE, 10)
	visible_message(SPAN_DANGER("[src] attacks [H] with crushing force!"))
	playsound(src, 'sounds/effects/blobattack.ogg', 40, TRUE)

/mob/living/scp/scp1128/proc/add_aware_victim(mob/living/carbon/human/H)
	if(!H || !H.ckey)
		return
	if(H.ckey in aware_victims)
		return
	aware_victims[H.ckey] = world.time

/mob/living/scp/scp1128/proc/get_mob_by_ckey(ckey)
	for(var/client/C in GLOB.clients)
		if(C.ckey == ckey)
			return C.mob
	return null

/mob/living/scp/scp1128/examine(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		add_aware_victim(H)
		to_chat(H, SPAN_WARNING("This is SCP-1128, an aquatic predator. By observing it, you have become vulnerable when submerged in water..."))
		if(H.sanity)
			H.sanity.add_trauma(TRAUMA_SCP_EXPOSURE, 5)

/mob/living/scp/scp1128/get_status_tab_items()
	. = ..()
	. += "Phase: [manifestation_phase]"
	. += "Aware Victims: [length(aware_victims)]"
	. += "Water Tiles: [length(water_turfs)]"
