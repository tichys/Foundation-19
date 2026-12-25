/obj/item/projectile/bullet
	name = "bullet"
	icon_state = "bullet"
	fire_sound = 'sounds/weapons/gunshot/gunshot_strong.ogg'
	damage = 42 //no bullet above 42, see __defines/damage.dm
	armor_damage = 20
	damage_type = BRUTE
	damage_flags = DAM_BULLET | DAM_SHARP
	embed = TRUE
	kinetic = TRUE
	penetration_modifier = 1.0
	var/mob_passthrough_check = 0
	/// How much of its last hit on a mob that mob's armor stopped, 0 to 100
	var/last_blocked = 0
	/// Damage multiplier against anomalies (anything with an SCP datum), for the enhanced rounds of admin-issued response weapons.
	/// People and other mobs take the round's normal damage.
	var/anomaly_damage_mult = 1

	muzzle_type = /obj/effect/projectile/muzzle/bullet
	miss_sounds = list('sounds/weapons/guns/miss1.ogg','sounds/weapons/guns/miss2.ogg','sounds/weapons/guns/miss3.ogg','sounds/weapons/guns/miss4.ogg')
	ricochet_sounds = list('sounds/weapons/guns/ricochet1.ogg', 'sounds/weapons/guns/ricochet2.ogg',
							'sounds/weapons/guns/ricochet3.ogg', 'sounds/weapons/guns/ricochet4.ogg')
	impact_sounds = list(BULLET_IMPACT_MEAT = SOUNDS_BULLET_MEAT, BULLET_IMPACT_METAL = SOUNDS_BULLET_METAL)

/obj/item/projectile/bullet/on_hit(atom/target, blocked = 0, def_zone = null)
	last_blocked = blocked
	if (..(target, blocked, def_zone)) // the hit zone has to reach the hit effects: headshots, head concussion, limb pain
		var/mob/living/L = target
		shake_camera(L, 3, 2)

/obj/item/projectile/bullet/attack_mob(mob/living/target_mob, distance, miss_modifier)
	last_blocked = 0
	if(penetrating > 0 && damage > 20 && prob(damage))
		mob_passthrough_check = 1
	else
		mob_passthrough_check = 0
	var/base_damage = damage
	if(anomaly_damage_mult != 1 && target_mob.SCP)
		damage *= anomaly_damage_mult
	. = ..()
	damage = base_damage

	// Armor that stops the round (65% or more blocked, the point where the hit is blunted to a bruise) also stops it going on through
	if(. == 1 && mob_passthrough_check && last_blocked >= 65)
		mob_passthrough_check = 0

	if(. == 1 && iscarbon(target_mob))
		damage *= 0.7 //squishy mobs absorb KE

/// Against walls, doors and machines a round hits with its damage plus half its armor penetration, so rifles chew through
/// cover faster than handguns and slugs.
/obj/item/projectile/bullet/get_structure_damage()
	. = ..()
	if(.)
		. += max(armor_penetration, 0) * 0.5

/obj/item/projectile/bullet/can_embed()
	//prevent embedding if the projectile is passing through the mob
	if(mob_passthrough_check)
		return 0
	return ..()

/obj/item/projectile/bullet/check_penetrate(atom/A)
	if(QDELETED(A) || !A.density) return 1 //if whatever it was got destroyed when we hit it, then I guess we can just keep going

	if(ismob(A))
		if(!mob_passthrough_check)
			return 0
		return 1

	var/chance = damage + max(armor_penetration, 0) * 0.5
	if(has_extension(A, /datum/extension/penetration))
		var/datum/extension/penetration/P = get_extension(A, /datum/extension/penetration)
		chance = P.PenetrationProbability(chance, damage, damage_type)

	if(prob(chance))
		if(A.opacity || istype(A, /obj/machinery/door)) // doors always say so, glass ones included
			//display a message so that people on the other side aren't so confused
			A.visible_message(SPAN_WARNING("\The [src] pierces through \the [A]!"))
		return 1

	return 0

//For projectiles that actually represent clouds of projectiles
/obj/item/projectile/bullet/pellet
	name = "shrapnel" //'shrapnel' sounds more dangerous (i.e. cooler) than 'pellet'
	damage = DAM_BULLET_SHRAP
	armor_damage = 10
	//icon_state = "bullet" //TODO: would be nice to have it's own icon state
	var/pellets = 6			//number of pellets
	var/range_step = 2		//projectile will lose a fragment each time it travels this distance. Can be a non-integer.
	var/base_spread = 90	//lower means the pellets spread more across body parts. If zero then this is considered a shrapnel explosion instead of a shrapnel cone
	var/spread_step = 10	//higher means the pellets spread more across body parts with distance
	/// Fired from a gun, the shell splits into one flying projectile per pellet. This many fly close together...
	var/core_pellets = 0
	/// ...fanned across this many degrees either side of the aim. Zero keeps the single round that rolls each pellet on what it hits (shrapnel).
	var/core_spread = 0
	/// The rest stray wider, alternating sides, between these angles. They can hit whoever is beside or behind the target.
	var/stray_spread_min = 0
	var/stray_spread_max = 0
	/// Damage falloff for the split pellets, in place of dropping pellets with range: list(distance, multiplier)
	var/list/split_falloff
	/// Shared by every pellet of one shell, so the target yelps once a shell rather than once a pellet
	var/list/flinched_by_shell

/obj/item/projectile/bullet/pellet/Bumped()
	. = ..()
	bumped = 0 //can hit all mobs in a tile. pellets is decremented inside attack_mob so this should be fine.

/obj/item/projectile/bullet/pellet/proc/get_pellets(distance)
	var/pellet_loss = round((distance - 1)/range_step) //pellets lost due to distance
	return max(pellets - pellet_loss, 1)

/obj/item/projectile/bullet/pellet/attack_mob(mob/living/target_mob, distance, miss_modifier)
	if (pellets < 0) return 1

	var/total_pellets = get_pellets(distance)
	var/spread = max(base_spread - (spread_step*distance), 0)

	//shrapnel explosions miss prone mobs with a chance that increases with distance
	var/prone_chance = 0
	if(!base_spread)
		prone_chance = max(spread_step*(distance - 2), 0)

	var/hits = 0
	for (var/i in 1 to total_pellets)
		if(target_mob.lying && target_mob != original && prob(prone_chance))
			continue

		//pellet hits spread out across different zones, but 'aim at' the targeted zone with higher probability
		//whether the pellet actually hits the def_zone or a different zone should still be determined by the parent using get_zone_with_miss_chance().
		var/old_zone = def_zone
		// Each pellet is its own projectile: one pellet's hit must not weaken the rest (bullet/attack_mob scales damage by 0.7 after a hit)
		var/pellet_damage = damage
		var/pellet_ap = armor_penetration
		var/pellet_agony = agony
		var/pellet_falloff = falloff_mult
		def_zone = ran_zone(def_zone, spread)
		if (..()) hits++
		def_zone = old_zone //restore the original zone the projectile was aimed at
		damage = pellet_damage
		armor_penetration = pellet_ap
		agony = pellet_agony
		falloff_mult = pellet_falloff

	pellets -= hits //each hit reduces the number of pellets left
	if (hits >= total_pellets || pellets <= 0)
		return 1
	return 0

/// A target on the shooter's own tile takes every pellet, not just one
/obj/item/projectile/bullet/pellet/fire(angle, atom/direct_target)
	if(!direct_target)
		return ..()
	for(var/i in 1 to pellets)
		var/old_zone = def_zone
		def_zone = ran_zone(def_zone, base_spread)
		if(!stopped_by_aura(direct_target, def_zone)) // each pellet meets the shield, as split pellets do in attack_mob()
			direct_target.bullet_act(src, def_zone)
		def_zone = old_zone
	on_impact(direct_target)
	qdel(src)

/obj/item/projectile/bullet/pellet/launch_from_gun(atom/target, target_zone, mob/user, params, Angle_override, forced_spread, obj/item/gun/launcher)
	if(!core_spread || pellets <= 1 || get_turf(target) == get_turf(src))
		return ..() // a target on the shooter's own tile still takes the whole shell at once, see fire()
	var/list/offsets = pellet_offsets(pellets)
	flinched_by_shell = list()
	if(split_falloff)
		damage_falloff = TRUE
		damage_falloff_list = split_falloff
	for(var/i in 2 to length(offsets))
		var/obj/item/projectile/bullet/pellet/P = new type(get_turf(src))
		copy_shot_to(P)
		P.launch(target, target_zone, user, params, null, offsets[i])
	pellets = 1
	return launch(target, target_zone, user, params, null, offsets[1])

/// Angles, in degrees off the aim, for each pellet of a split shell: the core first, then the strays
/obj/item/projectile/bullet/pellet/proc/pellet_offsets(count)
	. = list()
	var/core = min(core_pellets, count)
	for(var/i in 1 to core)
		. += ((i - 0.5) / core - 0.5) * 2 * core_spread + rand(-6, 6) / 10
	var/side = pick(-1, 1)
	for(var/i in 1 to (count - core))
		. += side * rand(stray_spread_min * 10, stray_spread_max * 10) / 10
		side = -side

/// What the gun set on this shell (point-blank damage, accuracy, dispersion, click point) carried to a pellet split from it
/obj/item/projectile/bullet/pellet/proc/copy_shot_to(obj/item/projectile/bullet/pellet/P)
	P.pellets = 1
	P.damage = damage
	P.armor_penetration = armor_penetration
	P.agony = agony
	P.hitchance_mod = hitchance_mod
	P.dispersion = dispersion
	P.silenced = silenced
	P.point_blank = point_blank
	P.shot_from = shot_from
	P.p_x = p_x
	P.p_y = p_y
	P.damage_falloff = damage_falloff
	P.damage_falloff_list = damage_falloff_list
	P.flinched_by_shell = flinched_by_shell
	P.muzzle_type = null // one muzzle flash for the shell

/obj/item/projectile/bullet/pellet/kinetic_hit_effects(mob/living/L, blocked, def_zone)
	if(flinched_by_shell && (L in flinched_by_shell))
		last_flinched = L // another pellet of this shell already made them yelp
	. = ..()
	if(flinched_by_shell && last_flinched == L)
		flinched_by_shell |= L

/obj/item/projectile/bullet/pellet/get_structure_damage()
	var/distance = get_dist(loc, starting)
	return ..() * get_pellets(distance)

/obj/item/projectile/bullet/pellet/Move()
	. = ..()

	//If this is a shrapnel explosion, allow mobs that are prone to get hit, too
	if(. && !base_spread && isturf(loc))
		for(var/mob/living/M in loc)
			if(M.lying || !M.CanPass(src, loc, 0.5, 0)) //Bump if lying or if we would normally Bump.
				if(Bump(M)) //Bump will make sure we don't hit a mob multiple times
					return

/* short-casing projectiles, like the kind used in pistols or SMGs */

/obj/item/projectile/bullet/pistol
	fire_sound = 'sounds/weapons/gunshot/gunshot_9mm.ogg'
	damage = DAM_BULLET_9MM
	armor_damage = 15
	armor_penetration = 0
	distance_falloff = 3

/obj/item/projectile/bullet/pistol/holdout
	damage = DAM_BULLET_9MM
	penetration_modifier = 1.2
	distance_falloff = 4

// .357 magnum from the magnum pistol and the carbine and every .357 box; a tier under the .44 at DAM_BULLET_44~
/obj/item/projectile/bullet/pistol/strong
	fire_sound = 'sounds/weapons/gunshot/gunshot_strong.ogg'
	damage = DAM_BULLET_357
	armor_damage = 25
	penetration_modifier = 0.8
	distance_falloff = 2.5
	armor_penetration = 8

/obj/item/projectile/bullet/pistol/rubber //"rubber" bullets
	name = "rubber bullet"
	damage_flags = DAM_BULLET // blunt: stopped by bullet armor, never cuts or pierces
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 5
	agony = 30
	embed = FALSE

/obj/item/projectile/bullet/pistol/rubber/holdout
	agony = 20

// Revolvers
/obj/item/projectile/bullet/revolver
	fire_sound = 'sounds/weapons/gunshot/revolver.ogg'
	damage = DAM_BULLET_357
	armor_damage = 25
	armor_penetration = 8
	distance_falloff = 3

/obj/item/projectile/bullet/revolver/rubber
	name = "rubber bullet"
	damage_flags = DAM_BULLET // blunt: stopped by bullet armor, never cuts or pierces
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 5
	armor_penetration = 0 // like every rubber round, rather than the revolver's
	agony = 40
	embed = FALSE

/obj/item/projectile/bullet/revolver/small
	fire_sound = 'sounds/weapons/gunshot/revolver_light.ogg'
	damage = DAM_BULLET_9MM
	armor_damage = 15
	armor_penetration = 0
	penetration_modifier = 1.2
	distance_falloff = 4

/obj/item/projectile/bullet/revolver/medium
	damage = DAM_BULLET_357
	armor_penetration = 8

/obj/item/projectile/bullet/revolver/heavy
	fire_sound = 'sounds/weapons/gunshot/revolver_heavy.ogg'
	damage = DAM_BULLET_454
	armor_damage = 30
	penetration_modifier = 0.8
	distance_falloff = 2.5
	armor_penetration = 12 // from the cartridge, not the role carrying it: a hotter .44 that gets through 45 and 50 vests, under every rifle

/// The O5 representative's revolver, enhanced for their protection, so the cartridge rule above does not bind it. It gets through armor
/// below 75 (Chaos Insurgency armor is 65) and hits anomalies half again as hard; against people it keeps the 42 damage cap.
/obj/item/projectile/bullet/revolver/heavy/enhanced
	armor_penetration = 33
	anomaly_damage_mult = 1.5

//4mm. Tiny, very low damage, does not embed, but has very high penetration. Only to be used for the experimental SMG.
/obj/item/projectile/bullet/flechette
	fire_sound = 'sounds/weapons/gunshot/smg.ogg'
	damage = DAM_BULLET_4MM
	armor_damage = 40
	penetrating = 1
	armor_penetration = 70
	embed = FALSE
	distance_falloff = 2

// Higher damage, less AP
/obj/item/projectile/bullet/flechette/hp
	fire_sound = 'sounds/weapons/gunshot/smg_alt.ogg'
	damage = DAM_BULLET_4MMHP
	armor_damage = 15
	armor_penetration = 20

/obj/item/projectile/bullet/blank
	invisibility = 101
	damage = DAM_BULLET_RUBBER
	armor_damage = 0
	embed = FALSE

/* Practice */

/obj/item/projectile/bullet/pistol/practice
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 5

/obj/item/projectile/bullet/pistol/ap
	damage = DAM_BULLET_9MM // full 9mm damage, so the AP load is never worse than ball
	armor_penetration = 12

/obj/item/projectile/bullet/pistol/hp
	damage = DAM_BULLET_10MMHM
	armor_damage = 10
	armor_penetration = -10 // hollow points flatten on armor

/obj/item/projectile/bullet/rifle/military/practice
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 5

/obj/item/projectile/bullet/shotgun/practice
	name = "practice"
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 5

/obj/item/projectile/bullet/rifle/a762/practice
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 5

/obj/item/projectile/bullet/pistol/cap
	name = "cap"
	invisibility = 101
	fire_sound = null
	damage_type = PAIN
	damage_flags = 0
	damage = 0
	armor_damage = 0
	nodamage = TRUE
	embed = FALSE

/obj/item/projectile/bullet/pistol/cap/Process()
	qdel(src)
	return PROCESS_KILL

/obj/item/projectile/bullet/rock //spess dust
	name = "micrometeor"
	icon_state = "rock"
	damage = 40
	armor_penetration = 25
	life_span = 255
	distance_falloff = 0

/obj/item/projectile/bullet/rock/New()
	icon_state = "rock[rand(1,3)]"
	pixel_x = rand(-10,10)
	pixel_y = rand(-10,10)
	..()

// Rocket launcher
/obj/item/projectile/bullet/rocket
	name = "missile"
	icon_state = "missile"
	fire_sound = 'sounds/weapons/gunshot/launcher.ogg'
	var/exp_devastation = -1
	var/exp_heavy_impact = 2
	var/exp_light_impact = 4

/obj/item/projectile/bullet/rocket/on_hit(atom/target, blocked = 0)
	var/turf/T = get_turf(target)
	if(T)
		explosion(T, exp_devastation, exp_heavy_impact, exp_light_impact)
	..()

/obj/item/projectile/bullet/rocket/heavy
	exp_devastation = 2
	exp_heavy_impact = 5
	exp_light_impact = 8

//////////////////////////Bullets////////////////

// Shot sounds from PR #1167 ("Big Gun Rework") are matched by calibre below.
// fire_sound lives on the projectile, so every gun that fires that ammo shares it.
// 5.45x39mm plays SFX_RIFLE_545_SHOT, which holds both the AK-12's and the AK-74's shot, since both rifles fire it.
// Suppressed shots come from the gun's sil_sound: 'vector45_shoot_sil.ogg' is the default and the FN FAL uses 'sa58/sa58_shoot_sil.ogg'.
// Nothing uses these PR #1167 shot sounds yet, because no projectile is unique to their gun:
//   'sounds/weapons/guns/m4a1/shoot.ogg'               (alternate M4A1 shot; 5.56 uses m4_adar_shoot.ogg)
//   'sounds/weapons/guns/mp5/mp5_shoot.ogg', 'sounds/weapons/guns/mp5/shoot.ogg'   (MP5 fires 9mm, shared with the pistols)
//   'sounds/weapons/guns/saiga12/shoot.ogg'            (Saiga-12 fires the same shells as every shotgun)
//   'sounds/weapons/guns/ak-74/ak74_shoot_grenade.ogg'   (no underbarrel grenade launcher yet)
//   'sounds/weapons/guns/ak12/shoot.ogg', 'sounds/weapons/guns/ak12/shoot_sil.ogg'   (no suppressor support yet)

/obj/item/projectile/bullet/pistol
	fire_sound = 'sounds/weapons/gunshot/gunshot_9mm.ogg'
	damage = DAM_BULLET_9MM //9mm, .38, etc
	armor_penetration = 0
	distance_falloff = 3

/obj/item/projectile/bullet/pistol/holdout
	damage = DAM_BULLET_9MM
	penetration_modifier = 1
	distance_falloff = 4

/obj/item/projectile/bullet/pistol/rubber
	name = "rubber bullet"
	damage = DAM_BULLET_RUBBER //Pistol rubber
	agony = 30
	embed = FALSE
	sharp = FALSE
	armor_penetration = 0
	damage_flags = DAM_BULLET // blunt: stopped by bullet armor, never cuts or pierces

/obj/item/projectile/bullet/pistol/rubber/holdout
	agony = 20

/obj/item/projectile/bullet/pistol/medium
	fire_sound = 'sounds/weapons/guns/pistol/m1911.ogg'
	damage = DAM_BULLET_45 //.45
	armor_damage = 20
	armor_penetration = 5

/obj/item/projectile/bullet/pistol/medium/ap
	damage = DAM_BULLET_45 //.45
	armor_penetration = 12

// .44 magnum for the mateba and Big Iron and the S&W Model 29; hits harder than the .357 so it gets the heavier revolver report~
/obj/item/projectile/bullet/pistol/medium/revolver
	fire_sound = 'sounds/weapons/gunshot/revolver.ogg'
	damage = DAM_BULLET_44
	armor_damage = 25
	armor_penetration = 8

/obj/item/projectile/bullet/pistol/vstrong //tacrevolver
	fire_sound = 'sounds/weapons/gunshot/gunshot_strong.ogg'
	damage = DAM_BULLET_500SW //.500 S&W Magnum
	armor_damage = 35
	armor_penetration = 14 // the heaviest handgun round: still below every rifle
	penetration_modifier = 1.2 // a wide, heavy bullet: more likely to lodge or open an artery

// .357 for the rhino and the MK27; same round and damage as its parent but with the revolver report~
/obj/item/projectile/bullet/pistol/strong/revolver
	fire_sound = 'sounds/weapons/guns/revolvers/fire_revolver1.ogg'

// 12.7x50mm; no gun or box fires it yet so it keeps the 40 damage it had before~
/obj/item/projectile/bullet/pistol/a127
	fire_sound = 'sounds/weapons/gunshot/gunshot_strong.ogg'
	damage = DAM_BULLET_127X50
	armor_damage = 30
	armor_penetration = 8
	penetration_modifier = 0.8
	distance_falloff = 2.5

// P90 SMG
/obj/item/projectile/bullet/a57
	fire_sound = 'sounds/weapons/guns/p90/shoot.ogg'
	damage = DAM_BULLET_10MM
	armor_damage = 20
	armor_penetration = 10
	distance_falloff = 3

/obj/item/projectile/bullet/a57/rubber
	damage = DAM_BULLET_RUBBER
	armor_damage = 5
	armor_penetration = 0
	agony = 15 // 50 rounds and full auto: on an unarmored target a first burst hurts and slows, a second disarms and knocks down
	embed = 0
	sharp = 0
	damage_flags = DAM_BULLET // blunt: projectiles take their flags from damage_flags, not from sharp

/obj/item/projectile/bullet/a57/hollowpoint
	damage = DAM_BULLET_10MMHM //10mm hollowpoint
	armor_penetration = 0
	embed = 1

/obj/item/projectile/bullet/a57/ap
	damage = DAM_BULLET_10MM
	armor_penetration = 14

/obj/item/projectile/bullet/a57/silver
	damage = DAM_BULLET_10MMSILVER
	armor_penetration = 10

/* shotgun projectiles */

/obj/item/projectile/bullet/shotgun
	name = "slug"
	fire_sound = 'sounds/weapons/guns/shotguns/shoot.ogg'
	damage = DAM_BULLET_12G_SLUG
	armor_damage = 150
	armor_penetration = 5 // soft lead: built to stop an unarmored target, not to defeat armor
	concussion = 1 // all of what armor stops still lands as blunt trauma

/obj/item/projectile/bullet/shotgun/beanbag		//because beanbags are not bullets
	name = "beanbag"
	damage = DAM_BULLET_HEAVY_RUBBER
	armor_damage = 10
	agony = 70
	embed = FALSE
	sharp = FALSE
	armor_penetration = 0
	distance_falloff = 3
	damage_flags = DAM_BULLET // blunt: projectiles take their flags from damage_flags, not from sharp


//Should do about 80 damage at 1 tile distance (adjacent), and 50 damage at 3 tiles distance.
//Overall less damage than slugs in exchange for more damage at very close range and more embedding
/obj/item/projectile/bullet/pellet/shotgun
	name = "shrapnel"
	fire_sound = 'sounds/weapons/guns/shotguns/shoot.ogg'
	// Six 16-damage pellets instead of nine: 96 a shell at point blank, so one shell no longer knocks someone out under the
	// limb-health port and two do. Pellets no longer weaken each other (see pellet/attack_mob), so all of it lands.
	// Fired from a gun, the six pellets fly as six projectiles: four close together within 5 degrees of the aim, two straying
	// 8 to 13 degrees out either side. On average a target takes 6 pellets at 1 tile, 5.5 at 2, 4.8 at 3, 4.1 at 4, 3.7 at 5
	// and 3.4 at 6, and from 7 tiles each pellet does 70% (50% from 9), close to the old 96/80/64/48/32 curve.
	// range_step still applies when the shell is not split (a target on the shooter's own tile, or fired by something else).
	damage = DAM_BULLET_12G_PELLET
	armor_damage = 25 // six pellets tear up armor as much as a slug
	pellets = 6
	range_step = 1.5
	spread_step = 10
	core_pellets = 4
	core_spread = 5
	stray_spread_min = 8
	stray_spread_max = 13
	split_falloff = list(list(7, 0.7), list(9, 0.5))
	concussion = 0.75 // armor that stops a pellet still takes most of it as a blow, pain anywhere, blur and confusion on the head

/obj/item/projectile/bullet/pellet/shotgun/rubbershot
	name = "rubbershot"
	damage = DAM_BULLET_RUBBER
	armor_damage = 5
	pellets = 8
	range_step = 1
	spread_step = 10
	agony = 25
	embed = 0
	sharp = 0
	damage_flags = DAM_BULLET // blunt: projectiles take their flags from damage_flags, not from sharp

/* "Rifle" rounds */

/obj/item/projectile/bullet/rifle
	fire_sound = 'sounds/weapons/gunshot/gunshot3.ogg'
	damage = DAM_BULLET_5MMR
	armor_damage = 60
	armor_penetration = 25
	penetration_modifier = 1.5
	penetrating = 1
	distance_falloff = 1.5

/obj/item/projectile/bullet/rifle/a556
	fire_sound = 'sounds/weapons/guns/m4a1/m4_adar_shoot.ogg'
	damage = DAM_BULLET_A556X45
	armor_penetration = 17

/obj/item/projectile/bullet/rifle/a545
	fire_sound = SFX_RIFLE_545_SHOT
	damage = DAM_BULLET_A545X39
	armor_penetration = 17

/obj/item/projectile/bullet/rifle/a762
	fire_sound = 'sounds/weapons/guns/ak12/ak12_shoot.ogg'
	damage = DAM_BULLET_A762X39
	armor_damage = 65
	armor_penetration = 15

/obj/item/projectile/bullet/rifle/a762x54
	fire_sound = 'sounds/weapons/gunshot/gunshot2.ogg'
	damage = DAM_BULLET_A762X54
	armor_damage = 85
	armor_penetration = 28

/obj/item/projectile/bullet/rifle/a762nato
	fire_sound = 'sounds/weapons/guns/sa58/sa58_shoot.ogg'
	damage = DAM_BULLET_A762X51
	armor_damage = 85
	armor_penetration = 28

/obj/item/projectile/bullet/rifle/a145
	fire_sound = 'sounds/weapons/gunshot/sniper.ogg'
	damage = DAM_BULLET_145
	armor_damage = 200
	stun = 3
	weaken = 3
	penetrating = 5
	armor_penetration = 100
	hitscan = 1 //so the PTR isn't useless as a sniper weapon
	penetration_modifier = 1.25

/obj/item/projectile/bullet/rifle/a145/apds
	damage = DAM_BULLET_145_APDS
	penetrating = 6
	armor_penetration = 120
	penetration_modifier = 1.5

/obj/item/projectile/bullet/blank
	invisibility = 101
	damage = DAM_BULLET_RUBBER
	embed = 0

/* "Rifle" rounds */

/obj/item/projectile/bullet/rifle/military
	fire_sound = 'sounds/weapons/gunshot/gunshot2.ogg'
	damage = DAM_BULLET_7MMR
	armor_damage = 75
	armor_penetration = 40
	penetration_modifier = 1

/obj/item/projectile/bullet/rifle/t12
	fire_sound = 'sounds/weapons/guns/t12/fire1.ogg'
	damage = DAM_BULLET_10X24 // If you buff the damage I will murder you, it is meant to have high AP low damage
	armor_penetration = 85
	anomaly_damage_mult = 1.5 // a "thaumaturgically"/anomaly treated round, issued only to Alpha-1: people still take 22, anomalies 33

/obj/item/projectile/bullet/rifle/m16
	fire_sound = 'sounds/weapons/gunshot/m16.ogg'
	damage = DAM_BULLET_A556X45NPC

/obj/item/projectile/bullet/rifle/shell
	fire_sound = 'sounds/weapons/gunshot/sniper.ogg'
	damage = DAM_BULLET_15MMR
	armor_damage = 200
	stun = 3
	weaken = 3
	penetrating = 3
	armor_penetration = 100
	penetration_modifier = 1.2
	distance_falloff = 0.5

/obj/item/projectile/bullet/rifle/shell/apds
	damage = DAM_BULLET_15MMR_APDS
	penetrating = 5
	armor_penetration = 100
	penetration_modifier = 1.5

/* Practice */
