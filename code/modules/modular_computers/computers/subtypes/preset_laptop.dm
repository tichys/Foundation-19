//Loadout presets

/obj/item/modular_computer/laptop/preset/custom_loadout/cheap/install_default_hardware()
	..()
	processor_unit = new/obj/item/stock_parts/computer/processor_unit/small(src)
	tesla_link = new/obj/item/stock_parts/computer/tesla_link(src)
	hard_drive = new/obj/item/stock_parts/computer/storage/hard_drive/(src)
	network_card = new/obj/item/stock_parts/computer/network_card/(src)
	nano_printer = new/obj/item/stock_parts/computer/nano_printer(src)
	card_slot = new/obj/item/stock_parts/computer/card_slot(src)
	battery_module = new/obj/item/stock_parts/computer/battery_module/advanced(src)
	battery_module.charge_to_full()

/obj/item/modular_computer/laptop/preset/custom_loadout/advanced/install_default_hardware()
	..()
	processor_unit = new/obj/item/stock_parts/computer/processor_unit(src)
	tesla_link = new/obj/item/stock_parts/computer/tesla_link(src)
	hard_drive = new/obj/item/stock_parts/computer/storage/hard_drive/advanced(src)
	network_card = new/obj/item/stock_parts/computer/network_card/advanced(src)
	nano_printer = new/obj/item/stock_parts/computer/nano_printer(src)
	card_slot = new/obj/item/stock_parts/computer/card_slot(src)
	battery_module = new/obj/item/stock_parts/computer/battery_module/advanced(src)
	battery_module.charge_to_full()
	// Digital paperwork pipeline: scan a filled form into a file for the
	// records database / email. Cheap laptops skip it to keep a price gap.
	scanner = new /obj/item/stock_parts/computer/scanner/paper(src)

/obj/item/modular_computer/laptop/preset/custom_loadout/standard/install_default_hardware()
	..()
	processor_unit = new/obj/item/stock_parts/computer/processor_unit(src)
	tesla_link = new/obj/item/stock_parts/computer/tesla_link(src)
	hard_drive = new/obj/item/stock_parts/computer/storage/hard_drive/(src)
	network_card = new/obj/item/stock_parts/computer/network_card/(src)
	nano_printer = new/obj/item/stock_parts/computer/nano_printer(src)
	card_slot = new/obj/item/stock_parts/computer/card_slot(src)
	battery_module = new/obj/item/stock_parts/computer/battery_module/advanced(src)
	battery_module.charge_to_full()
	scanner = new /obj/item/stock_parts/computer/scanner/paper(src)

/obj/item/modular_computer/laptop/preset/custom_loadout/install_default_programs()
	..()
	var/mob/living/carbon/human/H = get_holder_of_type(src, /mob)
	if(!istype(H)) return
	install_default_programs_by_job(H)
	hard_drive.store_file(new/datum/computer_file/program/wordprocessor())
	// Site research suite: usable from any job-issued laptop.
	hard_drive.store_file(new/datum/computer_file/program/scp_database())
	hard_drive.store_file(new/datum/computer_file/program/research_laboratory())

//Map presets

/obj/item/modular_computer/laptop/preset/records/install_default_hardware()
	..()
	processor_unit = new/obj/item/stock_parts/computer/processor_unit/small(src)
	tesla_link = new/obj/item/stock_parts/computer/tesla_link(src)
	hard_drive = new/obj/item/stock_parts/computer/storage/hard_drive/(src)
	network_card = new/obj/item/stock_parts/computer/network_card/(src)
	nano_printer = new/obj/item/stock_parts/computer/nano_printer(src)
	battery_module = new/obj/item/stock_parts/computer/battery_module/nano(src)
	battery_module.charge_to_full()
	scanner = new /obj/item/stock_parts/computer/scanner/paper(src)

/obj/item/modular_computer/laptop/preset/records/install_default_programs()
	..()
	hard_drive.store_file(new/datum/computer_file/program/records())
	hard_drive.store_file(new/datum/computer_file/program/wordprocessor())

/obj/item/modular_computer/laptop/preset/o5
	name = "O5 command laptop"

/obj/item/modular_computer/laptop/preset/o5/install_default_hardware()
	..()
	processor_unit = new/obj/item/stock_parts/computer/processor_unit(src)
	tesla_link = new/obj/item/stock_parts/computer/tesla_link(src)
	hard_drive = new/obj/item/stock_parts/computer/storage/hard_drive/o5(src)
	network_card = new/obj/item/stock_parts/computer/network_card/advanced(src)
	nano_printer = new/obj/item/stock_parts/computer/nano_printer(src)
	card_slot = new/obj/item/stock_parts/computer/card_slot(src)
	battery_module = new/obj/item/stock_parts/computer/battery_module/advanced(src)
	battery_module.charge_to_full()