/obj/item/device/multitool/hacktool
	var/is_hacking = 0
	var/max_known_targets

	var/in_hack_mode = 0
	var/list/known_targets
	var/list/supported_types
	var/datum/tgui_state/must_hack/hack_state

/obj/item/device/multitool/hacktool/New()
	..()
	known_targets = list()
	max_known_targets = 5 + rand(1,3)
	supported_types = list(/obj/machinery/door/airlock)
	hack_state = new(src)

/obj/item/device/multitool/hacktool/Destroy()
	for(var/T in known_targets)
		var/atom/target = T
		UnregisterSignal(target, COMSIG_PARENT_QDELETING)
	known_targets.Cut()
	qdel(hack_state)
	hack_state = null
	return ..()

/obj/item/device/multitool/hacktool/attackby(obj/W, mob/user)
	if(isScrewdriver(W))
		in_hack_mode = !in_hack_mode
		playsound(src.loc, 'sounds/items/Screwdriver.ogg', 50, 1)
	else
		..()

/obj/item/device/multitool/hacktool/resolve_attackby(atom/A, mob/user)
	sanity_check()

	if(!in_hack_mode || !attempt_hack(user, A)) //will still show the unable to hack message, oh well
		return ..()

	// Only open the control panel for targets we have actually breached; a
	// failed hack must not hand the user a fully-controlable door UI.
	if(istype(A, /obj/machinery/door/airlock) && (A in known_targets))
		var/obj/machinery/door/airlock/door = A
		door.tgui_interact(user, state = hack_state)
	return 1

/obj/item/device/multitool/hacktool/proc/attempt_hack(mob/user, atom/target)
	if(is_hacking)
		to_chat(user, SPAN_WARNING("You are already hacking!"))
		return 1
	if(!is_type_in_list(target, supported_types))
		to_chat(user, "[icon2html(src, user)] <span class='warning'>Unable to hack this target.</span>")
		return 0
	var/found = list_find(known_targets, target)
	if(found)
		known_targets.Swap(1, found)	// Move the last hacked item first
		return 1

	to_chat(user, SPAN_NOTICE("You begin hacking \the [target]..."))
	is_hacking = 1
	// Hackin takes roughly 20-30 seconds. Fairly small random span to avoid people simply aborting and trying again.
	var/hack_result = do_after(user, 20 SECONDS + rand(0, 5 SECONDS) + rand(0, 5 SECONDS), bonus_percentage = 25, do_flags = DO_DEFAULT & ~DO_SHOW_USER)
	is_hacking = 0

	if(hack_result && in_hack_mode)
		to_chat(user, SPAN_NOTICE("Your hacking attempt was succesful!"))
		user.playsound_local(get_turf(src), 'sounds/piano/A#6.ogg', 50)
		known_targets.Insert(1, target)	// Insert the newly hacked target first,
		RegisterSignal(target, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/obj/item/device/multitool/hacktool, on_target_destroy))
	else
		to_chat(user, SPAN_WARNING("Your hacking attempt failed!"))
	return 1

/obj/item/device/multitool/hacktool/proc/sanity_check()
	if(max_known_targets < 1) max_known_targets = 1
	// Cut away the oldest items if the capacity has been reached
	if(known_targets.len > max_known_targets)
		for(var/i = (max_known_targets + 1) to known_targets.len)
			var/atom/A = known_targets[i]
			UnregisterSignal(A, COMSIG_PARENT_QDELETING)
		known_targets.Cut(max_known_targets + 1)

/obj/item/device/multitool/hacktool/proc/on_target_destroy(target)
	known_targets -= target

/datum/tgui_state/must_hack
	var/obj/item/device/multitool/hacktool/hacktool

/datum/tgui_state/must_hack/New(hacktool)
	src.hacktool = hacktool
	..()

/datum/tgui_state/must_hack/Destroy()
	hacktool = null
	return ..()

// Only permit interaction with a target this tool has actually breached. The
// normal distance/consciousness rules still apply, so the hacker must be close.
/datum/tgui_state/must_hack/can_use_tgui_topic(src_object, mob/user)
	if(!hacktool || !hacktool.in_hack_mode || !(src_object in hacktool.known_targets))
		return UI_CLOSE
	return user.default_can_use_tgui_topic(src_object)
