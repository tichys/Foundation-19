#define SCP_ZONE_LCZ "lcz"
#define SCP_ZONE_HCZ "hcz"
#define SCP_ZONE_EZ "ez"
#define SCP_ZONE_DCLASS "dclass"
#define SCP_ZONE_SURFACE "surface"

#define SEC_LEVEL_GREEN "green"
#define SEC_LEVEL_BLUE "blue"
#define SEC_LEVEL_NAVY "navy"
#define SEC_LEVEL_YELLOW "yellow"
#define SEC_LEVEL_RED "red"
#define SEC_LEVEL_BLACK "black"
#define SEC_LEVEL_PITCHBLACK "pitchblack"
#define SEC_LEVEL_DELTA "delta"

/proc/scp_zone_of(area/A)
	if(!A)
		return ""
	var/t = "[A.type]"
	if(findtext(t, "/llcz") || findtext(t, "/ulcz") || findtext(t, "/lcz"))
		return SCP_ZONE_LCZ
	if(findtext(t, "/uhcz") || findtext(t, "/lhcz") || findtext(t, "/hcz"))
		return SCP_ZONE_HCZ
	if(findtext(t, "/uez") || findtext(t, "/entrancezone"))
		return SCP_ZONE_EZ
	if(findtext(t, "/surface") || findtext(t, "/upper_surface"))
		return SCP_ZONE_SURFACE
	if(findtext(t, "/dclass") || findtext(t, "/d-class"))
		return SCP_ZONE_DCLASS
	return ""

/proc/scp_zone_is(area/A, zone)
	return scp_zone_of(A) == zone

/proc/scp_get_security_state()
	if(!GLOB.using_map)
		return null
	return decls_repository.get_decl(GLOB.using_map.security_state)

/proc/scp_security_tag(decl/security_level/L)
	if(!L || !L.name)
		return ""
	return replacetext(L.name, "code ", "")

/proc/scp_current_security_tag()
	var/decl/security_state/state = scp_get_security_state()
	if(!state || !state.current_security_level)
		return ""
	return scp_security_tag(state.current_security_level)

/proc/scp_security_is(tag)
	return scp_current_security_tag() == tag

/proc/scp_set_security_level(tag)
	var/decl/security_state/state = scp_get_security_state()
	if(!state)
		return FALSE
	for(var/decl/security_level/L in state.all_security_levels)
		if(scp_security_tag(L) == tag)
			var/changed = state.set_security_level(L, TRUE)
			if(changed && GLOB.using_map && GLOB.scp_research_director && GLOB.scp_research_director.has_tech_effect("saferoom_autonomy"))
				if(tag in list("red", "black", "delta"))
					GLOB.using_map.bolt_saferooms()
				else
					GLOB.using_map.unbolt_saferooms()
			return changed
	return FALSE
