// Squeak: items squeak when used, thrown, bumped, or stepped on. Adapted
// from daedalusdock, trimmed to the signals our codebase has.
/datum/component/squeak
	var/list/override_squeak_sounds
	var/squeak_chance = 100
	var/volume = 30
	var/steps = 0
	var/step_delay = 1
	var/last_use = 0
	var/use_delay = 20

/datum/component/squeak/Initialize(custom_sounds, volume_override, chance_override, step_delay_override, use_delay_override)
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	override_squeak_sounds = custom_sounds
	if(volume_override)
		volume = volume_override
	if(!isnull(chance_override))
		squeak_chance = chance_override
	if(step_delay_override)
		step_delay = step_delay_override
	if(use_delay_override)
		use_delay = use_delay_override

	RegisterSignal(parent, COMSIG_ENTERED, PROC_REF(play_squeak_crossed))
	if(ismovable(parent))
		RegisterSignal(parent, COMSIG_MOVABLE_BUMP, PROC_REF(play_squeak))
		RegisterSignal(parent, COMSIG_MOVABLE_IMPACT, PROC_REF(play_squeak))
		RegisterSignal(parent, COMSIG_MOVED, PROC_REF(step_squeak))
	if(isitem(parent))
		RegisterSignal(parent, COMSIG_ITEM_HIT_MOB, PROC_REF(play_squeak))
		RegisterSignal(parent, COMSIG_ITEM_AFTERATTACK, PROC_REF(use_squeak))

/datum/component/squeak/Destroy(force, silent)
	UnregisterSignal(parent, list(
		COMSIG_ENTERED, COMSIG_MOVABLE_BUMP, COMSIG_MOVABLE_IMPACT, COMSIG_MOVED,
		COMSIG_ITEM_HIT_MOB, COMSIG_ITEM_AFTERATTACK,
	))
	return ..()

/datum/component/squeak/proc/play_squeak(datum/source, ...)
	SIGNAL_HANDLER
	playsound(parent, pick(default_squeak_sounds | override_squeak_sounds), volume, TRUE)

/datum/component/squeak/proc/play_squeak_crossed(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(arrived == parent || !isliving(arrived))
		return
	play_squeak(source)

/datum/component/squeak/proc/step_squeak(datum/source, atom/old_loc)
	SIGNAL_HANDLER
	if(++steps < step_delay)
		return
	steps = 0
	if(prob(squeak_chance))
		play_squeak(source)

/datum/component/squeak/proc/use_squeak(obj/item/source, atom/target, mob/user, ...)
	SIGNAL_HANDLER
	if(world.time < last_use + use_delay)
		return
	last_use = world.time
	play_squeak(source)

/datum/component/squeak
	var/static/list/default_squeak_sounds = list(
		'sounds/items/toysqueak1.ogg' = 1,
		'sounds/items/toysqueak2.ogg' = 1,
		'sounds/items/toysqueak3.ogg' = 1,
	)
