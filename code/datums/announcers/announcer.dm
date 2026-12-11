
#define ANNOUNCER_AIMALF			"announcer_aimalf"
#define ANNOUNCER_ALIENS			"announcer_aliens"
#define ANNOUNCER_ANIMES			"announcer_animes"
#define ANNOUNCER_GRANOMALIES		"announcer_granomalies"
#define ANNOUNCER_INTERCEPT			"announcer_intercept"
#define ANNOUNCER_IONSTORM			"announcer_ionstorm"
#define ANNOUNCER_METEORS			"announcer_meteors"
#define ANNOUNCER_OUTBREAK5			"announcer_outbreak5"
#define ANNOUNCER_OUTBREAK7			"announcer_outbreak7"
#define ANNOUNCER_POWEROFF			"announcer_poweroff"
#define ANNOUNCER_POWERON			"announcer_poweron"
#define ANNOUNCER_RADIATION			"announcer_radiation"
#define ANNOUNCER_SHUTTLECALLED		"announcer_shuttlecalled"
#define ANNOUNCER_SHUTTLEDOCK		"announcer_shuttledock"
#define ANNOUNCER_SHUTTLERECALLED	"announcer_shuttlerecalled"
#define ANNOUNCER_SPANOMALIES		"announcer_spanomalies"
#define ANNOUNCER_DEFAULT			"announce_default"
#define ANNOUNCER_CENTCOM			"announce_centcom"
#define ANNOUNCER_ATTENTION			"announce_attention"
#define ANNOUNCER_ALERT				"announce_alert"

GLOBAL_LIST_INIT(announcer_keys, list(
	ANNOUNCER_AIMALF,
	ANNOUNCER_ALIENS,
	ANNOUNCER_ANIMES,
	ANNOUNCER_GRANOMALIES,
	ANNOUNCER_INTERCEPT,
	ANNOUNCER_IONSTORM,
	ANNOUNCER_METEORS,
	ANNOUNCER_OUTBREAK5,
	ANNOUNCER_OUTBREAK7,
	ANNOUNCER_POWEROFF,
	ANNOUNCER_POWERON,
	ANNOUNCER_RADIATION,
	ANNOUNCER_SHUTTLECALLED,
	ANNOUNCER_SHUTTLEDOCK,
	ANNOUNCER_SHUTTLERECALLED,
	ANNOUNCER_SPANOMALIES,
))

/// Data holder for the announcer that is used in a game. Used to have
/// alternative announcement voices outside of the default.
/datum/centcom_announcer
	/// Sounds made when a new shift begins
	var/welcome_sounds = list()
	/// Sounds made when an alert-style announcement is received
	var/alert_sounds = list()
	/// Sounds made when a command report is received
	var/command_report_sounds = list()
	/// Event audio, assoc key (ANNOUNCER_* define) - sound. Falls back to default if unmapped.
	var/event_sounds = list()
	/// Override to show a custom message instead of the normal priority announcement body
	var/custom_alert_message

/datum/centcom_announcer/proc/get_rand_welcome_sound()
	return pick(welcome_sounds)

/datum/centcom_announcer/proc/get_rand_alert_sound()
	return pick(alert_sounds)

/datum/centcom_announcer/proc/get_rand_report_sound()
	return pick(command_report_sounds)

// Default announcer voice: the standard facility PA set.
/datum/centcom_announcer/default
	welcome_sounds = list('sounds/AI/daedalus/welcome.ogg')
	alert_sounds = list('sounds/AI/daedalus/attention.ogg')
	command_report_sounds = list('sounds/AI/daedalus/commandreport.ogg', 'sounds/AI/commandreport.ogg')
	event_sounds = list(
		ANNOUNCER_AIMALF = 'sounds/AI/aimalf.ogg',
		ANNOUNCER_ALIENS = 'sounds/AI/aliens.ogg',
		ANNOUNCER_ANIMES = 'sounds/AI/animes.ogg',
		ANNOUNCER_GRANOMALIES = 'sounds/AI/granomalies.ogg',
		ANNOUNCER_INTERCEPT = 'sounds/AI/intercept.ogg',
		ANNOUNCER_IONSTORM = 'sounds/AI/ionstorm.ogg',
		ANNOUNCER_METEORS = 'sounds/AI/meteors.ogg',
		ANNOUNCER_OUTBREAK5 = 'sounds/AI/outbreak5.ogg',
		ANNOUNCER_OUTBREAK7 = 'sounds/AI/outbreak7.ogg',
		ANNOUNCER_POWEROFF = 'sounds/AI/poweroff.ogg',
		ANNOUNCER_POWERON = 'sounds/AI/poweron.ogg',
		ANNOUNCER_RADIATION = 'sounds/AI/radiation.ogg',
		ANNOUNCER_SHUTTLECALLED = 'sounds/AI/shuttlecalled.ogg',
		ANNOUNCER_SHUTTLEDOCK = 'sounds/AI/shuttledock.ogg',
		ANNOUNCER_SHUTTLERECALLED = 'sounds/AI/shuttlerecalled.ogg',
		ANNOUNCER_SPANOMALIES = 'sounds/AI/spanomalies.ogg',
		)

#undef ANNOUNCER_AIMALF
#undef ANNOUNCER_ALIENS
#undef ANNOUNCER_ANIMES
#undef ANNOUNCER_GRANOMALIES
#undef ANNOUNCER_INTERCEPT
#undef ANNOUNCER_IONSTORM
#undef ANNOUNCER_METEORS
#undef ANNOUNCER_OUTBREAK5
#undef ANNOUNCER_OUTBREAK7
#undef ANNOUNCER_POWEROFF
#undef ANNOUNCER_POWERON
#undef ANNOUNCER_RADIATION
#undef ANNOUNCER_SHUTTLECALLED
#undef ANNOUNCER_SHUTTLEDOCK
#undef ANNOUNCER_SHUTTLERECALLED
#undef ANNOUNCER_SPANOMALIES
