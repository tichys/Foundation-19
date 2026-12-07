// Deployable: an item that unfolds into a structure in front of the user
// after a short build delay. Adapted from daedalusdock; uses our
// attack_self-less afterattack signal and do_after signature.
/datum/component/deployable
	var/deploy_time = 5 SECONDS
	var/thing_to_be_deployed
	var/delete_on_use = TRUE
	var/deploying = FALSE

/datum/component/deployable/Initialize(deploy_time, thing_to_be_deployed, delete_on_use)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE

	src.deploy_time = deploy_time
	src.thing_to_be_deployed = thing_to_be_deployed
	src.delete_on_use = delete_on_use

	RegisterSignal(parent, COMSIG_ITEM_AFTERATTACK, PROC_REF(on_afterattack))

/datum/component/deployable/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_ITEM_AFTERATTACK)

/datum/component/deployable/proc/on_afterattack(obj/item/source, atom/target, mob/user, proximity_flag, click_parameters)
	SIGNAL_HANDLER
	if(!proximity_flag || !ishuman(user) || deploying)
		return

	var/turf/deploy_location = get_step(user, user.dir)
	if(!deploy_location || is_blocked_turf(deploy_location))
		to_chat(user, SPAN_WARNING("There is insufficient room to deploy \the [source] here."))
		return

	deploying = TRUE
	to_chat(user, SPAN_NOTICE("You begin deploying \the [source]..."))
	playsound(source, 'sounds/items/Ratchet.ogg', 50, TRUE)
	if(!do_after(user, deploy_time, source))
		deploying = FALSE
		return
	deploying = FALSE

	new thing_to_be_deployed(deploy_location)

	if(delete_on_use)
		qdel(source)
