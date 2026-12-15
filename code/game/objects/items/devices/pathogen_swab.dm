
/obj/item/device/pathogen_swab
	name = "pathogen test kit"
	desc = "A disposable swab kit for detecting pathogenic contamination in hosts and on surfaces. Early infections may be below the limit of detection."
	icon = 'icons/obj/device.dmi'
	icon_state = "health"
	w_class = ITEM_SIZE_SMALL
	var/last_use = 0
	var/detection_fraction = 0.1

/obj/item/device/pathogen_swab/attack(mob/living/target, mob/living/user)
	if(!ishuman(target))
		return ..()
	if(world.time < last_use + (2 SECONDS))
		to_chat(user, SPAN_WARNING("The kit is still processing the last sample."))
		return
	last_use = world.time
	var/found = FALSE
	for(var/datum/disease/D in target.diseases)
		if(D.viral_load < D.max_viral_load * detection_fraction)
			continue
		found = TRUE
		to_chat(user, SPAN_NOTICE("[D.name] ([D.pathogen_class]) detected - [D.get_phase_name()]. Recommended therapy: [D.get_treatment_text()]."))
	if(!found)
		to_chat(user, SPAN_NOTICE("No pathogen detected above the limit of detection."))

/obj/item/device/pathogen_swab/afterattack(atom/target, mob/user, flag, params)
	if(!isturf(target))
		return ..()
	if(!user.Adjacent(target))
		return
	if(world.time < last_use + (2 SECONDS))
		to_chat(user, SPAN_WARNING("The kit is still processing the last sample."))
		return
	last_use = world.time
	var/list/contams = GLOB.pathogen_contaminations[target]
	if(!contams || !length(contams))
		to_chat(user, SPAN_NOTICE("No environmental pathogen contamination detected."))
		return
	for(var/datum/pathogen_contamination/PC in contams)
		if(!PC.sample)
			continue
		to_chat(user, SPAN_NOTICE("Surface contamination: [PC.sample.name] ([PC.sample.pathogen_class])."))
