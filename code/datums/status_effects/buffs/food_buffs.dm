// Food-derived buff status effects, applied while digesting nutrient
// reagents (see Chemistry-Reagents-Food.dm). Silent (no alert).
/datum/status_effect/food_buff
	id = "food_buff"
	duration = 15 SECONDS
	tick_interval = 2 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/// Carbs: steadily mends minor oxygen and surface damage while digesting.
/datum/status_effect/food_buff/refreshed
	id = "food_refreshed"

/datum/status_effect/food_buff/refreshed/tick(seconds_per_tick, times_fired)
	if(!owner)
		return
	owner.adjustOxyLoss(-1)
	owner.adjustBruteLoss(-0.5)
	owner.adjustFireLoss(-0.5)

/// Protein: a small stamina/alertness pick-me-up.
/datum/status_effect/food_buff/energized
	id = "food_energized"

/datum/status_effect/food_buff/energized/tick(seconds_per_tick, times_fired)
	if(!owner)
		return
	owner.adjust_stamina(2)
	owner.set_drowsiness(0)

/// Plant protein: mends brute and burn damage a little faster.
/datum/status_effect/food_buff/healthy
	id = "food_healthy"

/datum/status_effect/food_buff/healthy/tick(seconds_per_tick, times_fired)
	if(!owner)
		return
	owner.adjustBruteLoss(-1)
	owner.adjustFireLoss(-1)
