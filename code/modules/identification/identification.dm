#define IDENTITY_TYPE_NONE 0
#define IDENTITY_TYPE_TECH (1<<0)
#define IDENTITY_TYPE_CHEMICAL (1<<1)
#define IDENTITY_TYPE_MAGIC (1<<2)

#define IDENTITY_UNKNOWN 0
#define IDENTITY_QUALITY (1<<0)
#define IDENTITY_PROPERTIES (1<<1)
#define IDENTITY_FULL (IDENTITY_QUALITY | IDENTITY_PROPERTIES)

/atom
	var/description_info
	var/description_fluff
	var/description_antag

/datum/identification
	var/obj/holder = null
	var/true_name = null
	var/true_desc = null
	var/true_description_info = null
	var/true_description_fluff = null
	var/true_description_antag = null
	var/identified = IDENTITY_UNKNOWN
	var/unidentified_name = null
	var/unidentified_desc = "You're not too sure what this is."
	var/unidentified_description_info = "This object is unidentified, and as such its properties are unknown. Using this object may be dangerous."
	var/list/naming_lists = list()
	var/identification_type = IDENTITY_TYPE_NONE

/datum/identification/New(obj/new_holder)
	holder = new_holder
	if(holder)
		record_true_identity()
		update_name()

/datum/identification/Destroy()
	holder = null
	return ..()

/datum/identification/proc/record_true_identity()
	if(!holder)
		return
	true_name = holder.name
	true_desc = holder.desc
	true_description_info = holder.description_info
	true_description_fluff = holder.description_fluff
	true_description_antag = holder.description_antag

/datum/identification/proc/identify(new_identity = IDENTITY_FULL, mob/user)
	if(!holder || (new_identity & identified) == new_identity)
		return
	identified |= new_identity
	if(user)
		switch(identified)
			if(IDENTITY_QUALITY)
				to_chat(user, SPAN_NOTICE("You've identified \the [holder]'s quality."))
			if(IDENTITY_PROPERTIES)
				to_chat(user, SPAN_NOTICE("You've identified \the [holder]'s functionality as a [true_name]."))
			if(IDENTITY_FULL)
				to_chat(user, SPAN_NOTICE("You've identified \the [holder] as a [true_name], and its quality."))
		update_name()
		holder.update_icon()

/datum/identification/proc/unidentify(new_identity = IDENTITY_UNKNOWN, mob/user)
	identified &= ~new_identity
	update_name()
	if(holder)
		holder.update_icon()
	if(user)
		switch(identified)
			if(IDENTITY_QUALITY)
				to_chat(user, SPAN_WARNING("You forgot what \the [holder] actually did..."))
			if(IDENTITY_PROPERTIES)
				to_chat(user, SPAN_WARNING("You forgot \the [holder]'s quality..."))
			if(IDENTITY_UNKNOWN)
				to_chat(user, SPAN_WARNING("You forgot everything about \the [holder]."))

/datum/identification/proc/update_name()
	if(!holder)
		return
	if(identified & IDENTITY_PROPERTIES)
		holder.name = true_name
		holder.desc = true_desc
		holder.description_info = true_description_info
		holder.description_fluff = true_description_fluff
		holder.description_antag = true_description_antag
		return
	if(!unidentified_name)
		unidentified_name = generate_unidentified_name()
	holder.name = unidentified_name
	holder.desc = unidentified_desc
	holder.description_info = unidentified_description_info
	holder.description_fluff = null
	holder.description_antag = null

/datum/identification/proc/generate_unidentified_name()
	if(!LAZYLEN(naming_lists))
		return "unidentified object"
	var/list/new_name = list()
	for(var/i in naming_lists)
		var/list/current_list = i
		new_name += pick(current_list)
	return jointext(new_name, " ")

/datum/identification/mechanical
	naming_lists = list(
		list("unidentified", "unknown", "strange", "weird", "unfamiliar", "peculiar", "mysterious", "bizarre", "odd"),
		list("device", "apparatus", "gadget", "mechanism", "appliance", "machine", "equipment", "invention", "contraption"),
	)
	identification_type = IDENTITY_TYPE_TECH

/datum/identification/hypo
	naming_lists = list(
		list("unidentified", "unknown", "unmarked", "blank", "refilled", "custom", "modified", "questionable", "suspicious"),
		list("autoinjector"),
	)
	unidentified_desc = "An autoinjector that does not give any indication towards what is inside. The case is also sealed tight and the liquids contained cannot be removed except by injecting it into someone. Do you feel lucky?"
	unidentified_description_info = "A skilled chemist with a specialized machine can identify this autoinjector. Blindly using the autoinjector is risky and can be dangerous."
	identification_type = IDENTITY_TYPE_CHEMICAL


/obj/item/proc/hide_identity()
	if(!identity)
		identity = new identity_type(src)
	else
		identity.unidentify()

/obj/item/proc/identify(identity_type = IDENTITY_FULL, mob/user)
	if(identity)
		identity.identify(identity_type, user)

/obj/item/proc/is_identified(identity_type = IDENTITY_FULL)
	if(!identity)
		return TRUE
	return identity_type & identity.identified
