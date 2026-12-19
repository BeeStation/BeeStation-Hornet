/**
 * Which sleeper the sleeper tool means, and what it does from inside one.
 *
 * The target is a name, a handle with or without its "#" ("#180", "180", "sleeper 180"), or coordinates "x,y".
 * A cyborg shut inside a sleeper works that sleeper whatever it names: it cannot see out, so it can only open the door.
 */
/datum/ai_api_tool/awareness/control/sleeper

/// Returns the query with a bare or worded handle ("180", "sleeper 180", "#180") turned into "#180", else the query unchanged.
/datum/ai_api_tool/awareness/control/sleeper/proc/normalize_target(query)
	var/static/regex/loose_handle = regex(@"^\s*(?:sleeper\s*)?#?(\d{1,6})\s*$", "i")
	if(loose_handle.Find(query))
		return "#[loose_handle.group[1]]"
	return query

/// Returns the sleeper the query names among those the viewer can see, or an error text.
/datum/ai_api_tool/awareness/control/sleeper/proc/find_sleeper(mob/living/silicon/viewer, query)
	var/list/coordinates = ai_api_cyborg_parse_coordinates(query)
	if(coordinates)
		return find_sleeper_at(viewer, query, coordinates)
	return find_visible(viewer, /obj/machinery/sleeper, normalize_target(query), "sleeper")

/// Returns the visible sleeper standing on the coordinates, or an error text. The AI's eye goes there first.
/datum/ai_api_tool/awareness/control/sleeper/proc/find_sleeper_at(mob/living/silicon/viewer, query, list/coordinates)
	follow_with_eye(viewer, query)
	var/list/visible = get_visible(viewer, /obj/machinery/sleeper)
	for(var/label in visible)
		var/obj/machinery/sleeper/candidate = visible[label]
		if(candidate.x == coordinates[1] && candidate.y == coordinates[2])
			return candidate
	return "No sleeper stands at ([coordinates[1]],[coordinates[2]]) in view. In view: [length(visible) ? describe_candidates(assoc_to_keys(visible)) : "none"]. Use its #handle or name, or walk next to it first."

/// Returns the sleeper the viewer is shut inside, or null.
/datum/ai_api_tool/awareness/control/sleeper/proc/get_sleeper_inside(mob/living/silicon/viewer)
	return istype(viewer.loc, /obj/machinery/sleeper) ? viewer.loc : null

/// Does the action for a cyborg that is inside the sleeper: reads it, or gets out through its door. Returns a result.
/datum/ai_api_tool/awareness/control/sleeper/proc/act_from_inside(mob/living/silicon/viewer, obj/machinery/sleeper/sleeper, action, list/input)
	var/problem = action ? get_control_problem(viewer, FALSE) : get_problem(viewer, FALSE)
	if(problem)
		return error(problem)
	if(!action)
		return success("You are inside it. Use action door (or eject without a chem) to climb out.\n[describe_sleeper(viewer, sleeper)]")
	if(action == AI_API_SLEEPER_DOOR || (action == AI_API_SLEEPER_EJECT && isnull(input["chem"])))
		ai_api_cyborg_leave_container(viewer)
		if(!isturf(viewer.loc))
			return error("You are still inside the [sleeper.name]: its door will not open (maintenance panel open or no way out). Ask your AI or someone nearby on binary to open it.")
		return success("You climbed out of the [sleeper.name].")
	return error("From inside you cannot work the sleeper's vials or load anyone: its controls are outside. Climb out first with action door, then use it from beside it.")
