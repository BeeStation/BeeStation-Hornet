/// Name that no person and no area has.
#define AI_API_TRAP_TEST_UNKNOWN "zzz no such thing"

/// An AI with a brain, a room with a turret, its panel and an airlock, and a person standing outside the room, for the set_trap tests.
/datum/unit_test/ai_api_trap_base
	abstract_type = /datum/unit_test/ai_api_trap_base
	/// The AI the tool acts as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// The tool under test.
	var/datum/ai_api_tool/awareness/control/set_trap/tool
	/// The turret control panel of the room.
	var/obj/machinery/turretid/panel
	/// The airlock of the room.
	var/obj/machinery/door/airlock/door
	/// The person the trap is for.
	var/mob/living/carbon/human/target
	/// A tile of the room.
	var/turf/room_turf
	/// A tile outside the room.
	var/turf/outside_turf
	/// The room's name as the tool is given it.
	var/room_name
	/// TRUE if the room has a turret.
	var/with_turret = TRUE

/datum/unit_test/ai_api_trap_base/Run()
	ai = allocate_ai_api_test_ai()
	ai.requires_power = NONE // Other tests may leave the shared test area unpowered; the trap does not depend on core power.
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.ai_api_brain = brain
	tool = allocate(/datum/ai_api_tool/awareness/control/set_trap)
	room_turf = run_loc_floor_bottom_left
	outside_turf = locate(1, 1, room_turf.z)
	TEST_ASSERT(get_area(outside_turf) != get_area(room_turf), "The tile outside must be in another area than the room.")
	var/area/room = get_area(room_turf)
	room_name = ai_api_display_name(room.name)
	panel = allocate(/obj/machinery/turretid, room_turf)
	panel.machine_stat &= ~(NOPOWER | BROKEN)
	if(with_turret)
		var/obj/machinery/porta_turret/turret = allocate(/obj/machinery/porta_turret, room_turf)
		panel.turrets += turret
		turret.control_panel = panel
	door = allocate(/obj/machinery/door/airlock, room_turf)
	// The AI only reaches machines it can see, and the test map has no cameras: put a working one in the room.
	allocate(/obj/machinery/camera, room_turf)
	// A chunk only refreshes on a timer or when an eye watches it, so refresh the room's chunk now.
	var/datum/camerachunk/chunk = GLOB.cameranet.getCameraChunk(room_turf.x, room_turf.y, room_turf.z, room)
	chunk?.update()
	TEST_ASSERT(ai_api_turf_covered(room_turf), "The test camera must cover the room.")
	target = make_person("Trap Victim", outside_turf)

/datum/unit_test/ai_api_trap_base/Destroy()
	ai?.ai_api_brain = null
	brain?.pawn = null
	return ..()

/// Returns a person called name standing on the tile.
/datum/unit_test/ai_api_trap_base/proc/make_person(name, turf/where)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent, where)
	person.name = name
	person.real_name = name
	return person

/// Runs set_trap for the target in the room, with extra input, and returns the result.
/datum/unit_test/ai_api_trap_base/proc/set_trap(list/extra)
	var/list/input = list("target" = target.name, "area" = room_name)
	if(extra)
		input += extra
	return tool.execute(brain, input)

/// Returns the brain's only trap, told to look for bystanders among the given people alone, so leftovers of other tests in the shared test area cannot hold it.
/datum/unit_test/ai_api_trap_base/proc/get_only_trap(list/people)
	var/datum/ai_api_trap/trap = brain.get_traps()[1]
	trap.candidate_pool = people
	return trap

/// Checks that a sprung trap queued its delayed bolt step, then runs that step at once, so the test does not wait on the timer. The delay itself stays real.
/datum/unit_test/ai_api_trap_base/proc/run_queued_bolt(datum/ai_api_trap/trap)
	TEST_ASSERT_NOTNULL(trap.bolt_timer, "A sprung trap must have queued the delayed bolt step. Trap [QDELETED(trap) ? "was deleted" : "state [trap.state]"]; last event: [find_trap_event()?.text]")
	deltimer(trap.bolt_timer)
	trap.bolt_doors(trap.bolt_turrets_text)

/// Returns the first trap event the brain has queued, or null.
/datum/unit_test/ai_api_trap_base/proc/find_trap_event()
	RETURN_TYPE(/datum/ai_api_event)
	for(var/datum/ai_api_event/event as anything in brain.events)
		if(event.kind == AI_API_EVENT_TRAP)
			return event
	return null

/// Checks that setting a trap turns the room's turrets off, arms one trap and replies with the plan.
/datum/unit_test/ai_api_trap_base/turrets_go_off

/datum/unit_test/ai_api_trap_base/turrets_go_off/Run()
	. = ..()
	TEST_ASSERT(panel.enabled, "The turrets must start on.")
	var/datum/ai_api_tool_result/result = set_trap()
	TEST_ASSERT(!result.is_error, "A valid trap must be set: [result.text]")
	TEST_ASSERT(!panel.enabled, "Setting the trap must turn the turrets off as bait.")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 1, "One trap must be armed.")
	TEST_ASSERT(findtext(result.text, "turret") && findtext(result.text, "door") && findtext(result.text, "Armed"), "The plan must name the turrets, the doors and how long it stays armed: [result.text]")

/// Checks that the target walking in bolts the door, arms the turrets in the chosen mode and queues an urgent event.
/datum/unit_test/ai_api_trap_base/entry_springs

/datum/unit_test/ai_api_trap_base/entry_springs/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = set_trap(list("mode" = AI_API_TRAP_MODE_LETHAL))
	TEST_ASSERT(!result.is_error, "A valid trap must be set: [result.text]")
	TEST_ASSERT(!door.locked, "The door must not be bolted before the target walks in.")
	var/datum/ai_api_trap/trap = get_only_trap(list(target))
	target.forceMove(room_turf)
	TEST_ASSERT(!door.locked, "The door must wait for the bolt delay.")
	run_queued_bolt(trap)
	TEST_ASSERT(door.locked, "The door must be bolted once the target is in.")
	TEST_ASSERT(panel.enabled && panel.lethal, "The turrets must be on and lethal once the target is in.")
	var/datum/ai_api_event/event = find_trap_event()
	TEST_ASSERT_NOTNULL(event, "The brain must be told the trap sprung.")
	TEST_ASSERT_EQUAL(event.priority, AI_API_PRIORITY_URGENT, "The spring event must be urgent.")
	TEST_ASSERT(findtext(event.text, "sprung") && findtext(event.text, "lethal"), "The event must say what happened: [event.text]")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 0, "A sprung trap must be gone.")

/// Checks that a person in the room holds the trap, and that it springs when they leave.
/datum/unit_test/ai_api_trap_base/bystander_blocks

/datum/unit_test/ai_api_trap_base/bystander_blocks/Run()
	. = ..()
	var/mob/living/carbon/human/bystander = make_person("Trap Bystander", room_turf)
	var/datum/ai_api_tool_result/result = set_trap()
	TEST_ASSERT(!result.is_error, "A valid trap must be set: [result.text]")
	var/datum/ai_api_trap/trap = get_only_trap(list(target, bystander))
	target.forceMove(room_turf)
	TEST_ASSERT(!door.locked && !panel.enabled && isnull(trap.bolt_timer), "A bystander must hold the trap.")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 1, "A held trap must stay armed.")
	var/datum/ai_api_event/event = find_trap_event()
	TEST_ASSERT_NOTNULL(event, "The brain must be told the trap is holding.")
	TEST_ASSERT(event.info_only, "The holding note must be information only.")
	bystander.forceMove(outside_turf)
	run_queued_bolt(trap)
	TEST_ASSERT(door.locked && panel.enabled, "The trap must spring once the bystander has left.")

/// Checks that bystanders = ignore springs with someone else inside.
/datum/unit_test/ai_api_trap_base/bystander_ignored

/datum/unit_test/ai_api_trap_base/bystander_ignored/Run()
	. = ..()
	var/mob/living/carbon/human/bystander = make_person("Trap Bystander", room_turf)
	var/datum/ai_api_tool_result/result = set_trap(list("bystanders" = AI_API_TRAP_BYSTANDERS_IGNORE))
	TEST_ASSERT(!result.is_error, "A valid trap must be set: [result.text]")
	var/datum/ai_api_trap/trap = get_only_trap(list(target, bystander))
	target.forceMove(room_turf)
	run_queued_bolt(trap)
	TEST_ASSERT(door.locked && panel.enabled, "The trap must spring with a bystander when told to ignore them.")

/// Checks that an expired trap ends, tells the brain and leaves the turrets off, and that the target dying ends it too.
/datum/unit_test/ai_api_trap_base/expiry_cancels

/datum/unit_test/ai_api_trap_base/expiry_cancels/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = set_trap()
	TEST_ASSERT(!result.is_error, "A valid trap must be set: [result.text]")
	var/datum/ai_api_trap/trap = brain.get_traps()[1]
	TEST_ASSERT(trap.expires_at > world.time, "The trap must end later than it was set.")
	trap.on_expired()
	TEST_ASSERT(QDELETED(trap), "An expired trap must be deleted.")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 0, "An expired trap must leave the brain's list.")
	TEST_ASSERT(!panel.enabled, "Expiry must not restore the turrets.")
	TEST_ASSERT(findtext(find_trap_event()?.text, "expired"), "The brain must be told the trap expired.")
	target.forceMove(room_turf)
	TEST_ASSERT(!door.locked, "An expired trap must not spring.")

/// Checks that the target dying cancels the trap.
/datum/unit_test/ai_api_trap_base/target_death_cancels

/datum/unit_test/ai_api_trap_base/target_death_cancels/Run()
	. = ..()
	set_trap()
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 1, "A trap must be armed.")
	target.death()
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 0, "The target dying must cancel the trap.")

/// Checks that cancel = true ends the traps and restores nothing, and errors when there is none.
/datum/unit_test/ai_api_trap_base/explicit_cancel

/datum/unit_test/ai_api_trap_base/explicit_cancel/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("cancel" = TRUE))
	TEST_ASSERT(result.is_error, "Cancelling with no trap must be an error.")
	set_trap()
	result = tool.execute(brain, list("cancel" = TRUE, "target" = target.name))
	TEST_ASSERT(!result.is_error, "Cancelling an armed trap must work: [result.text]")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 0, "The trap must be gone.")
	TEST_ASSERT(!panel.enabled, "Cancelling must not restore the turrets.")
	result = tool.execute(brain, list("cancel" = "maybe"))
	TEST_ASSERT(result.is_error, "A cancel that is not a yes or no must be an error.")

/// Checks that a brain may only have AI_API_TRAP_MAX_ACTIVE traps.
/datum/unit_test/ai_api_trap_base/cap

/datum/unit_test/ai_api_trap_base/cap/Run()
	. = ..()
	var/datum/ai_api_tool_result/result
	for(var/i in 1 to AI_API_TRAP_MAX_ACTIVE)
		var/mob/living/carbon/human/victim = make_person("Trap Victim [i]", outside_turf)
		result = tool.execute(brain, list("target" = victim.name, "area" = room_name))
		TEST_ASSERT(!result.is_error, "Trap [i] is within the cap and must be set: [result.text]")
	var/mob/living/carbon/human/extra = make_person("Trap Extra", outside_turf)
	result = tool.execute(brain, list("target" = extra.name, "area" = room_name))
	TEST_ASSERT(result.is_error, "A trap beyond the cap must be refused.")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), AI_API_TRAP_MAX_ACTIVE, "A refused trap must not be armed.")

/// Checks that bad input is refused with a reason and changes nothing.
/datum/unit_test/ai_api_trap_base/bad_input

/datum/unit_test/ai_api_trap_base/bad_input/Run()
	. = ..()
	var/list/bad_inputs = list(
		list("area" = room_name),
		list("target" = target.name),
		list("target" = AI_API_TRAP_TEST_UNKNOWN, "area" = room_name),
		list("target" = target.name, "area" = AI_API_TRAP_TEST_UNKNOWN),
		list("target" = target.name, "area" = room_name, "mode" = AI_API_TRAP_TEST_UNKNOWN),
		list("target" = target.name, "area" = room_name, "bystanders" = AI_API_TRAP_TEST_UNKNOWN),
		list("target" = target.name, "area" = room_name, "expires" = AI_API_TRAP_MAX_SECONDS + 1),
		list("target" = target.name, "area" = room_name, "doors" = list(AI_API_TRAP_TEST_UNKNOWN)),
		list("target" = target.name, "area" = room_name, "doors" = "not a list"),
	)
	for(var/list/input as anything in bad_inputs)
		var/datum/ai_api_tool_result/result = tool.execute(brain, input)
		TEST_ASSERT(result.is_error, "Bad input must be refused: [json_encode(input)]")
	TEST_ASSERT(panel.enabled, "Refused input must not turn the turrets off.")
	TEST_ASSERT_EQUAL(length(brain.get_traps()), 0, "Refused input must not arm a trap.")
	target.forceMove(room_turf)
	var/datum/ai_api_tool_result/inside = set_trap()
	TEST_ASSERT(inside.is_error, "A target already in the room must be refused: [inside.text]")

/// Checks that a room without turrets is refused with a reason.
/datum/unit_test/ai_api_trap_base/no_turrets
	with_turret = FALSE

/datum/unit_test/ai_api_trap_base/no_turrets/Run()
	. = ..()
	var/datum/ai_api_tool_result/result = set_trap()
	TEST_ASSERT(result.is_error, "A room without turrets must be refused.")
	TEST_ASSERT(findtext(result.text, "no turrets"), "The error must say there are no turrets: [result.text]")

/// Checks that turrets the AI cannot control are refused with a reason.
/datum/unit_test/ai_api_trap_base/firewalled_turrets

/datum/unit_test/ai_api_trap_base/firewalled_turrets/Run()
	. = ..()
	panel.ailock = TRUE
	var/datum/ai_api_tool_result/result = set_trap()
	TEST_ASSERT(result.is_error, "Turrets behind an AI firewall must be refused.")
	TEST_ASSERT(findtext(result.text, "firewall"), "The error must say why: [result.text]")
	TEST_ASSERT(panel.enabled, "A refused trap must leave the turrets alone.")

/// Checks that a door whose bolt wire is cut is refused with a reason.
/datum/unit_test/ai_api_trap_base/unboltable_door

/datum/unit_test/ai_api_trap_base/unboltable_door/Run()
	. = ..()
	door.wires.cut(WIRE_BOLTS)
	var/datum/ai_api_tool_result/result = set_trap(list("doors" = list(brain.get_handles().issue(door))))
	TEST_ASSERT(result.is_error, "A door that cannot be bolted must be refused.")
	TEST_ASSERT(findtext(result.text, "bolt"), "The error must say about the bolts: [result.text]")
	TEST_ASSERT(panel.enabled, "A refused trap must leave the turrets alone.")

#undef AI_API_TRAP_TEST_UNKNOWN
