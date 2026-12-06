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
