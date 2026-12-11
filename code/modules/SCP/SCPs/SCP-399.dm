/obj/item/clothing/ring/scp399
	name = "metallic ring"
	desc = "A ring consisting of two metallic bands with six purple glass segments set between them. It hums faintly when held."
	icon_state = "material"
	w_class = ITEM_SIZE_SMALL

	var/scp_active = FALSE
	var/manipulation_range = 5
	var/energy_drain_radius = 3
	var/cooldown_time = 30 SECONDS
	var/next_activation = 0
	var/drain_timer = 0

	var/manipulations_performed = 0

/obj/item/clothing/ring/scp399/Initialize()
	. = ..()
	SCP = new /datum/scp(src, "Atomic Manipulation Ring", SCP_EUCLID, "399")

/obj/item/clothing/ring/scp399/equipped(mob/living/carbon/human/user, slot)
	..()
	if(slot == slot_gloves)
		scp_active = TRUE
		to_chat(user, SPAN_WARNING("The ring tightens on your finger. You feel a faint drain on your vitality as objects around you seem... mutable."))
		hook_scp_interaction(user, "399", "observation")
		START_PROCESSING(SSprocessing, src)

/obj/item/clothing/ring/scp399/dropped(mob/user)
	. = ..()
	scp_active = FALSE
	drain_timer = 0
	STOP_PROCESSING(SSprocessing, src)

/obj/item/clothing/ring/scp399/Process()
	if(!scp_active)
		return
	var/mob/living/carbon/human/wearer = loc
	if(!istype(wearer) || wearer.gloves != src)
		scp_active = FALSE
		return
	drain_timer++
	if(drain_timer % 10 == 0)
		wearer.adjustHalLoss(2)
		for(var/mob/living/carbon/human/H in range(energy_drain_radius, wearer))
			if(H == wearer)
				continue
			H.adjustHalLoss(1)
		if(prob(10))
			var/list/drained_things = list()
			for(var/obj/machinery/M in range(energy_drain_radius, wearer))
				if(M.use_power)
					drained_things += M.name
			if(length(drained_things))
				to_chat(wearer, SPAN_NOTICE("You sense energy being drawn from [pick(drained_things)]."))

/obj/item/clothing/ring/scp399/attack_self(mob/living/carbon/human/user)
	if(!istype(user) || !scp_active)
		return
	if(world.time < next_activation)
		to_chat(user, SPAN_WARNING("The ring's segments are dark. It needs time to recharge."))
		return
	var/list/nearby_objects = list()
	for(var/obj/O in range(manipulation_range, user))
		if(O == src || O == user || istype(O, /obj/effect) || O.anchored)
			continue
		if(istype(O, /obj/item) || istype(O, /obj/structure))
			nearby_objects[O.name] = O
	if(!length(nearby_objects))
		to_chat(user, SPAN_NOTICE("There are no suitable objects nearby to manipulate."))
		return
	var/choice = input(user, "Select an object to reshape:", "SCP-399 Manipulation") as null|anything in nearby_objects
	if(!choice || !(choice in nearby_objects))
		return
	var/obj/target = nearby_objects[choice]
	if(!target || get_dist(user, target) > manipulation_range)
		return
	next_activation = world.time + cooldown_time
	manipulations_performed++
	hook_scp_interaction(user, "399", "research")
	user.visible_message(SPAN_DANGER("[user]'s ring flares with purple light as [target] begins to warp and reshape!"), SPAN_NOTICE("The ring's segments glow as you manipulate the atomic structure of [target]."))
	var/effect = rand(1, 5)
	switch(effect)
		if(1)
			var/old_color = target.color
			target.color = pick("#ff0000", "#00ff00", "#0000ff", "#ff00ff", "#ffff00")
			target.visible_message(SPAN_WARNING("[target] shifts in color!"))
			addtimer(CALLBACK(target, /atom/proc/scp399_set_color, old_color), 30 SECONDS)
		if(2)
			var/matrix/M = target.transform
			var/old_transform = matrix(target.transform)
			target.transform = M.Scale(rand(5, 15) / 10, rand(5, 15) / 10)
			target.visible_message(SPAN_WARNING("[target] stretches and warps!"))
			addtimer(CALLBACK(target, /atom/proc/scp399_set_transform, old_transform), 30 SECONDS)
		if(3)
			var/old_alpha = target.alpha
			target.alpha = rand(50, 200)
			target.visible_message(SPAN_WARNING("[target] becomes partially transparent!"))
			addtimer(CALLBACK(target, /atom/proc/scp399_set_alpha, old_alpha), 30 SECONDS)
		if(4)
			var/old_alpha = target.alpha
			target.alpha = rand(50, 200)
			target.visible_message(SPAN_WARNING("[target] becomes partially transparent!"))
			addtimer(CALLBACK(target, /atom/proc/scp399_set_alpha, old_alpha), 30 SECONDS)
		if(5)
			if(istype(target, /obj/item))
				var/obj/item/I = target
				var/old_force = I.force
				var/old_throwforce = I.throwforce
				I.force = rand(0, I.force + 10)
				I.throwforce = rand(0, I.throwforce + 5)
				target.visible_message(SPAN_WARNING("[target]'s material composition seems to shift!"))
				addtimer(CALLBACK(src, PROC_REF(restore_item_force), I, old_force, old_throwforce), 30 SECONDS)
			else
				target.visible_message(SPAN_WARNING("[target]'s material composition seems to shift!"))
	apply_energy_drain(user)

/obj/item/clothing/ring/scp399/proc/apply_energy_drain(mob/living/carbon/human/wearer)
	if(!wearer)
		return
	wearer.adjustHalLoss(15)
	for(var/mob/living/carbon/human/H in range(energy_drain_radius, wearer))
		if(H == wearer)
			continue
		H.adjustHalLoss(5)

/obj/item/clothing/ring/scp399/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("A ring with two metallic bands and six purple glass segments. When worn, it allows manipulation of nearby inanimate objects."))
	to_chat(user, SPAN_NOTICE("Manipulations performed: [manipulations_performed]"))
	if(scp_active)
		to_chat(user, SPAN_WARNING("The ring hums on your finger, drawing energy from the environment."))

/obj/item/clothing/ring/scp399/proc/restore_item_force(obj/item/I, old_force, old_throwforce)
	if(!I || QDELETED(I))
		return
	I.force = old_force
	I.throwforce = old_throwforce

/atom/proc/scp399_set_color(new_color)
	color = new_color

/obj/item/clothing/ring/scp399/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	QDEL_NULL(SCP)
	return ..()

/atom/proc/scp399_set_transform(new_transform)
	transform = new_transform

/atom/proc/scp399_set_alpha(new_alpha)
	alpha = new_alpha
