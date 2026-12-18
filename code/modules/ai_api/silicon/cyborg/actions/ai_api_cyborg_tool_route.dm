/**
 * Plans a walk without making it: how far, through which areas and doors, how long, and why not if it cannot be done.
 * Takes the same destinations as cyborg_move_to, through the same resolver.
 */
/datum/ai_api_tool/borg_action/route
	name = "cyborg_route"
	description = "Plan a walk without walking. Same destinations as cyborg_move_to. Tells you the distance, the areas passed in order, the closed doors on the way and whether you can open them (access, bolted, welded, unpowered), and the walking time. If there is no route it says why and what to do. Use it before long trips."

/datum/ai_api_tool/borg_action/route/build_input_schema()
	return make_schema(list("destination" = text_property("Name of a visible thing, an area name, or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH)), list("destination"))

/datum/ai_api_tool/borg_action/route/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_charged_borg(brain)
	if(!istype(borg))
		return borg
	var/destination = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination)
		return error("The \"destination\" argument is missing or empty. Give the name of something you can see, an area name such as \"Medbay\", or \"[AI_API_BORG_DEST_AI_EYE]\".")
	var/list/resolved = resolve_destination(borg, destination)
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/atom/target = resolved[1]
	var/label = resolved[2]
	var/turf/destination_turf = get_turf(target)
	if(!destination_turf || destination_turf.z != borg.z)
		return error("[label] is not on your level, so there is no walking route. Pick something on your own level.")
	var/straight = get_dist(borg, destination_turf)
	if(!straight)
		return success("You are already at [label].")
	var/list/path = get_path_to(borg, target, AI_API_BORG_ROUTE_PATH_LENGTH, isturf(target) ? 0 : 1, borg.get_access())
	if(QDELETED(borg))
		return error("You no longer exist.")
	if(!length(path))
		return error("No route to [label], [straight] tiles away. [ai_api_cyborg_describe_blockage(borg, destination_turf)]")
	return describe_route(borg, label, straight, path)

/// Returns the result for a route that was found: its lengths, areas and doors, or an error if a door on it cannot be passed.
/datum/ai_api_tool/borg_action/route/proc/describe_route(mob/living/silicon/robot/borg, label, straight, list/path)
	var/list/doors = ai_api_cyborg_describe_doors(path, borg.get_access())
	var/list/blockers = doors[2]
	var/summary = "Route to [label]: [straight] tiles straight, [length(path)] steps, about [ai_api_cyborg_travel_seconds(borg, length(path))]s. Areas: [describe_areas(path)]."
	if(length(blockers))
		return error("[summary] Blocked: [english_list(blockers.Copy(1, min(length(blockers), AI_API_BORG_ROUTE_MAX_DOORS) + 1))]. Ask your AI on AI Private to open or unbolt it, use cyborg_door_control if you can see it, or pick another way.")
	var/list/entries = doors[1]
	if(length(entries))
		summary += " Doors: [english_list(entries.Copy(1, min(length(entries), AI_API_BORG_ROUTE_MAX_DOORS) + 1))]."
	else
		summary += " No closed doors."
	if(straight > AI_API_BORG_HOP_DISTANCE)
		summary += " Long trip: cyborg_move_to walks it in hops."
	return success(summary)

/// Returns the names of the areas the path crosses, in order, as "A > B > C", capped.
/datum/ai_api_tool/borg_action/route/proc/describe_areas(list/path)
	var/list/names = list()
	var/last_name
	for(var/turf/step as anything in path)
		var/area_name = strip_html_simple(get_area_name(step, TRUE), AI_API_BORG_MAX_QUERY_LENGTH)
		if(area_name == last_name)
			continue
		last_name = area_name
		names += area_name
	var/more = length(names) - AI_API_BORG_ROUTE_MAX_AREAS
	if(more <= 0)
		return jointext(names, " > ")
	return "[jointext(names.Copy(1, AI_API_BORG_ROUTE_MAX_AREAS + 1), " > ")] > ...and [more] more"
