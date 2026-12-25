/decl/webhook
	var/id
	var/list/urls
	var/mentions

/decl/webhook/proc/get_message(list/data)
	. = list()

/decl/webhook/proc/get_mentions(list/data)
	. = mentions

/decl/webhook/proc/http_post(target_url, payload)
	if (!target_url)
		return -1

	var/result = call_ext(HTTP_POST_DLL_LOCATION, "send_post_request")(target_url, payload, json_encode(list("Content-Type" = "application/json")))

	result = json_decode(result)
	if (result["error_code"])
		log_debug("byhttp error: [result["error"]] ([result["error_code"]])")
		return result["error_code"]

	return list(
		"status_code" = result["status_code"],
		"body" = result["body"]
	)

/decl/webhook/proc/send(list/data)
	var/message = get_message(data)
	if(message)
		var/mention_text = get_mentions(data)
		if(mention_text)
			if(message["content"])
				message["content"] = "[mention_text]: [message["content"]]"
			else
				message["content"] = "[mention_text]"
		message = json_encode(message)
		. = TRUE
		for(var/target_url in urls)
			var/list/httpresponse = http_post(target_url, message)
			if(!islist(httpresponse))
				. = FALSE
				continue
			switch(httpresponse["status_code"])
				if (200 to 299)
					continue
				if (400 to 599)
					log_debug("Webhooks: HTTP error code while sending to '[target_url]': [httpresponse["status_code"]]. Data: [httpresponse["body"]].")
				else
					log_debug("Webhooks: unknown HTTP code while sending to '[target_url]': [httpresponse["status_code"]]. Data: [httpresponse["body"]].")
			. = FALSE

/decl/webhook/ahelp_sent
	id = WEBHOOK_AHELP_SENT

/decl/webhook/ahelp_sent/get_message(list/data)
	. = ..()
	.["embeds"] = list(list(
		"title" = data["name"],
		"description" = data["body"],
		"color" = data["color"] || COLOR_WEBHOOK_DEFAULT
	))

/decl/webhook/ahelp_sent/get_mentions(list/data)
	if(length(GLOB.admins))
		return null
	. = ..()

/decl/webhook/fax_sent
	id = WEBHOOK_FAX_SENT

/decl/webhook/fax_sent/get_message(list/data)
	. = ..()
	.["embeds"] = list(list(
		"title" = data["name"],
		"description" = data["body"],
		"color" = COLOR_WEBHOOK_DEFAULT
	))
