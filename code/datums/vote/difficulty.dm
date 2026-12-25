/datum/vote/difficulty
	name = "difficulty"
	override_question = "Choose the difficulty for this shift. Higher difficulties cause more frequent and more dangerous anomalous events, and make containment harder to hold."
	default_choices = list(
		"Containment",
		"Standard",
		"Elevated",
		"Crisis",
	)

/datum/vote/difficulty/finalize_vote(winning_option)
	. = ..()
	var/policy_type
	switch(winning_option)
		if("Containment")
			policy_type = /datum/storyteller_policy/calm
		if("Standard")
			policy_type = /datum/storyteller_policy
		if("Elevated")
			policy_type = /datum/storyteller_policy/chaotic
		if("Crisis")
			policy_type = /datum/storyteller_policy/siege
	if(!policy_type || !SSintensity_director)
		return
	SSintensity_director.policy = new policy_type()
	SSintensity_director.enabled = TRUE
	if(SSfoundation_events)
		SSfoundation_events.apply_policy(SSintensity_director.policy)
	minor_announcement.Announce("The board directive has set the anomalous threat level to [winning_option] for this shift.", "Board Directive")
	log_and_message_staff("DIFFICULTY VOTE: intensity policy set to [winning_option] (breach x[SSintensity_director.policy.breach_chance_multiplier], drain x[SSintensity_director.policy.containment_drain_multiplier]).")
