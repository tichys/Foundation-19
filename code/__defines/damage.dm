//gives a baseline for bullet damage
//Balance rule with the limb-health port: a person is knocked out once traumatic shock (pain + 0.7 x brute, +10 per broken limb) reaches 150.
//No single bullet goes above 42, so three torso hits (3 x 42 x 1.1 + 10 = 148.6) never knock out an unarmoured person; four can.
//Armor penetration follows the cartridge, not the role that carries it, and every rifle round out-penetrates every handgun round:
//pistol ball 0 (.45 5), magnums 8, 5.7mm 10, pistol AP loads 12 to 14, .454 12, .500 14, slug 5; rifles 15 (7.62x39) and up.
//Damage tops out at 42, so the heaviest rounds differ in other ways: the .454 and .500 get through 45 and 50 vests, as the real
//rounds get through soft armor, but 55 stops the .454 and 60 the .500; the .500 pierces best of the handguns and leaves the worst wounds;
//the slug carries blunt trauma through armor at short range.
//Admin-issued response weapons are enhanced on purpose: the T12 (Alpha-1) and the O5 representative's enhanced
//.454 load hit anomalies x1.5, and the enhanced .454 has AP 33; against people both keep the 42 cap.

#define	DAM_BULLET_RUBBER 2
#define	DAM_BULLET_HEAVY_RUBBER 6

#define	DAM_BULLET_12G_PELLET 16 //per pellet, 6 pellets = 96 a shell at point blank: two shells knock out, one does not
#define	DAM_BULLET_SHRAP 35
#define	DAM_BULLET_127X50 40 //12.7x50mm
#define	DAM_BULLET_12G_SLUG	42 //12g

#define	DAM_BULLET_4MM 20 //4mm
#define	DAM_BULLET_4MMHP 35 //4mm hp

#define	DAM_BULLET_9MM 32 //9mm: four torso hits can drop someone, as with a 5.56 rifle, so a pistol keeps a fighting chance
#define	DAM_BULLET_357 36 //.357 (9.07 mm)

#define	DAM_BULLET_10MM 30 //10mm
#define	DAM_BULLET_10MMHM 36 //10mmhp
#define	DAM_BULLET_10MMSILVER 42 //10mmsilver
#define	DAM_BULLET_44 40 //.44

#define	DAM_BULLET_45 36 //.45
#define	DAM_BULLET_454 42 //.454 Casull
#define	DAM_BULLET_500SW 42 //.500 S&W Magnum

#define	DAM_BULLET_5MMR 40 // 5mmr
#define	DAM_BULLET_A556X45 38 // 5.56x45mm
#define	DAM_BULLET_A556X45NPC 35 //5.56x45mm cyborgs and NPC's
#define	DAM_BULLET_A545X39 38 // 5.45x39mm
#define	DAM_BULLET_7MMR 40 // 7mmr
#define	DAM_BULLET_A762X39 40 // 7.62x39mm
#define	DAM_BULLET_A762X51 42 // 7.62x51mm NATO
#define	DAM_BULLET_A762X54 42 // 7.62x54mmR
#define	DAM_BULLET_10X24 22 // 10x24mmR

#define	DAM_BULLET_145 150 // 14.5mm shell
#define	DAM_BULLET_145_APDS 120 // 14.5mm Armour Piercing Discarding Sabot shell
#define	DAM_BULLET_15MMR 42 // 15mm shell
#define	DAM_BULLET_15MMR_APDS 42 // 15mm Armour Piercing Discarding Sabot shell
