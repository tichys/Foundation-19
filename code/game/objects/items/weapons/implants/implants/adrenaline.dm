/obj/item/implant/adrenaline
	name = "adrenaline implant"
	desc = "Removes all stuns and knockdowns upon activation."
	origin_tech = list(TECH_MATERIAL = 1, TECH_BIO = 2, TECH_ESOTERIC = 2)
	hidden = TRUE
	var/uses = 3

/obj/item/implant/adrenaline/get_data()
	return {"
	<b>Implant Specifications:</b><BR>
	<b>Name:</b> Cybersun Industries Adrenaline Implant<BR>
	<b>Life:</b> Five days.<BR>
	<b>Important Notes:</b> <font color='red'>Illegal</font><BR>
	<HR>
	<b>Implant Details:</b> Subjects injected with implant can activate a massive injection of adrenaline.<BR>
	<b>Function:</b> Contains nanobots to stimulate body to mass-produce adrenaline.<BR>
	<b>Special Features:</b> Will prevent and cure most forms of brainwashing.<BR>
	<b>Integrity:</b> Implant can only be used three times before the nanobots are depleted."}

/obj/item/implant/adrenaline/trigger(emote, mob/source)
	if (emote == "pale")
		activate()

/obj/item/implant/adrenaline/activate()//this implant is unused but I'm changing it for the sake of consistency
	if (uses < 1 || malfunction || !imp_in)
		return FALSE
	uses--
	to_chat(imp_in, SPAN_NOTICE("You feel a sudden surge of energy!"))
	imp_in.SetStunned(0)
	imp_in.SetWeakened(0)
	imp_in.SetParalysis(0)

/obj/item/implant/adrenaline/implanted(mob/living/source)
	var/activation_string = "can be activated by using the pale emote, <B>say *pale</B> to attempt to activate."
	source.StoreMemory("\A [src] [activation_string]", /decl/memory_options/system)
	to_chat(source, "\The [src] [activation_string]")
	return TRUE

/obj/item/implanter/adrenaline
	name = "implanter-adrenaline"
	imp = /obj/item/implant/adrenaline

/obj/item/implantcase/adrenaline
	name = "glass case - 'adrenaline'"
	imp = /obj/item/implant/adrenaline
