/obj/effect/accelerated_particle
	name = "Accelerated Particles"
	desc = "Small things moving very fast."
	icon = 'icons/obj/machines/particle_accelerator2.dmi'
	icon_state = "particle"
	anchored = TRUE
	density = TRUE
	var/movement_range = 10
	var/energy = 10 //energy in eV
	var/mega_energy = 0 //energy in MeV
	var/particle_type
	var/additional_particles = 0
	var/turf/target
	var/turf/source
	var/movetotarget = TRUE
	var/active = FALSE
	/// Guards against more than one movement loop running on the same particle.
	/// Both Initialize() and the fusion fuel injector start movement; a second
	/// concurrent sleep-loop holds an extra reference to the atom, so it can't
	/// be collected on the soft GC pass and floods the hard-delete/logging path.
	var/moving = FALSE

/obj/effect/accelerated_particle/Initialize(maploading, dir = 2)
	. = ..()
	setDir(dir)
	if(movement_range > 20)
		movement_range = 20
	active = TRUE
	move(1)

/obj/effect/accelerated_particle/Destroy()
	// Stop the movement loop and drop turf references immediately so the atom
	// collects on the soft GC pass instead of failing the refcount check and
	// being force del()'d on the hard-delete pass.
	active = FALSE
	moving = FALSE
	target = null
	source = null
	return ..()

/obj/effect/accelerated_particle/Bump(atom/A)
	if (!active)
		return
	if (A)
		if(ismob(A))
			toxmob(A)
		if((istype(A,/obj/machinery/the_singularitygen))||(istype(A,/obj/singularity/)))
			A:energy += energy
		else if(istype(A,/obj/machinery/power/fusion_core))
			var/obj/machinery/power/fusion_core/collided_core = A
			if(particle_type && particle_type != "neutron")
				if(collided_core.AddParticles(particle_type, 1 + additional_particles))
					collided_core.owned_field.plasma_temperature += mega_energy
					collided_core.owned_field.energy += energy
					qdel(src)
		else if(istype(A, /obj/effect/fusion_particle_catcher))
			var/obj/effect/fusion_particle_catcher/PC = A
			if(particle_type && particle_type != "neutron")
				if(PC.parent.owned_core.AddParticles(particle_type, 1 + additional_particles))
					PC.parent.plasma_temperature += mega_energy
					PC.parent.energy += energy
					qdel(src)

/obj/effect/accelerated_particle/Bumped(atom/A)
	if (!active)
		return
	if(ismob(A))
		Bump(A)

/obj/effect/accelerated_particle/ex_act(severity)
	if (!active)
		return
	qdel(src)

/obj/effect/accelerated_particle/proc/toxmob(mob/living/M)
	if (!active)
		return
	var/radiation = (energy*2)
	M.apply_damage((radiation*3),IRRADIATE, damage_flags = DAM_DISPERSED)
	M.updatehealth()

/obj/effect/accelerated_particle/proc/move(lag)
	set waitfor = FALSE
	if(moving || !active || QDELETED(src))
		return
	moving = TRUE
	while(active && !QDELETED(src) && movement_range > 0)
		var/destination
		if(target)
			destination = movetotarget ? get_step_towards(src, target) : get_step_away(src, source)
		else
			destination = get_step(src, dir)
		if(!destination)
			break
		if(!step_towards(src, destination))
			if(QDELETED(src))
				moving = FALSE
				return
			forceMove(destination)
		if(target && movetotarget && (get_dist(src, target) < 1))
			movetotarget = FALSE
		movement_range--
		if(movement_range <= 0)
			break
		sleep(lag)
	moving = FALSE
	if(!QDELETED(src))
		qdel(src)

/obj/effect/accelerated_particle/weak
	movement_range = 8
	energy = 5

/obj/effect/accelerated_particle/strong
	movement_range = 15
	energy = 15
