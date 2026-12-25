var/list/department_radio_keys = list(
	  ":r" = "right ear",	".r" = "right ear",
	  ":l" = "left ear",	".l" = "left ear",
	  ":i" = "intercom",	".i" = "intercom",
	  ":h" = "department",	".h" = "department",
	  ":+" = "special",		".+" = "special", //activate radio-specific special functions
	  ":c" = "Command",		".c" = "Command",
	  ":n" = "Science",		".n" = "Science",
	  ":m" = "Medical",		".m" = "Medical",
	  ":e" = "Engineering", ".e" = "Engineering",
	  ":s" = "Security",	".s" = "Security",
	  ":w" = "whisper",		".w" = "whisper",
	  ":t" = "Mercenary",	".t" = "Mercenary",
	  ":x" = "Raider",		".x" = "Raider",
	  ":u" = "Supply",		".u" = "Supply",
	  ":v" = "Service",		".v" = "Service",
	  ":p" = "AI Private",	".p" = "AI Private",
	  ":z" = "Entertainment",".z" = "Entertainment",
	  ":y" = "Exploration",		".y" = "Exploration",
	  ":o" = "Response Team",".o" = "Response Team", //ERT
	  ":j" = "Hailing", ".j" = "Hailing",

	  ":R" = "right ear",	".R" = "right ear",
	  ":L" = "left ear",	".L" = "left ear",
	  ":I" = "intercom",	".I" = "intercom",
	  ":H" = "department",	".H" = "department",
	  ":C" = "Command",		".C" = "Command",
	  ":N" = "Science",		".N" = "Science",
	  ":M" = "Medical",		".M" = "Medical",
	  ":E" = "Engineering",	".E" = "Engineering",
	  ":S" = "Security",	".S" = "Security",
	  ":W" = "whisper",		".W" = "whisper",
	  ":T" = "Mercenary",	".T" = "Mercenary",
	  ":X" = "Raider",		".X" = "Raider",
	  ":U" = "Supply",		".U" = "Supply",
	  ":V" = "Service",		".V" = "Service",
	  ":P" = "AI Private",	".P" = "AI Private",
	  ":Z" = "Entertainment",".Z" = "Entertainment",
	  ":Y" = "Exploration",		".Y" = "Exploration",
	  ":O" = "Response Team", ".O" = "Response Team",
	  ":J" = "Hailing", ".J" = "Hailing",

	  //kinda localization -- rastaf0
	  //same keys as above, but on russian keyboard layout. This file uses cp1251 as encoding.
	  ":ê" = "right ear",	".ê" = "right ear",
	  ":ä" = "left ear",	".ä" = "left ear",
	  ":ø" = "intercom",	".ø" = "intercom",
	  ":ð" = "department",	".ð" = "department",
	  ":ñ" = "Command",		".ñ" = "Command",
	  ":ò" = "Science",		".ò" = "Science",
	  ":ü" = "Medical",		".ü" = "Medical",
	  ":ó" = "Engineering",	".ó" = "Engineering",
	  ":û" = "Security",	".û" = "Security",
	  ":ö" = "whisper",		".ö" = "whisper",
	  ":å" = "Mercenary",	".å" = "Mercenary",
	  ":é" = "Supply",		".é" = "Supply",
	  ":g" = "GOC",			".g" = "GOC", //GOC

	  ":x" = "LCZ-Security",		".x" = "LCZ-Security",
	  ":k" = "HCZ-Security",		".k" = "HCZ-Security",
	  ":z" = "ECZ-Security",		".z" = "ECZ-Security",
	  ":X" = "LCZ-Security",		".X" = "LCZ-Security",
	  ":K" = "HCZ-Security",		".K" = "HCZ-Security",
	  ":Z" = "ECZ-Security",		".Z" = "ECZ-Security",
)


var/list/channel_to_radio_key = new
/proc/get_radio_key_from_channel(channel)
	var/key = channel_to_radio_key[channel]
	if(!key)
		for(var/radio_key in department_radio_keys)
			if(department_radio_keys[radio_key] == channel)
				key = radio_key
				break
		if(!key)
			key = ""
		channel_to_radio_key[channel] = key

	return key

/mob/living/proc/binarycheck()

	if (istype(src, /mob/living/silicon/pai))
		return

	if (!ishuman(src))
		return

	var/mob/living/carbon/human/H = src
	if (H.l_ear || H.r_ear)
		var/obj/item/device/radio/headset/dongle
		if(istype(H.l_ear,/obj/item/device/radio/headset))
			dongle = H.l_ear
		else
			dongle = H.r_ear
		if(!istype(dongle)) return
		if(dongle.translate_binary) return 1

/mob/living/proc/get_default_language()
	return default_language

/mob/proc/is_muzzled()
	return istype(wear_mask, /obj/item/clothing/mask/muzzle)

//Takes a list of the form list(message, verb, whispering) and modifies it as needed
//Returns 1 if a speech problem was applied, 0 otherwise
/mob/living/proc/handle_speech_problems(list/message_data)
	var/message = message_data[1]
	var/verb = message_data[2]

	. = 0

	if((MUTATION_HULK in mutations) && health >= 25 && length(message))
		message = "[uppertext(message)]!!!"
		verb = pick("yells","roars","hollers")
		message_data[3] = 0
		. = 1
	else if(has_chem_effect(CE_SQUEAKY, 1))
		message = "<font face = 'Comic Sans MS'>[message]</font>"
		verb = "squeaks"
		. = 1

	message_data[1] = message
	message_data[2] = verb

/mob/living/proc/handle_message_mode(message_mode, message, verb, speaking, used_radios, alt_name)
	if(message_mode == "intercom")
		for(var/obj/item/device/radio/intercom/I in view(1, null))
			I.talk_into(src, message, verb, speaking)
			used_radios += I
	return 0

/mob/living/proc/handle_speech_sound()
	var/list/returns[2]
	returns[1] = null
	returns[2] = null
	return returns

/mob/living/proc/get_speech_ending(verb, ending)
	if(ending=="!")
		return pick("exclaims","shouts","yells")
	if(ending=="?")
		return "asks"
	return verb

/mob/living/proc/format_say_message(message = null)
	if(!message)
		return

	message = html_decode(message)

	var/end_char = copytext(message, length(message), length(message) + 1)
	if(!(end_char in list(".", "?", "!", "-", "~", ":")))
		message += "."

	return html_encode(message)

/mob/living/say(message, datum/language/speaking = null, verb="says", alt_name="", whispering)
	if(client)
		if(client.prefs.muted & MUTE_IC)
			to_chat(src, SPAN_WARNING("You cannot speak in IC (Muted)."))
			return

	if(stat)
		if(stat == 2)
			return say_dead(message)
		return

	var/prefix = copytext(message,1,2)
	if(prefix == get_prefix_key(/decl/prefix/custom_emote))
		return emote(copytext(message,2))
	if(prefix == get_prefix_key(/decl/prefix/visible_emote))
		return custom_emote(1, copytext(message,2))

	if(HAS_TRAIT(src, TRAIT_MUTE))
		return FALSE

	//parse the language code and consume it
	if(!speaking)
		speaking = parse_language(message)
		if(speaking)
			message = copytext(message,2+length(speaking.key))
		else
			speaking = get_default_language()

	if (speaking)
		if (speaking.flags & SIGNLANG && HAS_TRAIT(src, TRAIT_HANDS_BLOCKED))
			to_chat(src, SPAN_WARNING("You can't use your hands to sign!"))
			return

	//parse the radio code and consume it
	var/message_mode = parse_message_mode(message, "headset")
	if (message_mode)
		if (message_mode == "headset")
			message = copytext(message,2)	//it would be really nice if the parse procs could do this for us.
		else
			message = copytext(message,3)

	message = trim_left(message)

	SEND_SIGNAL(GLOB, COMSIG_GLOB_LIVING_SAY_SPECIAL, src, message)

	// This is broadcast to all mobs with the language,
	// irrespective of distance or anything else.
	if(speaking && (speaking.flags & HIVEMIND))
		speaking.broadcast(src,trim(message))
		return 1

	if((is_muzzled()) && !(speaking && (speaking.flags & SIGNLANG)))
		to_chat(src, SPAN_DANGER("You're muzzled and cannot speak!"))
		return

	if (speaking)
		if(whispering)
			verb = speaking.whisper_verb ? speaking.whisper_verb : speaking.speech_verb
		else
			verb = say_quote(message, speaking)

	message = trim_left(message)
	message = handle_autohiss(message, speaking)
	message = format_say_message(message)
	message = process_chat_markup(message)

	//TODO: move hardcoded checks to this signal
	SEND_SIGNAL(src, COMSIG_LIVING_TREAT_MESSAGE, args, speaking)

	if(speaking && !speaking.can_be_spoken_properly_by(src))
		message = speaking.muddle(message)

	if(!(speaking && (speaking.flags & NO_STUTTER)))
		var/list/message_data = list(message, verb, 0)
		if(handle_speech_problems(message_data))
			message = message_data[1]
			verb = message_data[2]

	if(!message || message == "")
		return 0

	var/list/obj/item/used_radios = new
	if(handle_message_mode(message_mode, message, verb, speaking, used_radios, alt_name))
		return 1

	var/list/handle_v = handle_speech_sound()
	var/sound/speech_sound = handle_v[1]
	var/sound_vol = handle_v[2]

	var/italics = 0
	var/message_range = world.view

	if(whispering)
		italics = 1
		message_range = 1

	//speaking into radios
	if(used_radios.len)
		italics = 1
		message_range = 1
		if(speaking)
			message_range = speaking.get_talkinto_msg_range(message)
		if(!speaking || !(speaking.flags & NO_TALK_MSG))
			src.visible_message(SPAN_NOTICE("\The [src] talks into \the [used_radios[1]]."), blind_message = SPAN_NOTICE("You hear someone talk into their headset."), range = 5, exclude_mobs = list(src))
			if (speech_sound)
				sound_vol *= 0.5

	var/list/listening = list()
	var/list/listening_obj = list()
	var/list/multiz_above = list()
	var/list/multiz_below = list()
	var/turf/T = get_turf(src)

	//handle nonverbal and sign languages here
	if (speaking)
		if (speaking.flags & NONVERBAL)
			if (prob(30))
				src.custom_emote(1, "[pick(speaking.signlang_verb)].")

		if (speaking.flags & SIGNLANG)
			log_say("[name]/[key] : SIGN: [message]")
			return say_signlang(message, pick(speaking.signlang_verb), speaking)

	if(T)
		//make sure the air can transmit speech - speaker's side
		var/datum/gas_mixture/environment = T.return_air()
		var/pressure = (environment)? environment.return_pressure() : 0
		if(pressure < SOUND_MINIMUM_PRESSURE)
			message_range = 1

		if (pressure < ONE_ATMOSPHERE*0.4) //sound distortion pressure, to help clue people in that the air is thin, even if it isn't a vacuum yet
			italics = 1
			sound_vol *= 0.5 //muffle the sound a bit, so it's like we're actually talking through contact

		get_mobs_and_objs_in_view_fast(T, message_range, listening, listening_obj, /datum/client_preference/ghost_ears)

		for(var/atom/movable/AM in get_above_oo())
			var/turf/ST = get_turf(AM)
			if(!ST)
				continue
			var/list/above_mobs = list()
			var/list/above_objs = list()
			get_mobs_and_objs_in_view_fast(ST, message_range, above_mobs, above_objs, /datum/client_preference/ghost_ears)
			for(var/mob/M in above_mobs)
				if(M == src)
					continue
				if(get_dist(ST, get_turf(M)) > message_range)
					continue
				multiz_above[M] = AM
			listening_obj += above_objs
		multiz_below = get_multiz_mobs_below(src, message_range)


	var/speech_bubble_test = say_test(message)
	var/image/speech_bubble = image('icons/mob/talk.dmi',src,"h[speech_bubble_test]")
	speech_bubble.layer = layer
	speech_bubble.plane = plane
	speech_bubble.alpha = 0
	speech_bubble.pixel_x = speech_bubble_pixel_x_offset
	speech_bubble.pixel_y = speech_bubble_pixel_y_offset

	var/list/speech_bubble_recipients = list()
	for(var/mob/M in listening)
		if(M && M.can_hear(src))
			M.hear_say(message, verb, speaking, alt_name, italics, src, speech_sound, sound_vol)
			SEND_SIGNAL(M, COMSIG_MOB_HEARD_SPEECH, src, message)
			if(M.client)
				speech_bubble_recipients += M.client

	var/list/multiz_bubbles = list()
	var/list/multiz_bubble_recipients = list()
	for(var/mob/M in multiz_above)
		if(M && M.can_hear())
			M.hear_say(message, verb, speaking, alt_name, italics, src, speech_sound, sound_vol)
			SEND_SIGNAL(M, COMSIG_MOB_HEARD_SPEECH, src, message)
			if(M.client)
				var/atom/movable/AM = multiz_above[M]
				var/image/z_bubble = multiz_bubbles[AM]
				if(!z_bubble)
					z_bubble = image('icons/mob/talk.dmi', AM, "h[speech_bubble_test]")
					z_bubble.layer = layer
					z_bubble.plane = plane
					z_bubble.alpha = 0
					z_bubble.pixel_x = speech_bubble_pixel_x_offset
					z_bubble.pixel_y = speech_bubble_pixel_y_offset
					multiz_bubbles[AM] = z_bubble
				if(!multiz_bubble_recipients[z_bubble])
					multiz_bubble_recipients[z_bubble] = list()
				multiz_bubble_recipients[z_bubble] += M.client

	for(var/mob/M in multiz_below)
		if(M && M.can_hear())
			M.hear_say(message, "[verb] from above", speaking, alt_name, italics, src, speech_sound, sound_vol)
			SEND_SIGNAL(M, COMSIG_MOB_HEARD_SPEECH, src, message)


	for(var/obj/O in listening_obj)
		spawn(0)
			if(O) //It's possible that it could be deleted in the meantime.
				O.hear_talk(src, message, verb, speaking)

	var/heard_message
	var/list/unique = list()
	if(whispering)
		var/eavesdroping_range = 5
		var/list/eavesdroping = list()
		var/list/eavesdroping_obj = list()
		get_mobs_and_objs_in_view_fast(T, eavesdroping_range, eavesdroping, eavesdroping_obj)
		eavesdroping -= listening
		eavesdroping_obj -= listening_obj
		for(var/mob/M in eavesdroping)
			if(M && M.can_hear(src))
				heard_message = M.hear_say(stars(message), verb, speaking, alt_name, italics, src, speech_sound, sound_vol)
				SEND_SIGNAL(M, COMSIG_MOB_HEARD_WHISPER, src, heard_message)
				if(M.client)
					speech_bubble_recipients |= M.client
					unique[M.client] = heard_message

		for(var/obj/O in eavesdroping)
			spawn(0)
				if(O) //It's possible that it could be deleted in the meantime.
					O.hear_talk(src, stars(message), verb, speaking)
	INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, animate_chat), message, speaking, italics, speech_bubble_recipients, whispering, unique)

	if(LAZYLEN(speech_bubble_recipients) && !whispering)
		show_sound_effect(src.loc, src, soundicon = SFX_ICON_SMALL)

	if(whispering)
		log_whisper("[name]/[key] : [message]")
	else
		log_say("[name]/[key] : [message]")

	flick_overlay(speech_bubble, speech_bubble_recipients, 50)
	animate(speech_bubble, alpha = 255, time = 1 SECOND, easing = CIRCULAR_EASING)
	animate(time = 2 SECONDS)
	animate(alpha = 0, pixel_y = speech_bubble.pixel_y + 12, time = 2 SECONDS, easing = CIRCULAR_EASING)
	for(var/atom/movable/bubble_loc in multiz_bubbles)
		var/image/z_bubble = multiz_bubbles[bubble_loc]
		var/list/recipients = multiz_bubble_recipients[z_bubble]
		if(!length(recipients))
			continue
		flick_overlay(z_bubble, recipients, 50)
		animate(z_bubble, alpha = 255, time = 1 SECOND, easing = CIRCULAR_EASING)
		animate(time = 2 SECONDS)
		animate(alpha = 0, pixel_y = z_bubble.pixel_y + 12, time = 2 SECONDS, easing = CIRCULAR_EASING)

	return 1

/mob/living/proc/say_signlang(message, verb="gestures", datum/language/language)
	for (var/mob/O in viewers(src, null))
		O.hear_signlang(message, verb, language, src)
	return 1

/obj/effect/speech_bubble
	var/mob/parent

/mob/living/proc/GetVoice()
	return name
