/// Name of the record the tests add.
#define AI_API_SECREC_TEST_NAME "Zed Framed"
/// A name no record has.
#define AI_API_SECREC_TEST_UNKNOWN "Qux Nobody"
/// Reason the tests give.
#define AI_API_SECREC_TEST_REASON "Seen carrying a stolen ID"

/// Checks the security_record tool: viewing, setting a status, and its errors.
/datum/unit_test/ai_api_security_record
	/// The brain that plays the AI.
	var/datum/ai_api_brain/ai/brain
	/// The record the test adds.
	var/datum/record/crew/record
	/// The tool under test.
	var/datum/ai_api_tool/awareness/records/security_record/tool
	/// The area the test console stands in, whose power requirement the test lifts.
	var/area/powered_area
	/// Whether that area required power before the test.
	var/area_required_power

/datum/unit_test/ai_api_security_record/Run()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = allocate_ai_api_test_ai()
	tool = allocate(/datum/ai_api_tool/awareness/records/security_record)
	tool.count_any_level = TRUE
	TEST_ASSERT_NOTNULL(GLOB.manifest, "The crew manifest must exist.")
	record = new /datum/record/crew(name = AI_API_SECREC_TEST_NAME)
	check_no_console()
	var/obj/machinery/computer/records/security/console = allocate(/obj/machinery/computer/records/security, run_loc_floor_bottom_left)
	power_console(console)
	check_view()
	check_arrest_needs_a_crime()
	check_set_status()
	check_unknown_name()
	check_bad_status()

/datum/unit_test/ai_api_security_record/Destroy()
	if(powered_area)
		powered_area.requires_power = area_required_power
	QDEL_NULL(record)
	brain?.pawn = null
	return ..()

/// Makes the console work whatever the test area's power is, and fails the test with the reason if the tool still would not count it.
/datum/unit_test/ai_api_security_record/proc/power_console(obj/machinery/computer/records/security/console)
	powered_area = get_area(console)
	area_required_power = powered_area.requires_power
	powered_area.requires_power = FALSE
	console.set_machine_stat(console.machine_stat & ~(NOPOWER | BROKEN))
	console.power_change()
	TEST_ASSERT(console.is_operational, "The test console must be operational (machine_stat [console.machine_stat]).")
	TEST_ASSERT_NOTNULL(tool.find_console(), "The tool must find a working console once the test console is powered.")

/// Runs the tool with an action and the test record's name, plus extra arguments.
/datum/unit_test/ai_api_security_record/proc/run_tool(action, list/extra)
	var/list/input = list("action" = action, "name" = AI_API_SECREC_TEST_NAME)
	input += extra
	return tool.execute(brain, input)

/// Without a console the tool says so.
/datum/unit_test/ai_api_security_record/proc/check_no_console()
	var/list/broken = list()
	for(var/obj/machinery/computer/records/security/existing as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/records/security))
		if(existing.machine_stat & BROKEN)
			continue
		existing.set_machine_stat(existing.machine_stat | BROKEN)
		broken += existing
	var/datum/ai_api_tool_result/result = run_tool(AI_API_SECREC_VIEW)
	for(var/obj/machinery/computer/records/security/existing as anything in broken)
		existing.set_machine_stat(existing.machine_stat & ~BROKEN)
	TEST_ASSERT(result.is_error && findtext(result.text, "console"), "Without a console the tool must say so, but said: [result.text]")

/// Viewing shows the wanted status.
/datum/unit_test/ai_api_security_record/proc/check_view()
	var/datum/ai_api_tool_result/result = run_tool(AI_API_SECREC_VIEW)
	TEST_ASSERT(!result.is_error && findtext(result.text, WANTED_NONE), "view must show the wanted status but said: [result.text]")

/// Arrest without a crime is refused and the status is unchanged.
/datum/unit_test/ai_api_security_record/proc/check_arrest_needs_a_crime()
	var/datum/ai_api_tool_result/result = run_tool(AI_API_SECREC_SET_STATUS, list("status" = "arrest", "reason" = AI_API_SECREC_TEST_REASON))
	TEST_ASSERT(result.is_error && findtext(result.text, "add_crime"), "Arrest without a crime must point to add_crime but said: [result.text]")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_NONE, "A refused arrest must not change the record.")

/// Filing a crime sets Arrest, and a status set afterwards changes the record and its note.
/datum/unit_test/ai_api_security_record/proc/check_set_status()
	var/datum/ai_api_tool_result/result = run_tool(AI_API_SECREC_ADD_CRIME, list("crime" = "Theft", "details" = AI_API_SECREC_TEST_REASON))
	TEST_ASSERT(!result.is_error, "add_crime must succeed but said: [result.text]")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_ARREST, "add_crime must set the status to Arrest.")
	result = run_tool(AI_API_SECREC_SET_STATUS, list("status" = "parole", "reason" = AI_API_SECREC_TEST_REASON))
	TEST_ASSERT(!result.is_error, "set_status must succeed but said: [result.text]")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_PAROLE, "set_status must change the record.")
	TEST_ASSERT(findtext(record.security_note, AI_API_SECREC_TEST_REASON), "The reason must be in the security note.")
	result = run_tool(AI_API_SECREC_SET_STATUS, list("status" = "arrest", "reason" = AI_API_SECREC_TEST_REASON))
	TEST_ASSERT(!result.is_error, "Arrest must work once a crime is on the record but said: [result.text]")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_ARREST, "set_status arrest must change the record.")

/// An unknown name is an error that offers names.
/datum/unit_test/ai_api_security_record/proc/check_unknown_name()
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("action" = AI_API_SECREC_VIEW, "name" = AI_API_SECREC_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error && findtext(result.text, "Close names"), "An unknown name must give close names but said: [result.text]")

/// A bad status lists the valid ones and leaves the record alone.
/datum/unit_test/ai_api_security_record/proc/check_bad_status()
	var/old_status = record.wanted_status
	var/datum/ai_api_tool_result/result = run_tool(AI_API_SECREC_SET_STATUS, list("status" = "executed", "reason" = AI_API_SECREC_TEST_REASON))
	TEST_ASSERT(result.is_error && findtext(result.text, WANTED_PAROLE), "A bad status must list the valid ones but said: [result.text]")
	TEST_ASSERT_EQUAL(record.wanted_status, old_status, "A bad status must not change the record.")

#undef AI_API_SECREC_TEST_NAME
#undef AI_API_SECREC_TEST_UNKNOWN
#undef AI_API_SECREC_TEST_REASON
