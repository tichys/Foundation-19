SUBSYSTEM_DEF(http)
	name = "HTTP"
	flags = SS_TICKER | SS_BACKGROUND | SS_NO_INIT
	wait = 1
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY

	var/list/datum/http_request/active_async_requests = list()
	var/list/datum/http_request/retry_async_requests = list()
	var/logging_enabled = FALSE
	var/total_requests = 0
	var/max_retry_count = 3

/datum/controller/subsystem/http/stat_entry(msg)
	return "P: [length(active_async_requests)] | R: [length(retry_async_requests)] | T: [total_requests]"

/datum/controller/subsystem/http/fire(resumed)
	for(var/r in retry_async_requests)
		var/datum/http_request/req = r
		if(world.time >= req.retry_at)
			active_async_requests += req
			retry_async_requests -= req

	for(var/r in active_async_requests)
		var/datum/http_request/req = r
		if(req.is_complete())
			active_async_requests -= req
			var/datum/http_response/res = req.into_response()

			if(logging_enabled)
				var/list/log_data = list()
				log_data += "BEGIN ASYNC RESPONSE (ID: [req.id] RETRY: [req.retry_count])"
				if(res.errored)
					log_data += "\t ----- RESPONSE ERROR -----"
					log_data += "\t [res.error]"
				else
					log_data += "\tResponse status code: [res.status_code]"
					log_data += "\tResponse body: [res.body]"
					log_data += "\tResponse headers: [json_encode(res.headers)]"
				log_data += "END ASYNC RESPONSE (ID: [req.id])"
				log_debug(log_data.Join("\n"))

			if((res.status_code == 429 || res.status_code == 503) && islist(res.headers) && ("retry-after" in res.headers))
				var/retry_after = text2num(res.headers["retry-after"])
				if(retry_after == 0)
					if(req.cb)
						req.cb.InvokeAsync(res)
					continue
				if(req.retry_count >= max_retry_count)
					if(req.cb)
						req.cb.InvokeAsync(res)
					continue
				req.retry_at = world.time + (retry_after * 10)
				req.retry_count++
				retry_async_requests += req
				continue

			if(req.cb)
				req.cb.InvokeAsync(res)

/datum/controller/subsystem/http/proc/create_async_request(method, url, body = "", list/headers, datum/callback/proc_callback)
	var/datum/http_request/req = new()
	req.prepare(method, url, body, headers)
	if(proc_callback)
		req.cb = proc_callback
	req.begin_async()
	active_async_requests += req
	total_requests++

	if(logging_enabled)
		var/list/log_data = list()
		log_data += "BEGIN ASYNC REQUEST (ID: [req.id])"
		log_data += "\t[uppertext(req.method)] [req.url]"
		log_data += "\tRequest body: [req.body]"
		log_data += "\tRequest headers: [req.headers]"
		log_data += "END ASYNC REQUEST (ID: [req.id])"
		log_debug(log_data.Join("\n"))
