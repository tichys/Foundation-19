/*********************
* Deep Space Site 90 *
*********************/

// NTF

/datum/access/mtf
	id = ACCESS_MTF
	desc = "MTF"
	region = ACCESS_TYPE_CENTCOM

// off-site GOI

/datum/access/goc
	id = ACCESS_GOC
	desc = "GOC Headquarters"
	region = ACCESS_TYPE_CENTCOM

/datum/access/uiu
	id = ACCESS_UIU
	desc = "UIU Field Office"
	region = ACCESS_TYPE_CENTCOM

/datum/access/mcd
	id = ACCESS_MCD
	desc = "MCD Sales Floor"
	region = ACCESS_TYPE_CENTCOM

/datum/access/gbr
	id = ACCESS_GBR
	desc = "GBR Headquarters"
	region = ACCESS_TYPE_CENTCOM

// on-site GOI

/datum/access/gocinnerofficer
	id = ACCESS_GOC_INNEROFFICE
	desc = "GOC Representatives Office"
	region = ACCESS_TYPE_CENTCOM

/datum/access/uiuinnerofficer
	id = ACCESS_UIU_INNEROFFICE
	desc = "UIU Representatives Office"
	region = ACCESS_TYPE_CENTCOM

/datum/access/mcdinnerofficer
	id = ACCESS_MCD_INNEROFFICE
	desc = "MCD Representatives Office"
	region = ACCESS_TYPE_CENTCOM

/datum/access/gbrinnerofficer
	id = ACCESS_GBR_INNEROFFICE
	desc = "GBR Representatives Office"
	region = ACCESS_TYPE_CENTCOM

// D-CLASS WORK

/datum/access/dclasskitchen
	id = ACCESS_DCLASS_KITCHEN
	desc = "D-Class Kitchen"
	region = ACCESS_REGION_GENERAL

/datum/access/dclassbotany
	id = ACCESS_DCLASS_BOTANY
	desc = "D-Class Botany"
	region = ACCESS_REGION_GENERAL

/datum/access/dclassmining
	id = ACCESS_DCLASS_MINING
	desc = "D-Class Mining"
	region = ACCESS_REGION_GENERAL

/datum/access/dclassjanitorial
	id = ACCESS_DCLASS_JANITORIAL
	desc = "D-Class Janitorial"
	region = ACCESS_REGION_GENERAL


/datum/access/dclassmedical
	id = ACCESS_DCLASS_MEDICAL
	desc = "D-Class Medical"
	region = ACCESS_REGION_GENERAL

/datum/access/dclassluxury
	id = ACCESS_DCLASS_LUXURY
	desc = "D-Class Luxury"
	region = ACCESS_REGION_GENERAL
// KEYCARD AUTH

/datum/access/keyauth
	id = ACCESS_KEYAUTH
	desc = "Keycard Authentication Access"
	region = ACCESS_REGION_COMMAND

// TELECOMMS CHANNELS - THESE DON'T GO ON DOORS

/datum/access/eng_comms
	id = ACCESS_ENG_COMMS
	desc = "Engineering Comms"
	region = ACCESS_REGION_NONE

/datum/access/sci_comms
	id = ACCESS_SCI_COMMS
	desc = "Research Comms"
	region = ACCESS_REGION_NONE

/datum/access/sec_comms
	id = ACCESS_SEC_COMMS
	desc = "Security Comms"
	region = ACCESS_REGION_NONE

/datum/access/log_comms
	id = ACCESS_LOG_COMMS
	desc = "Logistics Comms"
	region = ACCESS_REGION_NONE

/datum/access/civ_comms
	id = ACCESS_CIV_COMMS
	desc = "Civilian Comms"
	region = ACCESS_REGION_NONE

/datum/access/med_comms
	id = ACCESS_MED_COMMS
	desc = "Medical Comms"
	region = ACCESS_REGION_NONE

/datum/access/com_comms
	id = ACCESS_COM_COMMS
	desc = "Command Comms"
	region = ACCESS_REGION_NONE

/* Additional Access
*/

/datum/access/torch_fax
	id = ACCESS_TORCH_FAX
	desc = "Fax Machines"
	region = ACCESS_REGION_COMMAND
