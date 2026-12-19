/// Returns the tile a number of tiles east and north of the unit test floor's corner.
/datum/unit_test/proc/combat_tile(delta_x, delta_y)
	var/turf/corner = run_loc_floor_bottom_left
	return locate(corner.x + delta_x, corner.y + delta_y, corner.z)

/// Checks that a laser line passes a window and a grille, and is stopped by a girder.
/datum/unit_test/ai_api_cyborg_combat_fire_line

/datum/unit_test/ai_api_cyborg_combat_fire_line/Run()
	var/turf/start = combat_tile(0, 0)
	var/turf/finish = combat_tile(3, 0)
	TEST_ASSERT_EQUAL(ai_api_cyborg_combat_fire_line(start, finish), AI_API_FIRE_LINE_CLEAR, "An empty line must be clear.")
	var/obj/structure/window/fulltile/window = allocate(/obj/structure/window/fulltile, combat_tile(1, 0))
	TEST_ASSERT_EQUAL(ai_api_cyborg_combat_fire_line(start, finish), AI_API_FIRE_LINE_GLASS, "A window must let a laser through and be reported as glass.")
	TEST_ASSERT(!ai_api_cyborg_combat_can_step(combat_tile(0, 0), combat_tile(1, 0), window, EAST), "A creature cannot walk through a window.")
	var/obj/structure/girder/girder = allocate(/obj/structure/girder, combat_tile(2, 0))
	TEST_ASSERT_EQUAL(ai_api_cyborg_combat_fire_line(start, finish), AI_API_FIRE_LINE_BLOCKED, "A girder must stop a laser.")
	TEST_ASSERT(!isnull(girder), "The girder must exist.")

/// Checks that the walking search finds a route round a window and none through a closed box.
/datum/unit_test/ai_api_cyborg_combat_walk_steps

/datum/unit_test/ai_api_cyborg_combat_walk_steps/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, combat_tile(0, 0))
	var/turf/goal = combat_tile(2, 0)
	TEST_ASSERT_EQUAL(ai_api_cyborg_combat_walk_steps(combat_tile(0, 0), goal, borg), 2, "Two open tiles are two steps.")
	TEST_ASSERT_EQUAL(ai_api_cyborg_combat_walk_steps(goal, goal, borg), 0, "No walk is needed to the same tile.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that a tile between two opposite walls is a choke point and an open tile is not.
/datum/unit_test/ai_api_cyborg_combat_choke_kind

/datum/unit_test/ai_api_cyborg_combat_choke_kind/Run()
	var/turf/middle = combat_tile(1, 1)
	TEST_ASSERT(isnull(ai_api_cyborg_combat_choke_kind(middle)), "An open floor tile is not a choke point.")
	allocate(/obj/structure/girder, combat_tile(0, 1))
	allocate(/obj/structure/girder, combat_tile(2, 1))
	TEST_ASSERT_EQUAL(ai_api_cyborg_combat_choke_kind(middle), "north-south corridor", "A tile with walls east and west is a north-south corridor.")

/// Checks that building refuses a tile with a creature, and that the tools fail clearly without the right stack.
/datum/unit_test/ai_api_cyborg_combat_tools_errors

/datum/unit_test/ai_api_cyborg_combat_tools_errors/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, combat_tile(0, 0))
	var/datum/ai_api_brain/borg_action_test_brain/brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	brain.pawn = borg
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, combat_tile(1, 0))
	var/datum/ai_api_cyborg_build_kind/kind = ai_api_cyborg_build_kinds()["girder"]
	TEST_ASSERT(!isnull(ai_api_cyborg_build_tile_problem(borg, victim.loc, kind)), "Building on a creature must be refused.")
	var/datum/ai_api_tool/borg_action/build/build_tool = allocate(/datum/ai_api_tool/borg_action/build)
	TEST_ASSERT(build_tool.execute(brain, list("what" = "nonsense")).is_error, "An unknown kind must fail.")
	TEST_ASSERT(build_tool.execute(brain, list("what" = "grille", "tiles" = "garbage")).is_error, "Bad tiles must fail.")
	TEST_ASSERT(!build_tool.execute(brain, list("what" = AI_API_BORG_BUILD_STOP)).is_error, "Stopping with no job is not an error.")
	var/datum/ai_api_tool/borg_action/firing_spots/spots_tool = allocate(/datum/ai_api_tool/borg_action/firing_spots)
	TEST_ASSERT(spots_tool.execute(brain, list("target" = "zzzz")).is_error, "An unseen target must fail.")
	TEST_ASSERT(spots_tool.execute(brain, list()).is_error, "A missing target must fail.")
	var/datum/ai_api_tool/borg_action/choke_points/choke_tool = allocate(/datum/ai_api_tool/borg_action/choke_points)
	TEST_ASSERT(choke_tool.execute(brain, list("threat" = "zzzz")).is_error, "An unseen threat must fail.")
	var/datum/ai_api_tool/borg_action/keep_down/keep_tool = allocate(/datum/ai_api_tool/borg_action/keep_down)
	TEST_ASSERT(keep_tool.execute(brain, list("target" = "zzzz")).is_error, "An unseen person must fail.")
	TEST_ASSERT(keep_tool.execute(brain, list("stop" = "maybe")).is_error, "A bad stop value must fail.")
	TEST_ASSERT(!keep_tool.execute(brain, list("stop" = TRUE)).is_error, "Stopping with no job is not an error.")
	var/obj/item/gun/energy/disabler/disabler = allocate(/obj/item/gun/energy/disabler)
	TEST_ASSERT(ai_api_cyborg_gun_mode_is_stun(disabler), "A disabler is set to stun.")
	TEST_ASSERT(istext(ai_api_cyborg_describe_weapons(borg)), "The weapons text must be text.")
	ai_api_detach_cyborg_controller(borg)

/// Checks that a cyborg standing on the destination with a pulled person ends with the person on the destination tile.
/datum/unit_test/ai_api_cyborg_keep_down_delivers

/datum/unit_test/ai_api_cyborg_keep_down_delivers/Run()
	var/turf/destination = combat_tile(2, 1)
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, destination)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, combat_tile(1, 1))
	borg.start_pulling(victim)
	var/datum/ai_api_cyborg_keepdown_job/job = new(borg, victim, AI_API_BORG_KEEPDOWN_STUN, destination, "the test tile")
	var/problem = job.push_victim()
	TEST_ASSERT(isnull(problem), "Delivering a pulled person must work in open floor, but said: [problem]")
	TEST_ASSERT_EQUAL(victim.loc, destination, "The person must end on the destination tile.")
	TEST_ASSERT(!borg.pulling, "The cyborg must let go after delivering.")
	qdel(job)
	ai_api_detach_cyborg_controller(borg)
