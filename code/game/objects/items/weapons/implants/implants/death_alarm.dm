/obj/item/implant/death_alarm
	name = "death alarm implant"
	desc = "An alarm which monitors host vital signs and transmits a radio message upon death."
	origin_tech = list(TECH_MATERIAL = 1, TECH_BIO = 2, TECH_DATA = 1)
	known = 1
	var/mobname = "John Doe"
	/// the turf the host was last on while it still had one; a gibbed host is deleted into nullspace soon after it dies~
	var/turf/last_known_turf

/obj/item/implant/death_alarm/get_data()
	return {"
	<b>Implant Specifications:</b><BR>
	<b>Name:</b> [GLOB.using_map.company_name] \"Profit Margin\" Class Employee Lifesign Sensor<BR>
	<b>Life:</b> Activates upon death.<BR>
	<b>Important Notes:</b> Alerts crew to crewmember death.<BR>
	<HR>
	<b>Implant Details:</b><BR>
	<b>Function:</b> Contains a compact radio signaler that triggers when the host's lifesigns cease.<BR>
	<b>Special Features:</b> Alerts crew to crewmember death.<BR>
	<b>Integrity:</b> Implant will occasionally be degraded by the body's immune system and thus will occasionally malfunction."}

/obj/item/implant/death_alarm/islegal()
	return TRUE

/obj/item/implant/death_alarm/Process()
	if (!implanted) return
	var/mob/M = imp_in

	if(isnull(M)) // If the mob got gibbed
		activate(null)
	else if(M.stat == DEAD)
		activate("death")
	else
		remember_location()

/// stores the turf under the host while it has one; nullspace keeps the last turf it was on~
/obj/item/implant/death_alarm/proc/remember_location()
	var/turf/T = get_turf(imp_in)
	if(T)
		last_known_turf = T

/// the host just died; take the turf now while the body is still where it fell~
/obj/item/implant/death_alarm/proc/on_host_death(mob/living/source, gibbed)
	SIGNAL_HANDLER
	remember_location()
	INVOKE_ASYNC(src, PROC_REF(activate), "death")

/obj/item/implant/death_alarm/activate(cause = "emp")
	if(malfunction) return
	remember_location()
	var/turf/T = last_known_turf
	var/area/t = T?.loc
	var/location = t ? t.name : "an unknown location"
	if (cause == "emp" && prob(50))
		location =  pick(teleportlocs)
	if(T && !isPlayerLevel(T.z)) // off the site's levels i.e; admin or away levels stay hidden~
		var/area/default = world.area
		location = initial(default.name)
	var/death_message = "[mobname] has died in [location]!"
	if(!cause)
		death_message = "[mobname] has died-zzzzt in-in-in..."
	STOP_PROCESSING(SSobj, src)
	if(imp_in)
		UnregisterSignal(imp_in, COMSIG_LIVING_DEATH) // one alarm per implant as before~

	// security is split by zone here; every zone hears it~
	for(var/channel in list("HCZ-Security", "LCZ-Security", "ECZ-Security", "Medical", "Command"))
		GLOB.global_headset.autosay(death_message, "[mobname]'s Death Alarm", channel, through_telecomms = TRUE)

/obj/item/implant/death_alarm/disable()
	. = ..()
	if(.)
		STOP_PROCESSING(SSobj, src)

/obj/item/implant/death_alarm/restore()
	. = ..()
	if(.)
		START_PROCESSING(SSobj, src)

/obj/item/implant/death_alarm/meltdown()
	. = ..()
	STOP_PROCESSING(SSobj, src)

/obj/item/implant/death_alarm/implanted(mob/source as mob)
	mobname = source.real_name
	remember_location()
	RegisterSignal(source, COMSIG_LIVING_DEATH, PROC_REF(on_host_death))
	START_PROCESSING(SSobj, src)
	return TRUE

/obj/item/implant/death_alarm/ImplantRemoval()
	if(imp_in)
		UnregisterSignal(imp_in, COMSIG_LIVING_DEATH)
	..()
	STOP_PROCESSING(SSobj, src)

/obj/item/implantcase/death_alarm
	name = "glass case - 'death alarm'"
	imp = /obj/item/implant/death_alarm
