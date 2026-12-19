/// Name of the person the listener tests talk about. No other mob has it.
#define AI_API_PRIORITY_TEST_NAME "Zephyrine Quibble"
/// Text of the tool_use id the hold tests use.
#define AI_API_PRIORITY_TEST_CALL_ID "toolu_priority"

/// Returns a tool_use block calling the named tool.
/proc/ai_api_priority_test_call(tool_name, call_id = AI_API_PRIORITY_TEST_CALL_ID)
	return list("type" = "tool_use", "id" = call_id, "name" = tool_name, "input" = list())

/// Returns the tool_result block of a call.
/proc/ai_api_priority_test_result(is_error = FALSE, call_id = AI_API_PRIORITY_TEST_CALL_ID)
	var/list/block = list("type" = "tool_result", "tool_use_id" = call_id, "content" = "ok")
	if(is_error)
		block["is_error"] = TRUE
	return block

/// Checks the priority of each kind of event and how long each waits.
/datum/unit_test/ai_api_priority_routing

/datum/unit_test/ai_api_priority_routing/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	TEST_ASSERT_EQUAL(brain.get_event_priority(AI_API_EVENT_DAMAGE, list()), AI_API_PRIORITY_URGENT, "Damage is urgent.")
	TEST_ASSERT_EQUAL(brain.get_event_priority(AI_API_EVENT_LAW_CHANGE, list()), AI_API_PRIORITY_URGENT, "A law change is urgent.")
	TEST_ASSERT_EQUAL(brain.get_event_priority(AI_API_EVENT_RADIO, list("text" = "<radio[AI_API_MENTION_ATTRIBUTE]>hi</radio>")), AI_API_PRIORITY_URGENT, "A mention is urgent.")
	TEST_ASSERT_EQUAL(brain.get_event_priority(AI_API_EVENT_JOB_PING, list()), AI_API_PRIORITY_LOW, "A job ping is low.")
	TEST_ASSERT_EQUAL(brain.get_event_priority(AI_API_EVENT_ROUNDS_DIGEST, list()), AI_API_PRIORITY_LOW, "The rounds digest is low.")
	TEST_ASSERT_EQUAL(brain.get_event_priority(AI_API_EVENT_REMINDER, list()), AI_API_PRIORITY_NORMAL, "A reminder is normal.")
	var/datum/ai_api_event/queued = brain.queue_event(AI_API_EVENT_JOB_PING, "ping")
	TEST_ASSERT_EQUAL(queued.priority, AI_API_PRIORITY_LOW, "queue_event must give the event the priority of its kind.")
	var/datum/ai_api_event/forced = brain.queue_event_with_priority(AI_API_EVENT_JOB_PING, "escalated", AI_API_PRIORITY_URGENT)
	TEST_ASSERT_EQUAL(forced.priority, AI_API_PRIORITY_URGENT, "A caller may choose the priority.")

/// Checks the gather windows of the three priorities and the wave rule.
/datum/unit_test/ai_api_priority_waves

/datum/unit_test/ai_api_priority_waves/Run()
	var/datum/ai_api_brain/test_brain/low_brain = allocate(/datum/ai_api_brain/test_brain)
	var/datum/ai_api_event/low = low_brain.queue_event(AI_API_EVENT_JOB_PING, "ping")
	low.queued_at = REALTIMEOFDAY - AI_API_EVENT_GATHER_WINDOW
	TEST_ASSERT(!low_brain.is_gather_done(), "A low event must outwait the normal gather window.")
	low.queued_at = REALTIMEOFDAY - AI_API_LOW_POLL_INTERVAL
	TEST_ASSERT(low_brain.is_gather_done(), "A low event goes out at the poll.")
	var/datum/ai_api_brain/test_brain/urgent_brain = allocate(/datum/ai_api_brain/test_brain)
	urgent_brain.queue_event(AI_API_EVENT_DAMAGE, "hurt")
	TEST_ASSERT(urgent_brain.is_gather_done(), "An urgent event goes out at once.")
	var/datum/ai_api_brain/test_brain/wave_brain = allocate(/datum/ai_api_brain/test_brain)
	wave_brain.last_request_time = REALTIMEOFDAY
	TEST_ASSERT(!wave_brain.is_wave_open(), "Right after a request, everything ready waits for the wave.")
	wave_brain.last_request_time = REALTIMEOFDAY - SSai_api.poll_interval
	TEST_ASSERT(wave_brain.is_wave_open(), "A second later the wave goes out.")

/// Checks the active listener list: adding, expiry, dropping and the context line.
/datum/unit_test/ai_api_priority_listeners
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_priority_listeners/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	TEST_ASSERT_EQUAL(brain.get_listeners_section(), "", "Without listeners the section is empty.")
	TEST_ASSERT(brain.add_listener(AI_API_PRIORITY_TEST_NAME), "A name can be added.")
	TEST_ASSERT(brain.is_listener(LOWER_TEXT(AI_API_PRIORITY_TEST_NAME)), "Names are not case sensitive.")
	TEST_ASSERT(findtext(brain.get_listeners_section(), "zephyrine quibble"), "The context line names the listener.")
	brain.listeners[brain.get_listener_key(AI_API_PRIORITY_TEST_NAME)] = REALTIMEOFDAY - 1
	TEST_ASSERT(!brain.is_listener(AI_API_PRIORITY_TEST_NAME), "A listener expires after its time.")
	brain.add_listener(AI_API_PRIORITY_TEST_NAME)
	TEST_ASSERT(brain.drop_listener(AI_API_PRIORITY_TEST_NAME) && !brain.is_listener(AI_API_PRIORITY_TEST_NAME), "A listener can be dropped.")
	check_radio_priority()
	check_tool()

/// A radio line is normal from a listener and low from anyone else.
/datum/unit_test/ai_api_priority_listeners/proc/check_radio_priority()
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	speaker.real_name = AI_API_PRIORITY_TEST_NAME
	speaker.name = AI_API_PRIORITY_TEST_NAME
	TEST_ASSERT_EQUAL(brain.get_radio_priority(speaker), AI_API_PRIORITY_LOW, "Radio from a stranger is low.")
	brain.add_listener(speaker.get_voice())
	TEST_ASSERT_EQUAL(brain.get_radio_priority(speaker), AI_API_PRIORITY_NORMAL, "Radio from a listener is normal.")
	brain.queue_heard_line(AI_API_EVENT_RADIO, "<radio>hello</radio>", AI_API_PRIORITY_LOW)
	var/datum/ai_api_event/queued = brain.events[length(brain.events)]
	TEST_ASSERT_EQUAL(queued.priority, AI_API_PRIORITY_LOW, "A heard line takes the priority it is given.")
	brain.queue_heard_line(AI_API_EVENT_RADIO, "<radio[AI_API_MENTION_ATTRIBUTE]>AI?</radio>", AI_API_PRIORITY_LOW)
	var/datum/ai_api_event/mention = brain.events[1]
	TEST_ASSERT_EQUAL(mention.priority, AI_API_PRIORITY_URGENT, "A mention stays urgent whatever the speaker's priority.")

/// The listeners tool adds, lists and drops, and refuses what it cannot do.
/datum/unit_test/ai_api_priority_listeners/proc/check_tool()
	var/datum/ai_api_tool/silicon_speech/listeners/tool = allocate(/datum/ai_api_tool/silicon_speech/listeners)
	TEST_ASSERT(!tool.execute(brain, list("action" = "add", "name" = "Bob Smith")).is_error, "Adding a listener must work.")
	TEST_ASSERT(brain.is_listener("bob smith"), "The tool must add the listener.")
	TEST_ASSERT(findtext(tool.execute(brain, list("action" = "list")).text, "bob smith"), "The list must show the listener.")
	TEST_ASSERT(!tool.execute(brain, list("action" = "drop", "name" = "Bob Smith")).is_error && !brain.is_listener("bob smith"), "Dropping must work.")
	TEST_ASSERT(tool.execute(brain, list("action" = "drop", "name" = "Bob Smith")).is_error, "Dropping someone who is not a listener is an error.")
	TEST_ASSERT(tool.execute(brain, list("action" = "add")).is_error, "Adding needs a name.")

/// Addressed and decorative binary: who is woken, and at which priority.
/datum/unit_test/ai_api_binary/addressed_priority

/datum/unit_test/ai_api_binary/addressed_priority/Run()
	. = ..()
	var/datum/ai_api_tool/silicon_speech/say_radio/tool = allocate(/datum/ai_api_tool/silicon_speech/say_radio)
	check_addressed(tool)
	check_report_priority(tool)
	check_decorative()
	check_bad_arguments(tool)

/// A line for another silicon wakes nobody else, a line for the cyborg or for all wakes it at normal priority. The linked AI always wakes its cyborg.
/datum/unit_test/ai_api_binary/addressed_priority/proc/check_addressed(datum/ai_api_tool/silicon_speech/say_radio/tool)
	GLOB.ai_api_binary_route = new /datum/ai_api_binary_route(stranger, "Nobody Else")
	borg_brain.hear_binary(stranger, "Hold position.")
	GLOB.ai_api_binary_route = null
	TEST_ASSERT_EQUAL(length(borg_brain.events), 0, "A line addressed to another silicon must not wake this cyborg.")
	GLOB.ai_api_binary_route = new /datum/ai_api_binary_route(stranger, robot.real_name)
	borg_brain.hear_binary(stranger, "Hold position.")
	GLOB.ai_api_binary_route = null
	TEST_ASSERT_EQUAL(length(borg_brain.events), 1, "A line addressed to the cyborg must wake it.")
	var/datum/ai_api_event/heard = borg_brain.events[1]
	TEST_ASSERT_EQUAL(heard.priority, AI_API_PRIORITY_NORMAL, "A line addressed to the cyborg is normal priority.")
	var/list/input = list("channel" = AI_API_BINARY_CHANNEL, "message" = "Hold position.", "to" = stranger.real_name)
	TEST_ASSERT(!tool.execute(ai_brain, input).is_error, "Addressing a silicon must work.")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 2, "An order from the linked AI wakes its cyborg whoever it names.")
	input["to"] = "ALL"
	tool.execute(ai_brain, input)
	TEST_ASSERT_EQUAL(length(borg_brain.events), 3, "A line for all wakes every silicon.")
	input -= "to"
	var/datum/ai_api_tool_result/missing = tool.execute(ai_brain, input)
	TEST_ASSERT(missing.is_error, "A Binary line without to is refused.")
	TEST_ASSERT_EQUAL(length(borg_brain.events), 3, "A refused line wakes nobody.")

/// The AI hears an unimportant report of a Claude cyborg at low priority, an important one at normal priority.
/datum/unit_test/ai_api_binary/addressed_priority/proc/check_report_priority(datum/ai_api_tool/silicon_speech/say_radio/tool)
	robot.ai_api_brain = borg_brain
	var/list/input = list("channel" = AI_API_BINARY_CHANNEL, "message" = "Done.", "to" = ai.real_name)
	tool.execute(borg_brain, input)
	var/datum/ai_api_event/report = ai_brain.events[length(ai_brain.events)]
	TEST_ASSERT_EQUAL(report.priority, AI_API_PRIORITY_LOW, "An unimportant report is low priority.")
	input["important"] = TRUE
	tool.execute(borg_brain, input)
	var/datum/ai_api_event/important_report = ai_brain.events[length(ai_brain.events)]
	TEST_ASSERT_EQUAL(important_report.priority, AI_API_PRIORITY_NORMAL, "An important report is normal priority.")
	robot.ai_api_brain = null

/// A decorative line wakes only the brains it lists.
/datum/unit_test/ai_api_binary/addressed_priority/proc/check_decorative()
	var/before = length(borg_brain.events)
	TEST_ASSERT(ai_api_binary_send(ai, "For show."), "A decorative line is said.")
	TEST_ASSERT_EQUAL(length(borg_brain.events), before, "A decorative line wakes nobody unless listed.")
	ai_api_binary_send(ai, "For the cyborg.", list(borg_brain))
	TEST_ASSERT_EQUAL(length(borg_brain.events), before + 1, "A decorative line wakes the listed brain.")
	TEST_ASSERT(isnull(GLOB.ai_api_binary_route), "The route must be forgotten once the line is relayed.")

/// Wrong arguments come back as errors that say how to use the tool.
/datum/unit_test/ai_api_binary/addressed_priority/proc/check_bad_arguments(datum/ai_api_tool/silicon_speech/say_radio/tool)
	var/datum/ai_api_tool_result/unknown = tool.execute(ai_brain, list("channel" = AI_API_BINARY_CHANNEL, "message" = "x", "to" = "Nobody Atall"))
	TEST_ASSERT(unknown.is_error && findtext(unknown.text, "Use a name"), "An unknown name lists the valid ones, got: [unknown.text]")
	var/datum/ai_api_tool_result/bad_channels = tool.execute(ai_brain, list("channel" = RADIO_CHANNEL_COMMON, "channels" = list("Not A Channel"), "message" = "x"))
	TEST_ASSERT(bad_channels.is_error, "An unknown extra channel is an error.")
	var/before = length(borg_brain.events)
	var/datum/ai_api_tool_result/both = tool.execute(ai_brain, list("channel" = RADIO_CHANNEL_COMMON, "channels" = list(AI_API_BINARY_CHANNEL), "message" = "News.", "to" = AI_API_BINARY_TARGET_ALL))
	TEST_ASSERT(!both.is_error && findtext(both.text, RADIO_CHANNEL_COMMON) && findtext(both.text, AI_API_BINARY_CHANNEL), "One message can go to several channels, got: [both.text]")
	TEST_ASSERT_EQUAL(length(borg_brain.events), before + 1, "The binary part of a several channel message is heard once.")

/// Checks which tool calls are held back, and that held results go out first, in order.
/datum/unit_test/ai_api_priority_hold

/datum/unit_test/ai_api_priority_hold/Run()
	var/datum/ai_api_brain/test_brain/brain = allocate(/datum/ai_api_brain/test_brain)
	brain.tools_by_name["say_radio"] = allocate(/datum/ai_api_tool/silicon_speech/say_radio)
	var/datum/ai_api_tool/test_echo/echo_tool = allocate(/datum/ai_api_tool/test_echo)
	brain.tools_by_name["test_echo"] = echo_tool
	var/list/radio_call = list(ai_api_priority_test_call("say_radio"))
	var/list/ok = list(ai_api_priority_test_result())
	TEST_ASSERT(brain.should_hold_results(radio_call, ok), "A say_radio that worked is held.")
	TEST_ASSERT(!brain.should_hold_results(radio_call, list(ai_api_priority_test_result(TRUE))), "A say_radio that failed is information: not held.")
	TEST_ASSERT(!brain.should_hold_results(list(ai_api_priority_test_call("test_echo")), ok), "A tool that returns information is not held.")
	echo_tool.fire_and_forget = TRUE
	TEST_ASSERT(brain.should_hold_results(list(ai_api_priority_test_call("test_echo")), ok), "A tool flagged fire_and_forget is held.")
	echo_tool.fire_and_forget = FALSE
	var/list/mixed_calls = list(ai_api_priority_test_call("say_radio", "a"), ai_api_priority_test_call("test_echo", "b"))
	var/list/mixed_results = list(ai_api_priority_test_result(FALSE, "a"), ai_api_priority_test_result(FALSE, "b"))
	TEST_ASSERT(!brain.should_hold_results(mixed_calls, mixed_results), "One call with information sends the whole response.")
	brain.queue_event(AI_API_EVENT_DAMAGE, "hurt")
	TEST_ASSERT(!brain.should_hold_results(radio_call, ok), "Nothing is held while an urgent event waits: it goes out with the results.")
	brain.events.Cut()
	check_resume(brain, ok)

/// Held results leave the turn, wait at most the hold time, and lead the next message.
/datum/unit_test/ai_api_priority_hold/proc/check_resume(datum/ai_api_brain/test_brain/brain, list/results)
	brain.in_turn = TRUE
	brain.hold_results(results)
	TEST_ASSERT(!brain.in_turn, "A held turn is not sending anything.")
	TEST_ASSERT(!brain.is_gather_done(), "Held results wait for the next wave.")
	brain.held_since = REALTIMEOFDAY - AI_API_FIRE_AND_FORGET_MAX_HOLD
	TEST_ASSERT(brain.is_gather_done(), "Held results go out at the latest after the hold time.")
	brain.queue_event(AI_API_EVENT_REMINDER, "wake up")
	var/list/message = brain.build_chain_message(brain.take_held_results())
	var/list/content = message["content"]
	TEST_ASSERT_EQUAL(content[1]["type"], "tool_result", "The held results come first.")
	TEST_ASSERT_EQUAL(content[2]["type"], "text", "The events follow the results.")
	TEST_ASSERT_EQUAL(length(brain.held_results), 0, "Held results are sent once.")

/// Text of the ion law the law list test adds.
#define AI_API_PRIORITY_TEST_ION_LAW "Priority test ion law."
/// Text of the inherent law the law list test adds.
#define AI_API_PRIORITY_TEST_INHERENT_LAW "Priority test inherent law."

/// Checks that the context law list puts an ion law before law 1 and prefixes each law with its rank.
/datum/unit_test/ai_api_laws_base/ranked_law_list

/datum/unit_test/ai_api_laws_base/ranked_law_list/Run()
	. = ..()
	ai.laws_sanity_check()
	ai.laws.inherent = list(AI_API_PRIORITY_TEST_INHERENT_LAW)
	ai.laws.add_ion_law(AI_API_PRIORITY_TEST_ION_LAW)
	var/laws_text = ai_brain.get_laws_section()
	TEST_ASSERT(findtext(laws_text, AI_API_LAWS_LIST_HEADER), "The law list states that earlier laws win.")
	TEST_ASSERT(findtext(laws_text, "Rank 1:"), "The first law shows its rank.")
	TEST_ASSERT(findtext(laws_text, "Rank 2: 1: [AI_API_PRIORITY_TEST_INHERENT_LAW]"), "Law 1 is the second rank, after the ion law.")
	TEST_ASSERT(findtext(laws_text, AI_API_PRIORITY_TEST_ION_LAW) < findtext(laws_text, AI_API_PRIORITY_TEST_INHERENT_LAW), "The ion law is listed before law 1.")

#undef AI_API_PRIORITY_TEST_NAME
#undef AI_API_PRIORITY_TEST_ION_LAW
#undef AI_API_PRIORITY_TEST_INHERENT_LAW
#undef AI_API_PRIORITY_TEST_CALL_ID
