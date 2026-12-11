// SCP-themed mood events. The sanity datum posts these; the shared /datum/mood
// layer turns them into mood (and the HUD face), and the sanity system reads
// the resulting mood_level back to colour its recovery rate.

/datum/mood_event/anomaly_sighted
	description = "I saw something that shouldn't exist."
	mood_change = MOOD_LEVEL_SAD2
	timeout = 3 MINUTES

/datum/mood_event/containment_breach
	description = "Containment has failed. We are all in danger."
	mood_change = MOOD_LEVEL_SAD3
	timeout = 8 MINUTES

/datum/mood_event/witnessed_death
	description = "Someone died right in front of me."
	mood_change = MOOD_LEVEL_SAD3
	timeout = 6 MINUTES

/datum/mood_event/witnessed_gruesome_death
	description = "I watched someone get torn apart."
	mood_change = MOOD_LEVEL_SAD4
	timeout = 8 MINUTES

// No timeout: cleared explicitly when social contact resumes.
/datum/mood_event/isolated
	description = "I feel painfully alone."
	mood_change = MOOD_LEVEL_SAD2

/datum/mood_event/therapy
	description = "Talking it out helped."
	mood_change = MOOD_LEVEL_HAPPY2
	timeout = 4 MINUTES
