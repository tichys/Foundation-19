/datum/reagent/condiment/syrup_ylphaberry
	name = "Ylpha Berry Syrup"
	description = "Thick ylpha berry syrup used to flavor drinks."
	taste_description = "ylpha berry"
	color = "#790042"
	glass_name = "ylpha berry syrup"
	glass_desc = "Thick ylpha berry syrup used to flavor drinks."
	taste_mult = 5
	condiment_desc = "There's a fun fact sticker on the back that says what Ylpha berries are and where they come from but the ink is all smudged and you can't read it."
	condiment_icon_state = "syrup_ylpha"
	condiment_center_of_mass = "x=16;y=8"
/datum/reagent/drink/ylphaberryjuice
	name = "Ylpha Berry Juice"
	description = "A delicious blend of several ylpha berries."
	color = "#d46423"
	taste_description = "ylpha berries"
	glass_icon_state = "berryjuice"
	glass_name = "glass of ylpha berry juice"
	glass_desc = "Ylpha berry juice. Or maybe it's jam. Who cares?"


/datum/reagent/nutriment/durian
	name = "Durian Paste"
	description = "A strangely sweet and savory paste."
	taste_description = "sweet and savory flavours"
	color = "#757631"
	glass_name = "durian paste"
	glass_desc = "Durian paste. It smells horrific."

/datum/reagent/nutriment/qazal_flour
	name = "Qa'zal Flour"
	description = "Harvested from ground qa'zal, a staple flour in skrellian cooking."
	taste_description = "sweet, chalky dryness"
	reagent_state = SOLID
	nutriment_factor = 1
	color = "#c499bc"

/datum/reagent/nutriment/kirani_jelly
	name = "Kirani Jelly"
	description = "Sticky, sweet jelly from ground kirani fruits."
	taste_description = "ultra-sweet jelly"
	color = "#993c5c"

/datum/reagent/drink/juice/dyn
	name = "Dyn Juice"
	description = "Juice from a Qerr'balakian herb. Good for you, but usually diluted for potability."
	taste_description = "astringent menthol"
	color = "#00e0e0"

/datum/reagent/drink/gauli_juice
	name = "Ga'uli Juice"
	description = "Juice from a ga'uli pod, used in skrellian cooking."
	taste_description = "mintyness"
	color = "#6f83a6"

/datum/reagent/space_drugs/dmt
	name = "Dimethyltryptamine"
	description = "A psychedelic compound found naturally in certain plants."
	taste_description = "plastic"
	taste_mult = 1.8
	reagent_state = LIQUID
	color = "#d4bc8e"

/datum/reagent/serotrotium/venom
	name = "Serotropic Venom"
	description = "A biologically produced form of serotrotium, resulting in a specifically toxic nature."
	taste_description = "chalky bitterness"

/datum/reagent/serotrotium/venom/affect_blood(mob/living/carbon/M, alien, removed)
	if(alien == IS_DIONA)
		return
	if(prob(30))
		if(prob(25))
			M.emote(pick("shiver", "blink_r"))
		M.adjustBrainLoss(0.2 * removed)
	return ..()

/datum/reagent/toxin/sifsap
	name = "Sivian Sap"
	description = "A natural slurry comprised of fluorescent bacteria native to Sif, in the Vir system."
	taste_description = "sour"
	reagent_state = LIQUID
	color = "#c6e2ff"
	strength = 2
	overdose = 20

/datum/reagent/toxin/mold
	name = "Mold"
	description = "A mold that causes biodegradation of natural materials. This variant contains mycotoxins, and is dangerous to humans."
	taste_description = "mold"
	reagent_state = SOLID
	strength = 5

/datum/reagent/toxin/fertilizer/tannin
	name = "Tannin"
	description = "A chemical found in some plants as a natural pesticide. It may also aid in regulating growth."
	taste_description = "puckering"
	taste_mult = 1.2
	strength = 1.5
	color = "#e67819"
