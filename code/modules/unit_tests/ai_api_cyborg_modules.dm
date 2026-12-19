/// A brain that is always allowed to act, so a tool can run against a cyborg without a request.
/datum/ai_api_brain/borg_module_test_brain

/datum/ai_api_brain/borg_module_test_brain/can_act()
	return TRUE

/// Ticks after a model change before its animation has locked the cyborg down.
#define BORG_MODEL_TRANSFORM_START_WAIT 2
/// Most ticks a model change animation can take; the real one is about 30.
#define BORG_MODEL_TRANSFORM_MAX_WAIT 100

/**
 * Waits for the asynchronous model change animation of the cyborg to release it, and no longer. The change locks the
 * cyborg down while it plays and a test that ends first leaves a half-built robot behind.
 */
/datum/unit_test/proc/wait_for_borg_model_transform(mob/living/silicon/robot/borg)
	sleep(BORG_MODEL_TRANSFORM_START_WAIT)
	for(var/tick in 1 to BORG_MODEL_TRANSFORM_MAX_WAIT)
		if(!HAS_TRAIT(borg, TRAIT_NO_TRANSFORM))
			return
		sleep(1)

/// Creates an engineering cyborg with its RCD in hand. Returns the cyborg; the RCD is the cyborg's active item.
/datum/unit_test/proc/allocate_engineering_borg_with_rcd()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	borg.model.transform_to(/obj/item/robot_model/engineering)
	wait_for_borg_model_transform(borg)
	var/obj/item/construction/rcd/rcd = locate(/obj/item/construction/rcd) in borg.model.modules
	TEST_ASSERT_NOTNULL(rcd, "The engineering model must hold an RCD.")
	TEST_ASSERT(borg.activate_module(rcd), "The RCD must go into a module slot.")
	borg.select_module(borg.held_items.Find(rcd))
	TEST_ASSERT_EQUAL(borg.module_active, rcd, "The RCD must be the active item.")
	return borg

/// Checks that the option tools fail when the cyborg holds no active item.
/datum/unit_test/ai_api_cyborg_item_options_no_item

/datum/unit_test/ai_api_cyborg_item_options_no_item/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/borg_module_test_brain/brain = allocate(/datum/ai_api_brain/borg_module_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/item_option/list_options/list_tool = allocate(/datum/ai_api_tool/borg_action/item_option/list_options)
	var/datum/ai_api_tool_result/result = list_tool.execute(brain, list())
	TEST_ASSERT(result.is_error, "Listing options with no active item must fail.")
	var/datum/ai_api_tool/borg_action/item_option/set_option/set_tool = allocate(/datum/ai_api_tool/borg_action/item_option/set_option)
	result = set_tool.execute(brain, list("option" = "Airlock"))
	TEST_ASSERT(result.is_error, "Setting an option with no active item must fail.")

/// Checks that a hypospray lists its reagents and that choosing one sets the mode as its own handler does.
/datum/unit_test/ai_api_cyborg_item_adapter_hypospray

/datum/unit_test/ai_api_cyborg_item_adapter_hypospray/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/item/reagent_containers/borghypo/hypo = allocate(/obj/item/reagent_containers/borghypo)
	var/datum/ai_api_cyborg_item_adapter/adapter = ai_api_cyborg_get_item_adapter(hypo)
	TEST_ASSERT_NOTNULL(adapter, "A hypospray must have an adapter.")
	var/list/options = adapter.get_options(hypo, borg)
	TEST_ASSERT(length(options) > 1, "A hypospray must list its reagents.")
	var/chosen = options[length(options)]
	TEST_ASSERT(adapter.set_option(hypo, borg, chosen), "Choosing a listed reagent must work.")
	TEST_ASSERT_EQUAL(adapter.get_current_option(hypo, borg), chosen, "The chosen reagent must be the current one.")
	TEST_ASSERT_EQUAL(hypo.mode, hypo.modes[hypo.reagent_names[chosen]], "The mode must be the one the hypospray's own handler would pick.")
	TEST_ASSERT(!adapter.set_option(hypo, borg, "not a reagent"), "An unknown reagent must be refused.")

/// Checks that an RCD's options are listed, an unknown option is refused and a real one changes the construction mode.
/datum/unit_test/ai_api_cyborg_item_option_tools_rcd

/datum/unit_test/ai_api_cyborg_item_option_tools_rcd/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/obj/item/construction/rcd/rcd = borg.module_active
	var/datum/ai_api_brain/borg_module_test_brain/brain = allocate(/datum/ai_api_brain/borg_module_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/item_option/list_options/list_tool = allocate(/datum/ai_api_tool/borg_action/item_option/list_options)
	var/datum/ai_api_tool_result/result = list_tool.execute(brain, list())
	TEST_ASSERT(!result.is_error, "Listing the RCD's options must work: [result.text]")
	var/datum/ai_api_tool/borg_action/item_option/set_option/set_tool = allocate(/datum/ai_api_tool/borg_action/item_option/set_option)
	result = set_tool.execute(brain, list("option" = "Teleport to the bridge"))
	TEST_ASSERT(result.is_error, "An unknown option must fail.")
	result = set_tool.execute(brain, list("option" = "Airlock"))
	TEST_ASSERT(!result.is_error, "A real option must work: [result.text]")
	TEST_ASSERT_EQUAL(rcd.construction_mode, RCD_AIRLOCK, "The RCD must build airlocks, as its own radial would set.")
	result = set_tool.execute(brain, list("option" = "Floors"))
	TEST_ASSERT(!result.is_error, "A unique name prefix must pick the option: [result.text]")
	TEST_ASSERT_EQUAL(rcd.construction_mode, RCD_FLOORWALL, "The RCD must build floors and walls again.")

#undef BORG_MODEL_TRANSFORM_START_WAIT
#undef BORG_MODEL_TRANSFORM_MAX_WAIT
