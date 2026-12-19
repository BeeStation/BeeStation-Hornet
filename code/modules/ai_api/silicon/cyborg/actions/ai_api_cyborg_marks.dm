/**
 * Tiles a cyborg marked as blocked, because it got stuck there. The route search treats them as impassable until
 * they lapse, so the next route goes around. Held by the cyborg's brain, one set per cyborg.
 */
/datum/ai_api_cyborg_marks
	/// Marked tile -> the world time at which the mark lapses.
	var/list/expiry = list()

/// Marks the tile for the given deciseconds. Returns FALSE if the cap is reached (re-marking a marked tile always works).
/datum/ai_api_cyborg_marks/proc/add(turf/tile, duration)
	prune()
	if(isnull(expiry[tile]) && length(expiry) >= AI_API_BORG_MARK_MAX_COUNT)
		return FALSE
	expiry[tile] = world.time + duration
	return TRUE

/// Returns TRUE if the tile is marked and the mark has not lapsed. A lapsed mark is dropped.
/datum/ai_api_cyborg_marks/proc/is_marked(turf/tile)
	var/until = expiry[tile]
	if(isnull(until))
		return FALSE
	if(until <= world.time)
		expiry -= tile
		return FALSE
	return TRUE

/// Drops the marks that have lapsed.
/datum/ai_api_cyborg_marks/proc/prune()
	for(var/turf/tile as anything in expiry.Copy())
		is_marked(tile)

/// Drops the mark of one tile. Returns TRUE if there was one.
/datum/ai_api_cyborg_marks/proc/clear(turf/tile)
	if(isnull(expiry[tile]))
		return FALSE
	expiry -= tile
	return TRUE

/// Drops every mark. Returns how many there were.
/datum/ai_api_cyborg_marks/proc/clear_all()
	. = length(expiry)
	expiry.Cut()

/// The marks of this cyborg's brain, created on first use.
/datum/ai_api_brain/cyborg/var/datum/ai_api_cyborg_marks/blocked_marks

/// Returns this brain's marks, creating them on first use.
/datum/ai_api_brain/cyborg/proc/get_blocked_marks()
	if(!blocked_marks)
		blocked_marks = new
	return blocked_marks

/// Returns TRUE if the cyborg marked the tile as blocked and the mark still holds.
/proc/ai_api_cyborg_marked_tile(mob/living/silicon/robot/borg, turf/tile)
	return !!borg.ai_api_brain?.blocked_marks?.is_marked(tile)
