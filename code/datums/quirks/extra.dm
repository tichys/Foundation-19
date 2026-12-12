// Additional selectable traits (boons cost points, banes grant points).

/datum/quirk/sturdy
	name = "Sturdy"
	desc = "You are tough and hardy, with a higher tolerance for physical trauma."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -2
	gain_text = "You feel hale and robust."
	medical_record_text = "Patient demonstrates above-average resilience."

/datum/quirk/sturdy/add()
	if(ishuman(quirk_holder))
		var/mob/living/carbon/human/H = quirk_holder
		H.maxHealth += 20

/datum/quirk/sturdy/remove()
	if(ishuman(quirk_holder))
		var/mob/living/carbon/human/H = quirk_holder
		H.maxHealth = max(1, H.maxHealth - 20)

/datum/quirk/anemic
	name = "Anemic"
	desc = "You are physically frail and cannot endure as much punishment."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 2
	gain_text = "You feel weak and easily winded."
	medical_record_text = "Patient presents with chronic anemia."

/datum/quirk/anemic/add()
	if(ishuman(quirk_holder))
		var/mob/living/carbon/human/H = quirk_holder
		H.maxHealth = max(1, H.maxHealth - 15)

/datum/quirk/anemic/remove()
	if(ishuman(quirk_holder))
		var/mob/living/carbon/human/H = quirk_holder
		H.maxHealth += 15

/datum/skill_buff/prodigy

/datum/quirk/prodigy
	name = "Prodigy"
	desc = "You learn and retain skills with unusual ease, one level above the norm."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -4
	gain_text = "Everything just seems to click."
	medical_record_text = "Patient demonstrates exceptional skill acquisition."
	var/datum/skill_buff/prodigy/buff

/datum/quirk/prodigy/add()
	if(!ishuman(quirk_holder))
		return
	var/list/bonuses = list()
	for(var/decl/hierarchy/skill/S in GLOB.skills)
		bonuses[S.type] = 1
	buff = quirk_holder.buff_skill(bonuses, 0, /datum/skill_buff/prodigy)

/datum/quirk/prodigy/remove()
	if(buff)
		buff.remove()
		buff = null

/datum/quirk/iron_will
	name = "Iron Will"
	desc = "Your mind is unusually resilient; you recover from mental strain faster."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -2
	gain_text = "Your thoughts feel steady and clear."
	medical_record_text = "Patient demonstrates strong psychological resilience."

/datum/quirk/iron_will/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/iron_will/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/iron_will/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat == DEAD || !ishuman(source))
		return
	if(world.time % 100 > 1)
		return
	var/mob/living/carbon/human/H = source
	if(H.sanity)
		H.sanity.adjust_sanity(0.5, "iron_will")

/datum/quirk/faint_of_heart
	name = "Faint of Heart"
	desc = "You are easily unnerved, and your mind frays faster under stress."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 2
	gain_text = "You feel a nervous flutter in your chest."
	medical_record_text = "Patient presents with generalised anxiety."

/datum/quirk/faint_of_heart/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/faint_of_heart/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/faint_of_heart/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat == DEAD || !ishuman(source))
		return
	if(world.time % 100 > 1)
		return
	var/mob/living/carbon/human/H = source
	if(H.sanity)
		H.sanity.adjust_sanity(-0.5, "faint_of_heart")

/datum/quirk/mute
	name = "Mute"
	desc = "You are physically incapable of speech."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 3
	mob_trait = TRAIT_MUTE
	gain_text = "You cannot find your voice."
	medical_record_text = "Patient presents with mutism."

/datum/quirk/skilled_hands
	name = "Skilled Hands"
	desc = "You are practiced with tools and equipment, using them more effectively."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -2
	mob_trait = TRAIT_ADVANCED_TOOL_USER
	gain_text = "Tools feel like an extension of your hands."
	medical_record_text = "Patient demonstrates exceptional fine motor coordination."

/datum/quirk/silent_gear
	name = "Silent Gear"
	desc = "You handle your equipment quietly and discreetly."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -1
	mob_trait = TRAIT_SILENT_EQUIP
	gain_text = "You move with practiced quiet."

/datum/quirk/all_thumbs
	name = "All Thumbs"
	desc = "You fumble with tools and equipment, using them clumsily."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 2
	mob_trait = TRAIT_DISCOORDINATED_TOOL_USER
	gain_text = "Everything feels awkward in your hands."
	medical_record_text = "Patient demonstrates poor manual dexterity."

/datum/quirk/fat_fingered
	name = "Fat-Fingered"
	desc = "You have a habit of grabbing the wrong thing at the wrong time."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 2
	mob_trait = TRAIT_FATFINGERS
	gain_text = "Your fingers feel like clumsy sausages."

/datum/quirk/regenerator
	name = "Regenerator"
	desc = "Your body knits itself back together faster than normal."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -3
	gain_text = "You feel your body hum with regenerative energy."

/datum/quirk/regenerator/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/regenerator/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/regenerator/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat == DEAD || world.time % 100 > 1)
		return
	source.adjustBruteLoss(-0.5)
	source.adjustFireLoss(-0.5)

/datum/quirk/cleansing
	name = "Cleansing"
	desc = "Your body is exceptionally efficient at clearing toxins."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -2
	gain_text = "You feel remarkably clear-headed."

/datum/quirk/cleansing/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/cleansing/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/cleansing/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat == DEAD || world.time % 100 > 1)
		return
	source.adjustToxLoss(-0.5)

/datum/quirk/sickly
	name = "Sickly"
	desc = "Your body is prone to illness and slowly builds up toxins."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 2
	gain_text = "You feel a lingering malaise."
	medical_record_text = "Patient presents with a weakened immune constitution."

/datum/quirk/sickly/add()
	RegisterSignal(quirk_holder, COMSIG_CARBON_LIFE, PROC_REF(on_life))

/datum/quirk/sickly/remove()
	UnregisterSignal(quirk_holder, COMSIG_CARBON_LIFE)

/datum/quirk/sickly/proc/on_life(mob/living/carbon/source)
	SIGNAL_HANDLER
	set waitfor = FALSE
	if(source.stat == DEAD || world.time % 100 > 1)
		return
	source.adjustToxLoss(0.5)
/datum/quirk/desensitized
	name = "Desensitized"
	desc = "Repeated exposure has numbed you completely to horror. You are immune to sanity loss and trauma from frightening events."
	quirk_genre = QUIRK_GENRE_BOON
	quirk_points = -8
	gain_text = "The horrors of this place feel distant, muted."
	medical_record_text = "Patient demonstrates marked emotional blunting toward anomalous stimuli."
	mob_trait = TRAIT_DESENSITIZED
	incompatible_quirks = list(/datum/quirk/insane)

/datum/quirk/insane
	name = "Insane"
	desc = "Your grip on reality is tenuous. Sanity loss from frightening events is doubled, trauma hits harder, and you begin the shift already unstable."
	quirk_genre = QUIRK_GENRE_BANE
	quirk_points = 4
	gain_text = "The world feels frayed at the edges. You are not sure it is real."
	medical_record_text = "Patient presents with a fragile, unstable psychological state."
	mob_trait = TRAIT_INSANE
	incompatible_quirks = list(/datum/quirk/desensitized)

/datum/quirk/insane/add()
	if(ishuman(quirk_holder))
		var/mob/living/carbon/human/H = quirk_holder
		if(H.sanity)
			H.sanity.sanity_level = min(H.sanity.sanity_level, 70)
			H.sanity.insanity_level = max(H.sanity.insanity_level, 25)
