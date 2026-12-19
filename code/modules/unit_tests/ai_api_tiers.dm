/// Returns a front desk and its planner for the AI, set up the way attach() does but without registering them with the subsystem.
/proc/ai_api_tiers_test_pair(mob/living/silicon/ai/ai)
	var/datum/ai_api_brain/ai/front_desk = ai_api_new_claude_ai_brain()
	front_desk.pawn = ai
	front_desk.source_name = "Test AI"
	var/datum/ai_api_brain/ai/planner/planner = new
	planner.front_desk = front_desk
	front_desk.planner = planner
	planner.pawn = ai
	planner.share_state()
	planner.bind_to_pawn(ai)
	front_desk.build_tools()
	planner.build_tools()
	return list(front_desk, planner)

/// Lets go of the pawn of both minds, so deleting them does not touch the test AI.
/proc/ai_api_tiers_test_release(datum/ai_api_brain/ai/front_desk, datum/ai_api_brain/ai/planner)
	front_desk.pawn = null
	planner.pawn = null
	qdel(front_desk)

/// Checks which kinds of events go to the planner and only to it, that game events stay with the front desk, and that a paused planner leaves its events to the front desk.
/datum/unit_test/ai_api_tiers_routing

/datum/unit_test/ai_api_tiers_routing/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	for(var/kind in AI_API_TIERS_PLANNER_EVENT_KINDS)
		front_desk.events.Cut()
		planner.events.Cut()
		front_desk.queue_event(kind, "text of [kind]")
		TEST_ASSERT_EQUAL(length(planner.events), 1, "The planner must get [kind].")
		TEST_ASSERT_EQUAL(length(front_desk.events), 0, "The front desk must get no copy of [kind]: one event, one recipient.")
	front_desk.events.Cut()
	planner.events.Cut()
	front_desk.queue_event(AI_API_EVENT_RADIO, "<radio>hello</radio>")
	front_desk.queue_event(AI_API_EVENT_CREW, "someone died")
	TEST_ASSERT_EQUAL(length(front_desk.events), 2, "Radio and crew events stay with the front desk.")
	TEST_ASSERT_EQUAL(length(planner.events), 0, "The planner must not hear the game.")
	// A paused planner: the front desk carries on and gets the event itself.
	front_desk.events.Cut()
	planner.events.Cut()
	planner.paused = TRUE
	front_desk.queue_event(AI_API_EVENT_WATCH, "watch fired")
	TEST_ASSERT_EQUAL(length(planner.events), 0, "A paused planner is not given a watch.")
	TEST_ASSERT(length(front_desk.events) >= 1, "The front desk must get the event of a paused planner.")
	planner.paused = FALSE
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that information events expire, and that they ride along with a request that is sent anyway.
/datum/unit_test/ai_api_tiers_info_events

/datum/unit_test/ai_api_tiers_info_events/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	for(var/count in 1 to AI_API_TIERS_INFO_MAX_EVENTS + 5)
		planner.note_planner_told_cyborgs("told [count]")
	TEST_ASSERT_EQUAL(length(front_desk.events), AI_API_TIERS_INFO_MAX_EVENTS, "The front desk keeps at most [AI_API_TIERS_INFO_MAX_EVENTS] information events.")
	var/datum/ai_api_event/old = front_desk.events[1]
	old.queued_at = REALTIMEOFDAY - AI_API_TIERS_INFO_LIFETIME - 1
	front_desk.prune_info_events()
	TEST_ASSERT(!(old in front_desk.events), "An information event nobody read must expire.")
	front_desk.queue_event(AI_API_EVENT_RADIO, "<radio>hi</radio>")
	var/list/blocks = front_desk.build_event_blocks()
	TEST_ASSERT(length(blocks) > AI_API_TIERS_INFO_MAX_EVENTS - 1, "Information goes out with the event that woke the front desk.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that wakes within the coalescing window wait for it, and go out together.
/datum/unit_test/ai_api_tiers_coalescing

/datum/unit_test/ai_api_tiers_coalescing/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/datum/ai_api_event/first = planner.queue_event(AI_API_EVENT_LAW_CHANGE, "laws changed")
	TEST_ASSERT_EQUAL(first.priority, AI_API_PRIORITY_URGENT, "A law change is urgent for the planner.")
	TEST_ASSERT(!planner.is_gather_done(), "Even an urgent wake waits for the coalescing window.")
	var/datum/ai_api_event/second = planner.queue_event(AI_API_EVENT_WATCH, "watch fired")
	first.queued_at = REALTIMEOFDAY - AI_API_TIERS_COALESCE_WINDOW
	TEST_ASSERT(planner.is_gather_done(), "After the window the planner goes.")
	var/list/taken = planner.take_events(SSai_api.max_batch)
	TEST_ASSERT(first in taken, "The first wake goes in the wave.")
	TEST_ASSERT(second in taken, "A wake that came within the window rides in the same wave.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks which tools each mind has, and the refusal of what only the planner may do.
/datum/unit_test/ai_api_tiers_tool_filter

/datum/unit_test/ai_api_tiers_tool_filter/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	for(var/planner_tool in list("watch", "rounds", "assign_job", "reflexes", "turret_control", "malf_status", "tell_front_desk"))
		TEST_ASSERT(planner.tools_by_name[planner_tool], "The planner must have [planner_tool].")
	for(var/planner_tool in list("watch", "rounds", "reflexes", "turret_control", "malf_status", "malf_use_ability"))
		TEST_ASSERT(!front_desk.tools_by_name[planner_tool], "The front desk must not have [planner_tool].")
		var/datum/ai_api_tool_result/refused = front_desk.run_tool(list("name" = planner_tool, "input" = list()))
		TEST_ASSERT(refused.is_error && findtext(refused.text, "Only your planner can do this") && findtext(refused.text, "tell_planner"), "[planner_tool] must be refused with the planner-only text.")
	for(var/routine_tool in list("say_radio", "door_control", "sleeper", "job", "assign_job", "memory", "report_issue", "tell_planner", "look", "camera_track"))
		TEST_ASSERT(front_desk.tools_by_name[routine_tool], "The front desk must have [routine_tool].")
	TEST_ASSERT(!planner.tools_by_name["tell_planner"], "The planner does not tell itself.")
	for(var/speech_tool in list("say_radio", "say_holopad", "announce", "state_laws", "say_deadchat", "pda_send"))
		TEST_ASSERT(!planner.tools_by_name[speech_tool], "The planner never speaks in game: it must not have [speech_tool].")
	TEST_ASSERT(!front_desk.tools_by_name["tell_front_desk"], "The front desk has no tell_front_desk.")
	var/datum/ai_api_tool_result/unknown = front_desk.run_tool(list("name" = "no_such_tool", "input" = list()))
	TEST_ASSERT(unknown.is_error && unknown.text != AI_API_TIERS_PLANNER_ONLY_TEXT, "An unknown tool is not blamed on the planner.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks the parts of a tool the front desk may not use: shocking, failing jobs and siphoning.
/datum/unit_test/ai_api_tiers_gated_actions

/datum/unit_test/ai_api_tiers_gated_actions/Run()
	TEST_ASSERT(ai_api_tiers_is_planner_call("door_control", list("action" = AI_API_DOOR_ELECTRIFY)), "Electrifying is the planner's.")
	TEST_ASSERT(ai_api_tiers_is_planner_call("door_control", list("action" = AI_API_DOOR_SHOCK_TIMED)), "Timed shocking is the planner's.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("door_control", list("action" = AI_API_DOOR_OPEN)), "Opening a door is routine.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("door_control", list("action" = AI_API_DOOR_UNELECTRIFY)), "Ending a shock is routine.")
	TEST_ASSERT(ai_api_tiers_is_planner_call("job", list("action" = AI_API_JOB_ACTION_FAIL)), "Failing a job is the planner's.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("job", list("action" = AI_API_JOB_ACTION_SNOOZE)), "Snoozing a job is routine: the front desk gets the pings.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("job", list("action" = AI_API_JOB_ACTION_START)), "Starting a job is routine.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("job", list("action" = AI_API_JOB_ACTION_COMPLETE)), "Completing a job is routine.")
	TEST_ASSERT(ai_api_tiers_is_planner_call("air_alarm", list("scrubbers" = list("mode" = "siphon"))), "Siphoning with scrubbers is the planner's.")
	TEST_ASSERT(ai_api_tiers_is_planner_call("air_alarm", list("vents" = list("direction" = "siphon"))), "Siphoning with vents is the planner's.")
	TEST_ASSERT(ai_api_tiers_is_planner_call("air_alarm", list("alarm_mode" = "Flood")), "A flood mode is the planner's.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("air_alarm", list("scrubbers" = list("mode" = "scrubbing"))), "Scrubbing is routine.")
	TEST_ASSERT(!ai_api_tiers_is_planner_call("door_control", "not a list"), "A malformed input is not a planner call.")

/// Checks tell_planner: the note reaches the planner as an internal note, and urgent skips the wait.
/datum/unit_test/ai_api_tiers_tell_planner

/datum/unit_test/ai_api_tiers_tell_planner/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/datum/ai_api_tool/tiers/tell_planner/tool = front_desk.tools_by_name["tell_planner"]
	var/datum/ai_api_tool_result/missing = tool.execute(front_desk, list())
	TEST_ASSERT(missing.is_error, "A note needs a message.")
	var/datum/ai_api_tool_result/sent = tool.execute(front_desk, list("message" = "Watch the engine, it keeps heating."))
	TEST_ASSERT(!sent.is_error, "A note must be sent: [sent.text]")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "The planner must have the note.")
	var/datum/ai_api_event/note = planner.events[1]
	TEST_ASSERT_EQUAL(note.kind, AI_API_EVENT_INTERNAL, "The note is an internal event.")
	TEST_ASSERT(findtext(note.text, "<internal from=\"front desk\">"), "The note names who it is from.")
	TEST_ASSERT_EQUAL(note.min_wait, AI_API_TIERS_COALESCE_WINDOW, "A normal note waits to be coalesced.")
	tool.execute(front_desk, list("message" = "Fire in the core.", "urgent" = TRUE))
	var/datum/ai_api_event/urgent = planner.events[length(planner.events)]
	TEST_ASSERT_EQUAL(urgent.priority, AI_API_PRIORITY_URGENT, "An urgent note is urgent.")
	TEST_ASSERT_EQUAL(urgent.min_wait, 0, "An urgent note does not wait.")
	TEST_ASSERT(!length(front_desk.events), "The note is not an event for the front desk.")
	TEST_ASSERT(tool.execute(front_desk, list("message" = "x", "urgent" = "maybe")).is_error, "A bad urgent value is an error.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks tell_front_desk and standing instructions: they show in both contexts until cleared, and the number held is limited.
/datum/unit_test/ai_api_tiers_standing

/datum/unit_test/ai_api_tiers_standing/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/datum/ai_api_tool/tiers/tell_front_desk/tool = planner.tools_by_name["tell_front_desk"]
	TEST_ASSERT_EQUAL(front_desk.get_standing_section(), "", "There is no section without instructions.")
	var/datum/ai_api_tool_result/plain = tool.execute(planner, list("message" = "Open the bridge door for Tye."))
	TEST_ASSERT(!plain.is_error, "A plain note must be sent: [plain.text]")
	var/datum/ai_api_event/note = front_desk.events[1]
	TEST_ASSERT_EQUAL(note.priority, AI_API_PRIORITY_LOW, "A normal note reaches the front desk with its next wave.")
	TEST_ASSERT(findtext(note.text, "<internal from=\"planner\">"), "The note names the planner.")
	var/datum/ai_api_tool_result/urgent = tool.execute(planner, list("message" = "Seal Medbay now.", "urgent" = TRUE))
	TEST_ASSERT(!urgent.is_error, "An urgent note must be sent.")
	var/datum/ai_api_event/urgent_event = front_desk.events[length(front_desk.events)]
	TEST_ASSERT_EQUAL(urgent_event.priority, AI_API_PRIORITY_URGENT, "An urgent note reaches the front desk at once.")
	var/datum/ai_api_tool_result/standing = tool.execute(planner, list("message" = "Treat Tye with bicaridine until above 50%.", "standing" = TRUE))
	TEST_ASSERT(!standing.is_error && findtext(standing.text, "S1"), "A standing instruction gets an id: [standing.text]")
	TEST_ASSERT(findtext(front_desk.get_standing_section(), "bicaridine"), "The front desk sees the standing instruction.")
	TEST_ASSERT(findtext(planner.get_standing_section(), "S1"), "The planner sees the same section.")
	TEST_ASSERT(tool.execute(planner, list("clear" = TRUE, "id" = "S9")).is_error, "Clearing an unknown id is an error.")
	TEST_ASSERT(!tool.execute(planner, list("clear" = TRUE, "id" = "s1")).is_error, "The planner clears an instruction by id.")
	TEST_ASSERT_EQUAL(front_desk.get_standing_section(), "", "A cleared instruction is gone.")
	for(var/count in 1 to AI_API_TIERS_MAX_STANDING)
		TEST_ASSERT(!tool.execute(planner, list("message" = "Standing [count].", "standing" = TRUE)).is_error, "Standing instruction [count] fits.")
	TEST_ASSERT(tool.execute(planner, list("message" = "One too many.", "standing" = TRUE)).is_error, "Holding too many is an error that says to clear one.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks the planner's digest of what the front desk did: only the front desk's lines, newest last, at most 12, and nothing when it is read twice.
/datum/unit_test/ai_api_tiers_digest

/datum/unit_test/ai_api_tiers_digest/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	front_desk.source_name = "Digest Test AI"
	planner.last_digest_time = -1
	TEST_ASSERT_EQUAL(front_desk.get_front_desk_digest_section(), "", "The front desk reads no digest.")
	TEST_ASSERT_EQUAL(planner.get_front_desk_digest_section(), "", "A quiet spell gives no digest.")
	planner.last_digest_time = -1
	for(var/count in 1 to AI_API_TIERS_DIGEST_MAX_LINES + 8)
		SSai_api.activity_log.add("Digest Test AI", AI_API_ACTIVITY_TOOL_CALL, "say_radio call [count]")
	SSai_api.activity_log.add("Digest Test AI (planner)", AI_API_ACTIVITY_TOOL_CALL, "planner_only_line")
	SSai_api.activity_log.add("Digest Test AI", AI_API_ACTIVITY_THINKING, "thoughts_are_private")
	SSai_api.activity_log.add("Digest Test AI", AI_API_ACTIVITY_EVENT, "radio: <radio>heard_line</radio>")
	var/digest = planner.get_front_desk_digest_section()
	TEST_ASSERT(findtext(digest, "Front desk since you last ran"), "The digest has its heading.")
	TEST_ASSERT(findtext(digest, "heard_line"), "The digest tells what the front desk heard.")
	TEST_ASSERT(!findtext(digest, "planner_only_line"), "The planner's own lines are not in its digest.")
	TEST_ASSERT(!findtext(digest, "thoughts_are_private"), "Thinking is not in the digest.")
	TEST_ASSERT(length(splittext(digest, "\n")) <= AI_API_TIERS_DIGEST_MAX_LINES + 1, "The digest is at most [AI_API_TIERS_DIGEST_MAX_LINES] lines.")
	TEST_ASSERT_EQUAL(planner.get_front_desk_digest_section(), "", "A digest is only given once.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks camera track ownership: when the other mind ends a track, its owner gets one event; the owner ending its own track hears nothing.
/datum/unit_test/ai_api_tiers_track_owner

/datum/unit_test/ai_api_tiers_track_owner/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent)
	front_desk.track_owner = AI_API_TIER_FRONT_DESK
	front_desk.track_target_name = "Tye"
	var/datum/ai_api_eye_snapshot/snapshot = new(ai)
	snapshot.tracked = target // A track was running before the tool, and the tool ended it.
	planner.note_tool_effects(list("name" = "camera_goto", "input" = list()), null, snapshot)
	TEST_ASSERT_EQUAL(length(front_desk.events), 1, "The owner must be told once that its track stopped.")
	var/datum/ai_api_event/stopped = front_desk.events[1]
	TEST_ASSERT(findtext(stopped.text, "Tye") && findtext(stopped.text, "planner"), "The event names the target and the mind that stopped it.")
	TEST_ASSERT_NULL(front_desk.track_owner, "A stopped track has no owner.")
	front_desk.events.Cut()
	front_desk.track_owner = AI_API_TIER_FRONT_DESK
	front_desk.note_tool_effects(list("name" = "camera_track_stop", "input" = list()), null, snapshot)
	TEST_ASSERT_EQUAL(length(front_desk.events) + length(planner.events), 0, "Stopping your own track tells nobody.")
	front_desk.eye_mover = AI_API_TIER_PLANNER
	TEST_ASSERT(findtext(front_desk.get_eye_mover_text(), "moved by planner"), "The eye line names the planner.")
	TEST_ASSERT(findtext(planner.get_eye_mover_text(), "moved by planner"), "Both minds see the same eye line.")
	front_desk.eye_mover = AI_API_TIER_FRONT_DESK
	TEST_ASSERT(findtext(planner.get_eye_mover_text(), "moved by front desk"), "The eye line names the front desk.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that the planner shares the front desk's jobs, watches, reflexes and listeners, so there is one set of each.
/datum/unit_test/ai_api_tiers_shared_state

/datum/unit_test/ai_api_tiers_shared_state/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	TEST_ASSERT_EQUAL(planner.get_jobs(), front_desk.get_jobs(), "One job list.")
	TEST_ASSERT_EQUAL(planner.get_watches(), front_desk.get_watches(), "One set of watches.")
	TEST_ASSERT_EQUAL(planner.get_reflexes(), front_desk.get_reflexes(), "One set of reflexes.")
	planner.add_listener("Tye")
	TEST_ASSERT(front_desk.is_listener("Tye"), "A listener the planner adds is the front desk's too.")
	TEST_ASSERT_EQUAL(front_desk.get_model(), SSai_api.cyborg_model, "The front desk uses the cheap model.")
	TEST_ASSERT_EQUAL(planner.get_model(), SSai_api.model, "The planner uses the AI's own model.")
	TEST_ASSERT(findtext(front_desk.get_tier_prompt(), "front desk") && findtext(planner.get_tier_prompt(), "planner"), "Each mind has its own short prompt.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that the planner is paused alone and the front desk is told once, that it queues what it must read later, and that the front desk gets the event itself meanwhile.
/datum/unit_test/ai_api_tiers_planner_busy

/datum/unit_test/ai_api_tiers_planner_busy/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	planner.paused = TRUE
	planner.pause("test")
	var/told = 0
	for(var/datum/ai_api_event/event as anything in front_desk.events)
		if(event.kind == AI_API_EVENT_SYSTEM && findtext(event.text, "planner is busy"))
			told++
	TEST_ASSERT_EQUAL(told, 1, "The front desk is told once that the planner is busy.")
	front_desk.events.Cut()
	front_desk.queue_event(AI_API_EVENT_JOB_PING, "ping")
	var/datum/ai_api_event/own_poll = length(front_desk.events) ? front_desk.events[1] : null
	TEST_ASSERT(own_poll && own_poll.kind == AI_API_EVENT_JOB_PING, "While the planner is paused the front desk gets a poll itself.")
	TEST_ASSERT_EQUAL(length(planner.events), 0, "A poll is not kept for a paused planner.")
	front_desk.queue_event(AI_API_EVENT_LAW_CHANGE, "laws")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "A law change is kept for the planner to read when it is back.")
	var/datum/ai_api_tool/tiers/tell_planner/tool = front_desk.tools_by_name["tell_planner"]
	var/datum/ai_api_tool_result/escalation = tool.execute(front_desk, list("message" = "Plan the evacuation."))
	TEST_ASSERT(!escalation.is_error && findtext(escalation.text, "busy"), "An escalation to a paused planner is queued and says so.")
	TEST_ASSERT_EQUAL(length(planner.events), 2, "The escalation waits for the planner.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks the kill switch and the cost cover both minds, and that the controls see one AI with both brains.
/datum/unit_test/ai_api_tiers_controls

/datum/unit_test/ai_api_tiers_controls/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/front_desk = ai_api_new_claude_ai_brain()
	front_desk.attach(ai)
	var/datum/ai_api_brain/ai/planner/planner = front_desk.planner
	TEST_ASSERT(planner, "Attaching the front desk must make its planner.")
	TEST_ASSERT_EQUAL(ai.ai_api_brain, front_desk, "The AI knows only its front desk, so the controls see one AI.")
	TEST_ASSERT_EQUAL(planner.pawn, ai, "The planner thinks with the same body.")
	TEST_ASSERT(findtext(planner.source_name, AI_API_TIERS_PLANNER_SUFFIX), "The planner's log lines are tagged.")
	TEST_ASSERT((front_desk in SSai_api.brains) && (planner in SSai_api.brains), "Both minds are registered, so the kill switch and the status cover both.")
	var/status = SSai_api.get_status_lines().Join("\n")
	TEST_ASSERT(findtext(status, planner.source_name), "The status lists the planner.")
	TEST_ASSERT_EQUAL(front_desk.can_start_request(), planner.can_start_request(), "A switched off or killed API stops both minds alike.")
	front_desk.detach("test")
	TEST_ASSERT_NULL(front_desk.planner, "Detaching the front desk ends the planner.")
	TEST_ASSERT(!(planner in SSai_api.brains), "The planner is unregistered with it.")
	qdel(front_desk)

/// Checks which events wake the planner and which stay with the front desk.
/datum/unit_test/ai_api_tiers_wake_routing

/datum/unit_test/ai_api_tiers_wake_routing/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	for(var/kind in list(AI_API_EVENT_ASK_AI, AI_API_EVENT_ROUNDS_DIGEST, AI_API_EVENT_CYBORG_IDLE, AI_API_EVENT_JOB_PING, AI_API_EVENT_SYSTEM))
		front_desk.queue_event(kind, "text of [kind]")
		TEST_ASSERT_EQUAL(length(planner.events), 0, "[kind] must stay with the front desk.")
	TEST_ASSERT_EQUAL(length(front_desk.events), 5, "The front desk must hold the five routine events.")
	front_desk.queue_event(AI_API_EVENT_JOB_PING, "Job J1 \"seal the breach\" [AI_API_TIERS_OBJECTIVE_MARK]: 3 min open.")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "The ping of an objective job must wake the planner.")
	front_desk.queue_event(AI_API_EVENT_JOB_CLOSED, "Cyborg-1 completed job J2 \"mop\": done")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "A completed job stays with the front desk.")
	front_desk.queue_event(AI_API_EVENT_JOB_CLOSED, "Cyborg-1 [AI_API_JOB_FAILED] job J2 \"mop\": stuck")
	front_desk.queue_event(AI_API_EVENT_JOB_CLOSED, "The game closed job J3 \"mop\" as [AI_API_JOB_FAILED]: gone")
	TEST_ASSERT_EQUAL(length(planner.events), 3, "A failed job must wake the planner.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that either mind may act on a job the other opened, and that a cyborg's job stays its own.
/datum/unit_test/ai_api_tiers_job_ownership

/datum/unit_test/ai_api_tiers_job_ownership/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/datum/ai_api_job/job = front_desk.get_jobs().open_job("test goal", "test done", AI_API_JOB_DEFAULT_CHECK_SECONDS)
	TEST_ASSERT(job.is_managed_by(front_desk), "The brain that opened a job manages it.")
	TEST_ASSERT(job.is_managed_by(planner), "The planner manages a job the front desk opened.")
	var/datum/ai_api_tool/job/tool = planner.tools_by_name["job"]
	var/datum/ai_api_tool_result/snoozed = tool.execute(planner, list("action" = AI_API_JOB_ACTION_SNOOZE, "id" = job.get_tag(), "seconds" = AI_API_JOB_MIN_SNOOZE_SECONDS))
	TEST_ASSERT(!snoozed.is_error, "The planner may snooze the front desk's job: [snoozed.text]")
	var/datum/ai_api_tool_result/closed = tool.execute(planner, list("action" = AI_API_JOB_ACTION_FAIL, "id" = job.get_tag(), "reason" = "test"))
	TEST_ASSERT(!closed.is_error, "The planner may fail the front desk's job: [closed.text]")
	TEST_ASSERT(!job.is_open(), "The failed job must be closed.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks that a note of the new length limit is accepted.
/datum/unit_test/ai_api_tiers_note_length

/datum/unit_test/ai_api_tiers_note_length/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	var/datum/ai_api_tool/tiers/tell_planner/tool = front_desk.tools_by_name["tell_planner"]
	var/datum/ai_api_tool_result/long_note = tool.execute(front_desk, list("message" = make_note(AI_API_TIERS_MAX_MESSAGE_LENGTH - 1)))
	TEST_ASSERT(!long_note.is_error, "A note of [AI_API_TIERS_MAX_MESSAGE_LENGTH - 1] characters must be accepted: [long_note.text]")
	var/datum/ai_api_tool_result/too_long = tool.execute(front_desk, list("message" = make_note(AI_API_TIERS_MAX_MESSAGE_LENGTH + 2)))
	TEST_ASSERT(too_long.is_error, "A note over the limit must be refused.")
	ai_api_tiers_test_release(front_desk, planner)

/// Returns a note of this many characters.
/datum/unit_test/ai_api_tiers_note_length/proc/make_note(length)
	var/note = ""
	for(var/index in 1 to length)
		note += "a"
	return note

/// Checks that a question of a cyborg with no model wakes the planner urgently, once, and that the front desk is told the planner has it.
/datum/unit_test/ai_api_tiers_module_routing

/datum/unit_test/ai_api_tiers_module_routing/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/stranger = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	TEST_ASSERT(ai_api_tiers_is_modelless(borg), "A new cyborg has no model.")
	stranger.set_connected_ai(null) // New cyborgs link to an AI by themselves.
	borg.set_connected_ai(ai)
	front_desk.hear_binary(stranger, "which module?")
	TEST_ASSERT_EQUAL(length(planner.events), 0, "A cyborg that is not this AI's must not wake the planner.")
	front_desk.hear_binary(borg, "which module?")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "A modelless cyborg's question must reach the planner.")
	var/datum/ai_api_event/decision = planner.events[1]
	TEST_ASSERT_EQUAL(decision.kind, AI_API_EVENT_MODULE_DECISION, "The planner gets a module decision.")
	TEST_ASSERT_EQUAL(decision.priority, AI_API_PRIORITY_URGENT, "The module decision is urgent.")
	TEST_ASSERT(findtext(decision.text, "Modules in use:") && findtext(decision.text, "Threat signs:") && findtext(decision.text, "Alert level:"), "The decision shows the counts, threats and alert level.")
	front_desk.hear_binary(borg, "hello?")
	TEST_ASSERT_EQUAL(length(planner.events), 1, "The same cyborg asking again within the cooldown must not wake the planner twice.")
	TEST_ASSERT_EQUAL(length(front_desk.events), 0, "The front desk must not hear a question the planner has.")
	ai_api_tiers_test_release(front_desk, planner)

/// Checks the module counts, and the words that count as a threat sign.
/datum/unit_test/ai_api_tiers_module_counts

/datum/unit_test/ai_api_tiers_module_counts/Run()
	TEST_ASSERT_EQUAL(ai_api_tiers_format_module_counts(list("Engineering", "Medical", "Security"), list("Engineering", "Engineering", "Medical")), "Engineering x2, Medical x1, Security x0", "Each module is counted, with zero for the unused ones.")
	TEST_ASSERT_EQUAL(ai_api_tiers_format_module_counts(list(), list()), "none to choose from", "No choices are said plainly.")
	TEST_ASSERT(ai_api_tiers_is_threat_event("radio: <radio>Syndicate operative in Cargo!</radio>"), "A radio report of an operative is a threat sign.")
	TEST_ASSERT(ai_api_tiers_is_threat_event("crew: Bob is dead in Medbay"), "A death is a sign.")
	TEST_ASSERT(!ai_api_tiers_is_threat_event("radio: <radio>Lunch in the bar</radio>"), "Idle talk is not a threat sign.")
	TEST_ASSERT(!ai_api_tiers_is_threat_event("internal: <internal>the syndicate</internal>"), "Private notes are not scanned.")
