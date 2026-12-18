GLOBAL_VAR_INIT(total_runtimes, 0)
GLOBAL_VAR_INIT(total_runtimes_skipped, 0)
GLOBAL_VAR_INIT(actual_error_file_line, new/regex("^%% (.*?),(.*?) %% "))

#ifdef DEBUG
/world/Error(exception/E)
	if(!istype(E)) //Something threw an unusual exception
		log_world("\[[time_stamp()]] Uncaught exception: [E]")
		return ..()

	// recursion overflow runtimes; byond bug ID:2306577 means the stack is already at its limit here~
	// any non-builtin proc call in this block or above it can overflow again and end the handler silently; so builtins only~
	if(copytext(E.name, 1, 32) == "Maximum recursion level reached") // 32 is the length of that text plus 1~
		var/list/proc_path_to_count = list()
		var/crashed = FALSE
		// dreamchecker suite-1.9 in CI doesn't know /callee or caller; byond has both since 515 so it's hidden from the linter only~
#ifndef SPACEMAN_DMM
		try
			// count each proc on the call stack so the one that recurses stands out~
			var/callee/stack_entry = caller
			while(!isnull(stack_entry))
				proc_path_to_count[stack_entry.proc] += 1
				stack_entry = stack_entry.caller
		catch
			// walking the stack can fail this deep too; keep what was counted~
			crashed = TRUE
#endif

		var/list/split = splittext(E.desc, "\n")
		for(var/i in 1 to length(split))
			if(split[i] != "" || copytext(split[1], 1, 2) != "  ")
				split[i] = "  [split[i]]"
		split += "--Stack Info [crashed ? "(Crashed, may be missing info)" : ""]:"
		for(var/path in proc_path_to_count)
			split += "  [path] = [proc_path_to_count[path]]"
		E.desc = jointext(split, "\n")
		// one builtin write to the log and no helper procs; time2text() since station time needs a proc~
		// no log_world() after it on purpose; on 516.1661 it would log the error twice~
		to_file(world.log, "\[[time2text(world.timeofday, "hh:mm:ss")]] Runtime Error: [E.name]\n[E.desc]")
		return

	var/static/list/error_last_seen = list()
	var/static/list/error_cooldown = list() /* Error_cooldown items will either be positive(cooldown time) or negative(silenced error)
												If negative, starts at -1, and goes down by 1 each time that error gets skipped*/

	if(!error_last_seen) // A runtime is occurring too early in start-up initialization
		return ..()

	GLOB.total_runtimes++

	var/efile = E.file
	var/eline = E.line

	var/regex/actual_error_file_line = GLOB.actual_error_file_line
	// GLOB vars are not initialized during the earliest runtimes; a null
	// regex here would crash the handler itself and cascade.
	if(actual_error_file_line && regex_find(actual_error_file_line, E.name))
		efile = actual_error_file_line.group[1]
		eline = actual_error_file_line.group[2]
		E.name = replacetext_char(E.name, actual_error_file_line, "")

	var/erroruid = "[efile],[eline]"
	var/last_seen = error_last_seen[erroruid]
	var/cooldown = error_cooldown[erroruid] || 0

	if(last_seen == null)
		error_last_seen[erroruid] = world.time
		last_seen = world.time

	if(cooldown < 0)
		error_cooldown[erroruid]-- //Used to keep track of skip count for this error
		GLOB.total_runtimes_skipped++
		return //Error is currently silenced, skip handling it
	//Handle cooldowns and silencing spammy errors
	var/silencing = FALSE

	// We can runtime before config is initialized because BYOND initialize objs/map before a bunch of other stuff happens.
	// This is a bunch of workaround code for that. Hooray!

	var/configured_error_cooldown = initial(config.error_cooldown)
	var/configured_error_limit = initial(config.error_limit)
	var/configured_error_silence_time = initial(config.error_silence_time)
	if(config)
		configured_error_cooldown = config.error_cooldown
		configured_error_limit = config.error_limit
		configured_error_silence_time = config.error_silence_time


	//Each occurence of an unique error adds to its cooldown time...
	cooldown = max(0, cooldown - (world.time - last_seen)) + configured_error_cooldown
	// ... which is used to silence an error if it occurs too often, too fast
	if(cooldown > configured_error_cooldown * configured_error_limit)
		cooldown = -1
		silencing = TRUE
		spawn(0)
			usr = null
			sleep(configured_error_silence_time)
			var/skipcount = abs(error_cooldown[erroruid]) - 1
			error_cooldown[erroruid] = 0
			if(skipcount > 0)
				to_world_log("\[[time_stamp()]] Skipped [skipcount] runtimes in [erroruid].")
				GLOB.error_cache.log_error(E, skip_count = skipcount)

	error_last_seen[erroruid] = world.time
	error_cooldown[erroruid] = cooldown

	var/list/usrinfo = null
	var/locinfo
	if(istype(usr))
		usrinfo = list("  usr: [log_info_line(usr)]")
		locinfo = log_info_line(usr.loc)
		if(locinfo)
			usrinfo += "  usr.loc: [locinfo]"
	// The proceeding mess will almost definitely break if error messages are ever changed
	var/list/splitlines = splittext(E.desc, "\n")
	var/list/desclines = list()
	if(LAZYLEN(splitlines) > ERROR_USEFUL_LEN) // If there aren't at least three lines, there's no info
		for(var/line in splitlines)
			if(LAZYLEN(line) < 3 || findtext(line, "source file:") || findtext(line, "usr.loc:"))
				continue
			if(findtext(line, "usr:"))
				if(usrinfo)
					desclines.Add(usrinfo)
					usrinfo = null
				continue // Our usr info is better, replace it

			if(copytext(line, 1, 3) != "  ")
				desclines += ("  " + line) // Pad any unpadded lines, so they look pretty
			else
				desclines += line
	if(usrinfo) //If this info isn't null, it hasn't been added yet
		desclines.Add(usrinfo)
	if(silencing)
		desclines += "  (This error will now be silenced for [configured_error_silence_time / 600] minutes)"
	if(GLOB.error_cache)
		GLOB.error_cache.log_error(E, desclines)

	to_world_log("\[[time_stamp()]] Runtime in [erroruid]: [E]")
	for(var/line in desclines)
		to_world_log(line)

#endif
