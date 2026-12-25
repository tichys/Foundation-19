/obj/item/paper/press_newspaper
	name = "newspaper"
	desc = "A freshly printed newspaper."
	icon_state = "newspaper"

/obj/item/paper/press_newspaper/on_update_icon()
	return

/obj/machinery/printing_press
	name = "printing press"
	desc = "An automated printing press used to reproduce books and newspapers."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "photocopier"
	anchored = TRUE
	density = TRUE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	interact_offline = TRUE
	var/paper_amount = 0
	var/paper_max = 70
	var/ink_level = 100
	var/ink_max = 500
	var/book_title = ""
	var/book_author = ""
	var/book_text = ""
	var/newspaper_headline = ""
	var/newspaper_publisher = ""
	var/newspaper_text = ""
	var/amount_to_print = 1
	var/is_printing = FALSE

/obj/machinery/printing_press/interface_interact(mob/user)
	open_menu(user)
	return TRUE

/obj/machinery/printing_press/proc/open_menu(mob/user)
	if(is_printing)
		to_chat(user, SPAN_WARNING("\The [src] is busy printing."))
		return
	var/list/options = list(
		"Set Book Info",
		"Set Book Contents",
		"Set Newspaper Info",
		"Set Newspaper Contents",
		"Set Print Amount",
		"Print Books",
		"Print Newspapers",
		"View Information",
		"Cancel"
	)
	var/choice = tgui_input_list(user, "What would you like to do?", "Printing Press", options)
	if(!choice || choice == "Cancel")
		return
	switch(choice)
		if("Set Book Info")
			set_book_info(user)
		if("Set Book Contents")
			set_book_contents(user)
		if("Set Newspaper Info")
			set_newspaper_info(user)
		if("Set Newspaper Contents")
			set_newspaper_contents(user)
		if("Set Print Amount")
			set_print_amount(user)
		if("Print Books")
			print_books(user)
		if("Print Newspapers")
			print_newspapers(user)
		if("View Information")
			view_information(user)

/obj/machinery/printing_press/proc/set_book_info(mob/user)
	var/new_title = tgui_input_text(user, "What should the book's title be?", "Printing Press", book_title, 64)
	if(isnull(new_title))
		return
	book_title = sanitizeSafe(new_title, 64)
	var/new_author = tgui_input_text(user, "Who is the book's author?", "Printing Press", book_author, 64)
	if(isnull(new_author))
		return
	book_author = sanitizeSafe(new_author, 64)
	to_chat(user, SPAN_NOTICE("Book information set."))

/obj/machinery/printing_press/proc/set_book_contents(mob/user)
	var/new_text = tgui_input_text(user, "Enter the book's contents:", "Printing Press", book_text, 4096, TRUE, encode = FALSE, trim = FALSE)
	if(isnull(new_text))
		return
	book_text = sanitize(new_text, 4096, FALSE, FALSE, FALSE)
	to_chat(user, SPAN_NOTICE("Book contents set."))

/obj/machinery/printing_press/proc/set_newspaper_info(mob/user)
	var/new_headline = tgui_input_text(user, "What should the headline be?", "Printing Press", newspaper_headline, 128)
	if(isnull(new_headline))
		return
	newspaper_headline = sanitize(new_headline, 128, FALSE, TRUE, FALSE)
	var/new_publisher = tgui_input_text(user, "What is the newspaper's name or publisher?", "Printing Press", newspaper_publisher, 64)
	if(isnull(new_publisher))
		return
	newspaper_publisher = sanitizeSafe(new_publisher, 64)
	to_chat(user, SPAN_NOTICE("Newspaper information set."))

/obj/machinery/printing_press/proc/set_newspaper_contents(mob/user)
	var/new_text = tgui_input_text(user, "Enter the newspaper's article:", "Printing Press", newspaper_text, 4096, TRUE, encode = FALSE, trim = FALSE)
	if(isnull(new_text))
		return
	newspaper_text = sanitize(new_text, 4096, FALSE, FALSE, FALSE)
	to_chat(user, SPAN_NOTICE("Newspaper contents set."))

/obj/machinery/printing_press/proc/set_print_amount(mob/user)
	var/max_copies = floor(paper_amount / 2)
	if(max_copies < 1)
		to_chat(user, SPAN_WARNING("\The [src] does not have enough paper to print anything."))
		return
	var/chosen = tgui_input_number(user, "How many copies would you like to print? (up to [max_copies])", "Printing Press", amount_to_print, max_copies, 1)
	if(isnull(chosen))
		return
	amount_to_print = clamp(round(chosen), 1, max_copies)
	to_chat(user, SPAN_NOTICE("Print amount set to [amount_to_print]."))

/obj/machinery/printing_press/proc/view_information(mob/user)
	to_chat(user, SPAN_NOTICE("Paper: [paper_amount]/[paper_max] sheets. Ink: [ink_level]/[ink_max] units."))
	if(book_title)
		to_chat(user, SPAN_NOTICE("Book title: [book_title]"))
	else
		to_chat(user, SPAN_NOTICE("There is no book title set."))
	if(book_author)
		to_chat(user, SPAN_NOTICE("Book author: [book_author]"))
	else
		to_chat(user, SPAN_NOTICE("There is no book author set."))
	if(newspaper_headline)
		to_chat(user, SPAN_NOTICE("Newspaper headline: [newspaper_headline]"))
	else
		to_chat(user, SPAN_NOTICE("There is no newspaper headline set."))
	if(newspaper_publisher)
		to_chat(user, SPAN_NOTICE("Newspaper publisher: [newspaper_publisher]"))
	else
		to_chat(user, SPAN_NOTICE("There is no newspaper publisher set."))

/obj/machinery/printing_press/proc/get_drop_turf()
	var/turf/T = get_step(src, dir)
	if(T && !T.density)
		return T
	for(var/d in GLOB.cardinal)
		T = get_step(src, d)
		if(T && !T.density)
			return T
	return get_turf(src)

/obj/machinery/printing_press/proc/format_body(raw)
	var/safe = sanitize(raw, 4096, FALSE, FALSE, FALSE)
	if(!safe)
		return ""
	safe = html_encode(safe)
	return replacetext(safe, "\n", "<BR>")

/obj/machinery/printing_press/proc/print_books(mob/user)
	if(is_printing)
		return
	if(paper_amount < 2 || ink_level < 2)
		to_chat(user, SPAN_WARNING("\The [src] is out of paper or ink."))
		return
	is_printing = TRUE
	var/copies = clamp(amount_to_print, 1, max(1, floor(paper_amount / 2)))
	var/printed = 0
	var/author_text = book_author ? book_author : "anonymous"
	for(var/i in 1 to copies)
		if(paper_amount < 2 || ink_level < 2)
			break
		paper_amount -= 2
		ink_level -= 2
		var/turf/drop = get_drop_turf()
		var/obj/item/book/B = new(drop)
		var/title_text = book_title ? book_title : "untitled book"
		B.SetName(title_text)
		B.title = title_text
		B.author = author_text
		B.desc = "A book printed by an automatic press. It was written by [author_text]."
		B.dat = "<i>Written by [author_text]</i><br><br>[format_body(book_text)]"
		printed++
	playsound(src, 'sounds/machines/ding.ogg', 50, 1)
	is_printing = FALSE
	if(printed)
		visible_message(SPAN_NOTICE("\The [src] finishes printing [printed] book\s."))
	else
		to_chat(user, SPAN_WARNING("\The [src] runs out of paper or ink."))

/obj/machinery/printing_press/proc/print_newspapers(mob/user)
	if(is_printing)
		return
	if(paper_amount < 2 || ink_level < 1)
		to_chat(user, SPAN_WARNING("\The [src] is out of paper or ink."))
		return
	is_printing = TRUE
	var/copies = clamp(amount_to_print, 1, max(1, floor(paper_amount / 2)))
	var/printed = 0
	var/headline_text = newspaper_headline ? newspaper_headline : "Untitled Article"
	var/publisher_text = newspaper_publisher ? newspaper_publisher : "Unassociated Press"
	var/headline_html = html_encode(headline_text)
	var/body_html = format_body(newspaper_text)
	for(var/i in 1 to copies)
		if(paper_amount < 2 || ink_level < 1)
			break
		paper_amount -= 2
		ink_level -= 1
		var/turf/drop = get_drop_turf()
		var/obj/item/paper/press_newspaper/NP = new(drop)
		NP.SetName(publisher_text)
		NP.desc = "A freshly printed newspaper from [publisher_text]."
		NP.info = "<b>[headline_html]</b><br><br>[body_html]"
		NP.update_space(NP.info)
		NP.updateinfolinks()
		NP.update_icon()
		printed++
	playsound(src, 'sounds/machines/ding.ogg', 50, 1)
	is_printing = FALSE
	if(printed)
		visible_message(SPAN_NOTICE("\The [src] finishes printing [printed] newspaper\s."))
	else
		to_chat(user, SPAN_WARNING("\The [src] runs out of paper or ink."))

/obj/machinery/printing_press/attackby(obj/item/W, mob/user)
	if(istype(W, /obj/item/paper_bin))
		var/obj/item/paper_bin/bin = W
		if(bin.amount <= 0)
			to_chat(user, SPAN_WARNING("\The [bin] is empty."))
			return TRUE
		if(paper_amount >= paper_max)
			to_chat(user, SPAN_WARNING("\The [src] is already fully loaded with paper."))
			return TRUE
		var/space = paper_max - paper_amount
		var/taken = min(space, bin.amount)
		bin.amount -= taken
		paper_amount += taken
		for(var/i in 1 to taken)
			if(length(bin.papers))
				var/obj/item/paper/P = bin.papers[bin.papers.len]
				bin.papers.Remove(P)
				qdel(P)
		bin.update_icon()
		to_chat(user, SPAN_NOTICE("You load [taken] sheet\s from \the [bin] into \the [src]."))
		return TRUE
	if(istype(W, /obj/item/paper))
		var/obj/item/paper/sheet = W
		if(length(sheet.info))
			to_chat(user, SPAN_WARNING("\The [src] only accepts blank paper."))
			return TRUE
		if(paper_amount >= paper_max)
			to_chat(user, SPAN_WARNING("\The [src] is too full for that."))
			return TRUE
		if(!user.unEquip(W))
			return TRUE
		paper_amount++
		qdel(W)
		to_chat(user, SPAN_NOTICE("You load a sheet of paper into \the [src]."))
		return TRUE
	if(istype(W, /obj/item/device/toner))
		var/obj/item/device/toner/T = W
		if(ink_level >= ink_max)
			to_chat(user, SPAN_NOTICE("\The [src] does not need an ink refill yet."))
			return TRUE
		if(!user.unEquip(W))
			return TRUE
		var/added = min(ink_max - ink_level, T.toner_amount)
		ink_level += added
		to_chat(user, SPAN_NOTICE("You refill \the [src] with [added] units of ink."))
		qdel(T)
		return TRUE
	return ..()
