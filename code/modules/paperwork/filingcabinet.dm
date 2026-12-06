/* Filing cabinets!
 * Contains:
 *		Filing Cabinets
 *		Security Record Cabinets
 *		Medical Record Cabinets
 */

/*
 * Filing Cabinets
 */
/obj/structure/filingcabinet
	name = "filing cabinet"
	desc = "A large cabinet with drawers."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "filingcabinet"
	density = TRUE
	anchored = TRUE
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE | ATOM_FLAG_CLIMBABLE
	obj_flags = OBJ_FLAG_ANCHORABLE
	var/list/can_hold = list(
		/obj/item/paper,
		/obj/item/folder,
		/obj/item/photo,
		/obj/item/paper_bundle,
		/obj/item/sample)

/obj/structure/filingcabinet/chestdrawer
	name = "chest drawer"
	icon_state = "chestdrawer"

/obj/structure/filingcabinet/golden
	name = "executive filing cabinet"
	desc = "A large cabinet with drawers, this time with golden design."
	icon_state = "employmentcabinet"

/obj/structure/filingcabinet/wallcabinet
	name = "wall-mounted filing cabinet"
	desc = "A filing cabinet installed into a cavity in the wall to save space. Wow!"
	icon_state = "wallcabinet"
	density = FALSE
	obj_flags = 0


/obj/structure/filingcabinet/filingcabinet	//not changing the path to avoid unecessary map issues, but please don't name stuff like this in the future -Pete
	icon_state = "tallcabinet"


/obj/structure/filingcabinet/Initialize()
	for(var/obj/item/I in loc)
		if(is_type_in_list(I, can_hold))
			// Whatever was sitting on our tile at boot is map content: it
			// respawns from the map every round. Archiving it would restore
			// one more copy per round, growing the archive forever.
			I.archive_persist = FALSE
			I.forceMove(src)
	. = ..()
	// Cross-round archive: pick up our persisted paperwork.
	GLOB.filing_cabinets |= src
	archive_tag() // derive stable tag once
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(archive_restore_later), src), 1)

/obj/structure/filingcabinet/Destroy()
	GLOB.filing_cabinets -= src
	return ..()

/obj/structure/filingcabinet/attackby(obj/item/P as obj, mob/user as mob)
	if(is_type_in_list(P, can_hold))
		if(!user.unEquip(P, src))
			return
		add_fingerprint(user)
		to_chat(user, SPAN_NOTICE("You put [P] in [src]."))
		flick("[initial(icon_state)]-open",src)
		updateUsrDialog()
		// A stamped paper just joined the archive — persist immediately so
		// a crash/reboot mid-round can't lose the round's paperwork.
		var/obj/item/paper/filed_paper = P
		if(istype(filed_paper) && length(filed_paper.stamped))
			SSfiling_archive.save_archive()
		else if(!istype(filed_paper) && locate(/obj/item/paper) in contents)
			SSfiling_archive.save_archive()
	else
		..()

/obj/structure/filingcabinet/attack_hand(mob/user as mob)
	if(contents.len <= 0)
		to_chat(user, SPAN_NOTICE("\The [src] is empty."))
		return

	user.set_machine(src)
	var/dat = list("<center><table>")
	for(var/obj/item/P in src)
		dat += "<tr><td><a href='byond://?src=\ref[src];retrieve=\ref[P]'>[P.name]</a></td></tr>"
	dat += "</table></center>"
	show_browser(user, "<html><head><title>[name]</title></head><body>[jointext(dat,null)]</body></html>", "window=filingcabinet;size=350x300")

/obj/structure/filingcabinet/Topic(href, href_list)
	if(href_list["retrieve"])
		show_browser(usr, "", "window=filingcabinet") // Close the menu

		//var/retrieveindex = text2num(href_list["retrieve"])
		var/obj/item/P = locate(href_list["retrieve"])//contents[retrieveindex]
		if(istype(P) && (P.loc == src) && src.Adjacent(usr))
			usr.put_in_hands(P)
			updateUsrDialog()
			flick("[initial(icon_state)]-open",src)
			// Persist the removal immediately. Filing saves but retrieval
			// didn't, so the save file trailed reality: a reboot after
			// taking a paper out resurrected it (filed "forever").
			SSfiling_archive.save_archive()
