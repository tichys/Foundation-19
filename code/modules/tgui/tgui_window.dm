/*!
 * Copyright (c) 2020 Aleksej Komarov
 * SPDX-License-Identifier: MIT
 */

/datum/tgui_window
	var/id
	var/client/client
	var/pooled
	var/pool_index
	var/is_browser = FALSE
	var/status = TGUI_WINDOW_CLOSED
	var/locked = FALSE
	var/datum/tgui/locked_by
	var/datum/subscriber_object
	var/subscriber_delegate
	var/fatally_errored = FALSE
	var/message_queue
	var/sent_assets = list()
	var/suspend_ownership = null
	var/needs_fresh_page = FALSE
	// Vars passed to initialize proc (and saved for later)
	var/initial_strict_mode
	var/initial_fancy
	var/initial_assets
	var/initial_inline_html
	var/initial_inline_js
	var/initial_inline_css
	var/mouse_event_macro_set = FALSE
	/// Probe: only the first outgoing update per page is logged.
	var/sent_probe_update = FALSE

/// Client-side diagnostic probe. Injected into every tgui page: hooks
/// window.update, reports boot progress, whether the tgui bundle registered
/// its listeners, and whether React rendered. Reports stop once the UI is
/// known to render. Set tgui_probe_enabled to FALSE to disable.
var/tgui_probe_enabled = TRUE
var/tgui_probe_js = "var __tguiProbe = { updates: 0, rendered: false };\nvar __tguiOrigUpdate = window.update;\nvar __tguiProbeUpdate = function (rawMessage) { __tguiProbe.updates++; try { return __tguiOrigUpdate(rawMessage); } catch (e) { Byond.sendMessage('probe', { stage: 'update-throw', error: String(e) }); throw e; } };\n// Carry over the properties the bundle relies on (flushQueue, listeners,\n// queue, queueActive) -- a bare function replacement would strip them and\n// crash Byond.subscribe with 'flushQueue is not a function'.\nfor (var __tguiProbeKey in __tguiOrigUpdate) { __tguiProbeUpdate\[__tguiProbeKey\] = __tguiOrigUpdate\[__tguiProbeKey\]; }\nwindow.update = __tguiProbeUpdate;\nvar __tguiProbeRoot = function () { var r = document.getElementById('react-root'); return r ? r.childNodes.length : -1; };\nvar __tguiProbeSend = function (stage) { Byond.sendMessage('probe', { stage: stage, updates: __tguiProbe.updates, queued: window.update.queue ? window.update.queue.length : -1, listeners: window.update.listeners ? window.update.listeners.length : -1, rootNodes: __tguiProbeRoot(), href: String(location.href) }); };\nsetTimeout(function () { __tguiProbeSend('boot-1500ms'); }, 1500);\nsetTimeout(function () { __tguiProbeSend('boot-6000ms'); }, 6000);\nsetInterval(function () { var n = __tguiProbeRoot(); if (n > 0) { if (!__tguiProbe.rendered) { __tguiProbe.rendered = true; __tguiProbeSend('rendered'); } return; } __tguiProbeSend('tick'); }, 5000);\n"

/**
 * public
 *
 * Create a new tgui window.
 *
 * required client /client
 * required id string A unique window identifier.
 */
/datum/tgui_window/New(client/client, id, pooled = FALSE)
	src.id = id
	src.client = client
	src.client.tgui_windows[id] = src
	src.pooled = pooled
	if(pooled)
		src.pool_index = TGUI_WINDOW_INDEX(id)

/**
 * public
 *
 * Initializes the window with a fresh page. Puts window into the "loading"
 * state. You can begin sending messages right after initializing. Messages
 * will be put into the queue until the window finishes loading.
 *
 * optional strict_mode bool - Enables strict error handling and BSOD.
 * optional fancy bool - If TRUE and if this is NOT a panel, will hide the window titlebar.
 * optional assets list - List of assets to load during initialization.
 * optional inline_html string - Custom HTML to inject.
 * optional inline_js string - Custom JS to inject.
 * optional inline_css string - Custom CSS to inject.
 */
/datum/tgui_window/proc/initialize(
		strict_mode = FALSE,
		fancy = FALSE,
		assets = list(),
		inline_html = "",
		inline_js = "",
		inline_css = "")
	log_tgui(client,
		context = "[id]/initialize",
		window = src)
	if(!client)
		return
	if(isfile(inline_html) && !length(file2text(inline_html)))
		log_tgui(client, "Error: [id] inline_html is EMPTY (cloud placeholder or unreadable file). The page will not function.",
			window = src)
	if(isfile(inline_js) && !length(file2text(inline_js)))
		log_tgui(client, "Error: [id] inline_js is EMPTY (cloud placeholder or unreadable file). The page will not function.",
			window = src)
	if(isfile(inline_css) && !length(file2text(inline_css)))
		log_tgui(client, "Error: [id] inline_css is EMPTY (cloud placeholder or unreadable file). The page will not function.",
			window = src)
	src.initial_fancy = fancy
	src.initial_assets = assets
	src.initial_inline_html = inline_html
	src.initial_inline_js = inline_js
	src.initial_inline_css = inline_css
	status = TGUI_WINDOW_LOADING
	fatally_errored = FALSE
	sent_probe_update = FALSE
	// Build window options
	var/options = "file=[id].html;can_minimize=0;auto_format=0;"
	// Remove titlebar and resize handles for a fancy window
	if(fancy)
		options += "titlebar=0;can_resize=0;"
	else
		options += "titlebar=1;can_resize=1;"
	// Generate page html
	var/html = SStgui.basehtml
	html = replacetextEx(html, "\[tgui:windowId]", id)
	html = replacetextEx(html, "\[tgui:strictMode]", strict_mode)
	// Inject assets
	var/inline_assets_str = ""
	for(var/datum/asset/asset in assets)
		var/mappings = asset.get_url_mappings()
		for(var/name in mappings)
			var/url = mappings[name]
			// Not encoding since asset strings are considered safe
			if(copytext(name, -4) == ".css")
				inline_assets_str += "Byond.loadCss('[url]', true);\n"
			else if(copytext(name, -3) == ".js")
				inline_assets_str += "Byond.loadJs('[url]', true);\n"
		asset.send(client)
	if(length(inline_assets_str))
		inline_assets_str = "<script>\n" + inline_assets_str + "</script>\n"
	// NOTE: no trailing newline in the pattern — CRLF line endings in the
	// compiled-in tgui.html would otherwise silently skip asset injection,
	// leaving every window an empty black page.
	html = replacetextEx(html, "<!-- tgui:assets -->", inline_assets_str)
	// Inject inline HTML
	if (inline_html)
		html = replacetextEx(html, "<!-- tgui:inline-html -->", isfile(inline_html) ? file2text(inline_html) : inline_html)
	// Inject inline JS (plus the diagnostic probe, which must be installed
	// before the bundle's deferred script executes and before the page's
	// final inline script sends 'ready')
	var/injected_js = ""
	if(tgui_probe_enabled)
		injected_js = tgui_probe_js
	if (inline_js)
		var/inline_js_text = isfile(inline_js) ? file2text(inline_js) : inline_js
		injected_js = length(injected_js) ? "[inline_js_text]\n[injected_js]" : inline_js_text
	if (length(injected_js))
		injected_js = "<script>\n'use strict';\n[injected_js]\n</script>"
		html = replacetextEx(html, "<!-- tgui:inline-js -->", injected_js)
	// Inject inline CSS
	if (inline_css)
		inline_css = "<style>\n[isfile(inline_css) ? file2text(inline_css) : inline_css]\n</style>"
		html = replacetextEx(html, "<!-- tgui:inline-css -->", inline_css)
	// Client can vanish mid-initialize (logout racing lobby panel open);
	// every window operation past this point would throw "bad client".
	if(!client)
		return
	winset(client, id, "is-visible=true")
	client << browse(HTML_SKELETON(html), "window=[id];[options]")
	winset(client, id, "is-visible=true")
	addtimer(CALLBACK(src, PROC_REF(ensure_visible), client), 0.5 SECONDS)
	if(!client)
		return
	// Detect whether the control is a browser
	is_browser = winexists(client, id) == "BROWSER"
	if(tgui_probe_enabled)
		log_game("TGUI-WIN PROBE: [id] initialize len=[length(html)] winexists=[winexists(client, id)] is_browser=[is_browser]")
	// Instruct the client to signal UI when the window is closed.
	if(!is_browser)
		winset(client, id, "on-close=\"uiclose [id]\"")

/**
 * public
 *
 * Reinitializes the panel with previous data used for initialization.
 */
/datum/tgui_window/proc/reinitialize()
	initialize(
		strict_mode = initial_strict_mode,
		fancy = initial_fancy,
		assets = initial_assets,
		inline_html = initial_inline_html,
		inline_js = initial_inline_js,
		inline_css = initial_inline_css)
	// Resend assets
	for(var/datum/asset/asset in sent_assets)
		send_asset(asset)

/**
 * public
 *
 * Checks if the window is ready to receive data.
 *
 * return bool
 */
/datum/tgui_window/proc/is_ready()
	return status == TGUI_WINDOW_READY

/**
 * public
 *
 * Checks if the window can be sanely suspended.
 *
 * return bool
 */
/datum/tgui_window/proc/can_be_suspended()
	return !fatally_errored \
		&& pooled \
		&& pool_index > 0 \
		&& pool_index <= TGUI_WINDOW_SOFT_LIMIT \
		&& status == TGUI_WINDOW_READY

/**
 * public
 *
 * Acquire the window lock. Pool will not be able to provide this window
 * to other UIs for the duration of the lock.
 *
 * Can be given an optional tgui datum, which will be automatically
 * subscribed to incoming messages via the on_message proc.
 *
 * optional ui /datum/tgui
 */
/datum/tgui_window/proc/acquire_lock(datum/tgui/ui)
	locked = TRUE
	locked_by = ui

/**
 * public
 *
 * Release the window lock.
 */
/datum/tgui_window/proc/release_lock()
	// Clean up assets sent by tgui datum which requested the lock
	if(locked)
		sent_assets = list()
		suspend_ownership = locked_by
	locked = FALSE
	locked_by = null

/**
 * public
 *
 * Subscribes the datum to consume window messages on a specified proc.
 *
 * Note, that this supports only one subscriber, because code for that
 * is simpler and therefore faster. If necessary, this can be rewritten
 * to support multiple subscribers.
 */
/datum/tgui_window/proc/subscribe(datum/object, delegate)
	subscriber_object = object
	subscriber_delegate = delegate

/**
 * public
 *
 * Unsubscribes the datum. Do not forget to call this when cleaning up.
 */
/datum/tgui_window/proc/unsubscribe(datum/object)
	subscriber_object = null
	subscriber_delegate = null

/**
 * public
 *
 * Close the UI.
 *
 * optional can_be_suspended bool
 */
/datum/tgui_window/proc/close(can_be_suspended = TRUE)
	// The client can be qdel'd between close_user_uis and this call
	// (logout/inactivity kick) -- every use below must re-check.
	if(!client || QDELETED(client))
		return
	if(mouse_event_macro_set)
		remove_mouse_macro()
	if(can_be_suspended && can_be_suspended())
		log_tgui(client,
			context = "[id]/close (suspending)",
			window = src)
		status = TGUI_WINDOW_READY
		suspend_ownership = locked_by || suspend_ownership
		needs_fresh_page = TRUE
		send_message("suspend")
		// Deterministic hide: the page's own ack (winset is-visible false)
		// is a convenience, not a requirement. If the page is stale,
		// throttled, or crashed mid-error, the echo is never processed and
		// the window would sit visible forever. Hide it server-side;
		// initialize() re-shows the window when a UI claims it again.
		// Client can vanish mid-close (logout racing this call).
		if(client && !QDELETED(client))
			// A disconnecting client can pass the ref checks above but still
			// fail any window operation ("bad client"); tolerate it.
			safe_winset(client, id, "is-visible=false")
			addtimer(CALLBACK(src, PROC_REF(ensure_visible), client), 3 SECONDS)
		return
	log_tgui(client,
		context = "[id]/close",
		window = src)
	// Hard close: the page is about to unload and its unload handler WILL emit
	// suspend echoes for up to 2s. Stamp ownership so on_message can discard
	// those echoes when a new UI claims this window in the meantime.
	suspend_ownership = locked_by || suspend_ownership
	needs_fresh_page = TRUE
	release_lock()
	status = TGUI_WINDOW_CLOSED
	message_queue = null
	// Do not close the window to give user some time
	// to read the error message.
	if(!fatally_errored && client && !QDELETED(client))
		try
			client << browse(null, "window=[id]")
		catch
			return

/**
 * public
 *
 * Sends a message to tgui window.
 *
 * required type string Message type
 * required payload list Message payload
 * optional force bool Send regardless of the ready status.
 */
/datum/tgui_window/proc/send_message(type, payload, force)
	if(!client)
		return
	var/message = TGUI_CREATE_MESSAGE(type, payload)
	if(tgui_probe_enabled && type == "update" && !sent_probe_update)
		sent_probe_update = TRUE
		log_game("TGUI-WIN PROBE: [id] send=update len=[length(message)] target=[is_browser ? "[id]:update" : "[id].browser:update"] status=[status]")
	// Place into queue if window is still loading
	if(!force && status != TGUI_WINDOW_READY)
		if(!message_queue)
			message_queue = list()
		message_queue += list(message)
		return
	client << output(message, is_browser \
		? "[id]:update" \
		: "[id].browser:update")

/**
 * public
 *
 * Sends a raw payload to tgui window.
 *
 * required message string JSON+urlencoded blob to send.
 * optional force bool Send regardless of the ready status.
 */
/datum/tgui_window/proc/send_raw_message(message, force)
	if(!client)
		return
	// Place into queue if window is still loading
	if(!force && status != TGUI_WINDOW_READY)
		if(!message_queue)
			message_queue = list()
		message_queue += list(message)
		return
	client << output(message, is_browser \
		? "[id]:update" \
		: "[id].browser:update")

/**
 * public
 *
 * Makes an asset available to use in tgui.
 *
 * required asset datum/asset
 *
 * return bool - TRUE if any assets had to be sent to the client
 */
/datum/tgui_window/proc/send_asset(datum/asset/asset)
	if(!client || !asset)
		return
	sent_assets |= list(asset)
	. = asset.send(client)
	if(istype(asset, /datum/asset/spritesheet))
		var/datum/asset/spritesheet/spritesheet = asset
		send_message("asset/stylesheet", spritesheet.css_filename())
	send_raw_message(asset.get_serialized_url_mappings())

/**
 * private
 *
 * Sends queued messages if the queue wasn't empty.
 */
/datum/tgui_window/proc/flush_message_queue()
	if(!client || !message_queue)
		return
	if(tgui_probe_enabled)
		log_game("TGUI-WIN PROBE: [id] flush n=[length(message_queue)] is_browser=[is_browser]")
	for(var/message in message_queue)
		client << output(message, is_browser \
			? "[id]:update" \
			: "[id].browser:update")
	message_queue = null

/**
 * public
 *
 * Replaces the inline HTML content.
 *
 * required inline_html string HTML to inject
 */
/datum/tgui_window/proc/replace_html(inline_html = "")
	client << output(url_encode(inline_html), is_browser \
		? "[id]:replaceHtml" \
		: "[id].browser:replaceHtml")

/**
 * private
 *
 * Callback for handling incoming tgui messages.
 */
/datum/tgui_window/proc/on_message(type, payload, href_list)
	// BYOND 516 race: winexists() may run before the browser control finishes
	// creating, misdetecting runtime browse() windows as non-browser and
	// routing every output to a control that doesn't exist. Re-check the
	// moment the page proves it's alive by sending a message.
	if(!is_browser && winexists(client, id) == "BROWSER")
		is_browser = TRUE
		// The original payload (if any) went to a control that didn't exist.
		// Whatever message just arrived proves the page is alive, so push a
		// fresh full update even if this wasn't a 'ready' (e.g. a probe or
		// an act arriving late would otherwise never recover the UI).
		if(locked_by && !locked_by.initialized)
			locked_by.send_update(force = TRUE)
	if(tgui_probe_enabled && (type == "ready" || type == "probe" || type == "log"))
		log_game("TGUI-WIN PROBE: [id] msg=[type] payload=[islist(payload) ? json_encode(payload) : "-"] is_browser=[is_browser]")
	// Status can be READY if user has refreshed the window.
	if(type == "ready" && status == TGUI_WINDOW_READY)
		// Resend the assets
		for(var/asset in sent_assets)
			send_asset(asset)
	// Mark this window as fatally errored which prevents it from
	// being suspended.
	if(type == "log" && href_list["fatal"])
		fatally_errored = TRUE
	// Mark window as ready since we received this message from somewhere
	if(status != TGUI_WINDOW_READY)
		status = TGUI_WINDOW_READY
		flush_message_queue()
	needs_fresh_page = FALSE
	// A 'ready' proves the CURRENT page is the live one; any stale-suspend
	// ownership left over from the previous page is moot from here on, and
	// suspends arriving after this are genuine (user closed the window).
	if(type == "ready")
		suspend_ownership = null
		// If this is the first time we see the page alive and the output
		// control was just corrected (516 winexists race), push a fresh full
		// update so the UI renders even if the original payload went to a
		// dead control.
		if(locked_by && !locked_by.initialized)
			locked_by.send_update(force = TRUE)
	// Pass message to UI that requested the lock
	if(locked && locked_by)
		var/prevent_default = locked_by.on_message(type, payload, href_list)
		if(prevent_default)
			return
	// Pass message to the subscriber
	else if(subscriber_object)
		var/prevent_default = call(
			subscriber_object,
			subscriber_delegate)(type, payload, href_list)
		if(prevent_default)
			return
	// If not locked, handle these message types
	switch(type)
		if("ping")
			send_message("ping/reply", payload)
		if("suspend")
			// Stale-suspend guard: a page we closed (hard or suspend) keeps
			// emitting 'suspend' for up to 2s from its unload handler. If a
			// NEW ui has claimed the window since, the echo belongs to the
			// DEAD page -- ignore it, otherwise it would suspend/close the
			// fresh UI. suspend_ownership is only set by close()/release_lock
			// (i.e. a dead owner) and is cleared on 'ready', so a NULL value
			// means the live page is talking to us: honor the suspend.
			if(locked_by && suspend_ownership && locked_by != suspend_ownership)
				winset(client, id, "is-visible=true")
				suspend_ownership = null
				return
			suspend_ownership = null
			close(can_be_suspended = TRUE)
		if("close")
			close(can_be_suspended = FALSE)
		if("openLink")
			client << link(href_list["url"])
		if("cacheReloaded")
			reinitialize()

/datum/tgui_window/proc/ensure_visible(client/C)
	if(!C || !status)
		return
	// Only force-show if a UI is actually holding the lock (someone is using
	// this window). Suspended-but-unused windows stay hidden for pooling.
	if(!locked || !locked_by)
		return
	// A disconnecting client can pass the ref checks but still fail any
	// window operation ("bad client"); tolerate it.
	try
		if(C.mob)
			winset(C, id, "is-visible=true")
	catch
		return

/// winset that tolerates a disconnecting client ("bad client")
/datum/tgui_window/proc/safe_winset(client/C, control, params)
	try
		winset(C, control, params)
	catch
		return FALSE
	return TRUE

/datum/tgui_window/proc/set_mouse_macro()
	if(mouse_event_macro_set)
		return

	var/list/byondToTguiEventMap = list(
		"MouseDown" = "byond/mousedown",
		"MouseUp" = "byond/mouseup"
	)

	for(var/mouseMacro in byondToTguiEventMap)
		var/command_template = ".output CONTROL PAYLOAD"
		var/event_message = TGUI_CREATE_MESSAGE(byondToTguiEventMap[mouseMacro], null)
		var target_control = is_browser \
			? "[id]:update" \
			: "[id].browser:update"
		var/with_id = replacetext(command_template, "CONTROL", target_control)
		var/full_command = replacetext(with_id, "PAYLOAD", event_message)

		var/list/params = list()
		params["parent"] = "default" //Technically this is external to tgui but whatever
		params["name"] = mouseMacro
		params["command"] = full_command

		winset(client, "[mouseMacro]Window[id]Macro", params)
	mouse_event_macro_set = TRUE

/datum/tgui_window/proc/remove_mouse_macro()
	if(!mouse_event_macro_set)
		crash_with("Unsetting mouse macro on tgui window that has none")
	var/list/byondToTguiEventMap = list(
		"MouseDown" = "byond/mousedown",
		"MouseUp" = "byond/mouseup"
	)
	for(var/mouseMacro in byondToTguiEventMap)
		winset(client, null, "[mouseMacro]Window[id]Macro.parent=null")
	mouse_event_macro_set = FALSE
