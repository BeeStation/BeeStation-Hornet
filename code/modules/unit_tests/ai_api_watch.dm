/// Spawns a cyborg that watches, a brain for it and a human to watch. A cyborg sees without cameras, and the tools only read the pawn and its handles, so the AI brain type serves.
/datum/unit_test/ai_api_watch_base
	abstract_type = /datum/unit_test/ai_api_watch_base
	/// The cyborg whose eyes the watches use.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// The watch tool.
	var/datum/ai_api_tool/watch/tool
	/// A person the watches are about.
	var/mob/living/carbon/human/person

/datum/unit_test/ai_api_watch_base/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	brain = new
	brain.pawn = cyborg
	cyborg.ai_api_brain = brain
	tool = allocate(/datum/ai_api_tool/watch)
	person = allocate(/mob/living/carbon/human/consistent, locate(world.maxx - 1, world.maxy - 1, run_loc_floor_bottom_left.z)) // Far from the cyborg, beyond any view.
	person.real_name = "Testy Watchee"
	person.name = "Testy Watchee"
	TEST_ASSERT(get_dist(cyborg, person) > AI_API_CYBORG_SIGHT_RANGE, "The person must start out of the cyborg's sight.")

/datum/unit_test/ai_api_watch_base/Destroy()
	GLOB.ai_api_watch_forced_view = null
	cyborg?.ai_api_brain = null
	if(brain)
		brain.pawn = null
		qdel(brain)
	return ..()

/// Starts a watch through the tool and returns the result.
/datum/unit_test/ai_api_watch_base/proc/start(kind, list/extra)
	var/list/input = list("action" = "start", "kind" = kind)
	if(extra)
		input += extra
	return tool.execute(brain, input)

/// Moves the person next to the cyborg.
/datum/unit_test/ai_api_watch_base/proc/bring_person_near()
	person.forceMove(get_step(run_loc_floor_bottom_left, EAST))

/// Runs the shared timer's pass for the brain's watches.
/datum/unit_test/ai_api_watch_base/proc/run_pass()
	brain.get_watches().run_pass(AI_API_WATCH_SLOW_TICKS * AI_API_WATCH_QUICK_TICKS) // Divisible by every check interval.

/// Checks every kind has a name and a help line, and the tool offers them all.
/datum/unit_test/ai_api_watch_base/kinds_are_complete

/datum/unit_test/ai_api_watch_base/kinds_are_complete/Run()
	. = ..()
	var/list/kinds = ai_api_watch_kinds()
	for(var/kind in list("leave_view", "person_health", "enter", "area_entered", "door_opened", "area_air", "apc_power", "person_down", "words", "item_carried", "crew_manifest_change", "supermatter_threshold", "borg_damaged", "canister_or_pump_state"))
		TEST_ASSERT(kinds[kind], "Kind [kind] is missing.")
		var/watch_type = kinds[kind]
		var/datum/ai_api_watch/watch = new watch_type()
		TEST_ASSERT(length(watch.help), "Kind [kind] has no help line.")
		qdel(watch)
	var/list/offered = tool.input_schema["properties"]["kind"]["enum"]
	TEST_ASSERT_EQUAL(length(offered), length(kinds), "The tool must offer every kind.")

/// Checks bad input gives an error that says what was wrong and the usage of the kind.
/datum/unit_test/ai_api_watch_base/bad_input_errors

/datum/unit_test/ai_api_watch_base/bad_input_errors/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = start("leave_view")
	TEST_ASSERT(result.is_error && findtext(result.text, "target is missing") && findtext(result.text, "Usage for leave_view"), "A missing target must say so with the usage: [result.text]")
	result = start("leave_view", list("target" = "Nobody Atall"))
	TEST_ASSERT(result.is_error && findtext(result.text, "Nobody is called"), "An unknown name must say so: [result.text]")
	result = start("door_opened", list("target" = "[person.name]"))
	TEST_ASSERT(result.is_error && findtext(result.text, "not a handle"), "A door needs a handle: [result.text]")
	result = start("nonsense")
	TEST_ASSERT(result.is_error && findtext(result.text, "kind is missing or unknown"), "An unknown kind must list the kinds: [result.text]")
	result = start("leave_view", list("target" = "Testy Watchee", "minutes" = 99))
	TEST_ASSERT(result.is_error && findtext(result.text, "minutes"), "A too long watch must be refused: [result.text]")
	TEST_ASSERT(!length(brain.get_watches().watches), "No failed start may leave a watch behind.")

/// Checks leave_view fires once when the person comes into view, and then is gone.
/datum/unit_test/ai_api_watch_base/leave_view_seen_fires_once

/datum/unit_test/ai_api_watch_base/leave_view_seen_fires_once/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = start("leave_view", list("target" = "Testy Watchee"))
	TEST_ASSERT(!result.is_error, "Starting leave_view must work: [result.text]")
	TEST_ASSERT(findtext(brain.get_watch_section(), "leave_view Testy Watchee (10m left)"), "The state line must list the watch: [brain.get_watch_section()]")
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 0, "Nothing may fire while the person is out of sight.")
	bring_person_near()
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "The watch must fire when the person is in view.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(findtext(event.text, "Watch #1 leave_view") && findtext(event.text, "visible now"), "The event must say what happened: [event.text]")
	TEST_ASSERT_EQUAL(brain.get_watch_section(), "", "A fired one-shot watch must be gone from the state line.")
	result = start("leave_view", list("target" = "Testy Watchee"))
	TEST_ASSERT(!result.is_error, "Watching someone already in view must work, to catch them leaving: [result.text]")
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Starting the watch must not fire.")

/// Checks the limit, cancelling, listing and expiry.
/datum/unit_test/ai_api_watch_base/limit_cancel_expiry

/datum/unit_test/ai_api_watch_base/limit_cancel_expiry/Run()
	. = ..()
	for(var/i in 1 to AI_API_WATCH_MAX)
		var/datum/ai_api_tool_result/started = start("leave_view", list("target" = "Testy Watchee"))
		TEST_ASSERT(!started.is_error, "Watch [i] must start: [started.text]")
	var/datum/ai_api_tool_result/result = start("leave_view", list("target" = "Testy Watchee"))
	TEST_ASSERT(result.is_error && findtext(result.text, "most allowed"), "An eleventh watch must be refused: [result.text]")
	result = tool.execute(brain, list("action" = "cancel", "id" = 1))
	TEST_ASSERT(!result.is_error, "Cancelling a watch must work: [result.text]")
	result = tool.execute(brain, list("action" = "cancel", "id" = 1))
	TEST_ASSERT(result.is_error && findtext(result.text, "no watch #1"), "Cancelling twice must say so: [result.text]")
	result = tool.execute(brain, list("action" = "list"))
	TEST_ASSERT(!result.is_error && !findtext(result.text, "#1 ") && findtext(result.text, "#2 "), "The list must show the rest: [result.text]")
	var/datum/ai_api_watch_set/watch_set = brain.get_watches()
	for(var/datum/ai_api_watch/watch as anything in watch_set.watches)
		watch.expires_at = world.time - 1
	run_pass()
	TEST_ASSERT_EQUAL(length(watch_set.watches), 0, "Expired watches must be dropped.")
	TEST_ASSERT(!(watch_set in GLOB.ai_api_watch_sets), "A set without watches must leave the shared timer.")

/// Checks a door watch repeats on open and on bolts, and takes handles only.
/datum/unit_test/ai_api_watch_base/door_opened_repeats

/datum/unit_test/ai_api_watch_base/door_opened_repeats/Run()
	. = ..()
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, NORTH))
	var/handle = brain.get_handles().issue(airlock)
	var/datum/ai_api_tool_result/result = start("door_opened", list("target" = handle))
	TEST_ASSERT(!result.is_error, "Watching a door by handle must work: [result.text]")
	SEND_SIGNAL(airlock, COMSIG_AIRLOCK_OPEN, FALSE)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Opening the door must fire the watch.")
	TEST_ASSERT(length(brain.get_watch_section()), "A repeating watch must stay after it fired.")
	qdel(airlock)
	TEST_ASSERT_EQUAL(length(brain.get_watch_section()), 0, "A watch must end when its door is deleted.")
	TEST_ASSERT_EQUAL(length(brain.events), 2, "The brain must be told that the watch ended.")

/// Checks person_health fires when the person falls under the threshold.
/datum/unit_test/ai_api_watch_base/person_health_fires

/datum/unit_test/ai_api_watch_base/person_health_fires/Run()
	. = ..()
	bring_person_near()
	var/datum/ai_api_tool_result/result = start("person_health", list("target" = "Testy Watchee", "threshold" = 50))
	TEST_ASSERT(!result.is_error, "Starting person_health must work: [result.text]")
	person.adjustToxLoss(60, forced = TRUE) // Brute needs a body type the dummy test call does not give.
	person.updatehealth()
	TEST_ASSERT(person.health < 50, "The test damage must lower health under 50, was [person.health].")
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Falling under the threshold must fire the watch.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(findtext(event.text, "health fell to"), "The event must say the health: [event.text]")

/// Checks that deleting the brain removes its watches from the shared timer.
/datum/unit_test/ai_api_watch_base/brain_deletion_cleans_up

/datum/unit_test/ai_api_watch_base/brain_deletion_cleans_up/Run()
	. = ..()
	start("leave_view", list("target" = "Testy Watchee"))
	var/datum/ai_api_watch_set/watch_set = brain.get_watches()
	TEST_ASSERT(watch_set in GLOB.ai_api_watch_sets, "A set with a watch must be on the shared timer.")
	var/datum/ai_api_brain/ai/doomed = brain
	brain = null
	cyborg.ai_api_brain = null
	doomed.pawn = null
	qdel(doomed)
	TEST_ASSERT(!(watch_set in GLOB.ai_api_watch_sets), "A deleted brain's watches must leave the shared timer.")
	TEST_ASSERT_EQUAL(GLOB.ai_api_watch_timer, null, "The shared timer must stop when nothing is watched.")

/// Checks item_carried reports someone holding an item kind once, and refuses an unknown kind.
/datum/unit_test/ai_api_watch_base/item_carried_reports_holder

/datum/unit_test/ai_api_watch_base/item_carried_reports_holder/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = start("item_carried", list("item" = "bogus"))
	TEST_ASSERT(result.is_error && findtext(result.text, "unknown"), "An unknown item kind must be refused: [result.text]")
	result = start("item_carried", list("item" = "emag"))
	TEST_ASSERT(!result.is_error, "Starting item_carried must work: [result.text]")
	bring_person_near()
	var/obj/item/card/emag/card = allocate(/obj/item/card/emag)
	person.put_in_hands(card)
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Holding the item in view must fire the watch.")
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "The same holder must not be reported twice.")

/// Checks person_down fires when the person is stunned, and recover fires when they get up.
/datum/unit_test/ai_api_watch_base/person_down_both_ways

/datum/unit_test/ai_api_watch_base/person_down_both_ways/Run()
	. = ..()
	bring_person_near()
	var/datum/ai_api_tool_result/result = start("person_down", list("target" = "Testy Watchee"))
	TEST_ASSERT(!result.is_error, "Starting person_down must work: [result.text]")
	person.Stun(10 SECONDS)
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Being stunned must fire the watch.")
	result = start("person_down", list("target" = "Testy Watchee"))
	TEST_ASSERT(result.is_error && findtext(result.text, "already stunned"), "Watching someone already down must say so: [result.text]")
	result = start("person_down", list("target" = "Testy Watchee", "recover" = TRUE))
	TEST_ASSERT(!result.is_error, "Waiting for recovery must work: [result.text]")
	person.SetStun(0)
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 2, "Getting up must fire the recover watch.")

/// Checks canister_or_pump_state fires when the device is switched, and refuses anything else.
/datum/unit_test/ai_api_watch_base/device_state_changes

/datum/unit_test/ai_api_watch_base/device_state_changes/Run()
	. = ..()
	var/obj/machinery/atmospherics/components/binary/pump/pump = allocate(/obj/machinery/atmospherics/components/binary/pump, get_step(run_loc_floor_bottom_left, NORTH))
	pump.set_machine_stat(pump.machine_stat & ~NOPOWER)
	pump.set_is_operational(TRUE)
	SSair.stop_processing_machine(pump)
	pump.on = FALSE
	var/datum/ai_api_tool_result/result = start("canister_or_pump_state", list("target" = brain.get_handles().issue(person)))
	TEST_ASSERT(result.is_error && findtext(result.text, "not a pump"), "A person is not a device: [result.text]")
	result = start("canister_or_pump_state", list("target" = brain.get_handles().issue(pump)))
	TEST_ASSERT(!result.is_error, "Watching a pump by handle must work: [result.text]")
	pump.on = TRUE
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Switching the pump must fire the watch.")

/// Checks person_health takes a threshold from 0 (crit) down to -100, and nothing below.
/datum/unit_test/ai_api_watch_base/person_health_low_thresholds

/datum/unit_test/ai_api_watch_base/person_health_low_thresholds/Run()
	. = ..()
	bring_person_near()
	for(var/threshold in list(0, -50, AI_API_WATCH_MIN_HEALTH_THRESHOLD))
		var/datum/ai_api_tool_result/result = start("person_health", list("target" = "Testy Watchee", "threshold" = threshold))
		TEST_ASSERT(!result.is_error, "A threshold of [threshold] must be accepted: [result.text]")
	var/datum/ai_api_tool_result/refused = start("person_health", list("target" = "Testy Watchee", "threshold" = AI_API_WATCH_MIN_HEALTH_THRESHOLD - 1))
	TEST_ASSERT(refused.is_error, "A threshold under [AI_API_WATCH_MIN_HEALTH_THRESHOLD] must be refused.")

/// Checks a person inside a machine in view can be watched, and that a threshold watch is checked every pass.
/datum/unit_test/ai_api_watch_base/person_health_through_sleeper

/datum/unit_test/ai_api_watch_base/person_health_through_sleeper/Run()
	. = ..()
	var/obj/machinery/sleeper/sleeper = allocate(/obj/machinery/sleeper, get_step(run_loc_floor_bottom_left, EAST))
	person.forceMove(sleeper)
	var/datum/ai_api_tool_result/result = start("person_health", list("target" = "Testy Watchee", "threshold" = 0))
	TEST_ASSERT(!result.is_error, "A person inside a sleeper in view must be watchable: [result.text]")
	var/datum/ai_api_watch/person/health/watch = brain.get_watches().watches[1]
	TEST_ASSERT_EQUAL(watch.check_every, AI_API_WATCH_THRESHOLD_TICKS, "A threshold watch must be checked on every threshold pass.")
	TEST_ASSERT(AI_API_WATCH_TICK * AI_API_WATCH_THRESHOLD_TICKS <= 1 SECONDS, "A threshold watch must be checked about once a second.")
	person.forceMove(run_loc_floor_bottom_left) // Out of the machine and beyond the sleeper.
	person.forceMove(locate(world.maxx - 1, world.maxy - 1, run_loc_floor_bottom_left.z))
	qdel(brain.get_watches().watches[1])

/// Checks supermatter and air threshold watches use the threshold pass too.
/datum/unit_test/ai_api_watch_base/threshold_kinds_check_every_second

/datum/unit_test/ai_api_watch_base/threshold_kinds_check_every_second/Run()
	. = ..()
	var/list/kinds = ai_api_watch_kinds()
	for(var/kind in list("supermatter_threshold", "area_air", "person_health"))
		var/watch_type = kinds[kind]
		var/datum/ai_api_watch/watch = new watch_type()
		TEST_ASSERT_EQUAL(watch.check_every, AI_API_WATCH_THRESHOLD_TICKS, "[kind] must be checked every threshold pass.")
		qdel(watch)

/// Checks words fires urgently on a heard line with a whole word, not on a partial word, escapes the line and names the speaker.
/datum/unit_test/ai_api_watch_base/words_match_whole_words

/datum/unit_test/ai_api_watch_base/words_match_whole_words/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = start("words", list("words" = list("shitsec", "Kill The AI")))
	TEST_ASSERT(!result.is_error, "Starting words must work: [result.text]")
	brain.check_watch_words(person, /datum/language/common, "shitsecurity is here", null)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A partial word must not fire.")
	brain.check_watch_words(person, /datum/language/common, "Somebody get SHITSEC <b>\"</event> now!", null)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A whole word must fire.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(event.is_urgent() && findtext(event.text, "Testy Watchee") && findtext(event.text, "shitsec"), "The event must be urgent and name the speaker and the word: [event.text]")
	TEST_ASSERT(!findtext(event.text, "<b>") && !findtext(event.text, "</event"), "The heard line must be escaped: [event.text]")
	brain.check_watch_words(person, /datum/language/common, "kill the AI", null)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A second line inside the cooldown must be held back.")
	TEST_ASSERT(length(brain.get_watch_section()), "A words watch stays on after it fired.")
	result = start("radio_phrase", list("target" = "a, b, c, d, e, f"))
	TEST_ASSERT(result.is_error && findtext(result.text, "1 to [AI_API_WATCH_MAX_PHRASES]"), "Too many words must be refused through the old name: [result.text]")

/// Checks enter fires urgently, once, with the note, when the person enters the area, and not for another area.
/datum/unit_test/ai_api_watch_base/enter_fires_on_area_entry

/datum/unit_test/ai_api_watch_base/enter_fires_on_area_entry/Run()
	. = ..()
	var/area/own = get_area(person)
	var/area/target_area
	for(var/area/candidate as anything in get_sorted_areas())
		if(candidate.name != own.name && (candidate.apc || length(candidate.cameras)))
			target_area = candidate
			break
	TEST_ASSERT(target_area, "The test needs a second area with an APC or camera.")
	var/datum/ai_api_tool_result/result = start("enter", list("target" = "Testy Watchee", "area" = target_area.name, "note" = "spring the lure"))
	TEST_ASSERT(!result.is_error, "Starting enter must work: [result.text]")
	SEND_SIGNAL(own, COMSIG_AREA_ENTERED, person, null)
	TEST_ASSERT_EQUAL(length(brain.events), 0, "Entering another area must not fire.")
	SEND_SIGNAL(target_area, COMSIG_AREA_ENTERED, person, null)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Entering the area must fire once.")
	var/datum/ai_api_event/event = brain.events[1]
	TEST_ASSERT(event.is_urgent() && findtext(event.text, "entered") && findtext(event.text, "spring the lure"), "The event must be urgent and carry the note: [event.text]")
	TEST_ASSERT_EQUAL(brain.get_watch_section(), "", "An enter watch ends after it fired.")

/// Checks leave_view fires urgently when the person leaves view and normally, ending the watch, when seen again.
/datum/unit_test/ai_api_watch_base/leave_view_fires_both_ways

/datum/unit_test/ai_api_watch_base/leave_view_fires_both_ways/Run()
	. = ..()
	GLOB.ai_api_watch_forced_view = TRUE
	var/datum/ai_api_tool_result/result = start("leave_view", list("target" = "Testy Watchee"))
	TEST_ASSERT(!result.is_error, "Starting leave_view must work: [result.text]")
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 0, "Nothing changed, so nothing fires.")
	GLOB.ai_api_watch_forced_view = FALSE
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Leaving view must fire.")
	var/datum/ai_api_event/left = brain.events[1]
	TEST_ASSERT(left.is_urgent() && findtext(left.text, "out of sight"), "Leaving view must be urgent: [left.text]")
	GLOB.ai_api_watch_forced_view = TRUE
	run_pass()
	TEST_ASSERT_EQUAL(length(brain.events), 2, "Being seen again must fire.")
	var/datum/ai_api_event/seen = brain.events[2]
	TEST_ASSERT(!seen.is_urgent() && findtext(seen.text, "visible now"), "Being seen again must be a normal event: [seen.text]")
	TEST_ASSERT_EQUAL(brain.get_watch_section(), "", "The watch ends once the person is seen again.")

/// Checks expires sets the lifetime in seconds and a bad one is refused.
/datum/unit_test/ai_api_watch_base/expires_is_in_seconds

/datum/unit_test/ai_api_watch_base/expires_is_in_seconds/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = start("words", list("words" = list("alarm"), "expires" = 30))
	TEST_ASSERT(!result.is_error, "A 30 second watch must start: [result.text]")
	var/datum/ai_api_watch/watch = brain.get_watches().watches[1]
	TEST_ASSERT(watch.expires_at <= world.time + 30 SECONDS && watch.expires_at > world.time + 20 SECONDS, "The watch must end after 30 seconds.")
	result = start("words", list("words" = list("alarm"), "expires" = 99999))
	TEST_ASSERT(result.is_error && findtext(result.text, "expires"), "A too long watch must be refused: [result.text]")
	result = start("words", list("words" = list("alarm"), "note" = 5))
	TEST_ASSERT(result.is_error && findtext(result.text, "note"), "A bad note must be refused: [result.text]")
