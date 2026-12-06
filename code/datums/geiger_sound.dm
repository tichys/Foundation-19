/datum/looping_sound/geiger
	mid_sounds = list(
		list('sounds/items/geiger/low1.ogg'=1, 'sounds/items/geiger/low2.ogg'=1, 'sounds/items/geiger/low3.ogg'=1, 'sounds/items/geiger/low4.ogg'=1),
		list('sounds/items/geiger/med1.ogg'=1, 'sounds/items/geiger/med2.ogg'=1, 'sounds/items/geiger/med3.ogg'=1, 'sounds/items/geiger/med4.ogg'=1),
		list('sounds/items/geiger/high1.ogg'=1, 'sounds/items/geiger/high2.ogg'=1, 'sounds/items/geiger/high3.ogg'=1, 'sounds/items/geiger/high4.ogg'=1),
		list('sounds/items/geiger/ext1.ogg'=1, 'sounds/items/geiger/ext2.ogg'=1, 'sounds/items/geiger/ext3.ogg'=1, 'sounds/items/geiger/ext4.ogg'=1)
	)
	mid_length = 2
	volume = 25

	var/last_rad_power = 0

/datum/looping_sound/geiger/get_sound()
	if(last_rad_power <= 0)
		return pick(mid_sounds[1])
	if(last_rad_power < 2)
		return pick(mid_sounds[1])
	if(last_rad_power < 5)
		return pick(mid_sounds[2])
	if(last_rad_power < 10)
		return pick(mid_sounds[3])
	return pick(mid_sounds[4])
