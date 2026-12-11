SUBSYSTEM_DEF(anomalous_signals)
	name = "Anomalous Signals"
	wait = 45 SECONDS

	var/list/active_signals = list()
	var/list/decoded_signals = list()
	var/list/interception_log = list()
	var/total_intercepted = 0
	var/total_decoded = 0
	var/next_signal_time = 0
	var/minimum_signal_interval = 3 MINUTES

/datum/controller/subsystem/anomalous_signals/fire(resumed = 0)
	if(world.time < next_signal_time)
		return
	if(prob(8))
		generate_signal()
		next_signal_time = world.time + minimum_signal_interval

/datum/controller/subsystem/anomalous_signals/proc/generate_signal()
	var/signal_id = "sig_[world.time]"
	var/list/frequencies = list("VHF", "UHF", "Microwave", "Subspace", "Anomalous Band", "Theta Frequency")
	var/list/origins = list("Unknown", "Deep Foundation", "Off-site Relay", "Dimensional Rift", "GOI Transmission", "SCP Emission", "Automated Beacon")
	var/frequency = pick(frequencies)
	var/origin = pick(origins)
	var/difficulty = rand(1, 5)
	var/data_fragment = generate_data_fragment()
	active_signals[signal_id] = list(
		"id" = signal_id,
		"frequency" = frequency,
		"origin" = origin,
		"difficulty" = difficulty,
		"data_fragment" = data_fragment,
		"generated" = world.time,
		"decode_progress" = 0,
		"decoded" = FALSE,
		"attempts" = 0,
	)
	total_intercepted++
	interception_log += list(list(
		"id" = signal_id,
		"event" = "intercepted",
		"frequency" = frequency,
		"origin" = origin,
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	if(length(interception_log) > 200)
		interception_log.Cut(1, 50)

/datum/controller/subsystem/anomalous_signals/proc/generate_data_fragment()
	var/list/fragments = list(
		"Containment protocol override codes detected.",
		"SCP designation coordinates embedded in carrier wave.",
		"Foundation personnel deployment schedule fragment.",
		"GOI operational frequency mapping data.",
		"Anomalous material composition analysis results.",
		"Cross-dimensional artifact location ping.",
		"Security access key fragment detected.",
		"Research data packet with encrypted header.",
		"Emergency broadcast beacon signal.",
		"SCP behavioral pattern data stream.",
	)
	return pick(fragments)

/datum/controller/subsystem/anomalous_signals/proc/attempt_decode(signal_id, mob/living/carbon/human/decoder)
	if(!active_signals[signal_id] || !ishuman(decoder))
		return FALSE
	var/list/signal = active_signals[signal_id]
	if(signal["decoded"])
		to_chat(decoder, SPAN_WARNING("This signal has already been decoded."))
		return FALSE
	signal["attempts"]++
	var/difficulty = signal["difficulty"]
	var/progress = rand(1, 3) * (6 - difficulty)
	signal["decode_progress"] += progress
	if(signal["decode_progress"] >= difficulty * 10)
		complete_decode(signal_id, decoder)
	else
		var/prog = signal["decode_progress"]
		var/req = difficulty * 10
		var/remaining = req - prog
		to_chat(decoder, SPAN_NOTICE("Decode progress: [prog]/[req]. [remaining] points remaining."))
	return TRUE

/datum/controller/subsystem/anomalous_signals/proc/complete_decode(signal_id, mob/living/carbon/human/decoder)
	if(!active_signals[signal_id])
		return FALSE
	var/list/signal = active_signals[signal_id]
	signal["decoded"] = TRUE
	total_decoded++
	var/intel_points = signal["difficulty"] * 5
	decoded_signals += list(list(
		"id" = signal_id,
		"frequency" = signal["frequency"],
		"origin" = signal["origin"],
		"difficulty" = signal["difficulty"],
		"data_fragment" = signal["data_fragment"],
		"intel_points" = intel_points,
		"decoded_by" = decoder.real_name,
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	if(length(decoded_signals) > 100)
		decoded_signals.Cut(1, 25)
	var/sig_origin = signal["origin"]
	var/sig_frag = signal["data_fragment"]
	to_chat(decoder, SPAN_NOTICE("Signal decoded! Origin: [sig_origin]. Data: [sig_frag]. +[intel_points] intel."))
	interception_log += list(list(
		"id" = signal_id,
		"event" = "decoded",
		"frequency" = signal["frequency"],
		"origin" = signal["origin"],
		"time" = time2text(world.time, "hh:mm:ss"),
	))
	active_signals -= signal_id
	return TRUE

/datum/computer_file/program/signal_interception
	filename = "signal_interception"
	filedesc = "Signal Interception"
	program_icon_state = "generic"
	program_key_state = "generic_key"
	extended_desc = "Intercept and decode anomalous transmissions for intelligence."
	size = 4
	requires_ntnet = 0
	available_on_ntnet = 0
	available_on_syndinet = 0
	required_access = ACCESS_SCIENCE_LVL1
	tgui_id = "SignalInterception"

/datum/computer_file/program/signal_interception/tgui_data(mob/user)
	var/list/data = get_header_data()
	var/list/signals = list()
	for(var/s_id in SSanomalous_signals.active_signals)
		var/list/s = SSanomalous_signals.active_signals[s_id]
		signals += list(list(
			"id" = s_id,
			"frequency" = s["frequency"],
			"origin" = s["origin"],
			"difficulty" = s["difficulty"],
			"decode_progress" = s["decode_progress"],
			"max_progress" = s["difficulty"] * 10,
			"attempts" = s["attempts"],
		))
	data["active_signals"] = signals
	data["decoded_signals"] = SSanomalous_signals.decoded_signals.Copy(max(1, length(SSanomalous_signals.decoded_signals) - 14), 0)
	data["total_intercepted"] = SSanomalous_signals.total_intercepted
	data["total_decoded"] = SSanomalous_signals.total_decoded
	return data

/datum/computer_file/program/signal_interception/tgui_act(action, params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	if(!ishuman(usr))
		return TRUE
	var/mob/living/carbon/human/H = usr
	var/obj/item/card/id/id_card = H.GetIdCard()
	if(!id_card || !(ACCESS_SCIENCE_LVL1 in id_card.access))
		to_chat(H, SPAN_WARNING("Requires Science access."))
		return TRUE
	switch(action)
		if("attempt_decode")
			SSanomalous_signals.attempt_decode(params["signal_id"], H)
			. = TRUE
		if("scan")
			SSanomalous_signals.generate_signal()
			to_chat(H, SPAN_NOTICE("Manual scan initiated. New signal detected."))
			. = TRUE
	return TRUE
