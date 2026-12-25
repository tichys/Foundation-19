/obj/structure/virology
	name = "Isolator"
	desc = "A isolator, it appears to be off."
	icon = 'icons/obj/virology.dmi'
	icon_state = "isolator_off"
	anchored = TRUE

/obj/structure/virology/proc/get_blood_sample(obj/item/I)
	if(!istype(I, /obj/item/reagent_containers))
		return null
	var/obj/item/reagent_containers/RC = I
	if(!RC.reagents)
		return null
	return locate(/datum/reagent/blood) in RC.reagents.reagent_list

/obj/structure/virology/proc/get_first_disease(datum/reagent/blood/B)
	if(!B || !B.data)
		return null
	return locate(/datum/disease) in B.data["viruses"]

/obj/structure/virology/iso
	name = "Isolator"
	desc = "An isolator, the screen has a series of data streams that you can't quite understand."
	icon = 'icons/obj/virology.dmi'
	icon_state = "isolator"
	anchored = TRUE

/obj/structure/virology/iso_on
	name = "Isolator"
	desc = "An isolator, there is a sample inserted and the screen has a series of data streams that you can't quite understand."
	icon = 'icons/obj/virology.dmi'
	icon_state = "isolator_processing"
	anchored = TRUE

/obj/structure/virology/iso_sample
	name = "Isolator"
	desc = "An isolator, there is a sample inserted and the screen has a series of data streams that you can't quite understand."
	icon = 'icons/obj/virology.dmi'
	icon_state = "isolator_in"
	anchored = TRUE

/obj/structure/virology/analyser
	name = "Analyser"
	desc = "An analyser, there is a sample inserted and the screen has a series of data streams that you can't quite understand."
	icon = 'icons/obj/virology.dmi'
	icon_state = "analyser_processing"
	anchored = TRUE

/obj/structure/virology/analyser_off
	name = "Analyser"
	desc = "An analyser, it is currently sitting idle."
	icon = 'icons/obj/virology.dmi'
	icon_state = "analyser"
	anchored = TRUE

/obj/structure/virology/incubator_off
	name = "Incubator"
	desc = "An incubator, it is currently idle."
	icon = 'icons/obj/virology.dmi'
	icon_state = "incubator"
	anchored = TRUE

/obj/structure/virology/incubator_on
	name = "Incubator"
	desc = "An incubator, you can see a set of samples inside."
	icon = 'icons/obj/virology.dmi'
	icon_state = "incubator_on"
	anchored = TRUE

/obj/structure/virology/centrifuge
	name = "Centrifuge"
	desc = "A centrifuge, it is currently idle."
	icon = 'icons/obj/virology.dmi'
	icon_state = "centrifuge"
	anchored = TRUE

/obj/structure/virology/centrifuge_on
	name = "Centrifuge"
	desc = "A centrifuge, it is currently processing a sample."
	icon = 'icons/obj/virology.dmi'
	icon_state = "centrifuge_moving"
	anchored = TRUE

/obj/structure/virology/centrifuge_broken
	name = "Centrifuge"
	desc = "A centrifuge, the glass is smashed open."
	icon = 'icons/obj/virology.dmi'
	icon_state = "centrifugeb"
	anchored = TRUE

/obj/structure/virology/cryogenics
	name = "Cryotube"
	desc = "A cryotube, it is not on."
	icon = 'icons/obj/cryogenics.dmi'
	icon_state = "cell-off"
	anchored = TRUE  

/obj/structure/virology/cryogenics_occupied
	name = "Occupied Cryotube"
	desc = "A cryotube, a figure floats inside, they do not appear to be conscious."
	icon = 'icons/obj/cryogenics.dmi'
	icon_state = "cell-occupied"
	anchored = TRUE

/obj/structure/virology/cryogenics_on
	name = "Cryotube"
	desc = "A cryotube, a strange liquid bubbles inside the glass."
	icon = 'icons/obj/cryogenics.dmi'
	icon_state = "cell-on"
	anchored = TRUE

/obj/structure/virology/dnaconsole
	name = "Console"
	desc = "A console, you're not sure what the information displayed means."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "dna_computer"
	anchored = TRUE

/obj/structure/virology/console
	name = "Console"
	desc = "A console, the information displayed is far beyond what you can understand."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "scannerconsole"
	anchored = TRUE

/obj/structure/virology/console_off
	name = "Console"
	desc = "A console, it's not functioning."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "c_unpowered"
	anchored = TRUE

/obj/structure/virology/console_broken
	name = "Console"
	desc = "A console, the glass is smashed."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "broken"
	anchored = TRUE

/obj/structure/virology/scanner
	name = "Scanner"
	desc = "Some sort of scanner, you're not sure what it does."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "scanner_0"
	anchored = TRUE

/obj/structure/virology/scanner_on
	name = "Scanner"
	desc = "Some sort of scanner, it appears there is someone inside as data streams off the console."
	icon = 'icons/obj/Cryogenic2.dmi'
	icon_state = "scanner_1"
	anchored = TRUE

/obj/structure/virology/proc/analyze_sample(obj/item/I, mob/user)
	var/datum/reagent/blood/B = get_blood_sample(I)
	if(!B)
		to_chat(user, SPAN_WARNING("\The [src] cannot detect a blood sample in \the [I]."))
		return TRUE
	var/list/diseases = B.GetDiseases()
	if(!length(diseases))
		to_chat(user, SPAN_NOTICE("\The [src] reports: no pathogens detected in the sample."))
		return TRUE
	for(var/datum/disease/D in diseases)
		to_chat(user, SPAN_NOTICE("\The [src] analyzes \the [I]: [D.name] ([D.pathogen_class]); phase [D.get_phase_name()]; severity [D.severity]; titer [round(D.viral_load)]/[D.max_viral_load]; recommended therapy: [D.get_treatment_text()]."))
	return TRUE

/obj/structure/virology/proc/incubate_sample(obj/item/I, mob/user)
	var/datum/reagent/blood/B = get_blood_sample(I)
	var/datum/disease/D = get_first_disease(B)
	if(!B || !D)
		to_chat(user, SPAN_NOTICE("\The [src] reports: no pathogens detected in the sample."))
		return TRUE
	if(!D.mutable)
		to_chat(user, SPAN_WARNING("\The [src] cannot culture this agent."))
		return TRUE
	visible_message(SPAN_NOTICE("\The [src] begins incubating a culture."))
	if(!do_after(user, 8 SECONDS, src))
		to_chat(user, SPAN_WARNING("The incubation is interrupted."))
		return TRUE
	if(QDELETED(D))
		return TRUE
	D.CultureEvolve(1, 4)
	to_chat(user, SPAN_NOTICE("\The [src] reports: the culture has grown. Severity is now [D.severity]."))
	return TRUE

/obj/structure/virology/proc/extract_sample(obj/item/I, mob/user)
	var/datum/reagent/blood/B = get_blood_sample(I)
	if(!B || !B.data)
		to_chat(user, SPAN_WARNING("\The [src] cannot detect a blood sample in \the [I]."))
		return TRUE
	var/list/viruses = B.data["viruses"]
	if(!viruses || !length(viruses))
		to_chat(user, SPAN_NOTICE("\The [src] reports: no pathogens detected in the sample."))
		return TRUE
	var/turf/T = get_turf(user)
	if(!T)
		T = get_turf(src)
	if(!T)
		return TRUE
	var/list/datum/disease/extracted = list()
	for(var/datum/disease/D in viruses.Copy())
		extracted += D.Copy()
		viruses -= D
		qdel(D)
	var/obj/item/reagent_containers/glass/bottle/V = new /obj/item/reagent_containers/glass/bottle(T)
	var/list/data = B.data.Copy()
	data["viruses"] = extracted
	V.reagents.add_reagent(/datum/reagent/blood, 10, data)
	V.name = "[extracted[1].get_display_name()] isolate"
	V.desc = "A centrifuged pathogen isolate."
	if(!user.put_in_any_hand_if_possible(V))
		V.dropInto(T)
	to_chat(user, SPAN_NOTICE("\The [src] separates the sample, isolating the pathogen into a fresh container."))
	return TRUE

/obj/structure/virology/proc/sterilize_sample(obj/item/I, mob/user)
	var/datum/reagent/blood/B = get_blood_sample(I)
	if(!B || !B.data)
		to_chat(user, SPAN_WARNING("\The [src] cannot detect a blood sample in \the [I]."))
		return TRUE
	var/list/viruses = B.data["viruses"]
	if(!viruses || !length(viruses))
		to_chat(user, SPAN_NOTICE("\The [src] reports: no pathogens detected in the sample."))
		return TRUE
	for(var/datum/disease/D in viruses.Copy())
		viruses -= D
		qdel(D)
	to_chat(user, SPAN_NOTICE("\The [src] isolates and neutralizes the pathogens in \the [I]."))
	return TRUE

/obj/structure/virology/proc/isolator_sample(obj/item/I, mob/user)
	var/datum/reagent/blood/B = get_blood_sample(I)
	var/datum/disease/D = get_first_disease(B)
	if(!B || !D)
		to_chat(user, SPAN_NOTICE("\The [src] reports: no pathogens detected in the sample."))
		return TRUE
	if(istype(D, /datum/disease/advance))
		var/datum/disease/advance/A = D
		if(length(A.symptoms))
			var/choice = alert(user, "Isolate a symptom into a new sample, or neutralize the sample?", "Isolator", "Isolate Symptom", "Neutralize", "Cancel")
			if(!choice || choice == "Cancel")
				return TRUE
			if(choice == "Isolate Symptom")
				return isolate_symptom(A, user)
	return sterilize_sample(I, user)

/obj/structure/virology/proc/isolate_symptom(datum/disease/advance/A, mob/user)
	var/list/by_name = list()
	for(var/datum/symptom/S in A.symptoms)
		by_name["[S.name][S.neutered ? " (neutered)" : ""]"] = S
	var/chosen = input(user, "Which symptom do you want to isolate?", "Symptom Isolation") as null|anything in by_name
	if(!chosen)
		return TRUE
	var/datum/symptom/S = by_name[chosen]
	if(!S)
		return TRUE
	visible_message(SPAN_NOTICE("\The [src] begins isolating a symptom."))
	if(!do_after(user, (3 + S.level * 2) SECONDS, src))
		to_chat(user, SPAN_WARNING("The isolation is interrupted."))
		return TRUE
	var/datum/disease/advance/isolated = A.Copy()
	isolated.symptoms = list(S.Copy())
	isolated.id = null
	isolated.Refresh()
	var/turf/T = get_turf(user)
	if(!T)
		T = get_turf(src)
	if(!T)
		return TRUE
	var/obj/item/reagent_containers/glass/bottle/pathogen_sample/NB = new /obj/item/reagent_containers/glass/bottle/pathogen_sample(T)
	NB.set_disease_instance(isolated)
	NB.name = "[S.name] isolate"
	if(!user.put_in_any_hand_if_possible(NB))
		NB.dropInto(T)
	to_chat(user, SPAN_NOTICE("\The [src] isolates [S.name] into a new sample."))
	return TRUE

/obj/structure/virology/analyser/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return analyze_sample(I, user)

/obj/structure/virology/analyser_off/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return analyze_sample(I, user)

/obj/structure/virology/incubator_off/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return incubate_sample(I, user)

/obj/structure/virology/incubator_on/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return incubate_sample(I, user)

/obj/structure/virology/centrifuge/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return extract_sample(I, user)

/obj/structure/virology/centrifuge_on/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return extract_sample(I, user)

/obj/structure/virology/iso/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return isolator_sample(I, user)

/obj/structure/virology/iso_on/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return isolator_sample(I, user)

/obj/structure/virology/iso_sample/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/reagent_containers))
		return ..()
	return isolator_sample(I, user)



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
