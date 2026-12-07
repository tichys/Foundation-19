// MTF recontainment gear: anomaly-bane baton and a tether anchor for
// escorting and dragging SCPs. The baton's bane lists hit the organic
// flesh anomalies; the anchor leashes a target to its wielder.

/obj/item/melee/scp_containment_baton
	name = "containment baton"
	desc = "A dense alloy baton carrying a fragmentary containment field. Hits sting the entities it is attuned to."
	icon = 'icons/obj/weapons/melee_physical.dmi'
	icon_state = "baton"
	item_state = "classic_baton"
	force = 15
	w_class = ITEM_SIZE_NORMAL
	origin_tech = "combat=4"

/obj/item/melee/scp_containment_baton/Initialize()
	. = ..()
	AddElement(/datum/element/bane, /mob/living/simple_animal/hostile/scp457, 1.5, 5)
	AddElement(/datum/element/bane, /mob/living/carbon/human/scp082, 1.5, 5)
	AddElement(/datum/element/bane, /mob/living/carbon/human/scp049, 1.5, 5)
	AddElement(/datum/element/knockback, 2)

/obj/item/scp_tether_anchor
	name = "tether anchor"
	desc = "A wrist-mounted anchor line used to keep escorted entities within a few steps of their escort. Do not attach to yourself."
	icon = 'icons/obj/weapons/melee_physical.dmi'
	icon_state = "wristwatch"
	item_state = "wristwatch"
	force = 0
	w_class = ITEM_SIZE_SMALL

/obj/item/scp_tether_anchor/attack(mob/living/target, mob/living/user)
	if(!isliving(target))
		return ..()
	if(target == user)
		to_chat(user, SPAN_WARNING("The anchor refuses to latch onto you."))
		return
	if(target.GetComponent(/datum/component/tether))
		to_chat(user, SPAN_WARNING("[target] is already tethered."))
		return
	target.AddComponent(/datum/component/tether, user, 4, "containment tether")
	visible_message(SPAN_NOTICE("[user] latches the tether anchor onto [target], anchoring them to [user]."))
	qdel(src)

// Deployable barricade kit: unfolds into a steel barricade in front of the
// user, giving MTF a portable containment line.
/obj/item/deployable_kit/barricade_kit
	name = "barricade kit"
	desc = "A folded steel barricade frame. Deploy it to raise a solid containment barrier."
	icon = 'icons/obj/items.dmi'
	icon_state = "e-welder"
	w_class = ITEM_SIZE_NORMAL

/obj/item/deployable_kit/barricade_kit/Initialize()
	. = ..()
	AddComponent(/datum/component/deployable, 4 SECONDS, /obj/structure/barricade)
