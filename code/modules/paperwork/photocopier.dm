/obj/machinery/photocopier
	name = "photocopier"
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "photocopier"
	var/insert_anim = "photocopier_animation"
	anchored = TRUE
	density = TRUE
	idle_power_usage = 30
	active_power_usage = 200
	power_channel = EQUIP
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE | ATOM_FLAG_CLIMBABLE
	obj_flags = OBJ_FLAG_ANCHORABLE
	var/obj/item/copyitem = null	//what's in the copier!
	var/copies = 1	//how many copies to print!
	var/toner = 60 //how much toner is left! woooooo~ (doubled: form blanks made paperwork the primary copier use)
	var/max_toner = 60
	var/maxcopies = 10	//how many copies can be copied at once- idea shamelessly stolen from bs12's copier!

	// Form-blank system (ported from daedalusdock): forms live in
	// config/blanks.json, grouped by "category" and printed by "code".
	// The tgui dropdown filters by category (see Photocopier.js).
	var/form_category

	// Foundation typed forms: pre-styled paper objects with initialized
	// content (headers, fields, footers) from foundation_paperwork.dm.
	// Coexists with the blanks system -- blanks are freeform printable
	// templates, typed forms are structured documents that other systems
	// (test authorization autofill, research summaries) can reference.
	var/static/list/form_templates = list(
		"Blank Paper"						= /obj/item/paper,
		"Incident Report"					= /obj/item/paper/foundation/incident_report,
		"SCP Testing Request"				= /obj/item/paper/foundation/testing_request,
		"Test Authorization"				= /obj/item/paper/foundation/test_authorization,
		"Test Result Report"				= /obj/item/paper/foundation/test_result,
		"Cross-SCP Interaction Report"		= /obj/item/paper/foundation/cross_scp_interaction_report,
		"Amnesticization Record"			= /obj/item/paper/foundation/amnestic_record,
		"Containment Breach Report"			= /obj/item/paper/foundation/breach_report,
		"D-Class Transfer Order"			= /obj/item/paper/foundation/dclass_transfer,
		"SCP Document Template"				= /obj/item/paper/foundation/scp_document,
		"Budget Request"					= /obj/item/paper/foundation/budget_request,
		"Ethics Violation Report"			= /obj/item/paper/foundation/ethics_violation,
		"Ethics Test Oversight"				= /obj/item/paper/foundation/ethics_test_oversight,
		"Psychological Evaluation"			= /obj/item/paper/foundation/psych_evaluation,
		"Anomalous Investigation Report"	= /obj/item/paper/foundation/investigation_report,
		"Intelligence Report"				= /obj/item/paper/foundation/intel_report,
		"GOI Communique"					= /obj/item/paper/foundation/goi_communique,
		"Research Summary"					= /obj/item/paper/foundation/research_summary,
		"Zone Visitation Request"			= /obj/item/paper/foundation/visitation_request,
		"Area Entry Permit"					= /obj/item/paper/foundation/entry_permit,
		"Arrest and Detainment Report"		= /obj/item/paper/foundation/arrest_report,
	)

	// Loads config/blanks.json. Returns the decoded list, or null.
	// Cached after first read -- the file doesn't change during a round.
	var/static/list/blank_forms_cache

/obj/machinery/photocopier/proc/get_blank_forms()
	if(islist(blank_forms_cache))
		return blank_forms_cache
	try
		var/raw = file2text("config/blanks.json")
		if(copytext(raw, 1, 2) == "\[BEF\]")
			raw = copytext(raw, 2) // strip UTF-8 BOM if present
		var/list/blanks = json_decode(raw)
		if(islist(blanks))
			blank_forms_cache = blanks
			return blanks
	catch
	return null

/obj/machinery/photocopier/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/photocopier/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Photocopier", "Photocopier", 380, 320)
		ui.open()

/obj/machinery/photocopier/tgui_data(mob/user)
	var/list/data = list()
	data["has_item"] = copyitem ? TRUE : FALSE
	if(copyitem)
		data["item_name"] = copyitem.name
	data["copies"] = copies
	data["max_copies"] = maxcopies
	data["toner"] = toner
	data["max_toner"] = max_toner
	data["can_copy"] = copyitem && toner > 0
	data["is_silicon"] = istype(user, /mob/living/silicon)

	// Blank forms from config/blanks.json (daedalusdock system)
	var/list/blanks = get_blank_forms()
	if(islist(blanks))
		var/list/blank_entries = list()
		var/list/categories = list()
		for(var/list/blank in blanks)
			blank_entries += list(list(
				"code" = blank["code"],
				"name" = blank["name"],
				"category" = blank["category"],
			))
			if(!(blank["category"] in categories))
				categories += blank["category"]
		data["blanks"] = blank_entries
		data["blank_categories"] = categories
		data["blank_category"] = (form_category && (form_category in categories)) ? form_category : (length(categories) ? categories[1] : null)
		data["forms_exist"] = TRUE
	else
		data["forms_exist"] = FALSE

	// Typed Foundation forms (structured documents with initialized content)
	var/list/typed_forms = list()
	for(var/form_name in form_templates)
		typed_forms += list(list("name" = form_name))
	data["typed_forms"] = typed_forms
	return data

/obj/machinery/photocopier/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(stat & (BROKEN|NOPOWER))
		return
	. = TRUE
	switch(action)
		if("copy")
			if(!copyitem || toner <= 0)
				return
			for(var/i = 0, i < copies, i++)
				if(toner <= 0)
					break
				if (istype(copyitem, /obj/item/paper))
					copy(copyitem, 1)
					sleep(15)
				else if (istype(copyitem, /obj/item/photo))
					photocopy(copyitem)
					sleep(15)
				else if (istype(copyitem, /obj/item/paper_bundle))
					var/obj/item/paper_bundle/B = bundlecopy(copyitem)
					sleep(15*B.pages.len)
				else
					to_chat(usr, SPAN_WARNING("\The [copyitem] can't be copied by \the [src]."))
					break
				use_power_oneoff(active_power_usage)
		if("remove")
			OnRemove(usr)
		if("min")
			if(copies > 1)
				copies--
		if("add")
			if(copies < maxcopies)
				copies++
		if("choose_blank_category")
			form_category = params["category"]
			return TRUE
		if("print_blank")
			// daedalusdock-style blank forms from config/blanks.json
			if(toner <= 0)
				return
			var/print_code = params["code"]
			if(!print_code)
				return
			var/list/blanks = get_blank_forms()
			if(!islist(blanks))
				return
			var/list/found_blank
			for(var/list/blank in blanks)
				if(blank["code"] == print_code)
					found_blank = blank
					break
			if(!found_blank)
				return
			var/obj/item/paper/printblank = new(loc)
			printblank.SetName(found_blank["name"])
			var/list/rawinfo = found_blank["info"]
			if(!islist(rawinfo))
				rawinfo = list(rawinfo)
			// daedalus forms carry <input type=text> markers; F19's paper
			// engine uses [field] pencode spans instead -- convert inline
			// (attributes like maxlength/size are irrelevant here since
			// field writes are prompted separately and clamped by free_space).
			// [circle] markers (fixed-choice rows in blanks.json) pass
			// through untouched; set_content_direct converts them to the
			// interactive paper_circle spans.
			var/flat = jointext(rawinfo, "")
			// generic conversion: any <input ...> becomes [field]
			var/p = 1
			var/result = ""
			while(TRUE)
				var/i = findtext(flat, "<input", p)
				if(!i)
					result += copytext(flat, p)
					break
				var/gt = findtext(flat, ">", i)
				if(!gt)
					result += copytext(flat, p)
					break
				result += copytext(flat, p, i) + "\[field\]"
				p = gt + 1
			flat = result
			// keep the ASCII underline separators daedalus prints via CSS
			// (F19's paper renderer styles .paper_field itself)
			printblank.set_content_direct(flat)
			toner--
			if(toner == 0)
				visible_message(SPAN_NOTICE("A red light on \the [src] flashes, indicating that it is out of toner."))
			use_power_oneoff(active_power_usage)
			sleep(15)
		if("print_typed_form")
			// Structured Foundation forms: spawn the typed paper object.
			var/form_name = params["name"]
			var/form_type = form_templates[form_name]
			if(!form_type || toner <= 0)
				return
			var/obj/item/paper/P = new form_type(loc)
			if(istype(P) && !istype(P, /obj/item/paper/foundation))
				P.SetName("paper") // blank stock shouldn't be called "photocopier paper"
			toner--
			if(toner == 0)
				visible_message(SPAN_NOTICE("A red light on \the [src] flashes, indicating that it is out of toner."))
			use_power_oneoff(active_power_usage)
			sleep(15)
		if("aipic")
			if(!istype(usr, /mob/living/silicon))
				return FALSE
			if(toner >= 5)
				var/mob/living/silicon/tempAI = usr
				var/obj/item/device/camera/siliconcam/camera = tempAI.silicon_camera
				if(!camera)
					return
				var/obj/item/photo/selection = camera.selectpicture()
				if (!selection)
					return
				var/obj/item/photo/p = photocopy(selection)
				if (p.desc == "")
					p.desc += "Copied by [tempAI.name]"
				else
					p.desc += " - Copied by [tempAI.name]"
				toner -= 5
				sleep(15)
		else
			return FALSE

/obj/machinery/photocopier/proc/OnRemove(mob/user)
	if(copyitem)
		user.put_in_hands(copyitem)
		to_chat(user, SPAN_NOTICE("You take \the [copyitem] out of \the [src]."))
		copyitem = null

// Sets the paper's content and performs the initialization steps the
// Foundation templates do in their Initialize: convert interactive markers,
// count fields, rebuild links, count space.
// `text` may be either raw pencode (photocopier copies) or already-rendered
// HTML (filing-archive restore): interactive conversion is idempotent and
// pencode markers simply don't occur in rendered HTML, so both paths work.
/obj/item/paper/proc/set_content_direct(text)
	info = text
	if(findtext(info, "\[field\]") || findtext(info, "\[check\]") || findtext(info, "\[circle\]"))
		info = convert_interactive_pencode(info)
	fields = count_fields_from_html(info)
	update_space(info)
	updateinfolinks()
	update_icon()

/obj/machinery/photocopier/attackby(obj/item/O as obj, mob/user as mob)
	if(istype(O, /obj/item/paper) || istype(O, /obj/item/photo) || istype(O, /obj/item/paper_bundle))
		if(!copyitem)
			if(!user.unEquip(O, src))
				return
			copyitem = O
			to_chat(user, SPAN_NOTICE("You insert \the [O] into \the [src]."))
			flick(insert_anim, src)
			SStgui.update_uis(src)
		else
			to_chat(user, SPAN_NOTICE("There is already something in \the [src]."))
	else if(istype(O, /obj/item/device/toner))
		if(toner <= max_toner / 2) //allow replacing when half empty
			if(!user.unEquip(O, src))
				return
			to_chat(user, SPAN_NOTICE("You insert the toner cartridge into \the [src]."))
			var/obj/item/device/toner/T = O
			toner = min(toner + T.toner_amount, max_toner)
			qdel(O)
			SStgui.update_uis(src)
		else
			to_chat(user, SPAN_NOTICE("This cartridge is not yet ready for replacement! Use up the rest of the toner."))
	else ..()

/obj/machinery/photocopier/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
		if(2.0)
			if(prob(50))
				qdel(src)
			else
				if(toner > 0)
					new /obj/effect/decal/cleanable/blood/oil(get_turf(src))
					toner = 0
		else
			if(prob(50))
				if(toner > 0)
					new /obj/effect/decal/cleanable/blood/oil(get_turf(src))
					toner = 0
	return

/obj/machinery/photocopier/proc/copy(obj/item/paper/copy, need_toner = TRUE, copy_admin = FALSE)
	var/copy_type = copy.type
	if (istype(copy, /obj/item/paper/admin) && !copy_admin) // Edge case for admin faxes so that they don't show the editing form
		copy_type = /obj/item/paper

	var/obj/item/paper/c = new copy_type(loc, copy.text, copy.name, copy.metadata )

	c.color = COLOR_WHITE

	if(toner > 10)	//lots of toner, make it dark
		c.info = "<font color = #101010>"
	else			//no toner? shitty copies for you!
		c.info = "<font color = #808080>"
	var/copied = copy.info
	copied = replacetext(copied, "<font face=\"[c.deffont]\" color=", "<font face=\"[c.deffont]\" nocolor=")	//state of the art techniques in action
	copied = replacetext(copied, "<font face=\"[c.crayonfont]\" color=", "<font face=\"[c.crayonfont]\" nocolor=")	//This basically just breaks the existing color tag, which we need to do because the innermost tag takes priority.
	c.info += copied
	c.info += "</font>"//</font>
	c.SetName(copy.name) // -- Doohl
	c.fields = copy.fields
	c.stamps = copy.stamps
	c.stamped = copy.stamped
	c.ico = copy.ico
	c.offset_x = copy.offset_x
	c.offset_y = copy.offset_y
	var/list/temp_overlays = copy.overlays       //Iterates through stamps
	var/image/img                                //and puts a matching
	for (var/j = 1, j <= min(temp_overlays.len, copy.ico.len), j++) //gray overlay onto the copy
		if (findtext(copy.ico[j], "cap") || findtext(copy.ico[j], "cent"))
			img = image('icons/obj/bureaucracy.dmi', "paper_stamp-circle")
		else if (findtext(copy.ico[j], "deny"))
			img = image('icons/obj/bureaucracy.dmi', "paper_stamp-x")
		else
			img = image('icons/obj/bureaucracy.dmi', "paper_stamp-dots")
		img.pixel_x = copy.offset_x[j]
		img.pixel_y = copy.offset_y[j]
		c.add_overlay(img)
	c.updateinfolinks()
	c.update_space(c.info)
	if(need_toner)
		toner--
	if(toner == 0)
		visible_message(SPAN_NOTICE("A red light on \the [src] flashes, indicating that it is out of toner."))
	c.update_icon()
	return c

/obj/machinery/photocopier/proc/photocopy(obj/item/photo/photocopy, need_toner=1)
	var/obj/item/photo/p = photocopy.copy()
	p.dropInto(loc)

	if(toner > 10)	//plenty of toner, go straight greyscale
		p.img.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(0,0,0))//I'm not sure how expensive this is, but given the many limitations of photocopying, it shouldn't be an issue.
		p.update_icon()
	else			//not much toner left, lighten the photo
		p.img.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(100,100,100))
		p.update_icon()
	if(need_toner)
		toner -= 5	//photos use a lot of ink!
	if(toner < 0)
		toner = 0
		visible_message(SPAN_NOTICE("A red light on \the [src] flashes, indicating that it is out of toner."))

	return p

//If need_toner is 0, the copies will still be lightened when low on toner, however it will not be prevented from printing. TODO: Implement print queues for fax machines and get rid of need_toner
/obj/machinery/photocopier/proc/bundlecopy(obj/item/paper_bundle/bundle, need_toner=1)
	var/obj/item/paper_bundle/p = new /obj/item/paper_bundle (src)
	for(var/obj/item/W in bundle.pages)
		if(toner <= 0 && need_toner)
			toner = 0
			visible_message(SPAN_NOTICE("A red light on \the [src] flashes, indicating that it is out of toner."))
			break

		if(istype(W, /obj/item/paper))
			W = copy(W)
		else if(istype(W, /obj/item/photo))
			W = photocopy(W)
		W.forceMove(p)
		p.pages += W

	p.dropInto(loc)
	p.update_icon()
	p.icon_state = "paper_words"
	p.SetName(bundle.name)
	return p

/obj/item/device/toner
	name = "toner cartridge"
	icon_state = "tonercartridge"
	var/toner_amount = 60
