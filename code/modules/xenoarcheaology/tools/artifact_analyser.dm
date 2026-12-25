/obj/machinery/artifact_analyser
	name = "Anomaly Analyser"
	desc = "Studies the emissions of anomalous materials to discover their uses."
	icon = 'icons/obj/xenoarchaeology.dmi'
	icon_state = "xenoarch_console"
	anchored = TRUE
	density = TRUE
	var/scan_in_progress = 0
	var/scan_num = 0
	var/obj/scanned_obj
	var/obj/machinery/artifact_scanpad/owned_scanner = null
	var/scan_completion_time = 0
	var/scan_duration = 50
	var/obj/scanned_object
	var/report_num = 0

/obj/machinery/artifact_analyser/Initialize()
	. = ..()
	reconnect_scanner()

/obj/machinery/artifact_analyser/proc/reconnect_scanner()
	//connect to a nearby scanner pad
	owned_scanner = locate(/obj/machinery/artifact_scanpad) in get_step(src, dir)
	if(!owned_scanner)
		owned_scanner = locate(/obj/machinery/artifact_scanpad) in orange(1, src)

/obj/machinery/artifact_analyser/DefaultTopicState()
	return GLOB.physical_state

/obj/machinery/artifact_analyser/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/artifact_analyser/tgui_interact(mob/user, datum/tgui/ui)
	if(!owned_scanner)
		reconnect_scanner()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ArtifactAnalyser", name)
		ui.open()

/obj/machinery/artifact_analyser/tgui_data(mob/user)
	var/list/data = list()
	data["has_scanner"] = owned_scanner ? 1 : 0
	data["scan_in_progress"] = scan_in_progress
	return data

/obj/machinery/artifact_analyser/Process()
	if(scan_in_progress && world.time > scan_completion_time)
		scan_in_progress = 0
		SStgui.update_uis(src)

		var/results = ""
		if(!owned_scanner)
			reconnect_scanner()
		if(!owned_scanner)
			results = "Error communicating with scanner."
		else if(!scanned_object || scanned_object.loc != owned_scanner.loc)
			results = "Unable to locate scanned object. Ensure it was not moved in the process."
		else
			results = get_scan_info(scanned_object)

		src.visible_message("<b>[name]</b> states, \"Scanning complete.\"")
		var/obj/item/paper/P = new(src.loc)
		P.SetName("[src] report #[++report_num]")
		P.info = "<b>[src] analysis report #[report_num]</b><br>"
		P.info += "<br>"
		P.info += "\icon[scanned_object] [results]"
		P.stamped = list(/obj/item/stamp)
		P.queue_icon_update()
		if(scanned_object && (istype(scanned_object, /obj/machinery/artifact) || istype(scanned_object, /obj/machinery/anomalous_artifact)))
			goi_notify("artifact_analysed", list("artifact_name" = scanned_object.name))

		if(scanned_object && istype(scanned_object, /obj/machinery/artifact))
			var/obj/machinery/artifact/A = scanned_object
			A.anchored = FALSE
			A.being_used = 0
			scanned_object = null
		else if(scanned_object && istype(scanned_object, /obj/machinery/anomalous_artifact))
			var/obj/machinery/anomalous_artifact/A = scanned_object
			A.anchored = FALSE
			A.being_used = FALSE
			scanned_object = null

/obj/machinery/artifact_analyser/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("begin_scan")
			if(!owned_scanner)
				reconnect_scanner()
			if(owned_scanner)
				var/artifact_in_use = 0
				for(var/obj/O in owned_scanner.loc)
					if(O == owned_scanner)
						continue
					if(O.invisibility)
						continue
					if(istype(O, /obj/machinery/artifact))
						var/obj/machinery/artifact/A = O
						if(A.being_used)
							artifact_in_use = 1
						else
							A.anchored = TRUE
							A.being_used = 1
					else if(istype(O, /obj/machinery/anomalous_artifact))
						var/obj/machinery/anomalous_artifact/A = O
						if(A.being_used)
							artifact_in_use = 1
						else
							A.anchored = TRUE
							A.being_used = TRUE

					if(artifact_in_use)
						src.visible_message("<b>[name]</b> states, \"Cannot scan. Too much interference.\"")
					else
						scanned_object = O
						scan_in_progress = 1
						scan_completion_time = world.time + scan_duration
						src.visible_message("<b>[name]</b> states, \"Scanning begun.\"")
					break
				if(!scanned_object)
					src.visible_message("<b>[name]</b> states, \"Unable to isolate scan target.\"")
			return TRUE
		if("halt_scan")
			scan_in_progress = 0
			src.visible_message("<b>[name]</b> states, \"Scanning halted.\"")
			return TRUE
		if("print_form")
			if(src.loc)
				new /obj/item/paper/artifact_form(src.loc)
				src.visible_message("<b>[name]</b> prints an artifact analysis form.")
			return TRUE
	return FALSE

//hardcoded responses, oh well
/obj/machinery/artifact_analyser/proc/get_scan_info(obj/scanned_obj)
	if(istype(scanned_obj, /obj/machinery/anomalous_artifact))
		return get_anomalous_artifact_scan_info(scanned_obj)
	switch(scanned_obj.type)
		if(/obj/machinery/auto_cloner)
			return "Automated cloning pod - appears to rely on an artificial ecosystem formed by semi-organic nanomachines and the contained liquid.<br>The liquid resembles protoplasmic residue supportive of unicellular organism developmental conditions.<br>The structure is composed of a titanium alloy."
		if(/obj/structure/constructshell)
			return "Tribal idol - subject resembles statues/emblems built by superstitious pre-warp civilisations to honour their gods. Material appears to be a rock/plastcrete composite."
		if(/obj/machinery/giga_drill)
			return "Automated mining drill - structure composed of titanium-carbide alloy, with tip and drill lines edged in an alloy of diamond and phoron."
		if(/obj/structure/cult/pylon)
			return "Tribal pylon - subject resembles statues/emblems built by cargo cult civilisations to honour energy systems from post-warp civilisations."
		if(/obj/machinery/replicator)
			return "Automated construction unit - subject appears to be able to synthesize various objects given a material, some with simple internal circuitry. Method unknown."
		if(/obj/structure/crystal)
			return "Crystal formation - pseudo-organic crystalline matrix, unlikely to have formed naturally. No known technology exists to synthesize this exact composition."
		if(/obj/machinery/artifact)
			var/obj/machinery/artifact/A = scanned_obj
			var/out = "Anomalous alien device - composed of an unknown alloy.<br><br>"

			if(A.my_effect)
				out += A.my_effect.getDescription()

			if(A.secondary_effect)
				out += "<br><br>Internal scans indicate ongoing secondary activity operating independently from primary systems.<br><br>"
				out += A.secondary_effect.getDescription()

			return out
		else
			return "[scanned_obj.name] - mundane application."

/obj/machinery/artifact_analyser/proc/get_anomalous_artifact_scan_info(obj/machinery/anomalous_artifact/A)
	var/datum/artifact_core/AC = A.artifact_core
	if(!AC)
		return "Anomalous object - no readable internal data."
	var/out = "Anomalous [lowertext(AC.type_name)] - composition and purpose unknown.<br>"
	out += "Apparent origin: [AC.apparent_origin ? AC.apparent_origin.type_name : "unknown"].<br>"
	out += "Catalogued name: [AC.internal_name ? AC.internal_name : "uncatalogued"].<br>"
	out += "Structural integrity: [AC.health]/[AC.max_health].<br><br>"
	out += "<b>Sensor readings:</b><br>"
	out += "Impact response: amplitude [AC.react_mpct[1]], frequency [AC.react_mpct[2]].<br>"
	out += "Electrical response: current [AC.react_elec[1]], capacity [AC.react_elec[2]], interference [AC.react_elec[3]].<br>"
	out += "Thermal response: [AC.react_heat[1]] ([AC.react_heat[2]]).<br>"
	out += "X-ray scan: density [AC.react_xray[1]], consistency [AC.react_xray[2]], integrity [AC.react_xray[3]], response [AC.react_xray[4]] ([AC.react_xray[5]]).<br>"
	out += "<br><b>Observed trigger relationship:</b><br>"
	if(length(AC.triggers))
		for(var/datum/artifact_core_trigger/T in AC.triggers)
			out += "- [T.type_name][T.stimulus_required ? " ([T.stimulus_required])" : ""]<br>"
	else
		out += "No reaction to standard stimuli.<br>"
	if(length(AC.faults))
		out += "<br><b>Detected fault modes:</b><br>"
		for(var/datum/artifact_core_fault/F in AC.faults)
			out += "- [F.type_name]<br>"
	return out
