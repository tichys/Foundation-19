//spitters - fast, comparatively weak, very venomous; projectile attacks but will resort to melee once out of ammo
/mob/living/simple_animal/hostile/giant_spider/spitter
	desc = "A monstrously huge iridescent spider with shimmering eyes."
	icon_state = "purple"
	icon_living = "purple"
	icon_dead = "purple_dead"
	maxHealth = 90
	health = 90
	poison_per_bite = 15
	ranged = TRUE
	projectiletype = /obj/item/projectile/venom
	projectilesound = 'sounds/effects/hypospray.ogg'
	fire_desc = "spits venom"
	ranged_range = 6
	pry_time = 7 SECONDS
	flash_vulnerability = 2
	base_attack_cooldown = 2 SECONDS

	var/venom_charge = 16

	ai_holder_type = null
	ai_controller_type = /datum/ai_controller/basic_ranged_hostile/spitter

/mob/living/simple_animal/hostile/giant_spider/spitter/shoot_target(atom/A)
	if(venom_charge <= 0 || !A || QDELETED(A))
		return FALSE
	venom_charge--
	return ..()

/mob/living/simple_animal/hostile/giant_spider/spitter/Life()
	. = ..()
	if(!.)
		return FALSE
	if(venom_charge <= 0)
		projectiletype = null
		ranged = FALSE
		if(prob(25))
			venom_charge++
			if(venom_charge >= 8)
				projectiletype = /obj/item/projectile/venom
				ranged = TRUE
