// Redaction marker: a limited-use tool that lets Command / RAISA personnel black
// out words on a document. Holds limited charges; the actual redaction handling
// lives on /obj/item/paper (tgui_act -> "redact").
//
// Deliberately NOT a /obj/item/pen subtype: a spent marker must never function
// as an ordinary writing pen.
/obj/item/redaction_marker
	name = "redaction marker"
	desc = "A thick black marker for permanently blacking out classified text. Requires redaction authorization. Limited charges."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "pen"
	item_state = "pen"
	slot_flags = SLOT_BELT | SLOT_EARS
	throwforce = 0
	w_class = ITEM_SIZE_TINY
	throw_speed = 7
	throw_range = 15
	matter = list(MATERIAL_PLASTIC = 10)
	var/charges = 10
	var/max_charges = 10

/obj/item/redaction_marker/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("It has [charges] of [max_charges] redaction charges left."))

/obj/item/redaction_marker/attack_self(mob/user)
	to_chat(user, SPAN_NOTICE("\The [src] has [charges] of [max_charges] redaction charges left."))
