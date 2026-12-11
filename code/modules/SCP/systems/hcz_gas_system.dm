#define HCZ_GAS_NONE 0
#define HCZ_GAS_SLEEPING 1
#define HCZ_GAS_SUPPRESSANT 2
#define HCZ_GAS_NEUROTOXIN 3
#define HCZ_GAS_MEMETIC_SCRUBBER 4
#define HCZ_GAS_AMNESTIC_VAPOR 5

SUBSYSTEM_DEF(hcz_gas)
	name = "HCZ Gas"
	flags = SS_NO_FIRE

	var/gas_type = HCZ_GAS_NONE
	var/gas_active = FALSE
	var/gas_remaining = 0
	var/max_gas = 300
	var/vent_cooldown = 0
	var/gas_tick_timerid

/datum/controller/subsystem/hcz_gas/proc/get_gas_name(type)
	switch(type)
		if(HCZ_GAS_SLEEPING)
			return "Sleeping Agent"
		if(HCZ_GAS_SUPPRESSANT)
			return "Fire Suppressant"
		if(HCZ_GAS_NEUROTOXIN)
			return "Neurotoxin"
		if(HCZ_GAS_MEMETIC_SCRUBBER)
			return "Memetic Scrubber"
		if(HCZ_GAS_AMNESTIC_VAPOR)
			return "Class-A Amnestic Vapor"
	return "None"

/datum/controller/subsystem/hcz_gas/proc/release_gas(new_type, mob/user)
	if(gas_active || new_type == HCZ_GAS_NONE)
		return FALSE
	gas_type = new_type
	if(gas_remaining <= 0)
		gas_remaining = max_gas
	gas_active = TRUE
	var/gas_name = get_gas_name(gas_type)
	priority_announcement.Announce("GAS RELEASE INITIATED in Heavy Containment Zone - [gas_name] active. All personnel don breathing apparatus immediately.", "HCZ GAS ALERT")
	log_game("[user ? key_name(user) : "automated system"] released [gas_name] in the HCZ.")
	apply_gas_effects()
	gas_tick_timerid = addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/controller/subsystem/hcz_gas, gas_tick)), 5 SECONDS, TIMER_LOOP | TIMER_STOPPABLE)
	return TRUE

/datum/controller/subsystem/hcz_gas/proc/gas_tick()
	if(!gas_active)
		return
	if(gas_remaining <= 0)
		stop_gas()
		return
	gas_remaining = max(0, gas_remaining - 5)
	apply_gas_effects()

/datum/controller/subsystem/hcz_gas/proc/apply_gas_effects()
	for(var/mob/living/L in GLOB.player_list)
		if(QDELETED(L) || L.stat == DEAD)
			continue
		if(scp_zone_of(get_area(L)) != SCP_ZONE_HCZ)
			continue
		if(!iscarbon(L))
			continue
		var/mob/living/carbon/C = L
		if(C.wear_mask && istype(C.wear_mask, /obj/item/clothing/mask/gas))
			continue
		apply_gas_to_mob(C)

/datum/controller/subsystem/hcz_gas/proc/apply_gas_to_mob(mob/living/carbon/C)
	switch(gas_type)
		if(HCZ_GAS_SLEEPING)
			C.Sleeping(40)
		if(HCZ_GAS_SUPPRESSANT)
			C.adjust_fire_stacks(-5)
		if(HCZ_GAS_NEUROTOXIN)
			C.adjustBrainLoss(3)
			apply_damage_type(C, 2, DAMAGE_ABSTRACT_TOXIC)
			if(prob(20))
				C.emote("cough")
		if(HCZ_GAS_MEMETIC_SCRUBBER)
			C.adjustBrainLoss(1)
			if(prob(30))
				C.emote("cough")
		if(HCZ_GAS_AMNESTIC_VAPOR)
			C.adjust_drowsiness(10 SECONDS)
			C.adjustBrainLoss(2)
			if(prob(15))
				C.emote("cough")

/datum/controller/subsystem/hcz_gas/proc/stop_gas()
	gas_active = FALSE
	gas_type = HCZ_GAS_NONE
	vent_cooldown = world.time + 2 MINUTES
	deltimer(gas_tick_timerid)
	gas_tick_timerid = null
	priority_announcement.Announce("Gas release in Heavy Containment Zone has been terminated. Ventilation systems clearing residual agents.", "HCZ GAS CLEAR")
