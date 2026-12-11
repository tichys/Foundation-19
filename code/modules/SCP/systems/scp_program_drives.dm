/obj/item/stock_parts/computer/storage/hard_drive/containment_control
	name = "containment control hard drive"
	desc = "A hardened drive preloaded with Foundation containment-management software: Containment Upgrades and Containment Protocols."
	icon_state = "hdd_super"
	max_capacity = 512
	origin_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)

/obj/item/stock_parts/computer/storage/hard_drive/containment_control/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/containment_upgrades(src))
	store_file(new/datum/computer_file/program/containment_protocols(src))

/obj/item/stock_parts/computer/storage/hard_drive/facility_operations
	name = "facility operations hard drive"
	desc = "A drive preloaded with Foundation facility-operations software: Facility Lockdown, HCZ Gas Control, Facility PA, and HVAC Control."
	icon_state = "hdd_super"
	max_capacity = 512
	origin_tech = list(TECH_DATA = 3, TECH_ENGINEERING = 3)

/obj/item/stock_parts/computer/storage/hard_drive/facility_operations/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/facility_lockdown(src))
	store_file(new/datum/computer_file/program/hcz_gas(src))
	store_file(new/datum/computer_file/program/facility_pa(src))
	store_file(new/datum/computer_file/program/hvac_control(src))

/obj/item/stock_parts/computer/storage/hard_drive/biomedical_containment
	name = "biomedical containment hard drive"
	desc = "A drive preloaded with Foundation biomedical software: Quarantine Control and Pathogen Research."
	icon_state = "hdd_advanced"
	max_capacity = 256
	origin_tech = list(TECH_DATA = 3, TECH_BIO = 3)

/obj/item/stock_parts/computer/storage/hard_drive/biomedical_containment/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/quarantine_control(src))
	store_file(new/datum/computer_file/program/pathogen_research(src))

/obj/item/stock_parts/computer/storage/hard_drive/anomaly_research
	name = "anomaly research hard drive"
	desc = "A drive preloaded with Foundation anomaly-research software: Telescience, Signal Interception, and SCP Observation."
	icon_state = "hdd_super"
	max_capacity = 512
	origin_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)

/obj/item/stock_parts/computer/storage/hard_drive/anomaly_research/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/telescience(src))
	store_file(new/datum/computer_file/program/signal_interception(src))
	store_file(new/datum/computer_file/program/scp_observation(src))

/obj/item/stock_parts/computer/storage/hard_drive/logistics_network
	name = "logistics network hard drive"
	desc = "A drive preloaded with Foundation logistics software: Supply Contracts and the Trading Post board."
	icon_state = "hdd_advanced"
	max_capacity = 256
	origin_tech = list(TECH_DATA = 3, TECH_ENGINEERING = 2)

/obj/item/stock_parts/computer/storage/hard_drive/logistics_network/install_default_programs()
	..()
	store_file(new/datum/computer_file/program/supply_contracts(src))
	store_file(new/datum/computer_file/program/trading_post(src))
