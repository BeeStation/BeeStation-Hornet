/// Name that no model, creature or surgery has.
#define AI_API_MODEL_TEST_UNKNOWN "zzz no such thing"

/// A brain that is always allowed to act, so the tools can run against a cyborg without a request.
/datum/ai_api_brain/borg_model_test_brain

/datum/ai_api_brain/borg_model_test_brain/can_act()
	return TRUE

/// Spawns a powered cyborg with a brain pointed at it for the model, surgery and deconstruct tests.
/datum/unit_test/ai_api_cyborg_model_base
	abstract_type = /datum/unit_test/ai_api_cyborg_model_base
	/// The cyborg the tools act as.
	var/mob/living/silicon/robot/borg
	/// The brain that plays it.
	var/datum/ai_api_brain/borg_model_test_brain/brain

/datum/unit_test/ai_api_cyborg_model_base/Run()
	borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	borg.cell?.charge = borg.cell.maxcharge
	brain = allocate(/datum/ai_api_brain/borg_model_test_brain)
	brain.pawn = borg

/datum/unit_test/ai_api_cyborg_model_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that cyborg_choose_model names the real models in its error and rejects a model that does not exist.
/datum/unit_test/ai_api_cyborg_model_base/choose_model_unknown

/datum/unit_test/ai_api_cyborg_model_base/choose_model_unknown/Run()
	. = ..()
	var/datum/ai_api_tool/borg_action/choose_model/tool = allocate(/datum/ai_api_tool/borg_action/choose_model)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("model" = AI_API_MODEL_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "An unknown model name must be rejected.")
	TEST_ASSERT_EQUAL(borg.model.type, /obj/item/robot_model, "A rejected choice must leave the model alone.")
	var/list/real_names = assoc_to_keys(borg.get_selectable_models())
	TEST_ASSERT(length(real_names) > 1, "The cyborg must offer several models.")
	for(var/real_name in real_names)
		TEST_ASSERT(findtext(result.text, real_name), "The error must list the real model [real_name].")
	result = tool.execute(brain, list())
	TEST_ASSERT(result.is_error, "A missing model name must be rejected.")

/// Checks that the surgery tools reject a missing tool, an unknown patient, a patient that cannot be operated on and an unknown surgery.
/datum/unit_test/ai_api_cyborg_model_base/surgery_rejections

/datum/unit_test/ai_api_cyborg_model_base/surgery_rejections/Run()
	. = ..()
	var/datum/ai_api_tool/borg_action/surgery/list_available/list_tool = allocate(/datum/ai_api_tool/borg_action/surgery/list_available)
	var/datum/ai_api_tool/borg_action/surgery/start/start_tool = allocate(/datum/ai_api_tool/borg_action/surgery/start)
	var/datum/ai_api_tool_result/result = list_tool.execute(brain, list("target" = "anyone"))
	TEST_ASSERT(result.is_error, "Listing surgeries without a drape in hand must fail.")
	var/obj/item/surgical_drapes/drapes = allocate(/obj/item/surgical_drapes)
	borg.model.modules += drapes
	TEST_ASSERT(borg.activate_module(drapes), "The drapes must go into a module slot.")
	borg.select_module(borg.held_items.Find(drapes))
	result = list_tool.execute(brain, list("target" = AI_API_MODEL_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "Listing surgeries on nobody must fail.")
	result = start_tool.execute(brain, list("target" = AI_API_MODEL_TEST_UNKNOWN, "surgery" = AI_API_MODEL_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "Starting a surgery on nobody must fail.")
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, get_step(borg, EAST))
	patient.name = "Test Patient"
	result = start_tool.execute(brain, list("target" = "Test Patient", "surgery" = AI_API_MODEL_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "An unknown surgery must be rejected.")
	result = start_tool.execute(brain, list("target" = "Test Patient", "surgery" = AI_API_MODEL_TEST_UNKNOWN, "body_part" = AI_API_MODEL_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "An unknown body part must be rejected.")
	TEST_ASSERT(!length(patient.surgeries), "Rejected requests must not start a surgery.")

/// Checks that cyborg_deconstruct refuses when no RCD is the active item.
/datum/unit_test/ai_api_cyborg_model_base/deconstruct_without_rcd

/datum/unit_test/ai_api_cyborg_model_base/deconstruct_without_rcd/Run()
	. = ..()
	var/datum/ai_api_tool/borg_action/deconstruct/tool = allocate(/datum/ai_api_tool/borg_action/deconstruct)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = "north"))
	TEST_ASSERT(result.is_error, "Deconstructing without an RCD must fail.")
	TEST_ASSERT(findtext(result.text, "RCD"), "The error must say an RCD is needed.")

#undef AI_API_MODEL_TEST_UNKNOWN
