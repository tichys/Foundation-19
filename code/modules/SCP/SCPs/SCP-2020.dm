// SCP-2020 - Cliche, Right?
// A green humanoid that believes it is a character in a science fiction story.

/mob/living/carbon/human/scp2020
	name = "Green humanoid"
	desc = "A strange Green humanoid"

	status_flags = NO_ANTAG
	var/spawn_area
	var/narrative_phase = "introduction"
	var/narrative_cooldown = 0
	var/narrative_cooldown_time = 20 SECONDS
	var/cliche_count = 0
	var/plot_developments = 0
	var/conversations_held = 0
	var/dramatic_speeches = 0
	var/list/narrative_phrases = list(
		"Ah, this must be the part where the plot thickens!",
		"I sense a dramatic twist incoming...",
		"This is classic character development!",
		"The author wouldn't let anything bad happen to me. I'm a main character!",
		"Clearly this is a rising action sequence.",
		"Is this the part where I give my inspiring speech?",
		"A plot device! I recognize one when I see one!",
		"The narrative demands I investigate further.",
		"This has all the hallmarks of a second act complication.",
		"Don't worry, the story always finds a way.",
		"I wonder what genre we're in today...",
		"That felt like foreshadowing. Important foreshadowing.",
		"If I were a betting alien, I'd say we're approaching the climax.",
		"The tension is building - classic storytelling technique!",
		"Every good story needs conflict. This must be ours.",
	)
	var/list/dramatic_speeches_list = list(
		"Listen up, everyone! I know things look bad, but this is just the dark moment before the triumph! Every hero's journey has one!",
		"We may be outnumbered, but we have something they don't - the power of narrative convenience!",
		"I've read enough stories to know: the good guys always win in the end. Unless this is a tragedy. Is this a tragedy?",
		"The plot demands action! And I, for one, will not disappoint the audience!",
		"According to every sci-fi I've ever experienced, this is exactly the moment where the tide turns!",
	)
	var/list/reaction_phrases = list(
		"A twist! The narrative subverts expectations!",
		"Character motivation revealed! Excellent writing!",
		"This must be the mentor figure. Or perhaps... the betrayer?",
		"Side character introduction! I wonder what arc they'll get.",
		"A red herring, surely. The real threat is yet to come.",
		"Environmental storytelling at its finest!",
		"Rising stakes! This is how you build tension!",
	)

/mob/living/carbon/human/scp2020/Initialize(mapload, new_species = "SCP-2020")
	. = ..()
	SCP = new /datum/scp(
		src,
		"Artie",
		SCP_EUCLID,
		"2020",
		SCP_PLAYABLE|SCP_ROLEPLAY
	)

	SCP.min_time = 1 MINUTES
	SCP.min_playercount = 0
	spawn_area = get_area(src)
	if(SCP && SCP.research)
		SCP.research.set_containment_status(SCP_CONTAINED)

	init_skills()

	var/decl/hierarchy/outfit/scp2020/outfit = outfit_by_type(/decl/hierarchy/outfit/scp2020)
	outfit.equip(src)
	add_verb(src, list(
		/mob/living/carbon/human/scp2020/proc/give_dramatic_speech,
		/mob/living/carbon/human/scp2020/proc/narrate_events,
		/mob/living/carbon/human/scp2020/proc/identify_cliche,
		/mob/living/carbon/human/scp2020/proc/check_narrative_status,
	))

/mob/living/carbon/human/scp2020/Life()
	. = ..()
	if(!.)
		return
	check_containment_status()
	if(stat == DEAD)
		return
	process_narrative()

/mob/living/carbon/human/scp2020/proc/check_containment_status()
	if(!SCP || !SCP.research)
		return
	var/area/current = get_area(src)
	var/in_containment = (current == spawn_area)
	if(in_containment && SCP.research.containment_status == SCP_BREACHED)
		SCP.research.set_containment_status(SCP_CONTAINED)
	else if(!in_containment && SCP.research.containment_status != SCP_BREACHED)
		SCP.research.set_containment_status(SCP_BREACHED)

/mob/living/carbon/human/scp2020/proc/process_narrative()
	if(world.time < narrative_cooldown)
		return
	narrative_cooldown = world.time + narrative_cooldown_time
	if(prob(15))
		say(pick(narrative_phrases))
		cliche_count++
	update_narrative_phase()

/mob/living/carbon/human/scp2020/proc/update_narrative_phase()
	var/nearby_people = 0
	for(var/mob/living/carbon/human/H in range(7, src))
		if(H != src && H.stat != DEAD)
			nearby_people++
	switch(nearby_people)
		if(0)
			narrative_phase = "solo_scene"
		if(1 to 2)
			narrative_phase = "dialogue"
		if(3 to 5)
			narrative_phase = "group_scene"
		else
			narrative_phase = "climax"

/mob/living/carbon/human/scp2020/say(message, datum/language/speaking = null, verb = "says", alt_name = "", whispering)
	. = ..()
	if(message && stat != DEAD)
		for(var/mob/living/carbon/human/H in range(5, src))
			if(H != src && H.stat != DEAD)
				conversations_held++
				hook_scp_interaction(H, "2020", "communication")

/mob/living/carbon/human/scp2020/proc/say_reaction(reaction)
	say(reaction)

/mob/living/carbon/human/scp2020/hear_say(message, verb = "says", datum/language/language = null, alt_name = "", italics = 0, mob/speaker = null)
	. = ..()
	if(speaker == src || !ishuman(speaker))
		return
	if(world.time < narrative_cooldown)
		return
	narrative_cooldown = world.time + narrative_cooldown_time
	if(prob(40))
		addtimer(CALLBACK(src, PROC_REF(say_reaction), pick(reaction_phrases)), 2 SECONDS)

/mob/living/carbon/human/scp2020/UnarmedAttack(atom/A, proximity)
	if(ishuman(A) && a_intent != I_HURT)
		var/mob/living/carbon/human/H = A
		if(world.time >= narrative_cooldown)
			narrative_cooldown = world.time + narrative_cooldown_time
			if(prob(50))
				say(pick(narrative_phrases))
				cliche_count++
			else
				say("Hello there! I don't suppose you know what chapter we're on?")
		hook_scp_interaction(H, "2020", "communication")
		return
	return ..()

/mob/living/carbon/human/scp2020/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("A green-skinned humanoid that seems convinced it exists within a science fiction story."))
	to_chat(user, SPAN_NOTICE("It appears completely harmless, if rather talkative about narrative conventions."))

/mob/living/carbon/human/scp2020/proc/give_dramatic_speech()
	set name = "Give Dramatic Speech"
	set category = "SCP-2020"
	if(stat == DEAD)
		return
	if(world.time < narrative_cooldown)
		to_chat(src, SPAN_WARNING("You need to wait for the right dramatic moment..."))
		return
	narrative_cooldown = world.time + narrative_cooldown_time * 2
	say(pick(dramatic_speeches_list))
	dramatic_speeches++
	plot_developments++
	visible_message(SPAN_NOTICE("[src] gestures dramatically!"))

/mob/living/carbon/human/scp2020/proc/narrate_events()
	set name = "Narrate Events"
	set category = "SCP-2020"
	if(stat == DEAD)
		return
	if(world.time < narrative_cooldown)
		to_chat(src, SPAN_WARNING("The narrative needs time to breathe..."))
		return
	narrative_cooldown = world.time + narrative_cooldown_time
	var/nearby_count = 0
	for(var/mob/living/L in range(7, src))
		if(L != src && L.stat != DEAD)
			nearby_count++
	var/narration
	if(nearby_count == 0)
		narration = pick(list(
			"A quiet scene. The protagonist contemplates. Classic introspection moment.",
			"The empty corridor stretches before me. Atmospheric! Very atmospheric.",
			"A moment of solitude. Every story needs these for pacing.",
		))
	else
		narration = pick(list(
			"The cast assembles! [nearby_count] characters in one scene - this must be important!",
			"Multiple characters on screen! This can only mean one thing: plot advancement!",
			"The ensemble gathers. I can feel the subplot brewing...",
		))
	say(narration)
	cliche_count++

/mob/living/carbon/human/scp2020/proc/identify_cliche()
	set name = "Identify Cliche"
	set category = "SCP-2020"
	if(stat == DEAD)
		return
	if(world.time < narrative_cooldown)
		to_chat(src, SPAN_WARNING("You need to observe more before identifying the trope..."))
		return
	narrative_cooldown = world.time + narrative_cooldown_time
	var/cliche = pick(list(
		"The mysterious facility? Classic containment fiction setup.",
		"Armed personnel? Must be the generic security forces. Every story has them.",
		"Classified documents? Standard plot hook. Nothing new under the sun.",
		"A breach? This is clearly the inciting incident!",
		"Researchers in lab coats? Typecasting, if you ask me.",
		"Anomalous objects? That's just a fancy word for plot devices!",
		"Emergency protocols? Ah, the classic 'things go wrong' moment!",
		"Keycard-restricted doors? A staple of the genre since time immemorial!",
	))
	say(cliche)
	cliche_count++

/mob/living/carbon/human/scp2020/proc/check_narrative_status()
	set name = "Narrative Status"
	set category = "SCP-2020"
	var/message = "<b>=== SCP-2020 Narrative Status ===</b><br>"
	message += "<b>Current Phase:</b> [narrative_phase]<br>"
	message += "<b>Cliches Identified:</b> [cliche_count]<br>"
	message += "<b>Plot Developments:</b> [plot_developments]<br>"
	message += "<b>Dramatic Speeches:</b> [dramatic_speeches]<br>"
	message += "<b>Conversations Held:</b> [conversations_held]<br>"
	to_chat(src, SPAN_NOTICE(message))

/mob/living/carbon/human/scp2020/get_status_tab_items()
	. = ..()
	. += "Narrative Phase: [narrative_phase]"
	. += "Cliches Identified: [cliche_count]"
	. += "Plot Developments: [plot_developments]"
	. += "Dramatic Speeches: [dramatic_speeches]"
	. += "Conversations Held: [conversations_held]"

/mob/living/carbon/human/scp2020/proc/init_skills()
	skillset.skill_list = list()
	for(var/decl/hierarchy/skill/S in GLOB.skills)
		skillset.skill_list[S.type] = SKILL_UNTRAINED
	skillset.skill_list[SKILL_COMPUTER] = SKILL_TRAINED
	skillset.skill_list[SKILL_ELECTRICAL] = SKILL_TRAINED
	skillset.skill_list[SKILL_DEVICES] = SKILL_TRAINED
	skillset.skill_list[SKILL_ATMOS] = SKILL_TRAINED
	skillset.on_levels_change()

/mob/living/carbon/human/scp2020/Login()
	. = ..()
	if(client)
		add_language(LANGUAGE_ENGLISH)
