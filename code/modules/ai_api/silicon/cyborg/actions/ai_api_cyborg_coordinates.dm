/**
 * Coordinates as destinations and targets: "x,y", "(x, y)" or "x, y" on the cyborg's own level.
 *
 * The text is matched with a regex and turned into numbers with text2num, then clamped to the world. It is never
 * handed to locate() as text.
 */

/// Returns list(x, y) if the text is coordinates, or null if it is not. Digits only: no signs, decimals or other text.
/// A name followed by coordinates in brackets, as our listings print places ("Chemistry (103,102)"), gives those coordinates.
/proc/ai_api_cyborg_parse_coordinates(text)
	var/static/regex/coordinate_pattern = regex(@"^\(?\s*(\d{1,5})\s*,\s*(\d{1,5})\s*\)?$")
	var/static/regex/suffix_pattern = regex(@"^.*\S\s*\(\s*(\d{1,5})\s*,\s*(\d{1,5})\s*\)$")
	if(!istext(text))
		return null
	var/trimmed = trim(text)
	if(length(trimmed) <= AI_API_BORG_MAX_QUERY_LENGTH && suffix_pattern.Find(trimmed))
		return list(text2num(suffix_pattern.group[1]), text2num(suffix_pattern.group[2]))
	if(!length(trimmed) || length(trimmed) > AI_API_BORG_MAX_COORD_TEXT)
		return null
	if((copytext(trimmed, 1, 2) == "(") != (copytext(trimmed, -1) == ")")) // A bracket must be closed, or not opened.
		return null
	if(!coordinate_pattern.Find(trimmed))
		return null
	return list(text2num(coordinate_pattern.group[1]), text2num(coordinate_pattern.group[2]))

/// Returns the coordinates limited to the world, as list(x, y, clamped), where clamped is TRUE if they had to move.
/proc/ai_api_cyborg_clamp_coordinates(list/coordinates)
	var/clamped_x = clamp(coordinates[1], 1, world.maxx)
	var/clamped_y = clamp(coordinates[2], 1, world.maxy)
	return list(clamped_x, clamped_y, clamped_x != coordinates[1] || clamped_y != coordinates[2])

/// Returns "(x,y)" for the turf, or "nowhere".
/proc/ai_api_cyborg_coordinate_text(atom/place)
	var/turf/place_turf = get_turf(place)
	if(!place_turf)
		return "nowhere"
	return "([place_turf.x],[place_turf.y])"

/// Returns TRUE if the turf has a fire burning on it.
/proc/ai_api_cyborg_tile_on_fire(turf/candidate)
	return !isnull(locate(/obj/effect/hotspot) in candidate)

/// Returns the hazard on the turf that a cyborg must not walk into, as text (open space, fire, or another danger), or null.
/proc/ai_api_cyborg_tile_hazard(mob/living/silicon/robot/borg, turf/candidate)
	if(isspaceturf(candidate))
		return "open space"
	if(ai_api_cyborg_tile_on_fire(candidate))
		return AI_API_BORG_HAZARD_FIRE
	if(!candidate.can_cross_safely(borg))
		return "a hazard ([strip_html_simple(candidate.name, AI_API_BORG_MAX_QUERY_LENGTH)])"
	return null

/// Returns why the cyborg cannot stand on the turf, as text, or null if it can.
/proc/ai_api_cyborg_tile_problem(mob/living/silicon/robot/borg, turf/candidate)
	var/hazard = ai_api_cyborg_tile_hazard(borg, candidate)
	if(hazard)
		return hazard
	if(!isopenturf(candidate))
		return "a wall or other solid tile"
	if(candidate.is_blocked_turf())
		return "blocked by something solid"
	return null

/// Returns TRUE if the cyborg could stand on the turf: open, not space, nothing solid on it, nothing harmful.
/proc/ai_api_cyborg_can_stand_on(mob/living/silicon/robot/borg, turf/candidate)
	return isnull(ai_api_cyborg_tile_problem(borg, candidate))

/// Returns the access the cyborg's internal card gives. A cyborg's get_access() only reads cards in its hands, so it is empty.
/proc/ai_api_cyborg_access(mob/living/silicon/robot/borg)
	var/list/access = borg.internal_id_card?.GetAccess()
	return access || list()
