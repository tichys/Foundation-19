GLOBAL_LIST_INIT(triage_tag_levels, list(
	list("Minor", "#5cb85c"),
	list("Delayed", "#f0ad4e"),
	list("Immediate", "#d9534f"),
	list("Deceased", "#333333"),
	list("Unrecoverable", "#8b0000"),
	list("Cloned", "#5bc0de")
))

/mob/living/carbon/human
	var/tmp/image/triage_tag_image

/obj/item/triage_tag
	name = "triage tag"
	desc = "A color-coded tag used to mark patient priority during mass casualty events."
	icon = 'icons/obj/stickynotes.dmi'
	icon_state = "paper"
	color = "#5cb85c"
	w_class = ITEM_SIZE_TINY
	var/triage_level = 1

/obj/item/triage_tag/New()
	..()
	update_tag()

/obj/item/triage_tag/proc/get_level_name()
	return GLOB.triage_tag_levels[triage_level][1]

/obj/item/triage_tag/proc/update_tag()
	color = GLOB.triage_tag_levels[triage_level][2]

/obj/item/triage_tag/attack_self(mob/user)
	triage_level = (triage_level % length(GLOB.triage_tag_levels)) + 1
	update_tag()
	to_chat(user, SPAN_NOTICE("You set \the [src] to [get_level_name()]."))

/obj/item/triage_tag/examine(mob/user)
	. = ..()
	. += SPAN_NOTICE("It is marked [get_level_name()].")

/obj/item/triage_tag/attack(mob/living/M, mob/living/user)
	if(!istype(M, /mob/living/carbon/human) || !istype(user))
		return ..()
	if(user.a_intent != I_HELP)
		return ..()
	if(!user.Adjacent(M))
		return ..()
	var/mob/living/carbon/human/H = M
	if(H.triage_tag_image)
		H.cut_overlay(H.triage_tag_image)
		H.triage_tag_image = null
	var/level_name = get_level_name()
	var/image/tag = image(icon = icon, icon_state = icon_state)
	tag.layer = ABOVE_HUMAN_LAYER
	tag.color = color
	tag.pixel_x = rand(-6, 6)
	tag.pixel_y = rand(-6, 6)
	H.triage_tag_image = tag
	H.add_overlay(tag)
	user.visible_message(SPAN_NOTICE("\The [user] attaches a [level_name] triage tag to \the [M]."), SPAN_NOTICE("You attach a [level_name] triage tag to \the [M]."))
