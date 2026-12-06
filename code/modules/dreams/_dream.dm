GLOBAL_DATUM_INIT(dream_controller, /datum/dream_controller, new)

/datum/dream_controller
	var/list/all_dreams_weighted = list()

/datum/dream_controller/New()
	for(var/datum/dream/dream_type as anything in subtypesof(/datum/dream))
		if(dream_type.abstract_type == dream_type)
			continue

		var/datum/dream/dream_instance = new dream_type
		all_dreams_weighted[dream_instance] = dream_instance.weight

/datum/dream_controller/proc/get_random_dream()
	return pickweight(all_dreams_weighted)

/**
 * Contains all the behavior needed to play a kind of dream.
 * All dream types get randomly selected from based on weight when an appropriate mobs dreams.
 */
/datum/dream
	abstract_type = /datum/dream

	/// The relative chance this dream will be randomly selected
	var/weight = 100

	/// If TRUE, the sleeper is kept asleep until the dream finishes.
	var/sleep_until_finished = FALSE

	/// If TRUE, dreaming leaves a lingering nightmare mood event.
	var/nightmare = FALSE

	/// Seconds between dream fragments.
	var/fragment_delay = 5 SECONDS

/datum/dream/proc/GenerateDream(mob/living/carbon/dreamer)
	RETURN_TYPE(/list)
	return list()

/datum/dream/proc/WrapMessage(mob/living/carbon/dreamer, message)
	return SPAN_NOTICE("<i>... [message] ...</i>")

/datum/dream/proc/BeginDreaming(mob/living/carbon/dreamer)
	set waitfor = FALSE
	var/list/fragments = GenerateDream(dreamer)
	if(nightmare && dreamer.mood_datum)
		dreamer.mood_datum.add_mood_event(MOOD_CATEGORY_NIGHTMARE, /datum/mood_event/nightmare)
	for(var/message in fragments)
		if(dreamer.stat != UNCONSCIOUS || QDELETED(dreamer))
			return
		to_chat(dreamer, WrapMessage(dreamer, message))
		sleep(fragment_delay)
