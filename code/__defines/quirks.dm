//Medical Categories for quirks
#define CAT_QUIRK_ALL 0
#define CAT_QUIRK_NOTES 1
#define CAT_QUIRK_DISABILITIES 2

#define QUIRK_GENRE_BANE -1
#define QUIRK_GENRE_NEUTRAL 0
#define QUIRK_GENRE_BOON 1

#define QUIRK_HUMAN_ONLY (1<<0)
#define QUIRK_PROCESSES (1<<1)
#define QUIRK_CHANGES_APPEARANCE (1<<2)

#define QUIRK_TRAIT "quirk"

#define QUIRK_LOCATION_BACKPACK "backpack"

/// Maximum number of quirks a character can select.
#define QUIRK_MAX_POINTS 3
/// Base trait points available on top of points granted by banes.
#define QUIRK_POINT_BUDGET 4
/// Default point magnitude for a boon (spent) or bane (granted) when a quirk doesn't set quirk_points.
#define QUIRK_DEFAULT_POINTS 2
