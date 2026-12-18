/// An airlock that claims an admin-only ui_state, to check the bridge refuses it.
/obj/machinery/door/airlock/ai_api_ui_test_admin

/obj/machinery/door/airlock/ai_api_ui_test_admin/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN)

/// Spawns an AI with a brain and an airlock for the interface bridge tests.
/datum/unit_test/ai_api_ui_bridge_base
	abstract_type = /datum/unit_test/ai_api_ui_bridge_base
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// A machine with a known interface.
	var/obj/machinery/door/airlock/airlock

/datum/unit_test/ai_api_ui_bridge_base/Run()
	ai = allocate_ai_api_test_ai()
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	airlock = allocate(/obj/machinery/door/airlock, run_loc_floor_bottom_left)

/datum/unit_test/ai_api_ui_bridge_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that the registry loads and knows a machine and one of its actions.
/datum/unit_test/ai_api_ui_bridge_base/registry_loads

/datum/unit_test/ai_api_ui_bridge_base/registry_loads/Run()
	. = ..()
	TEST_ASSERT(GLOB.ai_api_ui_registry.loaded, "The interface registry must load.")
	var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(airlock)
	TEST_ASSERT(info.has_actions(), "The registry must know the actions of an airlock.")
	TEST_ASSERT_NOTNULL(info.find_action("bolt-toggle"), "The registry must list the airlock's bolt-toggle action.")
	TEST_ASSERT_EQUAL(info.interface, "AiAirlock", "The registry must name the airlock's interface.")
	TEST_ASSERT(!info.restricted, "An airlock is not an admin interface.")

/// Checks that an interface with an admin-only ui_state is refused.
/datum/unit_test/ai_api_ui_bridge_base/admin_state_refused

/datum/unit_test/ai_api_ui_bridge_base/admin_state_refused/Run()
	. = ..()
	var/obj/machinery/door/airlock/ai_api_ui_test_admin/rigged = allocate(/obj/machinery/door/airlock/ai_api_ui_test_admin, run_loc_floor_bottom_left)
	var/list/blocked = GLOB.ai_api_ui_bridge.get_blocked_states()
	var/datum/ui_state/admin_state = ADMIN_STATE(R_ADMIN)
	TEST_ASSERT(is_type_in_typecache(admin_state, blocked), "The admin state must be a blocked state.")
	TEST_ASSERT(is_type_in_typecache(GLOB.debug_state, blocked), "The debug state must be a blocked state.")
	TEST_ASSERT_NOTNULL(GLOB.ai_api_ui_bridge.get_refusal(ai, rigged), "An interface with an admin state must be refused.")
	TEST_ASSERT_NULL(GLOB.ai_api_ui_bridge.run_action(ai, rigged, "bolt-toggle", list())["ran"], "No action may run on an admin-state interface.")

/// Checks that an action the registry does not list is not accepted.
/datum/unit_test/ai_api_ui_bridge_base/unknown_action_refused

/datum/unit_test/ai_api_ui_bridge_base/unknown_action_refused/Run()
	. = ..()
	var/datum/ai_api_ui_info/info = GLOB.ai_api_ui_registry.get_info(airlock)
	TEST_ASSERT_NULL(info.find_action("not_an_action"), "An unlisted action must not be found.")
	TEST_ASSERT_NULL(info.find_action("BOLT-TOGGLE"), "Action names must match exactly.")
	TEST_ASSERT_NULL(info.find_action(list("bolt-toggle")), "A non-text action must not be found.")
	var/datum/ai_api_tool/awareness/interface/interface_action/tool = allocate(/datum/ai_api_tool/awareness/interface/interface_action)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = "airlock", "action" = "not_an_action"))
	TEST_ASSERT(result.is_error, "interface_action must reject an unlisted action.")

/// Checks that a machine the AI cannot see is refused by the tools and the bridge.
/datum/unit_test/ai_api_ui_bridge_base/out_of_view_refused

/datum/unit_test/ai_api_ui_bridge_base/out_of_view_refused/Run()
	. = ..()
	// The test map has no cameras, so the AI sees nothing.
	TEST_ASSERT_NOTNULL(GLOB.ai_api_ui_bridge.get_refusal(ai, airlock), "A machine out of the AI's view must be refused.")
	var/datum/ai_api_tool/awareness/interface/open_interface/tool = allocate(/datum/ai_api_tool/awareness/interface/open_interface)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = airlock.name))
	TEST_ASSERT(result.is_error, "open_interface must refuse a machine out of view.")
	TEST_ASSERT_NULL(GLOB.ai_api_ui_bridge.run_action(ai, airlock, "bolt-toggle", list())["ran"], "No action may run on a machine out of view.")

/// Checks that the param limits hold.
/datum/unit_test/ai_api_ui_bridge_base/param_caps

/datum/unit_test/ai_api_ui_bridge_base/param_caps/Run()
	. = ..()
	var/datum/ai_api_ui_session/session = allocate(/datum/ai_api_ui_session)
	var/list/known = list("name", "amount")
	TEST_ASSERT_NULL(check(list("name" = "ok", "amount" = 5), known, FALSE, session), "Plain params must pass.")
	TEST_ASSERT_NOTNULL(check(list("other" = "x"), known, FALSE, session), "An unknown key must be refused.")
	TEST_ASSERT_NULL(check(list("other" = "x"), known, TRUE, session), "An unknown key is allowed for a dynamic action.")
	TEST_ASSERT_NOTNULL(check(list("name" = "<b>x</b>"), known, FALSE, session), "Markup must be refused.")
	TEST_ASSERT_NOTNULL(check(list("amount" = -1), known, FALSE, session), "Negative numbers must be refused.")
	TEST_ASSERT_NOTNULL(check(list("amount" = AI_API_UI_MAX_NUMBER + 1), known, FALSE, session), "Huge numbers must be refused.")
	TEST_ASSERT_NOTNULL(check(list("name" = list("a")), known, FALSE, session), "Nested values must be refused.")
	TEST_ASSERT_NOTNULL(check(list("name" = repeat_string(AI_API_UI_MAX_VALUE_LENGTH + 1, "a")), known, FALSE, session), "Long text must be refused.")
	TEST_ASSERT_NOTNULL(check("not a list", known, FALSE, session), "Params that are not an object must be refused.")
	var/list/too_many = list()
	for(var/i in 1 to AI_API_UI_MAX_PARAMS + 1)
		too_many["key[i]"] = i
	TEST_ASSERT_NOTNULL(check(too_many, known, TRUE, session), "Too many params must be refused.")
	TEST_ASSERT_NOTNULL(check(list("na me" = "x"), known, TRUE, session), "A key with spaces must be refused.")

/// Checks that a #handle of a device the open interface showed is accepted and turned back into the ref, and that raw refs are refused.
/datum/unit_test/ai_api_ui_bridge_base/refs_must_be_shown

/datum/unit_test/ai_api_ui_bridge_base/refs_must_be_shown/Run()
	. = ..()
	var/datum/ai_api_ui_session/session = allocate(/datum/ai_api_ui_session)
	session.handles = brain.get_handles()
	var/shown_ref = REF(airlock)
	var/hidden_ref = REF(ai)
	session.note_refs(list("robots" = list(list("ref" = shown_ref))))
	var/shown_handle = session.get_handle_for_ref(shown_ref)
	TEST_ASSERT_NOTNULL(shown_handle, "A ref shown as a whole value must get a handle.")
	var/datum/ai_api_ui_params/checker = allocate(/datum/ai_api_ui_params)
	TEST_ASSERT_NULL(checker.validate(list("ref" = shown_handle), list("ref"), FALSE, session), "A handle from the data must pass.")
	TEST_ASSERT_EQUAL(checker.clean["ref"], shown_ref, "The handle must turn back into the ref.")
	TEST_ASSERT_NOTNULL(check(list("ref" = shown_ref), list("ref"), FALSE, session), "A raw ref must be refused, even one from the data.")
	TEST_ASSERT_NOTNULL(check(list("ref" = hidden_ref), list("ref"), FALSE, session), "A raw ref never shown must be refused.")
	TEST_ASSERT_NOTNULL(check(list("ref" = "x [hidden_ref]"), list("ref"), FALSE, session), "A ref inside text must be refused.")
	TEST_ASSERT_NOTNULL(check(list("ref" = brain.get_handles().issue(ai)), list("ref"), FALSE, session), "A handle of a thing the interface never showed must be refused.")

/// Checks that pruning drops pictures and keeps the output inside its cap.
/datum/unit_test/ai_api_ui_bridge_base/pruning

/datum/unit_test/ai_api_ui_bridge_base/pruning/Run()
	. = ..()
	var/list/big = list()
	for(var/i in 1 to 200)
		big += list(list("name" = "entry [i]", "icon" = "data:image/png;base64,AAAA"))
	var/datum/ai_api_ui_pruner/pruner = allocate(/datum/ai_api_ui_pruner)
	var/text = pruner.render(list("entries" = big), AI_API_UI_MAX_DATA_CHARS)
	TEST_ASSERT(length(text) <= AI_API_UI_MAX_DATA_CHARS + 20, "Pruned data must stay within its cap.")
	TEST_ASSERT(pruner.truncated, "Pruned data must say it was shortened.")
	TEST_ASSERT(!findtext(text, "base64"), "Image data must be dropped.")

/// Runs the params check and returns the reason or null.
/datum/unit_test/ai_api_ui_bridge_base/proc/check(raw, list/known, dynamic, datum/ai_api_ui_session/session)
	var/datum/ai_api_ui_params/checker = allocate(/datum/ai_api_ui_params)
	return checker.validate(raw, known, dynamic, session)
