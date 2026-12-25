// Armor will turn attacks into less dangerous (e.g. turning cut into bruise), so keep that in mind when decided what armor value to use.
// Some levels are marked with what they intend to block in such way.
// Bullets: a hit is blunted (bruise instead of puncture, higher bar to reach organs) when armor minus the round's
// armor_penetration is at least the round's damage. 45 blunts 9mm, .45, 5.7mm, the Mk7 revolver and the 9mm and
// 5.7mm AP loads; 50 adds .357 and .44 magnums, .45 AP and slugs; the .454 and 5.56, 5.45 and 7.62x39 need 55;
// the .500 needs 60; 7.62x51 and 7.62x54R need 70.

#define  ARMOR_BALLISTIC_MINOR 10
#define  ARMOR_BALLISTIC_VVSMALL 15
#define  ARMOR_BALLISTIC_VERY_SMALL 20
#define  ARMOR_BALLISTIC_SMALL 25
#define  ARMOR_BALLISTIC_SMALL_MID 35
#define  ARMOR_BALLISTIC_MID 40
#define  ARMOR_BALLISTIC_MID_PLUS 45
#define  ARMOR_BALLISTIC_PISTOL	50 //Blocks holdout and normal pistol ammo
#define  ARMOR_BALLISTIC_PISTOLP 60
#define  ARMOR_BALLISTIC_RESISTANT 65
#define  ARMOR_BALLISTIC_VRESISTANT 70
#define  ARMOR_BALLISTIC_RIFLE 80 //Blocks rifle rounds
#define  ARMOR_BALLISTIC_AP 95
#define  ARMOR_BALLISTIC_HEAVY 110

#define  ARMOR_LASER_MINOR 10
#define  ARMOR_LASER_VERY_SMALL 15
#define  ARMOR_LASER_SMALL 25 //Blocks small e-guns
#define  ARMOR_LASER_SMALL_MID 30
#define  ARMOR_LASER_MID 35
#define  ARMOR_LASER_HANDGUNS 40 //Blocks normal e-guns
#define  ARMOR_LASER_HANDGUNS_PLUS	45
#define  ARMOR_LASER_MAJOR 50
#define  ARMOR_LASER_RIFLES 70 //Blocks laser rifles
#define  ARMOR_LASER_HEAVY 100

#define  ARMOR_MELEE_MINOR 5
#define  ARMOR_MELEE_SMALL 10
#define  ARMOR_MELEE_KNIVES 15 //Blocks most knives
#define  ARMOR_MELEE_MID 25
#define  ARMOR_MELEE_RESISTANT 30 //Blocks large weapons like swords and toolboxes
#define  ARMOR_MELEE_VRESISTANT 35
#define  ARMOR_MELEE_VVRESISTANT 40
#define  ARMOR_MELEE_MAJOR 50
#define  ARMOR_MELEE_SMALL_HIGH 60
#define  ARMOR_MELEE_HIGH 65
#define  ARMOR_MELEE_VERY_HIGH 70
#define  ARMOR_MELEE_VERY_VERY_HIGH 80
#define  ARMOR_MELEE_SHIELDED 100

#define  ARMOR_BIO_MINOR 10
#define  ARMOR_BIO_SMALL 25
#define  ARMOR_BIO_RESISTANT 50
#define  ARMOR_BIO_STRONG 75
#define  ARMOR_BIO_SHIELDED 100

#define  ARMOR_RAD_MINOR 10
#define  ARMOR_RAD_SMALL 25
#define  ARMOR_RAD_RESISTANT 40
#define  ARMOR_RAD_SHIELDED 100

#define  ARMOR_BOMB_MINOR 10
#define  ARMOR_BOMB_PADDED 30
#define  ARMOR_BOMB_RESISTANT 60
#define  ARMOR_BOMB_SHIELDED 100

#define  ARMOR_ENERGY_MINOR 10
#define  ARMOR_ENERGY_SMALL 25
#define  ARMOR_ENERGY_RESISTANT 40
#define  ARMOR_ENERGY_STRONG 75
#define  ARMOR_ENERGY_SHIELDED 100

// wear an armored item takes before it breaks, a rifle round costs 60, a shotgun shell costs 150
#define ARMOR_INTEGRITY_LIGHT 300
#define ARMOR_INTEGRITY_GUARD 600 // limb guards and helmets
#define ARMOR_INTEGRITY_STANDARD 800
#define ARMOR_INTEGRITY_HEAVY 1000 // heavy plates and MTF vests
#define ARMOR_INTEGRITY_ELITE 1200 // Alpha-1 and Omega-1
#define ARMOR_INTEGRITY_ASSAULT 1600 // Nu-7 assault suit

// share of its value that broken armor keeps
#define ARMOR_INTEGRITY_FLOOR 0.5

// percent the armor value can swing either way from one hit to the next
#define ARMOR_HIT_SPREAD 10
// percent chance to hit a crack once the armor is nearly gone, scales with wear
#define ARMOR_CRACK_CHANCE 20
// share of the armor that still works on a crack
#define ARMOR_CRACK_MULT 0.6

// picks the impact sounds
#define ARMOR_MATERIAL_SOFT "soft"
#define ARMOR_MATERIAL_METAL "metal"
#define ARMOR_MATERIAL_CERAMIC "ceramic"
