

GLOBAL_LIST_EMPTY(pathogen_contaminations)

/datum/pathogen_contamination
	var/datum/disease/sample
	var/load = 0
	
	var/decay_rate = 0.2
	var/expire_at = 0

/datum/pathogen_contamination/New(datum/disease/source, amount)
	..()
	if(!source)
		return
	sample = source.Copy()
	load = amount
	decay_rate = 0.2 + source.decontamination_resistance() * 0.01
	expire_at = world.time + (5 MINUTES)

/datum/pathogen_contamination/Destroy()
	sample = null
	return ..()

/proc/contaminate_turf(turf/T, datum/disease/source, amount = 0)
	if(!isturf(T) || !source || amount <= 0)
		return
	var/list/contams = GLOB.pathogen_contaminations[T]
	if(!contams && length(GLOB.pathogen_contaminations) > 500)
		return
	if(!contams)
		contams = list()
		GLOB.pathogen_contaminations[T] = contams
	for(var/datum/pathogen_contamination/PC in contams)
		if(PC.sample && PC.sample.type == source.type)
			PC.load = min(PC.load + amount, 100)
			PC.expire_at = world.time + (5 MINUTES)
			return
	contams += new /datum/pathogen_contamination(source, amount)

/proc/clear_pathogen_contamination(turf/T)
	var/list/contams = GLOB.pathogen_contaminations[T]
	if(!contams)
		return
	for(var/datum/pathogen_contamination/PC in contams.Copy())
		if(PC.sample && PC.sample.decontamination_resistance() >= 100)
			continue
		contams -= PC
		qdel(PC)
	if(!contams.len)
		GLOB.pathogen_contaminations -= T

SUBSYSTEM_DEF(pathogens)
	name = "Pathogens"
	wait = 5 SECONDS

/datum/controller/subsystem/pathogens/fire(resumed = 0)
	var/list/turf_list = GLOB.pathogen_contaminations
	for(var/turf/T in turf_list.Copy())
		if(!isturf(T))
			turf_list -= T
			continue
		var/list/contams = turf_list[T]
		if(!contams)
			turf_list -= T
			continue
		var/step = wait / 10
		for(var/datum/pathogen_contamination/PC in contams.Copy())
			PC.load -= PC.decay_rate * step
			if(PC.load <= 0 || world.time > PC.expire_at)
				contams -= PC
				qdel(PC)
				continue
			for(var/mob/living/carbon/C in T)
				PC.sample.TryContract(C, PC.load * 0.05, PC.sample.GetAirbornePPE(C))
		if(!contams.len)
			turf_list -= T
