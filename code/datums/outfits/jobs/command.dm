/decl/hierarchy/outfit/job/command/New()
	..()
	BACKPACK_OVERRIDE_COMMAND

/decl/hierarchy/outfit/job/command/facilitydir
	name = OUTFIT_JOB_NAME("Facility Director")
	// Thematically correct Site Director: black suit with gold-trimmed
	// command coat (matching the O5/Overwatch authority aesthetic) and
	// formal shoes. Keeps the sidearm and ammo on the belt per policy.
	uniform = /obj/item/clothing/under/suit_jacket/really_black
	shoes = /obj/item/clothing/shoes/laceup
	suit = /obj/item/clothing/suit/armor/overseer
	glasses = /obj/item/clothing/glasses/sunglasses
	id_type = /obj/item/card/id/adminlvl5
	pda_type = /obj/item/modular_computer/pda/captain
	l_ear = /obj/item/device/radio/headset/heads/captain
	backpack_contents = list(/obj/item/ammo_magazine/scp/m1911 = 1, /obj/item/modular_computer/laptop/preset/o5 = 1)
	belt = /obj/item/gun/projectile/scp/pistol/m1911/gold

/decl/hierarchy/outfit/job/command/headofhr
	name = OUTFIT_JOB_NAME("Head of Human Resources")
	uniform = /obj/item/clothing/under/scp/suittie
	shoes = /obj/item/clothing/shoes/dress
	suit = /obj/item/clothing/suit/storage/toggle/suit/black
	id_type = /obj/item/card/id/adminlvl4
	pda_type = /obj/item/modular_computer/pda/heads/hop
	l_ear = /obj/item/device/radio/headset/heads/hop
	backpack_contents = list(/obj/item/ammo_magazine/scp/m1911 = 1)
	belt = /obj/item/gun/projectile/scp/pistol/m1911/gold

/decl/hierarchy/outfit/job/command/commsofficer
	name = OUTFIT_JOB_NAME("Communications Officer")
	uniform = /obj/item/clothing/under/rank/security/comms
	suit = /obj/item/clothing/suit/armor/comms
	gloves = /obj/item/clothing/gloves/foundation_service
	shoes = /obj/item/clothing/shoes/jackboots
	id_type = /obj/item/card/id/commslvl4
	pda_type = /obj/item/modular_computer/pda/heads/hop
	l_ear = /obj/item/device/radio/headset/heads/commsofficer

/decl/hierarchy/outfit/job/command/commstech
	name = OUTFIT_JOB_NAME("Communications Technician")
	uniform = /obj/item/clothing/under/rank/engineer/comms
	shoes = /obj/item/clothing/shoes/jackboots
	id_type = /obj/item/card/id/commslvl1
	pda_type = /obj/item/modular_computer/pda/heads
	belt = /obj/item/storage/belt/utility/full
	l_ear = /obj/item/device/radio/headset/commsdispatcher

/decl/hierarchy/outfit/job/command/logisticsofficer
	name = OUTFIT_JOB_NAME("Logistics Officer")
	uniform = /obj/item/clothing/under/rank/cargotech/utility/qm
	gloves = /obj/item/clothing/gloves/thick
	shoes = /obj/item/clothing/shoes/jackboots
	id_type = /obj/item/card/id/logoff
	l_ear = /obj/item/device/radio/headset/headset_deckofficer

/decl/hierarchy/outfit/job/command/logisticspecialist
	name = OUTFIT_JOB_NAME("Logistics Specialist")
	uniform = /obj/item/clothing/under/rank/cargotech/utility
	gloves = /obj/item/clothing/gloves/thick
	shoes = /obj/item/clothing/shoes/jackboots
	id_type = /obj/item/card/id/logspec
	l_pocket = /obj/item/device/radio
	l_ear = /obj/item/device/radio/headset/headset_cargo

