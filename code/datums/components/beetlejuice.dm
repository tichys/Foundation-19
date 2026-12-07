
/datum/component/beetlejuice
	var/keyword
	var/list/first_heard
	var/list/count
	var/max_delay = 3 SECONDS
	var/min_count = 3
	var/cooldown = 30 SECONDS
	var/active = TRUE
	var/case_sensitive = FALSE
	var/regex/R

/datum/component/beetlejuice/Initialize(case_sensitive = FALSE, cooldown = 30 SECONDS)
	if(!ismovable(parent))
		return COMPONENT_INCOMPATIBLE

	first_heard = list()
	count = list()
	src.case_sensitive = case_sensitive
	src.cooldown = cooldown

	var/atom/movable/O = parent
	keyword = O.name
	if(ismob(O))
		var/mob/M = parent
		keyword = M.real_name
	update_regex()

	RegisterSignal(GLOB, COMSIG_GLOB_LIVING_SAY_SPECIAL, PROC_REF(say_react))

/datum/component/beetlejuice/Destroy(force, silent)
	UnregisterSignal(GLOB, COMSIG_GLOB_LIVING_SAY_SPECIAL)
	return ..()

/datum/component/beetlejuice/proc/update_regex()
	var/static/list/regex_metachars = list("\\", ".", "*", "+", "?", "(", ")", "^", "$", "|", "\[", "\]", "/")
	var/escaped_keyword = ""
	for(var/i = 1 to length(keyword))
		var/char = copytext(keyword, i, i + 1)
		if(char in regex_metachars)
			escaped_keyword += "\\"
		escaped_keyword += char
	R = regex("[escaped_keyword]", "g[case_sensitive ? "" : "i"]")

/datum/component/beetlejuice/proc/say_react(datum/source, mob/speaker, message)
	SIGNAL_HANDLER

	if(!speaker || speaker == parent || !message || !active)
		return
	var/found = R.Find(message)
	if(!found)
		return
	var/occurrences = 1
	while(R.Find(message))
		occurrences++
	R.next = 1

	if(!first_heard[speaker] || (first_heard[speaker] + max_delay < world.time))
		first_heard[speaker] = world.time
		count[speaker] = 0
	count[speaker] += occurrences
	if(count[speaker] >= min_count)
		first_heard -= speaker
		count -= speaker
		apport(speaker)

/datum/component/beetlejuice/proc/apport(atom/target)
	var/atom/movable/AM = parent
	do_teleport(AM, get_turf(target))
	active = FALSE
	addtimer(CALLBACK(src, PROC_REF(reactivate)), cooldown)

/datum/component/beetlejuice/proc/reactivate()
	active = TRUE
