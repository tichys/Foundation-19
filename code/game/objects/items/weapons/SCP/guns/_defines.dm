#define GUN_SINGLE_ACTION "single_action"
#define GUN_DOUBLE_ACTION "double_action"

#define GUN_CASING_EJECTION_DOWN "ejection_down"
#define GUN_CASING_EJECTION_RIGHT "ejection_right"
#define GUN_CASING_EJECTION_LEFT "ejection_left"
/// At this weapons skill or higher, putting a magazine into a gun whose bolt is locked back also releases the bolt
#define GUN_BOLT_AUTO_RELEASE_SKILL SKILL_EXPERIENCED
/// Spread added for each weapons skill level below SKILL_TRAINED. A dispersion of 1 is about 15 degrees.
#define GUN_SKILL_DISPERSION_PENALTY 0.25
/// Spread removed for each weapons skill level above SKILL_TRAINED, never below zero
#define GUN_SKILL_DISPERSION_BONUS 0.1
