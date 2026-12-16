SUBSYSTEM_DEF(research)
	name = "Research"
	flags = SS_NO_FIRE
	var/list/design_catalog
	var/catalog_ready = FALSE

/datum/controller/subsystem/research/Initialize()
	get_design_catalog()
	return ..()

/datum/controller/subsystem/research/proc/get_design_catalog()
	RETURN_TYPE(/list)
	if(!catalog_ready)
		design_catalog = list()
		for(var/D in typesof(/datum/design) - /datum/design)
			design_catalog += new D()
		catalog_ready = TRUE
	return design_catalog
