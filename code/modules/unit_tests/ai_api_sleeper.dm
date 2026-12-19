/// The sleeper tool: reads the occupant and the vials, injects through the sleeper's own interface, and refuses cleanly with nobody inside.
/datum/unit_test/ai_api_sleeper
	abstract_type = /datum/unit_test/ai_api_sleeper
	/// The cyborg that plays the brain's body.
	var/mob/living/silicon/robot/cyborg
	/// The sleeper under test, powered and holding one morphine vial.
	var/obj/machinery/sleeper/sleeper
	/// The brain the tool runs for.
	var/datum/ai_api_brain/ai/brain
	/// The tool under test.
	var/datum/ai_api_tool/awareness/control/sleeper/tool

/datum/unit_test/ai_api_sleeper/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	sleeper = allocate(/obj/machinery/sleeper, run_loc_floor_bottom_left)
	sleeper.machine_stat &= ~(NOPOWER | BROKEN)
	sleeper.inserted_vials.Cut()
	var/obj/item/reagent_containers/chem_bag/vial = allocate(/obj/item/reagent_containers/chem_bag)
	vial.reagents.add_reagent(/datum/reagent/medicine/morphine, 20)
	sleeper.inserted_vials += vial
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	tool = allocate(/datum/ai_api_tool/awareness/control/sleeper)
	check()
	brain.pawn = null

/// Overridden by the cases.
/datum/unit_test/ai_api_sleeper/proc/check()
	return

/// Reading shows the occupant and the vial.
/datum/unit_test/ai_api_sleeper/read

/datum/unit_test/ai_api_sleeper/read/check()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	sleeper.close_machine(patient)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("sleeper" = sleeper.name))
	TEST_ASSERT(!result.is_error, "Reading a sleeper in view must work: [result.text]")
	TEST_ASSERT(findtext(result.text, patient.name), "The read must name the occupant: [result.text]")
	TEST_ASSERT(findtext(result.text, "orphine"), "The read must list the morphine vial: [result.text]")

/// Injecting adds the vial's reagent to the occupant.
/datum/unit_test/ai_api_sleeper/inject

/datum/unit_test/ai_api_sleeper/inject/check()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	sleeper.close_machine(patient)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("sleeper" = sleeper.name, "action" = AI_API_SLEEPER_INJECT, "chem" = "1"))
	TEST_ASSERT(!result.is_error, "Injecting vial 1 must work: [result.text]")
	TEST_ASSERT(patient.reagents.has_reagent(/datum/reagent/medicine/morphine), "The occupant must hold morphine after the injection.")
	result = tool.execute(brain, list("sleeper" = sleeper.name, "action" = AI_API_SLEEPER_INJECT, "chem" = "no such stuff"))
	TEST_ASSERT(result.is_error, "A chemical no vial holds must be an error.")

/// With nobody inside, an injection is a clear error.
/datum/unit_test/ai_api_sleeper/empty

/datum/unit_test/ai_api_sleeper/empty/check()
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("sleeper" = sleeper.name, "action" = AI_API_SLEEPER_INJECT, "chem" = 1))
	TEST_ASSERT(result.is_error, "Injecting into an empty sleeper must be an error.")
	TEST_ASSERT(findtext(result.text, "Nobody is inside"), "The error must say nobody is inside: [result.text]")
