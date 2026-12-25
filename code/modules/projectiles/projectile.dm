//Amount of time in deciseconds to wait before deleting all drawn segments of a projectile.
#define SEGMENT_DELETION_DELAY 5
#define MUZZLE_EFFECT_PIXEL_INCREMENT 16
//Spawn the hitscan glow light (an invislight atom + light_source) once every N
//tiles travelled instead of on every tile. Reduces GC/lighting churn from
//continuously-firing beams without a visible gap (light radius is >= 2 tiles).
#define HITSCAN_LIGHT_TILE_STRIDE 3

/obj/item/projectile
	name = "projectile"
	icon = 'icons/obj/projectiles.dmi'
	icon_state = "bullet"
	density = TRUE
	acid_resistance = -1
	anchored = TRUE //There's a reason this is here, Mport. God fucking damn it -Agouri. Find&Fix by Pete. The reason this is here is to stop the curving of emitter shots.
	pass_flags = PASS_FLAG_TABLE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	randpixel = 0
	var/bumped = 0		//Prevents it from hitting more than one guy at once
	var/def_zone = ""	//Aiming at
	var/mob/firer = null//Who shot it
	var/silenced = FALSE	//Attack message
	var/yo = null
	var/xo = null
	var/current = null
	var/shot_from = "" // name of the object which shot us
	var/atom/original = null // the target clicked (not necessarily where the projectile is headed). Should probably be renamed to 'target' or something.
	var/turf/starting = null // the projectile's starting turf
	var/list/permutated = list() // we've passed through these atoms, don't try to hit them again
	var/list/segments = list() //For hitscan projectiles with tracers.

	var/p_x = 16
	var/p_y = 16 // the pixel location of the tile that the player clicked. Default is the center

	var/hitchance_mod = 0
	var/dispersion = 0.0
	var/distance_falloff = 2  //multiplier, higher value means accuracy drops faster with distance
	var/damage_falloff = FALSE
	/// List(Distance, Multiplier), intended to represent short / medium / long ranges. Uses default of 1 for anything lower than the first value.
	var/damage_falloff_list = list(
		list(4, 0.9),
		list(6, 0.8),
		list(8, 0.7)
	)

	var/damage = 10
	var/damage_type = BRUTE //BRUTE, BURN, TOX, OXY, CLONE, ELECTROCUTE are the only things that should be in here, Try not to use PAIN as it doesn't go through stun_effect_act
	// wear this puts on the armor it hits, same as its damage when null
	var/armor_damage
	var/nodamage = FALSE //Determines if the projectile will skip any damage inflictions
	var/damage_flags = DAM_BULLET
	var/projectile_type = /obj/item/projectile
	var/penetrating = 0 //If greater than zero, the projectile will pass through dense objects as specified by on_penetrate()
	var/life_span = 50 //This will de-increment every process(). When 0, it will delete the projectile.
		//Effects
	var/stun = 0
	var/weaken = 0
	var/paralyze = 0
	var/irradiate = 0
	var/stutter = 0
	var/eyeblur = 0
	var/agony = 0
	var/embed = FALSE // whether or not the projectile can embed itself in the mob
	var/penetration_modifier = 0.2 //How much internal damage this projectile can deal, as a multiplier.
	/// TRUE for physical rounds (bullets, pellets, beanbags): their stun and pain are stopped by body armor, not by electrical insulation
	var/kinetic = FALSE
	/// Share of the damage that armor absorbs which still lands as blunt trauma: pain on the limb, plus blur and confusion on the head
	var/concussion = 0
	/// Damage falloff multiplier already applied, so falloff never stacks when the projectile is checked again (pellets, passing through)
	var/tmp/falloff_mult = 1
	/// Last mob that blurted out a pained sound from this projectile, so a shotgun shell makes them yelp once rather than per pellet
	var/tmp/mob/last_flinched
	/// Fired point blank (set in /obj/item/gun/proc/process_point_blank()): a round that gets through to the head drops the target
	var/tmp/point_blank = FALSE

	var/step_delay = 1	// the delay between iterations if not a hitscan projectile

	// effect types to be used
	var/muzzle_type
	var/tracer_type
	var/impact_type

	var/fire_sound
	var/miss_sounds
	var/ricochet_sounds
	var/list/impact_sounds	//for different categories, IMPACT_MEAT etc
	var/shrapnel_type = /obj/item/material/shard/shrapnel

	var/vacuum_traversal = 1 //Determines if the projectile can exist in vacuum, if false, the projectile will be deleted if it enters vacuum.

//Movement parameters
	var/speed = 0.4		//Amount of deciseconds it takes for projectile to travel
	var/pixel_speed = 33	//pixels per move - DO NOT FUCK WITH THIS UNLESS YOU ABSOLUTELY KNOW WHAT YOU ARE DOING OR UNEXPECTED THINGS /WILL/ HAPPEN!
	var/Angle = 0
	var/original_Angle = 0		//Angle at firing
	var/nondirectional_sprite = FALSE //Set TRUE to prevent projectiles from having their sprites rotated based on firing Angle
	var/forcedodge = FALSE		//to pass through everything
	var/ignore_source_check = FALSE

	//Fired processing vars
	var/fired = FALSE	//Have we been fired yet
	var/paused = FALSE	//for suspending the projectile midair
	var/last_projectile_move = 0
	var/last_process = 0
	var/time_offset = 0
	var/datum/point/vector/trajectory
	var/trajectory_ignore_forcemove = FALSE	//instructs forceMove to NOT reset our trajectory to the new location!
	var/range = 50 //This will de-increment every step. When 0, it will deletze the projectile.

	//Hitscan
	var/hitscan = FALSE		//Whether this is hitscan. If it is, speed is basically ignored.
	var/list/beam_segments	//assoc list of datum/point or datum/point/vector, start = end. Used for hitscan effect generation.
	var/datum/point/beam_index
	var/turf/hitscan_last	//last turf touched during hitscanning.
	/// Counts tiles crossed during hitscanning so the per-tile glow light (the
	/// main GC/lighting churn for continuously-firing beams like emitters and
	/// gyrotrons) is only spawned every HITSCAN_LIGHT_TILE_STRIDE tiles.
	var/hitscan_tiles_crossed = 0

/obj/item/projectile/Initialize()
	damtype = damage_type //TODO unify these vars properly
	if(!hitscan)
		animate_movement = SLIDE_STEPS
	else animate_movement = NO_STEPS
	. = ..()

/obj/item/projectile/damage_flags()
	return damage_flags

//TODO: make it so this is called more reliably, instead of sometimes by bullet_act() and sometimes not
/// blocked is the percentage (0 to 100) of the hit that armor stopped
/obj/item/projectile/proc/on_hit(atom/target, blocked = 0, def_zone = null)
	if(blocked >= 100)		return FALSE //Full block
	if(!isliving(target))	return FALSE
	if(isanimal(target))	return FALSE

	var/mob/living/L = target
	var/through = blocked_mult(blocked) // share of the hit that got past armor

	L.adjust_eye_blur(eyeblur * through)
	L.adjust_stutter(stutter * through)

	L.apply_effects(stun = 0, weaken = weaken, paralyze = paralyze, agony = 0, blocked = blocked)
	if(kinetic)
		kinetic_hit_effects(L, blocked, def_zone)
	else
		L.stun_effect_act(stun, agony, def_zone, src)
	//radiation protection is handled separately from other armour types.
	L.apply_damage(irradiate, IRRADIATE, damage_flags = DAM_DISPERSED)

	return TRUE

// how much wear this round puts on armor
/obj/item/projectile/proc/get_armor_wear()
	return isnull(armor_damage) ? damage : armor_damage

/// Stun, pain and blunt trauma from a physical round. Body armor decides how much gets through, as it does for the damage.
/obj/item/projectile/proc/kinetic_hit_effects(mob/living/L, blocked, def_zone)
	var/stun_through = stun * blocked_mult(blocked)
	var/agony_through = agony
	if(agony) // a strong blow still lands through armor, a weak one barely does
		agony_through = agony * (1 - L.get_blocked_ratio(def_zone, BRUTE, damage_flags, armor_penetration, agony))
	var/absorbed = 0
	if(concussion && damage && blocked)
		absorbed = damage * blocked / 100
		agony_through += absorbed * concussion
	L.stun_effect_act(stun_through, agony_through, def_zone, src, TRUE)
	if(absorbed && check_zone(def_zone) == BP_HEAD)
		L.adjust_eye_blur((absorbed / 10) SECONDS)
		L.adjust_confusion((absorbed / 10) SECONDS)

	if(nodamage || !ishuman(L) || L.stat == DEAD)
		return
	var/mob/living/carbon/human/H = L
	// a slug at arm's length staggers whoever it hits, armored or not, someone already stunned is not stunned again
	if(point_blank && concussion >= 1 && damage >= 30 && !H.stunned)
		H.Stun(1)
		H.visible_message(SPAN_WARNING("\The [H] staggers from the blow!"), SPAN_DANGER("The blow staggers you!"))
	var/dealt = damage * blocked_mult(blocked)
	if(H.species.headshot_brain_mult && dealt > 0 && check_zone(def_zone) == BP_HEAD) // zombies and SCP-049-2: aim for the head
		var/obj/item/organ/internal/brain/brain = H.internal_organs_by_name[BP_BRAIN]
		if(brain && !(brain.status & ORGAN_DEAD))
			brain.take_internal_damage(dealt * H.species.headshot_brain_mult)
	// A gun pressed to the head drops them where they stand, unless a helmet blunted the round
	if(point_blank && dealt >= 15 && blocked < 65 && check_zone(def_zone) == BP_HEAD && H.stat == CONSCIOUS && !H.lying)
		H.visible_message(SPAN_DANGER("\The [H] drops from the shot to the head!"), SPAN_DANGER("The shot to your head causes you to collapse!"))
		H.Weaken(3)
	if(dealt > 10 && H.stat == CONSCIOUS && last_flinched != H) // as a melee hit does
		last_flinched = H
		INVOKE_ASYNC(H, TYPE_PROC_REF(/mob/living/carbon/human, forcesay), GLOB.hit_appends) // reads the input bar, which can sleep
	if(dealt >= 5 && H.can_feel_pain())
		H.traumatize(TRAUMA_PHYSICAL, dealt * 0.15)

/// Flash and ping where a physical round strikes a wall, window or machine, placed at the click point as IS12-Warfare does
/obj/item/projectile/proc/impact_effects(atom/A, ping = TRUE)
	var/turf/T = get_turf(A)
	if(!T || !kinetic || damage <= 0)
		return
	new /obj/effect/temp_visual/bullet_impact(T, clamp(p_x - 16 + rand(-6, 6), -12, 12), clamp(p_y - 16 + rand(-6, 6), -12, 12))
	if(ping)
		playsound(T, pick(SOUNDS_BULLET_METAL), silenced ? 10 : vol_by_damage() * 0.5, TRUE)

/// Dent or bullet hole from a round, scorch from a laser. A wall keeps at most three, on one mark object, so firefights don't pile up objects.
/obj/item/projectile/proc/leave_mark(turf/T)
	var/mark_state
	if(kinetic && damage > 0)
		mark_state = get_structure_damage() >= 40 ? "bhole" : "dent"
	else if(damage_type == BURN && (damage_flags & DAM_LASER) && damage > 0)
		mark_state = damage >= 20 ? "scorch" : "light_scorch"
	if(!mark_state || !istype(T))
		return
	// The mark sprites sit in the bottom-left corner of the icon, centred a pixel in, so offsetting by the click point puts them under the cursor
	var/mark_x = clamp(p_x + rand(-6, 6), 2, 30) - 1
	var/mark_y = clamp(p_y + rand(-6, 6), 2, 30) - 1
	var/mark_dir = mark_state == "scorch" ? pick(GLOB.cardinal) : SOUTH
	var/obj/effect/overlay/bmark/mark = locate() in T
	if(!mark)
		mark = new(T)
		mark.icon_state = mark_state
		mark.setDir(mark_dir)
		mark.pixel_x = mark_x
		mark.pixel_y = mark_y
	else if(length(mark.overlays) < 2)
		var/image/I = image(mark.icon, mark_state, dir = mark_dir)
		I.pixel_x = mark_x - mark.pixel_x
		I.pixel_y = mark_y - mark.pixel_y
		mark.overlays += I

//called when the projectile stops flying because it collided with something
/obj/item/projectile/proc/on_impact(atom/A)
	if(damage && damage_type == BURN)
		var/turf/T = get_turf(A)
		if(T)
			T.hotspot_expose(700, 5)

//Checks if the projectile is eligible for embedding. Not that it necessarily will.
/obj/item/projectile/can_embed()
	//embed must be enabled and damage type must be brute
	if(!embed || damage_type != BRUTE)
		return FALSE
	return TRUE

/obj/item/projectile/proc/get_structure_damage()
	if(damage_type == BRUTE || damage_type == BURN)
		return damage
	return FALSE

//return TRUE if the projectile should be allowed to pass through after all, FALSE if not.
/obj/item/projectile/proc/check_penetrate(atom/A)
	return TRUE

//called to launch a projectile
/obj/item/projectile/proc/launch(atom/target, target_zone, mob/user, params, Angle_override, forced_spread = 0)
	original = target
	def_zone = check_zone(target_zone)
	firer = user
	var/direct_target
	if(get_turf(target) == get_turf(src))
		direct_target = target
	preparePixelProjectile(target, user? user : get_turf(src), params, forced_spread)
	return fire(Angle_override, direct_target)

//called to launch a projectile from a gun
/obj/item/projectile/proc/launch_from_gun(atom/target, target_zone, mob/user, params, Angle_override, forced_spread, obj/item/gun/launcher)
	return launch(target, target_zone, user, params)

//sets the click point of the projectile using mouse input params
/obj/item/projectile/proc/set_clickpoint(params)
	var/list/mouse_control = params2list(params)
	if(mouse_control["icon-x"])
		p_x = text2num(mouse_control["icon-x"])
	if(mouse_control["icon-y"])
		p_y = text2num(mouse_control["icon-y"])

	//randomize clickpoint a bit based on dispersion
	if(dispersion)
		var/radius = round((dispersion*0.443)*world.icon_size*0.8) //0.443 = sqrt(pi)/4 = 2a, where a is the side length of a square that shares the same area as a circle with diameter = dispersion
		p_x = between(0, p_x + rand(-radius, radius), world.icon_size)
		p_y = between(0, p_y + rand(-radius, radius), world.icon_size)

//Used to change the direction of the projectile in flight.
/obj/item/projectile/proc/redirect(new_x, new_y, atom/starting_loc, mob/new_firer=null, is_ricochet = FALSE)
	var/turf/starting_turf = get_turf(src)
	var/turf/new_target = locate(new_x, new_y, src.z)

	original = new_target
	if(new_firer)
		firer = src
	var/new_Angle = Atan2(starting_turf, new_target)
	if(is_ricochet) // Add some dispersion.
		new_Angle += (rand(-5,5) * 5)
	setAngle(new_Angle)

/// TRUE if an aura on the target stopped this projectile; a personal shield for example~
/// asked before bullet_act() on every path that hits a mob; i.e; attack_mob() for a round that flew and fire() for a target on the shooter's own tile~
/obj/item/projectile/proc/stopped_by_aura(atom/target, zone)
	if(!isliving(target))
		return FALSE
	var/mob/living/L = target
	return !L.aura_check(AURA_TYPE_BULLET, src, zone)

//Called when the projectile intercepts a mob. Returns 1 if the projectile hit the mob, 0 if it missed and should keep flying.
/obj/item/projectile/proc/attack_mob(mob/living/target_mob, distance, special_miss_modifier=0)
	if(!istype(target_mob))
		return

	if(firer && firer.skill_check(SKILL_WEAPONS,SKILL_BASIC))
		special_miss_modifier -= 5 * firer.get_skill_value(SKILL_WEAPONS) // 5% per level, maximum of 25%

	//roll to-hit
	var/miss_modifier = max(distance_falloff*(distance*2) - hitchance_mod + special_miss_modifier, -30)
	//makes moving targets harder to hit, and stationary easier to hit
	var/movement_mod = min(5, (world.time - target_mob.l_move_time) - 10)

	if(damage_falloff)
		var/damage_mod = 1
		for(var/list/entry as anything in damage_falloff_list)
			if(entry[1] > distance)
				break
			damage_mod = entry[2]
		// Rescale from the multiplier already applied, so checking this projectile again (pellets, passing through a mob) does not stack the falloff
		var/rescale = damage_mod / falloff_mult
		falloff_mult = damage_mod
		damage *= rescale
		armor_penetration *= rescale
		agony *= rescale
	//running in a straight line isnt as helpful tho
	if(movement_mod < 0)
		if(target_mob.last_move == get_dir(firer, target_mob))
			movement_mod *= 0.25
		else if(target_mob.last_move == get_dir(target_mob,firer))
			movement_mod *= 0.5
	miss_modifier -= movement_mod
	var/hit_zone = get_zone_with_miss_chance(def_zone, target_mob, miss_modifier, ranged_attack=(distance > 1 || original != target_mob)) //if the projectile hits a target we weren't originally aiming at then retain the chance to miss

	var/result = PROJECTILE_FORCE_MISS
	if(hit_zone)
		def_zone = hit_zone //set def_zone, so if the projectile ends up hitting someone else later (to be implemented), it is more likely to hit the same part
		if(stopped_by_aura(target_mob, def_zone))
			return TRUE
		result = target_mob.bullet_act(src, def_zone)

	if(result == PROJECTILE_FORCE_MISS)
		if(!silenced)
			target_mob.visible_message(SPAN_NOTICE("\The [src] misses [target_mob] narrowly!"))
			if(LAZYLEN(miss_sounds))
				playsound(target_mob.loc, pick(miss_sounds), 60, 1)
		return FALSE

	//hit messages
	if(silenced)
		to_chat(target_mob, SPAN_DANGER("You've been hit in the [parse_zone(def_zone)] by \the [src]!"))
	else
		target_mob.visible_message(SPAN_DANGER("\The [target_mob] is hit by \the [src] in the [parse_zone(def_zone)]!"))//X has fired Y is now given by the guns so you cant tell who shot you if you could not see the shooter

	//admin logs
	if(!no_attack_log)
		if(istype(firer, /mob))

			var/attacker_message = "shot with \a [src.type]"
			var/victim_message = "shot with \a [src.type]"
			var/admin_message = "shot (\a [src.type])"

			admin_attack_log(firer, target_mob, attacker_message, victim_message, admin_message)
		else
			admin_victim_log(target_mob, "was shot by an <b>UNKNOWN SUBJECT (No longer exists)</b> using \a [src]")

	//sometimes bullet_act() will want the projectile to continue flying
	if (result == PROJECTILE_CONTINUE)
		return FALSE

	return TRUE

/obj/item/projectile/Bump(atom/A as mob|obj|turf|area, forced=0)
	if(QDELETED(src)) // a round that has already stopped hits nothing else
		return FALSE

	if(A == src)
		return FALSE //no

	if(A == firer)
		forceMove(A.loc)
		return FALSE //cannot shoot yourself

	if((bumped && !forced) || (A in permutated))
		return FALSE

	var/passthrough = FALSE //if the projectile should continue flying
	var/distance = get_dist(starting,loc)

	bumped = TRUE
	if(ismob(A))
		var/mob/M = A
		if(istype(A, /mob/living))
			//if they have a neck grab on someone, that person gets hit instead
			var/obj/item/grab/G = locate() in M
			if(G?.shield_assailant())
				visible_message(SPAN_DANGER("\The [M] uses [G.affecting] as a shield!"))
				if(Bump(G.affecting, forced=1))
					return //If Bump() returns 0 (keep going) then we continue on to attack M.

			passthrough = !attack_mob(M, distance)
		else
			passthrough = TRUE //so ghosts don't stop bullets
	else
		passthrough = (A.bullet_act(src, def_zone) == PROJECTILE_CONTINUE) //backwards compatibility
		if(isturf(A))
			for(var/obj/O in A)
				O.bullet_act(src)
			for(var/mob/living/M in A)
				attack_mob(M, distance)

	//penetrating projectiles can pass through things that otherwise would not let them
	if(!passthrough && penetrating > 0)
		if(check_penetrate(A))
			passthrough = 1
		penetrating--

	//the bullet passes through a dense object!
	if(passthrough)
		//move ourselves onto A so we can continue on our way.
		var/turf/T = get_turf(A)
		if(T)
			forceMove(T)
		permutated.Add(A)
		bumped = 0 //reset bumped variable!
		return 0

	//stop flying
	on_impact(A)

	set_density(0)
	set_invisibility(101)

	qdel(src)
	return 1

/obj/item/projectile/ex_act()
	return //explosions probably shouldn't delete projectiles

/obj/item/projectile/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	return TRUE

/obj/item/projectile/can_fall(anchor_bypass = FALSE, turf/location_override = loc)
	if(!fired || hitscan)
		return FALSE
	var/turf/below = location_override ? GetBelow(location_override) : GetBelow(src)
	if(!below || isspaceturf(below))
		return FALSE
	return TRUE

/obj/item/projectile/handle_fall(turf/landing)
	forceMove(landing)
	handle_fall_effect(landing)

/obj/item/projectile/handle_fall_effect(turf/landing)
	if(!isturf(landing))
		return
	if(istype(landing, /turf/simulated/open))
		fall()
		return
	bumped = 0
	for(var/mob/living/M in landing)
		if(M == firer)
			continue
		if(Bump(M))
			return
	for(var/obj/O in landing)
		if(O.density && !(O in permutated))
			if(Bump(O))
				return

/obj/item/projectile/proc/before_move()
	return

/obj/item/projectile/proc/after_move()
	if(!hitscan || !tracer_type)
		return
	hitscan_tiles_crossed++
	// The visible beam is drawn by the tracer sprite (a single segment per
	// shot); this invislight atom exists only to throw the beam's light glow,
	// and each one carries a /datum/light_source. Spawning it on every tile is
	// by far the largest source of hard-deleted effect atoms + light datums for
	// rapid-fire hitscan beams (containment emitters, gyrotrons, RUST). The
	// light has a radius of at least 2, so staggering it leaves no visible gap
	// while roughly halving the churn.
	if(hitscan_tiles_crossed % HITSCAN_LIGHT_TILE_STRIDE != 0)
		return
	if(locate(/obj/effect/projectile) in loc)
		return
	var/obj/effect/projectile/invislight/light = new
	light.forceMove(loc)
	light.copy_from(tracer_type)
	QDEL_IN(light, 3)

/obj/item/projectile/after_wounding(obj/item/organ/external/organ, datum/wound/wound)
	//Check if we even broke skin in first place
	if(!wound || !(wound.damage_type == CUT || wound.damage_type == PIERCE))
		return
	//Check if we can do nasty stuff inside
	if(!can_embed() || (organ.species.species_flags & SPECIES_FLAG_NO_EMBED))
		return
	//Embed or sever artery
	var/damage_prob = 0.5 * wound.damage * penetration_modifier
	if(prob(damage_prob))
		var/obj/item/shrapnel = get_shrapnel()
		if(shrapnel)
			shrapnel.forceMove(organ)
			organ.embed(shrapnel)
	else if(prob(2 * damage_prob))
		organ.sever_artery()

	organ.owner.projectile_hit_bloody(src, wound.damage*5, null, organ)

/obj/item/projectile/proc/get_shrapnel()
	if(shrapnel_type)
		var/obj/item/SP = new shrapnel_type()
		SP.SetName((name != "shrapnel")? "[name] shrapnel" : "shrapnel")
		SP.desc += " It looks like it was fired from \the [shot_from]."
		return SP

/obj/item/projectile/proc/old_style_target(atom/target, atom/source)
	if(!source)
		source = get_turf(src)
	setAngle(get_projectile_angle(source, target))

/obj/item/projectile/proc/fire(angle, atom/direct_target)
	//If no Angle needs to resolve it from xo/yo!
	if(direct_target)
		if(!stopped_by_aura(direct_target, def_zone))
			direct_target.bullet_act(src, def_zone)
		on_impact(direct_target)
		qdel(src)
		return
	if(isnum(Angle))
		setAngle(Angle)
	// trajectory dispersion
	var/turf/starting = get_turf(src)
	if(!starting)
		return
	if(isnull(Angle))	//Try to resolve through offsets if there's no Angle set.
		if(isnull(xo) || isnull(yo))
			crash_with("WARNING: Projectile [type] deleted due to being unable to resolve a target after Angle was null!")
			qdel(src)
			return
		var/turf/target = locate(Clamp(starting + xo, 1, world.maxx), Clamp(starting + yo, 1, world.maxy), starting.z)
		setAngle(get_projectile_angle(src, target))
	if(dispersion)
		var/DeviationAngle = (dispersion * 15)
		setAngle(Angle + rand(-DeviationAngle, DeviationAngle))
	original_Angle = Angle
	if(!nondirectional_sprite)
		var/matrix/M = new
		M.Turn(Angle)
		transform = M
	trajectory = new(starting.x, starting.y, starting.z, 0, 0, Angle, pixel_speed)
	last_projectile_move = world.time
	fired = TRUE
	if(hitscan)
		return process_hitscan()

	if(muzzle_type)
		var/atom/movable/thing = new muzzle_type
		update_effect(thing)
		thing.forceMove(starting)
		thing.pixel_x = trajectory.return_px() + (trajectory.mpx * 0.5)
		thing.pixel_y = trajectory.return_py() + (trajectory.mpy * 0.5)
		var/matrix/M = new
		M.Turn(Angle)
		thing.transform = M
		QDEL_IN(thing, 3)

	if(!is_processing)
		START_PROCESSING(SSprojectiles, src)
	pixel_move(1)	//move it now!

/obj/item/projectile/proc/preparePixelProjectile(atom/target, atom/source, params, Angle_offset = 0)
	var/turf/curloc = get_turf(source)
	var/turf/targloc = get_turf(target)
	forceMove(curloc)
	starting = curloc
	original = target

	var/list/calculated = list(null,null,null)
	if(isliving(source) && params)
		calculated = calculate_projectile_Angle_and_pixel_offsets(source, target, params2list(params))
		p_x = calculated[2]
		p_y = calculated[3]
		setAngle(calculated[1])

	else if(targloc && curloc)
		yo = targloc.y - curloc.y
		xo = targloc.x - curloc.x
		setAngle(get_projectile_angle(src, targloc))
	else
		crash_with("WARNING: Projectile [type] fired without either mouse parameters, or a target atom to aim at!")
		qdel(src)
	if(Angle_offset)
		setAngle(Angle + Angle_offset)

/obj/item/projectile/Crossed(atom/movable/AM) //A mob moving on a tile with a projectile is hit by it.
	..()
	if(isliving(AM) && (AM.density || AM == original) && !(pass_flags & PASS_FLAG_MOB))
		Bump(AM)

/obj/item/projectile/proc/pixel_move(moves, trajectory_multiplier = 1, hitscanning = FALSE)
	if(!loc || !trajectory)
		if(!QDELETED(src))
			if(loc)
				on_impact(loc)
			qdel(src)
		return
	last_projectile_move = world.time
	if(!nondirectional_sprite && !hitscanning)
		var/matrix/M = new
		M.Turn(Angle)
		transform = M
	trajectory.increment(trajectory_multiplier)
	var/turf/T = trajectory.return_turf()
	if(T.z != loc.z)
		before_move()
		before_z_change(loc, T)
		trajectory_ignore_forcemove = TRUE
		forceMove(T)
		trajectory_ignore_forcemove = FALSE
		after_move()
		if(QDELETED(src) || !trajectory) // hit something on the way and stopped; Destroy() has dropped the trajectory
			return
		if(!hitscanning)
			pixel_x = trajectory.return_px()
			pixel_y = trajectory.return_py()
	else
		before_move()
		step_along(T)
		after_move()
		if(QDELETED(src) || !trajectory) // hit something on the way and stopped; Destroy() has dropped the trajectory
			return
		if(!hitscanning)
			pixel_x = trajectory.return_px() - trajectory.mpx * trajectory_multiplier
			pixel_y = trajectory.return_py() - trajectory.mpy * trajectory_multiplier
	if(!hitscanning)
		animate(src, pixel_x = trajectory.return_px(), pixel_y = trajectory.return_py(), time = 1, flags = ANIMATION_END_NOW)
	if(isturf(loc))
		hitscan_last = loc
	if(can_hit_target(original, permutated))
		Bump(original, TRUE)
		if(QDELETED(src))
			return
	check_distance_left()

/// One step towards T, the same as step_towards() except at a corner. A diagonal is still split into two straight steps,
/// north or south first, with two differences:
/// - if that way round the corner is blocked and the other way is clear, the round goes the clear way, so it only stops at
///   a corner when there is no way past it and otherwise reaches what it was aimed at;
/// - once a step stops the round, or carries it through something it hit, the rest of the diagonal is dropped, so it can't
///   slide round the corner and hit a second thing in the same step.
/obj/item/projectile/proc/step_along(turf/T)
	var/turf/start = loc
	var/direct = get_dir(start, T)
	if(!isturf(start) || !(direct & (direct - 1)))
		return step_towards(src, T)

	var/turf/corner = get_step(start, direct)
	var/first = direct & (NORTH|SOUTH)
	var/second = direct & (EAST|WEST)
	if(!corner_way_clear(start, first, corner) && corner_way_clear(start, second, corner))
		first = second
		second = direct & (NORTH|SOUTH)

	if(step(src, first))
		if(loc == get_step(start, first))
			step(src, second)
		return
	if(QDELETED(src) || loc != start)
		return // stopped, or carried onto whatever it went through
	// refused without moving, e.g. by something it already went through: try the other way round, as before
	if(step(src, second) && loc == get_step(start, second))
		step(src, first)

/// TRUE if a round can get round the corner from start into corner by way of the side tile in side_dir. These are the
/// checks that let a mob reach diagonally (see /turf/Adjacent), with anyone standing in the side tile counted as in the way.
/obj/item/projectile/proc/corner_way_clear(turf/start, side_dir, turf/corner)
	var/turf/side = get_step(start, side_dir)
	if(!side || !corner || side.density)
		return FALSE
	if(!start.ClickCross(side_dir, border_only = 1))
		return FALSE // can't leave this tile that way
	if(!side.ClickCross(get_dir(side, start) | get_dir(side, corner), border_only = 0))
		return FALSE // something solid in the side tile
	if(!corner.ClickCross(get_dir(corner, side), border_only = 1))
		return FALSE // can't get into the corner tile from that side
	for(var/mob/living/M in side)
		if(M.density)
			return FALSE
	return TRUE

//Returns true if the target atom is on our current turf and above the right layer
/obj/item/projectile/proc/can_hit_target(atom/target, list/passthrough)
	return (target && ((target.layer >= TURF_LAYER + 0.3) || ismob(target)) && (loc == get_turf(target)) && (!(target in passthrough)))

/proc/calculate_projectile_Angle_and_pixel_offsets(atom/source, atom/target, modifiers)
	var/angle = 0
	var/p_x = modifiers["icon-x"] ? text2num(modifiers["icon-x"]) : world.icon_size / 2 // ICON_(X|Y) are measured from the bottom left corner of the icon.
	var/p_y = modifiers["icon-y"] ? text2num(modifiers["icon-y"]) : world.icon_size / 2 // This centers the target if modifiers aren't passed.

	if(target)
		var/turf/source_loc = get_turf(source)
		var/turf/target_loc = get_turf(target)
		var/dx = ((target_loc.x - source_loc.x) * world.icon_size) + (target.pixel_x - source.pixel_x) + (p_x - (world.icon_size / 2))
		var/dy = ((target_loc.y - source_loc.y) * world.icon_size) + (target.pixel_y - source.pixel_y) + (p_y - (world.icon_size / 2))

		angle = Atan2(dy, dx)
		return list(angle, p_x, p_y)

	var/mob/user = source

	if(!istype(user) || !user?.client || !modifiers["screen-loc"])
		CRASH("Can't make trajectory calculations without a target or click modifiers and a client.")

	//Split screen-loc up into X+Pixel_X and Y+Pixel_Y
	var/list/screen_loc_params = splittext(modifiers["screen-loc"], ",")
	//Split X+Pixel_X up into list(X, Pixel_X)
	var/list/screen_loc_X = splittext(screen_loc_params[1],":")
	//Split Y+Pixel_Y up into list(Y, Pixel_Y)
	var/list/screen_loc_Y = splittext(screen_loc_params[2],":")

	var/tx = (text2num(screen_loc_X[1]) - 1) * world.icon_size + text2num(screen_loc_X[2])
	var/ty = (text2num(screen_loc_Y[1]) - 1) * world.icon_size + text2num(screen_loc_Y[2])

	//Calculate the "resolution" of screen based on client's view and world's icon size. This will work if the user can view more tiles than average.
	if(!user.client.view)
		return list(0, 0)
	var/list/screenview = getviewsize(user.client.view)
	screenview[1] *= world.icon_size
	screenview[2] *= world.icon_size

	var/ox = round(screenview[1] / 2) - user.client.pixel_x //"origin" x
	var/oy = round(screenview[2] / 2) - user.client.pixel_y //"origin" y
	angle = Atan2(tx - oy, ty - ox)
	return list(angle, p_x, p_y)

/obj/item/projectile/proc/check_distance_left()
	range--
	if(range <= 0 && loc)
		end_distance()

/obj/item/projectile/proc/end_distance() //if we want there to be effects when they reach the end of their range
	on_impact(loc)
	qdel(src)

/obj/item/projectile/proc/store_hitscan_collision(datum/point/pcache)
	beam_segments[beam_index] = pcache
	beam_index = pcache
	beam_segments[beam_index] = null

/obj/item/projectile/proc/return_predicted_turf_after_moves(moves, forced_Angle)		//I say predicted because there's no telling that the projectile won't change direction/location in flight.
	if(!trajectory && isnull(forced_Angle) && isnull(Angle))
		return FALSE
	var/datum/point/vector/current = trajectory
	if(!current)
		var/turf/T = get_turf(src)
		current = new(T.x, T.y, T.z, pixel_x, pixel_y, isnull(forced_Angle)? Angle : forced_Angle, pixel_speed)
	var/datum/point/vector/v = current.return_vector_after_increments(moves)
	return v.return_turf()

/obj/item/projectile/proc/return_pathing_turfs_in_moves(moves, forced_Angle)
	var/turf/current = get_turf(src)
	var/turf/ending = return_predicted_turf_after_moves(moves, forced_Angle)
	return getline(current, ending)

/obj/item/projectile/proc/process_hitscan()
	set waitfor = FALSE
	var/safety = range * 3
	var/return_vector = RETURN_POINT_VECTOR_INCREMENT(src, Angle, MUZZLE_EFFECT_PIXEL_INCREMENT, 1)
	record_hitscan_start(return_vector)
	while(loc && !QDELETED(src))
		if(paused)
			stoplag(1)
			continue
		safety--
		if(safety <= 0)
			qdel(src)
			crash_with("WARNING: [type] projectile encountered infinite recursion during hitscanning!")
			return	//Kill!
		pixel_move(1, 1, TRUE)

/obj/item/projectile/proc/record_hitscan_start(datum/point/pcache)
	beam_segments = list()	//initialize segment list with the list for the first segment
	beam_index = pcache
	beam_segments[beam_index] = null	//record start.

/obj/item/projectile/proc/vol_by_damage()
	if(src.damage)
		return Clamp((src.damage) * 0.67, 30, 100)// Multiply projectile damage by 0.67, then CLAMP the value between 30 and 100
	else
		return 50 //if the projectile doesn't do damage, play its hitsound at 50% volume.

/obj/item/projectile/proc/before_z_change(turf/oldloc, turf/newloc)
	var/datum/point/pcache = trajectory.copy_to()
	if(hitscan)
		store_hitscan_collision(pcache)

/obj/item/projectile/Process()
	last_process = world.time
	if(!loc || !fired || !trajectory)
		fired = FALSE
		return PROCESS_KILL
	if(paused || !isturf(loc))
		last_projectile_move += world.time - last_process		//Compensates for pausing, so it doesn't become a hitscan projectile when unpaused from charged up ticks.
		return
	var/elapsed_time_deciseconds = (world.time - last_projectile_move) + time_offset
	time_offset = 0
	var/required_moves = 0
	if(speed > 0)
		required_moves = Floor(elapsed_time_deciseconds / speed, 1)
		if(required_moves > SSprojectiles.global_max_tick_moves)
			var/overrun = required_moves - SSprojectiles.global_max_tick_moves
			required_moves = SSprojectiles.global_max_tick_moves
			time_offset += overrun * speed
		time_offset += MODULUS_FLOAT(elapsed_time_deciseconds, speed)
	else
		required_moves = SSprojectiles.global_max_tick_moves
	if(!required_moves)
		return
	for(var/i in 1 to required_moves)
		pixel_move(required_moves)
		if(QDELETED(src))
			return

/obj/item/projectile/proc/setAngle(new_Angle)	//wrapper for overrides.
	Angle = new_Angle
	if(!nondirectional_sprite)
		var/matrix/M = new
		M.Turn(Angle)
		transform = M
	if(trajectory)
		trajectory.set_angle(new_Angle)
	return TRUE

/obj/item/projectile/forceMove(atom/target)
	. = ..()
	if(trajectory && !trajectory_ignore_forcemove && isturf(target))
		trajectory.initialize_location(target.x, target.y, target.z, 0, 0)

/obj/item/projectile/Destroy()
	if(hitscan)
		if(loc && trajectory)
			var/datum/point/pcache = trajectory.copy_to()
			beam_segments[beam_index] = pcache
		generate_hitscan_tracers()
	// The trajectory datum is created on every fire() but never deleted
	// anywhere; abandon it explicitly so it (and, for processed vectors, its
	// processing registration) is released with us.
	QDEL_NULL(trajectory)
	beam_segments = null
	QDEL_NULL(beam_index)
	permutated.Cut()
	hitscan_last = null
	original = null
	firer = null
	shot_from = null
	STOP_PROCESSING(SSprojectiles, src)
	return ..()

/obj/item/projectile/proc/generate_hitscan_tracers(cleanup = TRUE, duration = 3)
	if(!length(beam_segments))
		return
	if(duration <= 0)
		return
	if(tracer_type)
		for(var/datum/point/p in beam_segments)
			generate_tracer_between_points(src, p, beam_segments[p], tracer_type, color, duration)
	if(muzzle_type && !silenced)
		var/datum/point/p = beam_segments[1]
		var/atom/movable/thing = new muzzle_type
		update_effect(thing)
		p.move_atom_to_src(thing)
		var/matrix/M = new
		M.Turn(original_Angle)
		thing.transform = M
		QDEL_IN(thing, duration)
	if(impact_type)
		var/datum/point/p = beam_segments[beam_segments[beam_segments.len]]
		var/atom/movable/thing = new impact_type
		update_effect(thing)
		p.move_atom_to_src(thing)
		var/matrix/M = new
		M.Turn(Angle)
		thing.transform = M
		QDEL_IN(thing, duration)
	if(cleanup)
		for(var/i in beam_segments)
			qdel(i)
		beam_segments = null
		QDEL_NULL(beam_index)

/obj/item/projectile/proc/update_effect(obj/effect/projectile/effect)
	return
