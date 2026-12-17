/obj/item/implant/uplink
	name = "uplink implant"
	desc = "Summon things."
	origin_tech = list(TECH_MATERIAL = 1, TECH_BIO = 2, TECH_ESOTERIC = 3)
	hidden = TRUE
	var/activation_emote

/obj/item/implant/uplink/New(loc, amount)
	amount = amount || IMPLANT_TELECRYSTAL_AMOUNT(DEFAULT_TELECRYSTAL_AMOUNT)
	hidden_uplink = new(src, telecrystals = amount)
	..()

/obj/item/implant/uplink/implanted(mob/living/source)
	var/emote_options = list("blink", "blink_r", "eyebrow", "chuckle", "twitch_v", "frown", "nod", "blush", "giggle", "grin", "groan", "shrug", "smile", "pale", "sniff", "whimper", "wink")
	activation_emote = source.client ? (input(source, "Choose activation emote:", "Uplink Implant Setup") in emote_options) : emote_options[1]
	var/activation_string = "can be activated by using the [activation_emote] emote, <B>say *[activation_emote]</B> to attempt to activate."
	source.StoreMemory("\A [src] [activation_string]", /decl/memory_options/system)
	to_chat(source, "\The [src] [activation_string]")
	hidden_uplink.uplink_owner = source.mind
	return TRUE

/obj/item/implant/uplink/trigger(emote, mob/source as mob)
	if(hidden_uplink && usr == source && !malfunction) // Let's not have another people activate our uplink
		hidden_uplink.check_trigger(source, emote, activation_emote)

/obj/item/implant/uplink/emp_act(severity)
	var/power = 4 - severity
	if(prob(power))
		meltdown()
	else if(prob(power * 40))
		disable(rand(power * 10 SECONDS, power * 100 SECONDS))

/obj/item/implanter/uplink
	name = "implanter (U)"
	imp = /obj/item/implant/uplink
