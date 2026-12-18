/var/repository/decls/decls_repository = new()

/repository/decls
	var/list/fetched_decls
	var/list/fetched_decl_types
	var/list/fetched_decl_subtypes
	// uid to decl type; built from initial() values so no decl is made early~
	var/list/fetched_decl_ids

/repository/decls/New()
	..()
	fetched_decls = list()
	fetched_decl_types = list()
	fetched_decl_subtypes = list()
	fetched_decl_ids = list()
	for(var/decl_type in subtypesof(/decl))
		var/decl/decl_proto = decl_type
		var/decl_uid = initial(decl_proto.uid)
		// parents come first so an inherited uid stays on the parent; the uid unit test fails on duplicates~
		if(istext(decl_uid) && !fetched_decl_ids[decl_uid])
			fetched_decl_ids[decl_uid] = decl_type

/repository/decls/proc/get_decl(decl_type)
	. = fetched_decls[decl_type]
	if(!.)
		. = new decl_type()
		fetched_decls[decl_type] = .

		var/decl/decl = .
		if(istype(decl))
			decl.Initialize()

// the decl with this uid or null; safe with player input from hrefs and TGUI params and saves~
/repository/decls/proc/get_decl_by_id(decl_uid)
	if(!istext(decl_uid))
		return null
	var/decl_type = fetched_decl_ids[decl_uid]
	if(decl_type)
		return get_decl(decl_type)

/repository/decls/proc/get_decls(list/decl_types)
	. = list()
	for(var/decl_type in decl_types)
		.[decl_type] = get_decl(decl_type)

/repository/decls/proc/get_decls_unassociated(list/decl_types)
	. = list()
	for(var/decl_type in decl_types)
		. += get_decl(decl_type)

/repository/decls/proc/get_decls_of_type(decl_prototype)
	. = fetched_decl_types[decl_prototype]
	if(!.)
		. = get_decls(typesof(decl_prototype))
		fetched_decl_types[decl_prototype] = .

/repository/decls/proc/get_decls_of_subtype(decl_prototype)
	. = fetched_decl_subtypes[decl_prototype]
	if(!.)
		. = get_decls(subtypesof(decl_prototype))
		fetched_decl_subtypes[decl_prototype] = .

/decl
	// unique text id for UIs and hrefs and saves; never change or reuse one since saved preferences point at it~
	// subtypes inherit it so give every concrete subtype its own~
	var/uid
	// bitflags; i.e; DECL_FLAG_MANDATORY_UID~
	var/decl_flags = 0

/decl/proc/Initialize()
	SHOULD_CALL_PARENT(TRUE)
	SHOULD_NOT_SLEEP(TRUE)

/decl/Destroy()
	SHOULD_CALL_PARENT(FALSE)
	crash_with("Prevented attempt to delete a decl instance: [log_info_line(src)]")
	return QDEL_HINT_LETMELIVE // Prevents Decl destruction
