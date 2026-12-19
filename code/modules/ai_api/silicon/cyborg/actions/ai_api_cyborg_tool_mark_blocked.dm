/**
 * Marks a tile the cyborg cannot enter, so routes go around it for a while. Seconds 0 clears the mark; the tile "all" with
 * seconds 0 clears every mark.
 */
/datum/ai_api_tool/borg_action/mark_blocked
	name = "cyborg_mark_blocked"
	description = "Mark an impassable tile so routes avoid it for a while. Seconds 0 clears it; tile \"all\" with 0 clears all. Then call cyborg_move_to again."

/datum/ai_api_tool/borg_action/mark_blocked/build_input_schema()
	return make_schema(list(
		"tile" = text_property("\"x,y\", direction from you (north, southeast) or #handle of the blocker.", AI_API_BORG_MAX_QUERY_LENGTH),
		"seconds" = number_property("How long to avoid it (default 120, most 600); 0 clears.", 0, AI_API_BORG_MARK_MAX_SECONDS),
	), list("tile"))

/datum/ai_api_tool/borg_action/mark_blocked/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/ai_api_brain/cyborg/own = brain
	if(!istype(own))
		return error("You have no cyborg brain to hold marks.")
	var/query = get_text_arg(input, "tile", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!query)
		return error("[describe_text_arg_problem(input, "tile", AI_API_BORG_MAX_QUERY_LENGTH)] Give \"x,y\", a direction such as north, or the #handle of the thing in your way.")
	var/seconds = isnull(input["seconds"]) ? AI_API_BORG_MARK_DEFAULT_SECONDS : get_number_arg(input, "seconds", 0, AI_API_BORG_MARK_MAX_SECONDS)
	if(isnull(seconds))
		return error("\"seconds\" must be a number from 0 to [AI_API_BORG_MARK_MAX_SECONDS]. Leave it out for [AI_API_BORG_MARK_DEFAULT_SECONDS], or use 0 to clear.")
	var/datum/ai_api_cyborg_marks/marks = own.get_blocked_marks()
	if(LOWER_TEXT(query) == AI_API_BORG_MARK_ALL)
		if(seconds)
			return error("\"[AI_API_BORG_MARK_ALL]\" only works with seconds 0, to clear every mark. To mark a tile, name it.")
		return success("Cleared [marks.clear_all()] marked tiles. Routes may use them again.")
	var/turf/tile = resolve_mark_tile(borg, query)
	if(istext(tile))
		return error(tile)
	if(!seconds)
		return success(marks.clear(tile) ? "Cleared the mark on [ai_api_cyborg_coordinate_text(tile)]. Routes may use it again." : "[ai_api_cyborg_coordinate_text(tile)] was not marked.")
	if(tile == get_turf(borg))
		return error("That is the tile you stand on. Mark the tile you cannot enter, beside you.")
	if(!marks.add(tile, seconds SECONDS))
		return error("You already hold [AI_API_BORG_MARK_MAX_COUNT] marks. Clear one with seconds 0, or wait for one to lapse.")
	return success("Marked [ai_api_cyborg_coordinate_text(tile)] as blocked for [seconds] seconds (until it lapses routes avoid it). Call cyborg_move_to again for a route around it.")

/// Returns the tile the text names on the cyborg's level, or an error text.
/datum/ai_api_tool/borg_action/mark_blocked/proc/resolve_mark_tile(mob/living/silicon/robot/borg, query)
	var/list/parsed = ai_api_cyborg_parse_coordinates(query)
	if(parsed)
		var/list/clamped = ai_api_cyborg_clamp_coordinates(parsed)
		return locate(clamped[1], clamped[2], borg.z) || "There is no tile at ([clamped[1]],[clamped[2]]) on your level."
	var/direction = text2dir(LOWER_TEXT(query))
	if(direction)
		return get_step(borg, direction) || "There is no tile [LOWER_TEXT(query)] of you."
	var/handled = lookup_handle(borg, query)
	if(isnull(handled))
		return "\"[strip_html_simple(query, AI_API_BORG_MAX_QUERY_LENGTH)]\" is not a tile. Give \"x,y\", a direction such as north, or the #handle of the thing in your way."
	if(istext(handled))
		return handled
	var/turf/place = get_turf(handled)
	if(!place || place.z != borg.z)
		return "That thing is not on your level."
	return place
