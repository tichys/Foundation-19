// Clean-room mapping helper objects for Foundation maps.

/obj/mapping_helper
	name = "mapping helper"
	icon = 'icons/obj/device.dmi'
	invisibility = INVISIBILITY_ABSTRACT

/obj/mapping_helper/Initialize()
	. = ..()
	var/result = setup()
	if(istext(result))
		log_world("mapping_helper: [result]")
	return INITIALIZE_HINT_QDEL

/obj/mapping_helper/proc/setup()
	return

/obj/mapping_helper/access_spawn
	name = "access spawn"
	desc = "Sets req_access on machinery on this turf, then removes itself."
	icon_state = "multitool"
	var/list/access_list = list()
	var/override_access = FALSE

/obj/mapping_helper/access_spawn/setup()
	if(!length(access_list))
		return "access spawn has no access_list configured"
	var/found = FALSE
	for(var/obj/machinery/M in get_turf(src))
		if(!("req_access" in M.vars))
			continue
		var/list/current_access = M.vars["req_access"]
		if(override_access || !islist(current_access) || !length(current_access))
			M.vars["req_access"] = access_list.Copy()
		else
			for(var/access in access_list)
				if(!(access in current_access))
					current_access += access
		found = TRUE
	if(!found)
		return "access spawn could not locate machinery with req_access"
	return

/obj/mapping_helper/access_spawn/security
	access_list = list(ACCESS_SECURITY)

/obj/mapping_helper/access_spawn/security_lvl1
	access_list = list(ACCESS_SECURITY_LVL1)

/obj/mapping_helper/access_spawn/medical
	access_list = list(ACCESS_MEDICAL)

/obj/mapping_helper/access_spawn/medical_lvl1
	access_list = list(ACCESS_MEDICAL_LVL1)

/obj/mapping_helper/access_spawn/science
	access_list = list(ACCESS_SCIENCE_LVL1)

/obj/mapping_helper/access_spawn/engineering
	access_list = list(ACCESS_ENGINEERING_LVL1)

/obj/mapping_helper/airlock_bolter
	name = "airlock bolter"
	icon_state = "door_electronics"

/obj/mapping_helper/airlock_bolter/setup()
	var/found = FALSE
	for(var/obj/machinery/door/airlock/D in get_turf(src))
		D.locked = TRUE
		D.update_icon()
		found = TRUE
	if(!found)
		return "airlock bolter could not locate an airlock"
	return

/obj/mapping_helper/airlock_welder
	name = "airlock welder"
	icon_state = "door_electronics"

/obj/mapping_helper/airlock_welder/setup()
	var/found = FALSE
	for(var/obj/machinery/door/airlock/D in get_turf(src))
		D.welded = TRUE
		D.update_icon()
		found = TRUE
	if(!found)
		return "airlock welder could not locate an airlock"
	return

/obj/mapping_helper/airlock_ai_disabler
	name = "airlock AI disabler"
	icon_state = "aiupload"

/obj/mapping_helper/airlock_ai_disabler/setup()
	var/found = FALSE
	for(var/obj/machinery/door/airlock/D in get_turf(src))
		D.aiControlDisabled = TRUE
		found = TRUE
	if(!found)
		return "airlock AI disabler could not locate an airlock"
	return

/obj/mapping_helper/disable_camera
	name = "disable camera helper"
	icon_state = "camera"

/obj/mapping_helper/disable_camera/setup()
	var/found = FALSE
	for(var/obj/machinery/camera/C in get_turf(src))
		C.set_status(0)
		found = TRUE
	if(!found)
		return "disable camera helper could not locate a camera"
	return

/obj/mapping_helper/firedoor_spawn
	name = "firedoor spawn"
	desc = "Spawns a firedoor beneath a door on this turf."
	icon_state = "door_electronics"

/obj/mapping_helper/firedoor_spawn/setup()
	for(var/obj/machinery/door/D in get_turf(src))
		var/obj/machinery/door/firedoor/F = new /obj/machinery/door/firedoor(get_turf(src))
		F.dir = D.dir
		F.layer = D.layer + 0.01
		return
	return "firedoor spawn could not locate a door"

/obj/mapping_helper/glassware_spawn
	name = "glassware spawn"
	desc = "Spawns a large beaker (or configured glassware) on this turf."
	icon_state = "beaker"
	var/glassware_type = /obj/item/reagent_containers/glass/beaker/large

/obj/mapping_helper/glassware_spawn/setup()
	if(!ispath(glassware_type))
		return "glassware spawn has invalid glassware_type"
	new glassware_type(get_turf(src))
	return

/obj/mapping_helper/mob_spawn
	name = "mob spawn"
	desc = "Spawns a configured mob type on this turf."
	icon_state = "mob_spawner"
	var/mob_type = /mob/living/simple_animal/friendly/cat

/obj/mapping_helper/mob_spawn/setup()
	if(!ispath(mob_type))
		return "mob spawn has invalid mob_type"
	new mob_type(get_turf(src))
	return

/obj/mapping_helper/grille_spawner
	name = "grille spawner"
	desc = "Spawns a grille on this turf."
	icon_state = "grille"

/obj/mapping_helper/grille_spawner/setup()
	new /obj/structure/grille(get_turf(src))
	return
