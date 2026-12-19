/**
 * Plans a walk without making it: how far, through which areas and doors, how long, and why not if it cannot be done.
 * Takes the same destinations as cyborg_move_to, through the same resolver.
 */
/datum/ai_api_tool/borg_action/route
	name = "cyborg_route"
	description = "Plan a walk without walking; destinations as cyborg_move_to. Gives steps, areas, closed doors with coordinates, time, or why no route. Use before long trips."

/datum/ai_api_tool/borg_action/route/build_input_schema()
	return make_schema(list("destination" = text_property("\"x,y\", visible thing, area name or \"[AI_API_BORG_DEST_AI_EYE]\".", AI_API_BORG_MAX_QUERY_LENGTH)), list("destination"))

/datum/ai_api_tool/borg_action/route/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_charged_borg(brain)
	if(!istype(borg))
		return borg
	var/destination = get_text_arg(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!destination)
		return error("[describe_text_arg_problem(input, "destination", AI_API_BORG_MAX_QUERY_LENGTH)] Usage: cyborg_route with destination set to coordinates such as \"112,98\", the name of something you can see, an area name such as \"Medbay Central\", or \"[AI_API_BORG_DEST_AI_EYE]\". Find places with cyborg_list_areas.")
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
	var/queued = ai_api_cyborg_plan_then(borg, destination_turf, CALLBACK(src, PROC_REF(describe_plan), borg, label, straight))
	if(istext(queued))
		return error(queued)
	return success("Route search queued: you are told the route to [label] when it is planned.")

/// Returns the text the cyborg is told when the route is planned: the route, or why there is none.
/datum/ai_api_tool/borg_action/route/proc/describe_plan(mob/living/silicon/robot/borg, label, straight, datum/ai_api_cyborg_route/plan)
	if(plan.refusal)
		return "No route to [label], [straight] tiles away. [plan.refusal]"
	var/datum/ai_api_tool_result/described = describe_route(borg, label, straight, plan.path, plan)
	if(!plan.partial_to || described.is_error)
		return described.text
	return "[plan.describe_partial(TRUE)] [described.text]"

/// Returns the result for a route that was found: its lengths, areas, doors and space, or an error if a door on it cannot be passed. A partial plan is described up to where it ends.
/datum/ai_api_tool/borg_action/route/proc/describe_route(mob/living/silicon/robot/borg, label, straight, list/path, datum/ai_api_cyborg_route/plan)
	var/list/doors = ai_api_cyborg_describe_doors(path, ai_api_cyborg_access(borg))
	var/list/blockers = doors[2]
	var/summary = "Route to [label]: [straight] tiles straight, [length(path)] steps, about [ai_api_cyborg_travel_seconds(borg, length(path))]s. Areas: [describe_areas(path)]."
	if(plan)
		summary += plan.describe_crossings(plan.needs_thrusters() && borg.ionpulse && !borg.ionpulse_on)
	if(length(blockers))
		return error("[summary] Blocked by door: [english_list(blockers.Copy(1, min(length(blockers), AI_API_BORG_ROUTE_MAX_DOORS) + 1))]. To get past: ask your AI on binary to open or unbolt it, or pick another way (cyborg_list_areas).")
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
