#define DEFAULT_MODE 0
#define MV_MODE 1 //moles and volume
#define GAS_TRAIT_MODE 2 //gas traits and constants

/obj/item/device/scanner/gas
	name = "gas analyzer"
	desc = "A hand-held environmental scanner which reports current gas levels. Has a button to cycle modes."
	icon_state = "atmos"
	item_state = "analyzer"

	origin_tech = list(TECH_MAGNET = 1, TECH_ENGINEERING = 1)
	window_width = 350
	window_height = 400
	var/mode = DEFAULT_MODE
	/// Structured result of the last scan, for the tgui GasAnalyzer.
	var/list/last_gasmix

/obj/item/device/scanner/gas/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "GasAnalyzer", "Gas Analyzer")
		ui.open()

/obj/item/device/scanner/gas/tgui_data(mob/user)
	var/list/data = list()
	data["mode"] = mode
	data["gasmixes"] = last_gasmix ? list(last_gasmix) : list()
	return data

/obj/item/device/scanner/gas/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(action == "switchmode")
		mode = mode >= GAS_TRAIT_MODE ? DEFAULT_MODE : mode + 1
		switch(mode)
			if(MV_MODE)
				to_chat(usr, "You set the gas analyzer to Moles and volume.")
			if(GAS_TRAIT_MODE)
				to_chat(usr, "You set the gas analyzer to Gas traits and data.")
			else
				to_chat(usr, "You set the gas analyzer to Default.")
		playsound(src.loc, 'sounds/machines/button4.ogg', 30, 0)
		return TRUE
	return FALSE

/obj/item/device/scanner/gas/get_header()
	return "[..()]<a href='byond://?src=\ref[src];switchmode=1'>Switch Mode</a>"

/obj/item/device/scanner/gas/OnTopic(user, list/href_list)
	..()
	if(href_list["switchmode"])
		++mode
		switch(mode)
			if(MV_MODE)
				to_chat(user, "You set the gas analyzer to Moles and volume.")
			if(GAS_TRAIT_MODE)
				to_chat(user, "You set the gas analyzer to Gas traits and data.")
			else
				to_chat(user, "You set the gas analyzer to Default.")
				mode = DEFAULT_MODE
		playsound(src.loc, 'sounds/machines/button4.ogg', 30, 0)

/obj/item/device/scanner/gas/is_valid_scan_target(atom/O)
	return istype(O)

/obj/item/device/scanner/gas/scan(atom/A, mob/user)
	var/air_contents = A.return_air()
	if(!air_contents)
		to_chat(user, SPAN_WARNING("Your [src] flashes a red light as it fails to analyze \the [A]."))
		return
	last_gasmix = build_gasmix(A, air_contents)
	scan_data = atmosanalyzer_scan(A, air_contents, mode)
	scan_data = jointext(scan_data, "<br>")
	user.show_message(SPAN_NOTICE(scan_data))

/// Builds the structured Gasmix shape consumed by the tgui GasAnalyzer.
/obj/item/device/scanner/gas/proc/build_gasmix(atom/A, datum/gas_mixture/mixture)
	var/list/gasmix = list(
		"name" = "[A]",
		"reference" = "\ref[A]",
		"temperature" = 0,
		"volume" = 0,
		"pressure" = 0,
		"total_moles" = 0,
		"gases" = list(),
		"reactions" = list(),
	)
	if(!mixture)
		return gasmix
	var/total_moles = mixture.total_moles
	gasmix["total_moles"] = total_moles
	gasmix["temperature"] = mixture.temperature
	gasmix["volume"] = mixture.volume
	gasmix["pressure"] = mixture.return_pressure()
	var/list/gases = list()
	if(total_moles > 0)
		for(var/mix in mixture.gas)
			var/amount = mixture.gas[mix]
			if(amount <= 0)
				continue
			gases += list(list(mix, gas_data.name[mix], amount))
	gasmix["gases"] = gases
	return gasmix

/proc/atmosanalyzer_scan(atom/target, datum/gas_mixture/mixture, mode)
	. = list()
	. += "Results of the analysis of \the [target]:"
	if(!mixture)
		mixture = target.return_air()

	if(mixture)
		var/pressure = mixture.return_pressure()
		var/total_moles = mixture.total_moles

		if (total_moles>0)
			if(abs(pressure - ONE_ATMOSPHERE) < 10)
				. += SPAN_NOTICE("Pressure: [round(pressure,0.01)] kPa")
			else
				. += SPAN_WARNING("Pressure: [round(pressure,0.01)] kPa")

			var/perGas_add_string = ""
			for(var/mix in mixture.gas)
				var/percentage = round(mixture.gas[mix]/total_moles * 100, 0.01)
				if(!percentage)
					continue
				switch(mode)
					if(MV_MODE)
						perGas_add_string = ", Moles: [round(mixture.gas[mix], 0.01)]"
					if(GAS_TRAIT_MODE)
						var/list/traits = list()
						if(gas_data.flags[mix] & XGM_GAS_FUEL)
							traits += "can be used as combustion fuel"
						if(gas_data.flags[mix] & XGM_GAS_OXIDIZER)
							traits += "can be used as oxidizer"
						if(gas_data.flags[mix] & XGM_GAS_CONTAMINANT)
							traits += "contaminates clothing with toxic residue"
						if(gas_data.flags[mix] & XGM_GAS_FUSION_FUEL)
							traits += "can be used to fuel fusion reaction"
						perGas_add_string = "\n\tSpecific heat: [gas_data.specific_heat[mix]] J/(mol*K), Molar mass: [gas_data.molar_mass[mix]] kg/mol.[traits.len ? "\n\tThis gas [english_list(traits)]" : ""]"
				. += "[gas_data.name[mix]]: [percentage]%[perGas_add_string]"
			var/totalGas_add_string = ""
			if(mode == MV_MODE)
				totalGas_add_string = ", Total moles: [round(mixture.total_moles, 0.01)], Volume: [mixture.volume]L"
			. += "Temperature: [round(mixture.temperature-T0C)]&deg;C / [round(mixture.temperature)]K[totalGas_add_string]"

			return
	. += SPAN_WARNING("\The [target] has no gases!")

#undef DEFAULT_MODE
#undef MV_MODE
#undef GAS_TRAIT_MODE
