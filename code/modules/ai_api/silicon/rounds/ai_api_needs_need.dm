/**
 * One thing the station needs done: a hurt person to treat, a breach to patch, a mess to clean.
 *
 * Needs live on the board (ai_api_needs_board.dm). A need names its target only by weak reference and its text is
 * built by whoever added it, so nothing here is ever looked up from model text.
 */
/datum/ai_api_need
	/// Short id the model uses, such as "N12".
	var/id
	/// One of the AI_API_NEED_* kinds.
	var/kind
	/// What needs doing, one short line.
	var/summary
	/// Name of the area the need is in.
	var/place
	/// The thing to go to, weakly held.
	var/datum/weakref/target_ref
	/// Names of the cyborg models that can do it. Empty means every model.
	var/list/models = list()
	/// The brain that took it, weakly held, or null while nobody has.
	var/datum/weakref/claimed_by
	/// world.time the need was claimed.
	var/claimed_time = 0
	/// TRUE for a need added by another system, which the scan never removes.
	var/external = FALSE
	/// world.time after which an external need is dropped.
	var/expires_at = 0
	/// The board's rebuild number when the scan last saw this need.
	var/last_seen = 0
	/// Key that says two needs are the same, so the board keeps one.
	var/key
	/// For a hull breach, the place of the space turf that leaks as list(x, y, z), or null for every other need. The need's target is the floor beside it.
	/// Kept as a place and not as the turf, because a turf that changes type is a new datum.
	var/list/breach_place
	/// TRUE for dangerous work (supermatter setup or startup, engines, venting, plasma). A cyborg is never offered it and cannot take it: only the AI orders it, with assign_job.
	var/ai_order_only = FALSE
	/// How many cyborgs said they could not find this need.
	var/not_found_reports = 0
	/// world.time until which the need is not offered, after a cyborg could not find it.
	var/skip_until = 0

/// Returns the thing to go to, or null if it is gone or the need has none.
/datum/ai_api_need/proc/get_target()
	return target_ref?.resolve()

/// Returns the brain holding the need, or null.
/datum/ai_api_need/proc/get_claimer()
	return claimed_by?.resolve()

/// Returns TRUE if nobody holds the need.
/datum/ai_api_need/proc/is_unclaimed()
	return isnull(get_claimer())

/// Returns TRUE if a cyborg of this model can do the need.
/datum/ai_api_need/proc/fits_model(model_name)
	return !length(models) || (model_name in models)

/// Returns the distance in tiles from the turf to the target, or a very large number if it is on another level or has no place.
/datum/ai_api_need/proc/get_distance_from(turf/origin)
	var/turf/there = get_turf(get_target())
	if(!origin || !there || there.z != origin.z)
		return INFINITY
	return get_dist(origin, there)

/// Returns the need as one short line for a model, such as "N3 Medical: Pat is critical in Cargo".
/datum/ai_api_need/proc/describe()
	return "[id] [kind]: [summary]"
