/obj/item/card/id/goc
	name = "GOC operative ID"
	desc = "A United Nations Global Occult Coalition identification card, bearing the coalition seal. It marks the holder as a deployed operative."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/goc/lead
	name = "GOC strike leader ID"
	desc = "A United Nations Global Occult Coalition identification card issued to a strike team leader."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/goc
	uniform = /obj/item/clothing/under/rank/security/goc
	suit = /obj/item/clothing/suit/armor/vest/scp/medarmor
	head = /obj/item/clothing/head/beret/goc
	mask = /obj/item/clothing/mask/gas/goc
	glasses = /obj/item/clothing/glasses/night
	gloves = /obj/item/clothing/gloves/tactical
	shoes = /obj/item/clothing/shoes/tactical
	l_ear = /obj/item/device/radio/headset/heads/goc
	id_type = /obj/item/card/id/goc
	hierarchy_type = /decl/hierarchy/outfit/goi/goc
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/goc/soldier
	name = "GOC Strike Operative"
	suit_store = /obj/item/gun/projectile/scp/automatic/ak47
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/scp/ak = 3, /obj/item/grenade/smokebomb = 1)

/decl/hierarchy/outfit/goi/goc/leader
	name = "GOC Strike Leader"
	head = /obj/item/clothing/head/beret/goc/lead
	id_type = /obj/item/card/id/goc/lead
	suit_store = /obj/item/gun/projectile/scp/automatic/ak47
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/ammo_magazine/scp/ak = 5, /obj/item/grenade/smokebomb = 1)

/obj/item/card/id/uiu
	name = "UIU field agent ID"
	desc = "An FBI Unusual Incidents Unit identification card. It marks the holder as a federal field agent."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/uiu/lead
	name = "UIU field lead ID"
	desc = "An FBI Unusual Incidents Unit identification card issued to a field team lead."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/uiu
	uniform = /obj/item/clothing/under/rank/civilian/uiu
	suit = /obj/item/clothing/suit/uiucoat
	head = /obj/item/clothing/head/fedora
	gloves = /obj/item/clothing/gloves/tactical
	shoes = /obj/item/clothing/shoes/tactical
	l_ear = /obj/item/device/radio/headset/heads/uiu
	id_type = /obj/item/card/id/uiu
	hierarchy_type = /decl/hierarchy/outfit/goi/uiu
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/uiu/agent
	name = "UIU Field Agent"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/grenade/flashbang = 1)

/decl/hierarchy/outfit/goi/uiu/leader
	name = "UIU Field Team Lead"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	id_type = /obj/item/card/id/uiu/lead
	backpack_contents = list(/obj/item/storage/box/ifak = 1, /obj/item/grenade/flashbang = 2)

/obj/item/card/id/serpents_hand
	name = "Serpent's Hand ID"
	desc = "A hand-written identification card bearing the sigil of the Serpent's Hand. It marks the holder as one of the Free Port's agents."
	access = list(ACCESS_ENGINEERING_LVL1)

/obj/item/card/id/serpents_hand/lead
	name = "Serpent's Hand cell leader ID"
	desc = "A hand-written identification card bearing the sigil of the Serpent's Hand, issued to a cell leader."
	access = list(ACCESS_ENGINEERING_LVL1, ACCESS_ADMIN_LVL1)

/decl/hierarchy/outfit/goi/serpents_hand
	uniform = /obj/item/clothing/under/color/black
	suit = /obj/item/clothing/suit/wizrobe
	head = /obj/item/clothing/head/wizard
	shoes = /obj/item/clothing/shoes/sandal
	l_ear = /obj/item/device/radio/headset
	l_hand = /obj/item/material/knife/combat
	id_type = /obj/item/card/id/serpents_hand
	hierarchy_type = /decl/hierarchy/outfit/goi/serpents_hand
	flags = OUTFIT_RESET_EQUIPMENT

/decl/hierarchy/outfit/goi/serpents_hand/adept
	name = "Serpent's Hand Adept"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	backpack_contents = list(/obj/item/storage/box/ifak = 1)

/decl/hierarchy/outfit/goi/serpents_hand/leader
	name = "Serpent's Hand Cell Leader"
	suit_store = /obj/item/gun/projectile/scp/pistol/glock
	back = /obj/item/storage/backpack/rucksack
	id_type = /obj/item/card/id/serpents_hand/lead
	backpack_contents = list(/obj/item/storage/box/ifak = 1)
