// Derive a readable tool name from its type path (a typepath variable's initial
// name can't be read cheaply without instantiating it).
/proc/surgery_tool_name(tp)
	var/text = "[tp]"
	var/last = findlasttext(text, "/")
	var/tail = last ? copytext(text, last + 1) : text
	return capitalize(replacetext(tail, "_", " "))

/obj/machinery/computer/operating
	name = "patient monitoring console"
	density = TRUE
	anchored = TRUE
	icon_keyboard = "med_key"
	icon_screen = "crew"
	machine_name = "patient monitoring console"
	machine_desc = "Displays a realtime health readout of a patient laid onto an adjacent operating table."
	var/mob/living/carbon/human/victim = null
	var/obj/machinery/optable/table = null

/obj/machinery/computer/operating/New()
	. = ..()
	for(var/D in list(NORTH,EAST,SOUTH,WEST))
		table = locate(/obj/machinery/optable, get_step(src, D))
		if (table)
			table.computer = src
			break

/obj/machinery/computer/operating/interface_interact(user)
	tgui_interact(user)
	return TRUE

/obj/machinery/computer/operating/tgui_interact(mob/user, datum/tgui/ui)
	if((get_dist(src, user) > 1 ) || (stat & (BROKEN|NOPOWER)))
		if(!issilicon(user))
			user.unset_machine()
			return

	user.set_machine(src)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OperatingConsole", "Patient Monitoring System")
		ui.open()

/obj/machinery/computer/operating/tgui_data(mob/user)
	var/list/data = list()
	if(src.table && (src.table.check_victim()))
		src.victim = src.table.victim
		data["has_patient"] = TRUE
		data["patient"] = victim.name
		data["scan"] = medical_scan_results(victim, 1)
		var/list/procedures = list()
		var/list/all_steps = decls_repository.get_decls_of_subtype(/decl/surgery_step)
		for(var/path in all_steps)
			var/decl/surgery_step/S = all_steps[path]
			if(!S.name || !S.is_valid_target(victim))
				continue
			var/list/tool_names = list()
			if(islist(S.allowed_tools))
				for(var/tool_path in S.allowed_tools)
					tool_names += surgery_tool_name(tool_path)
			procedures += list(list("name" = S.name, "tools" = tool_names))
		data["procedures"] = procedures
	else
		src.victim = null
		data["has_patient"] = FALSE
	return data

/obj/machinery/computer/operating/Process()
	if(!inoperable())
		SStgui.update_uis(src)
