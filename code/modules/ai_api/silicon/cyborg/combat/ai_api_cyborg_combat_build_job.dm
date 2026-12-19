/**
 * One build order of a cyborg: a kind of structure on up to a few tiles. It runs in the background, walks to each
 * tile, builds through the stack recipes and plating of the game and tells the brain when it is done or blocked.
 * Any new task the cyborg is given cancels it.
 */
/// Absolute var path so the robot file does not need editing. The cyborg's running build job, if any.
/mob/living/silicon/robot/var/datum/ai_api_cyborg_build_job/ai_api_build_job

/datum/ai_api_cyborg_build_job
	/// The cyborg that builds.
	var/mob/living/silicon/robot/borg
	/// What it builds.
	var/datum/ai_api_cyborg_build_kind/kind
	/// The level the tiles are on.
	var/level
	/// Tiles still to do, as list(x, y), in order.
	var/list/remaining
	/// How many tiles are done.
	var/built = 0
	/// How many tiles the job started with.
	var/total = 0
	/// Set to end the job at the next look.
	var/cancelled = FALSE
	/// World time the job gives up.
	var/deadline = 0
	/// Things worth telling in the result, such as windows left unanchored.
	var/list/notes = list()
	/// Where the cyborg started, to step back toward it.
	var/turf/start_tile

/datum/ai_api_cyborg_build_job/New(mob/living/silicon/robot/new_borg, datum/ai_api_cyborg_build_kind/new_kind, list/tiles)
	borg = new_borg
	kind = new_kind
	level = new_borg.z
	remaining = list()
	for(var/turf/tile as anything in tiles)
		remaining += list(list(tile.x, tile.y))
	total = length(remaining)
	deadline = world.time + AI_API_BORG_BUILD_JOB_TIMEOUT
	start_tile = get_turf(new_borg)

/datum/ai_api_cyborg_build_job/Destroy()
	if(borg?.ai_api_build_job == src)
		borg.ai_api_build_job = null
	borg = null
	start_tile = null
	return ..()

/// Returns the tile at a pair of coordinates, looked up fresh because building replaces turfs.
/datum/ai_api_cyborg_build_job/proc/tile_at(list/coordinates)
	RETURN_TYPE(/turf)
	return locate(coordinates[1], coordinates[2], level)

/// Returns a text like "(112,98)" for a pair of coordinates.
/datum/ai_api_cyborg_build_job/proc/coordinate_text(list/coordinates)
	return "([coordinates[1]],[coordinates[2]])"

/// Runs the job tile by tile, then reports. Call asynchronously.
/datum/ai_api_cyborg_build_job/proc/start_work()
	set waitfor = FALSE
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	controller?.set_blackboard_key(BB_API_BORG_TASK_STATUS, "Building [total] [kind.noun]")
	var/problem
	while(length(remaining) && !problem)
		problem = get_stop_reason() || build_tile(tile_at(remaining[1]))
		if(!problem)
			built++
			remaining.Cut(1, 2)
	finish(problem, controller)

/// Reports the end of the job to the brain and drops it.
/datum/ai_api_cyborg_build_job/proc/finish(problem, datum/ai_controller/ai_api_cyborg/controller)
	var/mob/living/silicon/robot/builder = borg
	var/result = "Built [built] of [total] [kind.noun]."
	if(problem)
		result = "[result] Stopped at [length(remaining) ? coordinate_text(remaining[1]) : "the end"]: [problem]"
	if(length(notes))
		result = "[result] [notes.Join(" ")]"
	if(controller && !controller.task_kind)
		controller.set_blackboard_key(BB_API_BORG_TASK_STATUS, AI_API_BORG_IDLE_TEXT)
	ai_api_cyborg_task_finished(builder, result)
	qdel(src)

/// Returns why the job must end now, or null.
/datum/ai_api_cyborg_build_job/proc/get_stop_reason()
	if(QDELETED(borg))
		return "the cyborg is gone."
	if(cancelled)
		return "cancelled."
	if(world.time > deadline)
		return "it took too long."
	var/problem = ai_api_cyborg_get_problem(borg)
	if(problem)
		return problem
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	if(controller?.task_kind)
		return "you were given another task."
	return null

/// Builds one tile. Returns null on success, else why it could not.
/datum/ai_api_cyborg_build_job/proc/build_tile(turf/tile)
	if(kind.is_built(tile))
		return null
	var/problem = ai_api_cyborg_build_tile_problem(borg, tile, kind)
	if(problem)
		return problem
	return kind.over_space ? build_over_space(tile) : build_structure(tile)

/// Builds a structure standing on the tile with the stack recipe, then plates a girder into a wall from a neighbouring tile.
/datum/ai_api_cyborg_build_job/proc/build_structure(turf/tile)
	var/obj/item/stack/stack = kind.find_stack(borg)
	var/datum/stack_recipe/recipe = stack ? kind.find_recipe(stack) : null
	if(!recipe)
		return "you have no stack that builds [kind.noun]."
	var/turf/stand = pick_stand_tile(tile)
	if(!stand)
		return "building here would wall you in: there is no free tile next to it to step to."
	var/turf/built_tile = tile
	if(!(locate(kind.result_type) in tile))
		var/problem = place_structure(tile, stack, recipe)
		if(problem)
			return problem
		built_tile = tile_at(list(tile.x, tile.y))
	if(kind.anchors)
		anchor_structure(built_tile)
	if(!kind.plates_wall)
		walk_onto(stand)
		return null
	return plate_wall(built_tile, stand, stack)

/// Fastens the structure on the tile to the floor with the cyborg's screwdriver, through the structure's own attack path. Notes it if it cannot.
/datum/ai_api_cyborg_build_job/proc/anchor_structure(turf/tile)
	var/obj/structure/window/window = locate() in tile
	if(!window || window.anchored)
		return
	var/obj/item/screwdriver
	for(var/obj/item/item in borg.model?.modules)
		if(item.tool_behaviour == TOOL_SCREWDRIVER)
			screwdriver = item
			break
	if(!screwdriver)
		notes += "The window at [ai_api_coord_text(tile)] is not anchored: you have no screwdriver. Anchor it with an engineering cyborg's screwdriver."
		return
	window.attackby(screwdriver, borg)
	if(!window.anchored)
		notes += "The window at [ai_api_coord_text(tile)] could not be anchored; use cyborg_use_tool_on with a screwdriver."

/// Walks onto the tile and builds the structure with the recipe. Returns null on success, else why not.
/datum/ai_api_cyborg_build_job/proc/place_structure(turf/tile, obj/item/stack/stack, datum/stack_recipe/recipe)
	if(!walk_onto(tile))
		return "could not walk to the tile."
	var/problem = get_stop_reason()
	if(problem)
		return problem
	stack.make_item(borg, recipe, 1)
	if(locate(kind.result_type) in tile)
		return null
	return "the [stack.singular_name] could not be placed: [stack.get_amount() < recipe.req_amount ? "not enough material, recharge with cyborg_recharge" : "something was in the way or the work was interrupted"]."

/// Steps off the girder and puts sheets on it until it is a wall.
/datum/ai_api_cyborg_build_job/proc/plate_wall(turf/tile, turf/stand, obj/item/stack/stack)
	var/obj/structure/girder/girder = locate() in tile
	if(!girder || !walk_onto(stand))
		return "could not step off the girder to plate it."
	if(stack.get_amount() < AI_API_BORG_BUILD_WALL_PLATING_SHEETS)
		return "not enough sheets to plate the girder, recharge with cyborg_recharge."
	girder.attackby(stack, borg)
	if(!iswallturf(tile_at(list(tile.x, tile.y))))
		return "the girder was not plated: the work was interrupted."
	return null

/// Lays a lattice with rods, then plating with a tile, from a neighbouring tile.
/datum/ai_api_cyborg_build_job/proc/build_over_space(turf/tile)
	var/turf/stand = pick_stand_tile(tile)
	var/obj/item/stack/tiles = kind.find_stack(borg)
	var/obj/item/stack/rods = locate(/obj/item/stack/rods) in borg.model?.modules
	if(!stand || !tiles || !rods)
		return "you need a free tile beside it, floor tiles and rods."
	if(!walk_onto(stand))
		return "could not walk next to the tile."
	var/coordinates = list(tile.x, tile.y)
	if(!(locate(/obj/structure/lattice) in tile))
		tile.attackby(rods, borg)
	tile_at(coordinates).attackby(tiles, borg)
	return isspaceturf(tile_at(coordinates)) ? "the plating was not laid: you may be out of tiles or rods." : null

/// Returns a tile next to the one to build on where the cyborg can wait, or null. Not a tile still to build, with a way on besides the one to build.
/datum/ai_api_cyborg_build_job/proc/pick_stand_tile(turf/tile)
	var/turf/best
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(tile, direction)
		if(!side || !ai_api_cyborg_combat_walkable(side) || isspaceturf(side) || !length(ai_api_cyborg_combat_open_neighbours(side, tile)))
			continue
		if(is_still_to_build(side))
			best ||= side // Only if nothing better is there.
		else if(!best || is_still_to_build(best) || get_dist(side, start_tile) < get_dist(best, start_tile))
			best = side
	return best

/// Returns TRUE if the tile is one of the tiles the job has still to build.
/datum/ai_api_cyborg_build_job/proc/is_still_to_build(turf/tile)
	for(var/list/coordinates as anything in remaining)
		if(coordinates[1] == tile.x && coordinates[2] == tile.y)
			return TRUE
	return FALSE

/// Walks the cyborg onto the tile, by itself for a few steps, else with the move behaviour. Sleeps. Returns TRUE if it ends up there.
/datum/ai_api_cyborg_build_job/proc/walk_onto(turf/spot)
	for(var/attempt in 1 to AI_API_BORG_BUILD_NEAR_STEPS)
		if(borg.loc == spot)
			return TRUE
		if(get_dist(borg, spot) > 1 + AI_API_BORG_BUILD_NEAR_STEPS / 2)
			break
		step_to(borg, spot, 0)
		sleep(max(borg.cached_multiplicative_slowdown, 1))
	if(borg.loc == spot)
		return TRUE
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	if(!controller?.start_task(AI_API_BORG_TASK_MOVE, spot, "Walking to build at [ai_api_coord_text(spot)]", "Arrived at the build site.", AI_API_BORG_BUILD_WALK_TIMEOUT))
		return FALSE
	var/walk_started = controller.task_started
	while(!QDELETED(borg) && controller.task_kind && controller.task_started == walk_started)
		sleep(AI_API_BORG_BUILD_POLL_TIME)
	return borg.loc == spot
