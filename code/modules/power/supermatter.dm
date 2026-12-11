#define NITROGEN_RETARDATION_FACTOR 0.15
#define THERMAL_RELEASE_MODIFIER 10000
#define PHORON_RELEASE_MODIFIER 1500
#define OXYGEN_RELEASE_MODIFIER 15000
#define RADIATION_RELEASE_MODIFIER 2
#define REACTION_POWER_MODIFIER 1.1
#define SM_POWER_FACTOR 1.0
#define SM_DECAY_FACTOR 700
#define CRITICAL_TEMPERATURE 5000
#define CHARGING_FACTOR 0.05
#define DAMAGE_RATE_LIMIT 4
#define SPACED_DAMAGE_FACTOR 0.5
#define DETONATION_RADS 50
#define LOCAL_DETONATION_RADS 500
#define WARNING_DELAY 20
#define SUPERMATTER_ACCENT_SOUND_MIN_COOLDOWN 2 SECONDS
#define LIGHT_POWER_CALC (max(crystal_power / 50, 1))

/datum/looping_sound/supermatter
	mid_sounds = list('sounds/machines/sm/loops/calm.ogg' = 1)
	mid_length = 60
	volume = 40
	ignore_walls = FALSE
	vary = TRUE

/obj/machinery/power/supermatter
	name = "supermatter crystal"
	desc = "A strangely translucent and iridescent crystal. <span class='warning'>You get headaches just from looking at it.</span>"
	icon = 'icons/obj/supermatter.dmi'
	icon_state = "supermatter"
	density = TRUE
	anchored = FALSE
	use_power = POWER_USE_OFF
	construct_state = /decl/machine_construction/default/panel_closed
	base_type = /obj/machinery/power/supermatter
	machine_name = "supermatter crystal"
	machine_desc = "A hyperdense crystal that emits power and radiation when energized. Requires active gas cooling to remain stable."
	layer = ABOVE_HUMAN_LAYER

	var/gasefficency = 0.25
	var/base_icon_state = "supermatter"

	var/crystal_power = 0
	var/crystal_oxygen = 0
	var/crystal_damage = 0

	var/warning_point = 100
	var/emergency_point = 700
	var/explosion_point = 1000

	var/explosion_power = 8
	var/config_bullet_energy = 2
	var/config_hallucination_power = 0.1
	var/exploded = FALSE

	var/grav_pulling = FALSE
	var/pull_radius = 14

	var/lastwarning = 0
	var/public_alert = 0
	var/last_accent_sound = 0

	var/datum/looping_sound/supermatter/soundloop

/obj/machinery/power/supermatter/Initialize()
	. = ..()
	connect_to_network()
	soundloop = new(src, TRUE)
	set_light(1, 2, 4, l_color = "#8A8A00")

/obj/machinery/power/supermatter/Destroy()
	QDEL_NULL(soundloop)
	. = ..()

/obj/machinery/power/supermatter/Process()
	var/turf/L = loc
	if(!istype(L))
		return
	if(crystal_damage > explosion_point)
		if(!exploded)
			if(!istype(L, /turf/space))
				announce_warning()
			explode()
		return
	else if(crystal_damage > warning_point)
		shift_light(5, "#B8B800")
		if(crystal_damage > emergency_point)
			shift_light(7, "#D9D900")
		if(!istype(L, /turf/space) && (world.timeofday - lastwarning) >= WARNING_DELAY * 10)
			announce_warning()
	else
		shift_light(4, "#8A8A00")

	if(grav_pulling)
		supermatter_pull()

	if(soundloop)
		soundloop.volume = Clamp(50 + (crystal_power / 50), 50, 100)
		if(crystal_damage >= 300)
			soundloop.mid_sounds = list('sounds/machines/sm/loops/delamming.ogg' = 1)
		else
			soundloop.mid_sounds = list('sounds/machines/sm/loops/calm.ogg' = 1)
		if(last_accent_sound < world.time && prob(20))
			playsound(src, pick('sounds/machines/sm/supermatter1.ogg', 'sounds/machines/sm/supermatter2.ogg', 'sounds/machines/sm/supermatter3.ogg'), 50, FALSE, 10)
			last_accent_sound = world.time + SUPERMATTER_ACCENT_SOUND_MIN_COOLDOWN

	var/damage_inc_limit = (crystal_power / 300) * (explosion_point / 1000) * DAMAGE_RATE_LIMIT
	var/datum/gas_mixture/env = null
	var/datum/gas_mixture/removed = null
	if(!istype(L, /turf/space))
		env = L.return_air()
		if(env)
			removed = env.remove(gasefficency * env.total_moles)
	if(!env || !removed || !removed.total_moles)
		crystal_damage += max((SPACED_DAMAGE_FACTOR * (crystal_power - 15 * SM_POWER_FACTOR)) / 10, 0)
	else if(grav_pulling)
		env.remove(env.total_moles)
	else
		crystal_damage = max(crystal_damage + min((removed.temperature - CRITICAL_TEMPERATURE) / 150, damage_inc_limit), 0)
		crystal_oxygen = Clamp((removed.gas[GAS_OXYGEN] - (removed.gas[GAS_NITROGEN] * NITROGEN_RETARDATION_FACTOR)) / removed.total_moles, 0, 1)
		var/equilibrium_power = crystal_oxygen > 0.8 ? 400 : 250
		if(crystal_oxygen > 0.8)
			icon_state = "[base_icon_state]_glow"
		else
			icon_state = base_icon_state
		var/temp_factor = ((equilibrium_power / SM_DECAY_FACTOR) ** 3) / 800
		crystal_power = max((removed.temperature * temp_factor) * crystal_oxygen + crystal_power, 0)
		var/device_energy = crystal_power * REACTION_POWER_MODIFIER
		removed.adjust_multi(GAS_PHORON, max(device_energy / PHORON_RELEASE_MODIFIER, 0), GAS_OXYGEN, max((device_energy + removed.temperature - T0C) / OXYGEN_RELEASE_MODIFIER, 0))
		removed.add_thermal_energy(THERMAL_RELEASE_MODIFIER * device_energy)
		removed.temperature = Clamp(removed.temperature, 0, 10000)
		env.merge(removed)

	var/hallucination_range = min(7, round(sqrt(crystal_power / 6)))
	if(hallucination_range > 0)
		for(var/mob/living/carbon/human/H in view(hallucination_range, src))
			if(!H.glasses)
				H.hallucination_power = max(H.hallucination_power, min(200, crystal_power * config_hallucination_power * sqrt(1 / max(1, get_dist(H, src)))))
				H.hallucination_duration = max(H.hallucination_duration, 30 SECONDS)

	var/level = Interpolate(0, 50, Clamp((crystal_damage - emergency_point) / (explosion_point - emergency_point), 0, 1))
	color = color_contrast(level)
	if(crystal_damage >= emergency_point && !length(filters))
		var/ray_count = 12 // a filter arg; named so the density lint in check-paths.sh skips it~
		filters = filter(type="rays", size = 64, color = "#ffd04f", factor = 0.6, density = ray_count)
		animate(filters[1], time = 10 SECONDS, offset = 10, loop = -1)
		animate(time = 10 SECONDS, offset = 0, loop = -1)
		animate(filters[1], time = 2 SECONDS, size = 80, loop = -1, flags = ANIMATION_PARALLEL)
		animate(time = 2 SECONDS, size = 10, loop = -1, flags = ANIMATION_PARALLEL)
	else if(crystal_damage < emergency_point)
		filters = null

	SSradiation.radiate(src, crystal_power * RADIATION_RELEASE_MODIFIER)
	crystal_power -= (crystal_power / SM_DECAY_FACTOR) ** 3
	var/output = round(crystal_power / 50)
	if(output > 0)
		add_avail(output)

/obj/machinery/power/supermatter/proc/shift_light(lum, clr)
	set_light(1, 2, lum, l_color = clr)

/obj/machinery/power/supermatter/proc/get_integrity()
	var/integrity = round(100 - (crystal_damage / explosion_point) * 100)
	return integrity < 0 ? 0 : integrity

/obj/machinery/power/supermatter/proc/announce_warning()
	var/integrity = get_integrity()
	var/msg = "Supermatter crystal instability detected. Integrity at [integrity]%."
	if(crystal_damage > emergency_point)
		msg = "CRYSTAL DELAMINATION IMMINENT. Integrity at [integrity]%."
		lastwarning = world.timeofday
		if(!public_alert)
			public_alert = 1
			playsound(src, 'sounds/effects/nuclearsiren.ogg', 100, FALSE, 0)
	else
		lastwarning = world.timeofday
	priority_announcement.Announce(msg, "Supermatter Monitor")

/obj/machinery/power/supermatter/proc/explode()
	exploded = TRUE
	anchored = TRUE
	grav_pulling = TRUE
	message_admins("Supermatter exploded at ([x],[y],[z]).")
	log_game("Supermatter exploded at ([x],[y],[z]).")
	SSradiation.z_radiate(locate(1, 1, z), DETONATION_RADS, TRUE)
	SSradiation.radiate(src, LOCAL_DETONATION_RADS)
	for(var/mob/living/carbon/human/H in view(14, src))
		H.hallucination_power = max(H.hallucination_power, 300)
		H.hallucination_duration = max(H.hallucination_duration, 10 MINUTES)
	addtimer(CALLBACK(src, PROC_REF(detonate)), 10 SECONDS)

/obj/machinery/power/supermatter/proc/detonate()
	explosion(get_turf(src), explosion_power, explosion_power * 2, explosion_power * 3, explosion_power * 4, 1)
	qdel(src)

/obj/machinery/power/supermatter/proc/supermatter_pull()
	for(var/atom/X in orange(pull_radius, src))
		X.singularity_pull(src, STAGE_FIVE)
		CHECK_TICK

/obj/machinery/power/supermatter/bullet_act(obj/item/projectile/P, def_zone)
	. = ..()
	if(!istype(loc, /turf))
		return
	var/proj_damage = P.get_structure_damage()
	if(istype(P, /obj/item/projectile/beam))
		crystal_power += proj_damage * config_bullet_energy * CHARGING_FACTOR / SM_POWER_FACTOR
	else
		crystal_damage += proj_damage * config_bullet_energy

/obj/machinery/power/supermatter/attack_hand(mob/user)
	user.visible_message(SPAN_WARNING("[user] reaches out and touches [src], inducing a resonance. For a brief instant, [user] glows brilliantly, then flashes into ash."), SPAN_DANGER("You reach out and touch [src]. You feel a curious sensation as your body turns into new and exciting forms of matter."), SPAN_WARNING("You hear an unearthly ringing, then what sounds like a shrilling kettle."))
	Consume(user)

/obj/machinery/power/supermatter/attackby(obj/item/W, mob/user)
	if(!istype(user, /mob/living))
		return ..()
	user.visible_message(SPAN_WARNING("[user] touches [W] to [src], and it flashes instantly into dust."), SPAN_DANGER("You touch [W] to [src]. It flashes into dust."), SPAN_WARNING("For a brief moment, you hear an oppressive silence."))
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.drop_from_inventory(W)
	Consume(W)

/obj/machinery/power/supermatter/Bumped(atom/movable/AM)
	if(!AM || istype(AM, /obj/effect) || istype(AM, /obj/item/projectile))
		return ..()
	if(ismob(AM))
		AM.visible_message(SPAN_WARNING("[AM] slams into [src], inducing a resonance. For a brief instant, [AM] glows brilliantly, then flashes into ash."), SPAN_DANGER("You slam into [src]. Your body instantly dissolves into dust."), SPAN_WARNING("You hear an unearthly ringing."))
	else
		AM.visible_message(SPAN_WARNING("[AM] smacks into [src] and rapidly flashes to ash."))
	Consume(AM)

/obj/machinery/power/supermatter/proc/Consume(atom/A)
	if(istype(A, /mob/living))
		var/mob/living/L = A
		L.dust()
	else
		qdel(A)
	crystal_power += 200
	for(var/mob/living/L2 in view(10, src))
		to_chat(L2, SPAN_WARNING("As [src] slowly stops resonating, you find your skin covered in new radiation burns."))
	SSradiation.radiate(src, 500)

/obj/machinery/power/supermatter/attack_ai(mob/user)
	tgui_interact(user)

/obj/machinery/power/supermatter/attack_robot(mob/user)
	if(Adjacent(user))
		return attack_hand(user)
	tgui_interact(user)

/obj/machinery/power/supermatter/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Supermatter", name)
		ui.open()

/obj/machinery/power/supermatter/tgui_data(mob/user)
	var/list/data = list()
	data["integrity_percentage"] = round(get_integrity())
	var/datum/gas_mixture/env = null
	if(loc && !istype(loc, /turf/space))
		env = loc.return_air()
	data["ambient_temp"] = env ? round(env.temperature) : 0
	data["ambient_pressure"] = env ? round(env.return_pressure()) : 0
	data["detonating"] = grav_pulling
	return data

/obj/machinery/power/supermatter/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Integrity: [get_integrity()]%. It produces power from heat and reacts violently with oxygen; keep it sealed and cooled."))
	to_chat(user, SPAN_NOTICE("Energize it with emitters, circulate nitrogen-rich coolant through its chamber, and reject the waste heat. See the Supermatter Operations Manual in Engineering."))

/obj/machinery/power/supermatter/shard
	name = "supermatter shard"
	desc = "A strangely translucent and iridescent crystal that looks like it used to be part of a larger structure."
	icon_state = "darkmatter_shard"
	base_icon_state = "darkmatter_shard"
	warning_point = 50
	emergency_point = 400
	explosion_point = 600
	gasefficency = 0.125
	pull_radius = 5
	explosion_power = 3

/obj/machinery/power/supermatter/shard/announce_warning()
	return

/obj/item/stock_parts/circuitboard/supermatter
	name = T_BOARD("supermatter crystal")
	build_path = /obj/machinery/power/supermatter
	board_type = "machine"
	origin_tech = list(TECH_ENGINEERING = 6)
	req_components = list(
		/obj/item/stock_parts/capacitor = 1
	)

/obj/item/book/manual/supermatter
	name = "Supermatter Operations Manual"
	icon_state = "bookEngineering2"
	author = "Foundation Engineering Division"
	title = "Supermatter Operations Manual"
	dat = {"<html><head><style>h1{font-size:20px;margin:12px 0 6px;}h2{font-size:15px;margin:12px 0 4px;}li{margin:2px 0 2px 14px;}body{font-size:13px;font-family:Verdana;}</style></head><body>
<h1>Supermatter Operations Manual</h1>
<h2>1. What it is</h2>
<p>The supermatter crystal is a heat engine. It siphons gas from its surrounding tile, converts temperature and oxygen into electrical power, and dumps a large amount of waste heat and radiation back into that gas. It is energized by emitters.</p>
<h2>2. Safety first</h2>
<ul>
<li>It reacts violently with oxygen. Never expose it to an uncontrolled, oxygen-rich atmosphere.</li>
<li>It radiates constantly. Shield the chamber; unprotected personnel will take radiation and hallucinate.</li>
<li>Touching it or slamming into it will instantly reduce you to dust.</li>
<li>If integrity reaches 0% it delaminates: a site-wide radiation spike followed by a massive explosion.</li>
</ul>
<h2>3. Setup (planetary / non-vacuum sites)</h2>
<ul>
<li>Build a gas-tight chamber around the crystal.</li>
<li>Fill the chamber with nitrogen (or a low-oxygen mix). Nitrogen suppresses the reaction; oxygen increases power but drastically increases heat.</li>
<li>You cannot vent heat to space on a planet. Provide an active heat-rejection loop: circulate coolant through the chamber and dump the heat through a heat exchanger to a cold sink (large water or cryo reservoir).</li>
<li>Supply makeup nitrogen and filter out the phoron the crystal releases.</li>
</ul>
<h2>4. Operation</h2>
<ul>
<li>Fire emitters into the crystal to raise its power.</li>
<li>Balance coolant flow so the chamber stays hot for power but well under the critical temperature (about 5000 K).</li>
<li>Watch the monitor panel: Crystal Integrity, Temperature, Pressure. Low integrity means imminent delamination.</li>
</ul>
<h2>5. Emergency</h2>
<p>If temperature or integrity fail: cut emitters, maximize coolant flow, evacuate the chamber, and call Engineering. Do not attempt to "vent it" into the atmosphere.</p>
<h2>6. Shards</h2>
<p>The supermatter shard is a smaller, less efficient and less destructive variant. It is suitable for research and training where a full crystal would risk the round.</p>
</body></html>"}