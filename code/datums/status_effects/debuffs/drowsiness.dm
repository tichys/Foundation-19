/datum/status_effect/drowsiness
	id = "drowsiness"
	tick_interval = 1 SECONDS
	alert_type = null
	remove_on_fullheal = TRUE
	/// world.time of the first wave of fatigue; 0 until it hits. later waves are more likely
	var/tired_since = 0

/datum/status_effect/drowsiness/on_creation(mob/living/new_owner, duration = 10 SECONDS)
	src.duration = duration
	return ..()

/datum/status_effect/drowsiness/on_apply()
	// Do robots dream of electric sheep?
	if(issilicon(owner))
		return FALSE

	owner.add_actionspeed_modifier(/datum/actionspeed_modifier/status_effect/drowsy)
	return TRUE

/datum/status_effect/drowsiness/on_remove()
	owner.remove_actionspeed_modifier(/datum/actionspeed_modifier/status_effect/drowsy)
	if(tired_since && owner.stat < UNCONSCIOUS && !owner.sleeping) // only if they stayed awake through it
		to_chat(owner, SPAN_NOTICE("You feel more awake."))

/datum/status_effect/drowsiness/tick(seconds_per_tick)
	// stat only catches up on the next Life(); check sleeping too
	if(owner.stat >= UNCONSCIOUS || owner.sleeping)
		return

	// lying down helps, be it on the floor or buckled to a bed
	if((owner.resting || owner.buckled) && owner.lying && remove_duration(2 SECONDS))
		return

	// duration is the world.time we expire at; a 1 second dose is already over by its first tick
	if(duration <= world.time)
		return

	owner.set_eye_blur_if_lower(4 SECONDS)

	// brief doses only blur and slow, so medicines that top up a second or two never knock a patient out
	if(!ishuman(owner) || duration - world.time <= 5 SECONDS)
		return

	var/mob/living/carbon/human/H = owner
	H.last_quick_move_time = world.time // handle_stamina() reads this; no stamina recovery while drowsy
	if(prob(tired_since ? 80 : 50))
		if(H.stamina > 0)
			H.adjust_stamina(-rand(4, 6) * H.max_stamina / 100) // a share of max_stamina, some mobs don't have 100
		if(!tired_since)
			to_chat(H, SPAN_WARNING("You feel tired... Lying down might help."))
			tired_since = world.time

	// percentage of stamina missing.
	var/exhaustion = 100 * (1 - H.stamina / H.max_stamina)
	if(tired_since && prob(10)) // roughly every 12 seconds
		if(exhaustion > 50)
			to_chat(H, SPAN_WARNING(pick("Your eyelids feel heavy.", "You can barely keep your eyes open.", "Your head droops for a moment.")))
		else
			H.emote("yawn")

	// always leave 10 seconds between the warning and sleep, even if they sprinted themselves empty
	if(!tired_since || world.time - tired_since < 10 SECONDS)
		return

	if(exhaustion >= 100 || prob((exhaustion - 50) / 2))
		H.visible_message(SPAN_NOTICE("[H] nods off, too tired to stay awake."), SPAN_WARNING("You're too drowsy to keep your eyes open, and you fall asleep..."))
		var/sleep_ticks = rand(5, 6) // counted in Life() ticks of 2 seconds
		H.Sleeping(sleep_ticks)
		remove_duration(sleep_ticks * 4 SECONDS) // sleep pays off twice its own length
