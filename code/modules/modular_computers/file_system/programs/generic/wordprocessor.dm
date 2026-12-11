/datum/computer_file/program/wordprocessor
	filename = "wordprocessor"
	filedesc = "NanoWord"
	extended_desc = "This program allows the editing and preview of text documents."
	program_icon_state = "word"
	program_key_state = "atmos_key"
	program_menu_icon = "file-signature"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	tgui_id = "NtosWordProcessor"

	var/browsing = FALSE
	var/open_file
	var/loaded_data
	var/error
	var/is_edited

	usage_flags = PROGRAM_ALL

/datum/computer_file/program/wordprocessor/proc/open_file(filename)
	var/datum/computer_file/data/F = get_data_file(filename)
	if(F)
		open_file = F.filename
		loaded_data = F.stored_data
		return TRUE

/datum/computer_file/program/wordprocessor/proc/save_file(filename)
	var/obj/item/stock_parts/computer/storage/hard_drive/HDD = computer.hard_drive
	if(!HDD)
		return
	var/datum/computer_file/data/F = get_data_file(filename)
	if(!F) //try to make one if it doesn't exist
		F = create_data_file(filename, loaded_data, file_type = /datum/computer_file/data/text)
		return !isnull(F)
	else
		var/datum/computer_file/data/backup = F.clone()
		HDD.remove_file(F)
		F.stored_data = loaded_data
		F.calculate_size()
		if(!HDD.store_file(F))
			HDD.store_file(backup)
			return 0
		is_edited = 0
		return TRUE

/datum/computer_file/program/wordprocessor/proc/get_redaction_marker(mob/user)
	if(!user)
		return null
	var/obj/item/I = user.get_active_hand()
	if(istype(I, /obj/item/redaction_marker))
		var/obj/item/redaction_marker/R = I
		if(R.charges > 0)
			return R
	return null

/datum/computer_file/program/wordprocessor/proc/can_redact(mob/user)
	if(!user)
		return FALSE
	return !!(get_redaction_marker(user) && has_access(list(ACCESS_REDACTION), user.GetAccess()))

// Tokenize pencode source into word spans, treating [bracket] pencode tags and
// whitespace as separators. The clickable preview and the redact handler share
// this tokenizer, so the word a player clicks always maps to the index we
// black out. Returns a list of [start, end] char offsets.
/datum/computer_file/program/wordprocessor/proc/tokenize_words(text)
	var/list/spans = list()
	if(!text)
		return spans
	var/len = length(text)
	var/i = 1
	var/start = 0
	while(i <= len)
		var/ch = copytext(text, i, i + 1)
		if(ch == "\[")
			if(start)
				spans += list(list(start, i))
				start = 0
			var/close = findtext(text, "\]", i)
			if(!close)
				break
			i = close + 1
			continue
		if(ch == " " || ch == "\n" || ch == "\t")
			if(start)
				spans += list(list(start, i))
				start = 0
			i++
			continue
		if(!start)
			start = i
		i++
	if(start)
		spans += list(list(start, len + 1))
	return spans

// Render the document with every word wrapped in a clickable span (redact mode).
/datum/computer_file/program/wordprocessor/proc/get_redaction_preview()
	var/list/spans = tokenize_words(loaded_data)
	if(!spans.len)
		return pencode2html(loaded_data)
	var/out = ""
	var/last = 1
	var/n = 0
	for(var/list/sp in spans)
		n++
		out += pencode2html(copytext(loaded_data, last, sp[1]))
		var/word = copytext(loaded_data, sp[1], sp[2])
		out += "<span data-nw-redact data-index='[n]' style='cursor:pointer'>[word]</span>"
		last = sp[2]
	out += pencode2html(copytext(loaded_data, last))
	return out

// Replace the index-th word with a permanent [redacted] black bar in the source.
/datum/computer_file/program/wordprocessor/proc/redact_word(index)
	var/list/spans = tokenize_words(loaded_data)
	if(index < 1 || index > spans.len)
		return FALSE
	var/list/sp = spans[index]
	loaded_data = copytext(loaded_data, 1, sp[1]) + "\[redacted\]" + copytext(loaded_data, sp[2])
	is_edited = 1
	return TRUE

/datum/computer_file/program/wordprocessor/tgui_act(action, list/params, datum/tgui/ui)
	if(..())
		return TRUE

	switch(action)
		if("PRG_txtrpeview")
			show_browser(usr,"<HTML><HEAD><TITLE>[open_file]</TITLE></HEAD>[pencode2html(loaded_data)]</BODY></HTML>", "window=[open_file]")
			return TRUE

		if("PRG_taghelp")
			var/datum/codex_entry/entry = SScodex.get_codex_entry("pen")
			if(entry)
				SScodex.present_codex_entry(usr, entry)
			return TRUE

		if("PRG_closebrowser")
			browsing = 0
			return TRUE

		if("PRG_backtomenu")
			error = null
			return TRUE

		if("PRG_loadmenu")
			browsing = 1
			return TRUE

		if("PRG_openfile")
			if(is_edited)
				if(tgui_alert(usr, "Would you like to save your changes first?","Save Changes",list("Yes","No")) == "Yes")
					save_file(open_file)
			browsing = 0
			if(!open_file(params["PRG_openfile"]))
				error = "I/O error: Unable to open file '[params["PRG_openfile"]]'."
			return TRUE

		if("PRG_newfile")
			if(is_edited)
				if(tgui_alert(usr, "Would you like to save your changes first?","Save Changes",list("Yes","No")) == "Yes")
					save_file(open_file)

			var/newname = sanitize(tgui_input_text(usr, "Enter file name:", "New File"))
			if(!newname)
				return TRUE
			var/datum/computer_file/data/F = create_data_file(newname)
			if(F)
				F.filetype = "TXT"
				open_file = F.filename
				loaded_data = ""
				return TRUE
			else
				error = "I/O error: Unable to create file '[params["PRG_saveasfile"]]'."
			return TRUE

		if("PRG_saveasfile")
			var/newname = sanitize(tgui_input_text(usr, "Enter file name:", "Save As"))
			if(!newname)
				return TRUE
			var/datum/computer_file/data/F = create_data_file(newname, loaded_data)
			if(F)
				F.filetype = "TXT"
				open_file = F.filename
			else
				error = "I/O error: Unable to create file '[params["PRG_saveasfile"]]'."
			return TRUE

		if("PRG_savefile")
			if(!open_file)
				open_file = sanitize(tgui_input_text(usr, "Enter file name:", "Save As"))
				if(!open_file)
					return 0
			if(!save_file(open_file))
				error = "I/O error: Unable to save file '[open_file]'."
			return TRUE

		if("PRG_editfile")
			var/oldtext = html_decode(loaded_data)
			oldtext = replacetext(oldtext, "\[br\]", "\n")

			var/newtext = tgui_input_text(usr, "Editing file '[open_file]'. You may use most tags used in paper formatting:", "Text Editor", oldtext, MAX_TEXTFILE_LENGTH, TRUE, trim = FALSE)
			if(!newtext)
				return
			loaded_data = newtext
			is_edited = 1
			return TRUE

		if("PRG_printfile")
			if(!computer.nano_printer)
				error = "Missing Hardware: Your computer does not have the required hardware to complete this operation."
				return TRUE
			if(!computer.nano_printer.print_text(pencode2html(sanitize(loaded_data, MAX_PAPER_MESSAGE_LEN, FALSE, FALSE, FALSE))))
				error = "Hardware error: Printer was unable to print the file. It may be out of paper."
				return TRUE
			return TRUE

		if("PRG_redact")
			if(!can_redact(usr))
				return TRUE
			var/index = text2num(params["index"])
			if(!index)
				return TRUE
			var/obj/item/redaction_marker/marker = get_redaction_marker(usr)
			if(!marker || marker.charges <= 0)
				return TRUE
			if(redact_word(index))
				marker.charges = max(0, marker.charges - 1)
				playsound(computer, 'sounds/effects/pen1.ogg', 25, 1)
				if(marker.charges <= 0)
					to_chat(usr, SPAN_WARNING("\The [marker] runs dry — no redaction charges left."))
				log_game("[key_name(usr)] redacted text in '[open_file]' on [computer]. ([marker.charges] charges left)")
			return TRUE

/datum/computer_file/program/wordprocessor/tgui_data(mob/user, datum/tgui/ui, datum/tgui_state/state)
	var/list/data = get_header_data()

	var/obj/item/stock_parts/computer/storage/hard_drive/HDD = computer.hard_drive
	var/obj/item/stock_parts/computer/storage/portable_drive/RHDD = computer.portable_drive
	data["error"] = null
	if(error)
		data["error"] = error

	data["browsing"] = null
	data["files"] = list()
	data["usbconnected"] = FALSE
	data["usbfiles"] = list()
	data["filedata"] = null
	data["filename"] = null

	data["redact_mode"] = FALSE
	data["redact_charges"] = 0
	var/redact_mode = FALSE
	var/obj/item/redaction_marker/_marker = get_redaction_marker(user)
	if(_marker && has_access(list(ACCESS_REDACTION), user.GetAccess()))
		redact_mode = TRUE
		data["redact_mode"] = TRUE
		data["redact_charges"] = _marker.charges

	if(browsing)
		data["browsing"] = browsing
		if(!computer || !HDD)
			data["error"] = "I/O ERROR: Unable to access hard drive."
		else
			var/list/files[0]
			for(var/datum/computer_file/F in HDD.stored_files)
				if(F.filetype == "TXT")
					files.Add(list(list(
						"name" = F.filename,
						"size" = F.size
					)))
			data["files"] = files

			if(RHDD)
				data["usbconnected"] = 1
				var/list/usbfiles[0]
				for(var/datum/computer_file/F in RHDD.stored_files)
					if(F.filetype == "TXT")
						usbfiles.Add(list(list(
							"name" = F.filename,
							"size" = F.size,
						)))
				data["usbfiles"] = usbfiles
	else if(open_file)
		data["filedata"] = redact_mode ? get_redaction_preview() : pencode2html(loaded_data)
		data["filename"] = is_edited ? "[open_file]*" : open_file
	else
		data["filedata"] = redact_mode ? get_redaction_preview() : pencode2html(loaded_data)
		data["filename"] = "UNNAMED"

	return data
