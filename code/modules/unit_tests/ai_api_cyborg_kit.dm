/// Checks the module item line: equipped items first and marked, the rest named, and marks stripped from a copied name.
/datum/unit_test/ai_api_cyborg_kit_item_line

/datum/unit_test/ai_api_cyborg_kit_item_line/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/text = ai_api_cyborg_module_items_text(borg, AI_API_CYBORG_ITEM_NAME_LENGTH, AI_API_CYBORG_CONTEXT_MODULE_ITEMS_MAX)
	var/active_position = findtext(text, "(active)")
	var/welder_position = findtext(text, "welding tool")
	TEST_ASSERT(active_position, "The active item must be marked: [text]")
	TEST_ASSERT(welder_position, "Items that are not held must be named too: [text]")
	TEST_ASSERT(active_position < welder_position, "The equipped item must come before the others: [text]")
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	TEST_ASSERT(findtext(brain.get_module_items_text(), "cyborg_use_item"), "The context line must say how to use items that are not held.")
	brain.pawn = null
	TEST_ASSERT_EQUAL(ai_api_cyborg_strip_item_marks("welding tool (held)"), "welding tool", "A copied (held) mark must be stripped.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_strip_item_marks("welding tool x2"), "welding tool", "A copied count must be stripped.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_strip_item_marks("rapid-construction-device (RCD)"), "rapid-construction-device (RCD)", "Part of a real name must stay.")

/// Checks that the status text no longer reads as if the held items were all the cyborg had.
/datum/unit_test/ai_api_cyborg_kit_status_text

/datum/unit_test/ai_api_cyborg_kit_status_text/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/status/status_tool = allocate(/datum/ai_api_tool/borg_action/status)
	var/datum/ai_api_tool_result/result = status_tool.execute(brain, list())
	TEST_ASSERT(!result.is_error, "Status must work: [result.text]")
	TEST_ASSERT(findtext(result.text, "Everything you carry"), "Status must say the module items are all carried: [result.text]")
	TEST_ASSERT(findtext(result.text, "welding tool"), "Status must list the items that are not held: [result.text]")
	ai_api_detach_cyborg_controller(borg)

/// Checks that cyborg_use_item takes a module item out, stows another if the hands are full, and rejects bad input.
/datum/unit_test/ai_api_cyborg_kit_use_item

/datum/unit_test/ai_api_cyborg_kit_use_item/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/use_tool_on/use_item/use_tool = allocate(/datum/ai_api_tool/borg_action/use_tool_on/use_item)
	TEST_ASSERT(use_tool.execute(brain, list("target" = "here")).is_error, "A missing item must fail.")
	TEST_ASSERT(use_tool.execute(brain, list("item" = "zzzz no such item", "target" = "here")).is_error, "An unknown item must fail.")
	TEST_ASSERT(borg.activate_module(locate(/obj/item/weldingtool) in borg.model.modules), "The welder must go into a slot.")
	TEST_ASSERT(borg.activate_module(locate(/obj/item/wrench) in borg.model.modules), "The wrench must go into a slot.")
	TEST_ASSERT(!(null in borg.held_items), "All slots must be full before the test.")
	var/datum/ai_api_tool_result/result = use_tool.execute(brain, list("item" = "meson vision (held)", "target" = "here"))
	TEST_ASSERT(!result.is_error, "Using an item that is not held must work: [result.text]")
	TEST_ASSERT(istype(borg.module_active, /obj/item/borg/sight/meson), "The item must be the active one.")
	TEST_ASSERT(!(null in borg.held_items), "An item must have been put away, not a fourth held.")
	var/datum/ai_api_tool_result/bad_target = use_tool.execute(brain, list("item" = "meson vision", "target" = "zzzz nothing"))
	TEST_ASSERT(bad_target.is_error, "An unknown target must fail.")
	ai_api_detach_cyborg_controller(borg)

/// Checks cyborg_rcd: status, and the errors for a missing target, a wrong kind of target and a target out of reach.
/datum/unit_test/ai_api_cyborg_kit_rcd_errors

/datum/unit_test/ai_api_cyborg_kit_rcd_errors/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/rcd/rcd_tool = allocate(/datum/ai_api_tool/borg_action/rcd)
	TEST_ASSERT(rcd_tool.execute(brain, list()).is_error, "A missing action must fail.")
	TEST_ASSERT(rcd_tool.execute(brain, list("action" = "explode")).is_error, "An unknown action must fail.")
	var/datum/ai_api_tool_result/result = rcd_tool.execute(brain, list("action" = AI_API_RCD_ACTION_STATUS))
	TEST_ASSERT(!result.is_error, "Status must work: [result.text]")
	TEST_ASSERT(findtext(result.text, "Matter"), "Status must give the matter: [result.text]")
	TEST_ASSERT(findtext(result.text, "mode"), "Status must give the mode: [result.text]")
	TEST_ASSERT(rcd_tool.execute(brain, list("action" = AI_API_RCD_ACTION_WALL)).is_error, "Building with no target must fail.")
	var/datum/ai_api_tool_result/floor_result = rcd_tool.execute(brain, list("action" = AI_API_RCD_ACTION_FLOOR, "target" = "east"))
	TEST_ASSERT(floor_result.is_error, "A floor on a finished floor must fail.")
	TEST_ASSERT(findtext(floor_result.text, "finished floor"), "The error must say why: [floor_result.text]")
	var/turf/far = locate(min(borg.x + 20, world.maxx), borg.y, borg.z)
	var/datum/ai_api_tool_result/far_result = rcd_tool.execute(brain, list("action" = AI_API_RCD_ACTION_DECONSTRUCT, "target" = ai_api_cyborg_coordinate_text(far)))
	TEST_ASSERT(far_result.is_error, "A target far away must fail.")
	TEST_ASSERT(findtext(far_result.text, "reach"), "The error must say it is out of reach: [far_result.text]")
	ai_api_detach_cyborg_controller(borg)

/// Checks that cyborg_rcd refuses with a clear reason when the RCD has no charge left, and starts the work when it has.
/datum/unit_test/ai_api_cyborg_kit_rcd_matter

/datum/unit_test/ai_api_cyborg_kit_rcd_matter/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/rcd/rcd_tool = allocate(/datum/ai_api_tool/borg_action/rcd)
	var/charge_before = borg.cell.charge
	borg.cell.charge = 1
	var/datum/ai_api_tool_result/empty_result = rcd_tool.execute(brain, list("action" = AI_API_RCD_ACTION_WALL, "target" = "east"))
	TEST_ASSERT(empty_result.is_error, "An RCD without charge must refuse.")
	TEST_ASSERT(findtext(empty_result.text, "out of matter"), "The error must say the RCD is out of matter: [empty_result.text]")
	borg.cell.charge = charge_before
	var/datum/ai_api_tool_result/start_result = rcd_tool.execute(brain, list("action" = AI_API_RCD_ACTION_WALL, "target" = "east"))
	TEST_ASSERT(!start_result.is_error, "A wall on the floor next to the cyborg must start: [start_result.text]")
	var/obj/item/construction/rcd/rcd = borg.module_active
	TEST_ASSERT_EQUAL(rcd.construction_mode, RCD_FLOORWALL, "The RCD must be set to build walls and floors.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that a storage apparatus can be told to drop what it holds through the item options.
/datum/unit_test/ai_api_cyborg_kit_apparatus_drop

/datum/unit_test/ai_api_cyborg_kit_apparatus_drop/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/item/borg/apparatus/container/apparatus = allocate(/obj/item/borg/apparatus/container, borg)
	var/datum/ai_api_cyborg_item_adapter/adapter = ai_api_cyborg_get_item_adapter(apparatus)
	TEST_ASSERT_NOTNULL(adapter, "A storage apparatus must have an adapter.")
	TEST_ASSERT(!length(adapter.get_options(apparatus, borg)), "An empty apparatus must offer nothing to drop.")
	var/obj/item/reagent_containers/cup/beaker/beaker = allocate(/obj/item/reagent_containers/cup/beaker, apparatus)
	apparatus.stored = beaker
	TEST_ASSERT(length(adapter.get_options(apparatus, borg)), "A full apparatus must offer to drop what it holds.")
	TEST_ASSERT(findtext(ai_api_cyborg_describe_module_item(borg, apparatus, AI_API_CYBORG_ITEM_NAME_LENGTH), "holding"), "The item line must say what the apparatus holds.")
	TEST_ASSERT(adapter.set_option(apparatus, borg, adapter.get_options(apparatus, borg)[1]), "Dropping must work.")
	TEST_ASSERT(!apparatus.stored, "The apparatus must let go of the container.")

/// Checks that cyborg_rpd sets recipe, direction, layer and colour from the RPD's own lists, and refuses what the RPD refuses.
/datum/unit_test/ai_api_cyborg_kit_rpd_settings

/datum/unit_test/ai_api_cyborg_kit_rpd_settings/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/obj/item/pipe_dispenser/rpd = ai_api_cyborg_find_rpd(borg)
	TEST_ASSERT_NOTNULL(rpd, "The engineering model must hold an RPD.")
	var/datum/ai_api_tool/borg_action/use_tool_on/rpd/rpd_tool = allocate(/datum/ai_api_tool/borg_action/use_tool_on/rpd)
	var/datum/ai_api_tool_result/result = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_STATUS))
	TEST_ASSERT(!result.is_error && findtext(result.text, "Wrench mode"), "Status must give the settings: [result.text]")
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET)).is_error, "Setting nothing must fail.")
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "recipe" = "Teleporter")).is_error, "An unknown recipe must fail.")
	result = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "recipe" = "Gas Pump", "direction" = "east", "layer" = 2, "color" = "cyan"))
	TEST_ASSERT(!result.is_error, "A real setting must work: [result.text]")
	TEST_ASSERT_EQUAL(rpd.recipe.id, /obj/machinery/atmospherics/components/binary/pump, "The recipe must be the gas pump.")
	TEST_ASSERT_EQUAL(rpd.p_dir, EAST, "The direction must be east.")
	TEST_ASSERT_EQUAL(rpd.pipe_layers, 2, "Layer 2 must be the second layer bit.")
	TEST_ASSERT_EQUAL(rpd.paint_color, "cyan", "The colour must be set.")
	var/datum/ai_api_tool_result/bad_color = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "layer" = 4, "color" = "plaid"))
	TEST_ASSERT(bad_color.is_error, "An unknown colour must fail.")
	TEST_ASSERT_EQUAL(rpd.pipe_layers, 2, "A refused setting must change nothing.")
	var/datum/ai_api_tool_result/bad_layer = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "recipe" = "Heat Exchange Pipe", "layer" = 1))
	TEST_ASSERT(bad_layer.is_error, "A recipe that cannot use layer 1 must be refused there.")
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "layer" = 9)).is_error, "A layer out of range must fail.")
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "direction" = "up")).is_error, "A wrong direction must fail.")
	result = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_SET, "category" = "disposal", "recipe" = "Trunk"))
	TEST_ASSERT(!result.is_error, "Disposal recipes must be settable: [result.text]")
	TEST_ASSERT_EQUAL(rpd.recipe.id, /obj/structure/disposalpipe/trunk, "The recipe must be the disposal trunk.")
	TEST_ASSERT(rpd.mode & AI_API_RPD_WRENCH_MODE, "Wrench mode starts on.")
	result = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_WRENCH_MODE, "enabled" = FALSE))
	TEST_ASSERT(!result.is_error && !(rpd.mode & AI_API_RPD_WRENCH_MODE), "Wrench mode must turn off: [result.text]")
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_WRENCH_MODE)).is_error, "Wrench mode needs enabled.")

/// Checks that cyborg_rpd build and destroy check their targets before anything is clicked.
/datum/unit_test/ai_api_cyborg_kit_rpd_work

/datum/unit_test/ai_api_cyborg_kit_rpd_work/Run()
	var/mob/living/silicon/robot/borg = allocate_engineering_borg_with_rcd()
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/use_tool_on/rpd/rpd_tool = allocate(/datum/ai_api_tool/borg_action/use_tool_on/rpd)
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_BUILD)).is_error, "Building with no target must fail.")
	var/turf/far = locate(min(borg.x + 20, world.maxx), borg.y, borg.z)
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_BUILD, "target" = ai_api_cyborg_coordinate_text(far))).is_error, "Building away from the cyborg must fail.")
	TEST_ASSERT(rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_DESTROY, "target" = "east")).is_error, "Destroying a tile must fail.")
	var/obj/item/pipe/loose = allocate(/obj/item/pipe, get_step(borg, EAST))
	TEST_ASSERT(rpd_tool.can_destroy(ai_api_cyborg_find_rpd(borg), loose), "A loose pipe is something the RPD deletes.")
	TEST_ASSERT(!rpd_tool.can_destroy(ai_api_cyborg_find_rpd(borg), borg), "A cyborg is not.")
	var/datum/ai_api_tool_result/result = rpd_tool.execute(brain, list("action" = AI_API_RPD_ACTION_BUILD, "target" = "east"))
	TEST_ASSERT(!result.is_error, "Building on the tile beside the cyborg must start: [result.text]")
	TEST_ASSERT(istype(borg.module_active, /obj/item/pipe_dispenser), "The RPD must be the active item.")
	ai_api_detach_cyborg_controller(borg)
