/**
 * Builds structures on a few tiles: walls to hold a corridor, windows and grilles to shoot through, plating over space.
 * It uses the cyborg's own stacks and the game's recipes, so the work takes time and costs material.
 */
/datum/ai_api_tool/borg_action/build
	name = "cyborg_build"
	description = "Build wall, girder, grille, window, reinforced_window, barricade or plating on up to 6 tiles in the background. what=stop cancels. Uses your stacks."

/datum/ai_api_tool/borg_action/build/build_input_schema()
	var/list/kinds = assoc_to_keys(ai_api_cyborg_build_kinds()) + AI_API_BORG_BUILD_STOP
	return make_schema(list(
		"what" = choice_property("What to build, or stop.", kinds),
		"tiles" = text_property("Up to [AI_API_BORG_BUILD_MAX_TILES] tiles as \"x,y; x,y\".", AI_API_BORG_BUILD_MAX_TILES_TEXT),
	), list("what"))

/datum/ai_api_tool/borg_action/build/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/kinds = ai_api_cyborg_build_kinds()
	var/choice = get_choice_arg(input, "what", assoc_to_keys(kinds) + AI_API_BORG_BUILD_STOP)
	if(!choice)
		return error("\"what\" must be one of: [english_list(assoc_to_keys(kinds) + AI_API_BORG_BUILD_STOP)], not [echo_text(input?["what"])].")
	if(choice == AI_API_BORG_BUILD_STOP)
		return stop_job(borg)
	if(borg.ai_api_build_job)
		return error("You are already building. Wait for the result, or cancel it with what=stop.")
	var/datum/ai_api_cyborg_build_kind/kind = kinds[choice]
	var/list/tiles = parse_tiles(borg, input)
	if(istype(tiles, /datum/ai_api_tool_result))
		return tiles
	var/problem = get_material_problem(borg, kind, tiles)
	if(problem)
		return error(problem)
	return start_job(borg, kind, tiles)

/// Cancels the running job.
/datum/ai_api_tool/borg_action/build/proc/stop_job(mob/living/silicon/robot/borg)
	if(!borg.ai_api_build_job)
		return success("You are not building anything.")
	borg.ai_api_build_job.cancelled = TRUE
	return success("Cancelling the build; you are told when it has stopped.")

/// Returns the turfs of the tiles argument, or an error result.
/datum/ai_api_tool/borg_action/build/proc/parse_tiles(mob/living/silicon/robot/borg, list/input)
	var/text = get_text_arg(input, "tiles", AI_API_BORG_BUILD_MAX_TILES_TEXT)
	if(!text)
		return error("[describe_text_arg_problem(input, "tiles", AI_API_BORG_BUILD_MAX_TILES_TEXT)] Give up to [AI_API_BORG_BUILD_MAX_TILES] tiles as \"x,y; x,y\" on your level.")
	var/list/tiles = list()
	for(var/piece in splittext(text, ";"))
		var/turf/tile = ai_api_parse_coords(trim(piece), borg.z)
		if(!tile)
			return error("[echo_text(piece)] is not a tile on your level. Write tiles as \"x,y; x,y\".")
		tiles |= tile
	if(length(tiles) > AI_API_BORG_BUILD_MAX_TILES)
		return error("That is [length(tiles)] tiles, more than the [AI_API_BORG_BUILD_MAX_TILES] one call takes. Split it into several calls.")
	return tiles

/// Returns why the tiles cannot be built on or the cyborg lacks the material, or null.
/datum/ai_api_tool/borg_action/build/proc/get_material_problem(mob/living/silicon/robot/borg, datum/ai_api_cyborg_build_kind/kind, list/tiles)
	var/obj/item/stack/stack = kind.find_stack(borg)
	if(!stack)
		return "You have no stack that builds [kind.noun]. Engineering cyborgs carry sheets, glass and rods; ask the AI to send one."
	var/to_build = 0
	for(var/turf/tile as anything in tiles)
		if(kind.is_built(tile))
			continue
		var/problem = ai_api_cyborg_build_tile_problem(borg, tile, kind)
		if(problem)
			return "You cannot build on [ai_api_coord_text(tile)]: [problem]"
		to_build++
	var/needed = to_build * kind.get_cost(stack)
	if(stack.get_amount() < needed)
		return "Building [to_build] [kind.noun] needs [needed] of your [stack.name], and you have [stack.get_amount()]. Build fewer, or recharge with cyborg_recharge to refill your synthesizer."
	return null

/// Starts the job in the background and returns the result for the model.
/datum/ai_api_tool/borg_action/build/proc/start_job(mob/living/silicon/robot/borg, datum/ai_api_cyborg_build_kind/kind, list/tiles)
	var/datum/ai_api_cyborg_build_job/job = new(borg, kind, tiles)
	borg.ai_api_build_job = job
	INVOKE_ASYNC(job, TYPE_PROC_REF(/datum/ai_api_cyborg_build_job, start_work))
	var/list/places = list()
	for(var/turf/tile as anything in tiles)
		places += ai_api_coord_text(tile)
	return success("Building [kind.noun] at [english_list(places)]. You are told when it is done or blocked. A new move or task cancels it; what=stop cancels it too.")
