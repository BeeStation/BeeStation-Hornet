/**
 * The station needs board: everything a idle cyborg could usefully do, in one shared list.
 *
 * The scan (ai_api_needs_scan.dm) rebuilds the board on a slow tick. Other systems add their own needs with add_need(),
 * for example a crew request. A need can be claimed by one brain at a time. A claim ends when the claimer dies, goes idle,
 * takes another need, or holds it too long.
 */
/datum/ai_api_needs_board
	/// Assoc list of need id to need.
	var/list/needs = list()
	/// Number of the next need, used for its id.
	var/next_number = 1
	/// world.time of the last rebuild, or 0 if there was none.
	var/last_rebuild = 0
	/// Counts rebuilds, so a need the scan stopped seeing can be told from one it still sees.
	var/rebuild_number = 0

/// Absolute var path so the subsystem file does not need editing. The board every brain shares.
/datum/controller/subsystem/ai_api/var/datum/ai_api_needs_board/needs_board

/// Returns the shared needs board, making it on first use.
/datum/controller/subsystem/ai_api/proc/get_needs_board()
	if(!needs_board)
		needs_board = new
	return needs_board

/**
 * Adds a need, or refreshes the same one if the board has it already. Returns the need, or null if the board is full or the text is empty.
 *
 * kind: one of the AI_API_NEED_* kinds. target: what to go to, or null. models: model names that can do it, empty for every model.
 * external: TRUE keeps the need until it expires or is removed; the scan only keeps needs it sees again. lifetime: deciseconds an external need lasts.
 */
/datum/ai_api_needs_board/proc/add_need(kind, summary, atom/target, list/models, external = FALSE, lifetime = AI_API_NEEDS_EXTERNAL_LIFETIME)
	if(!istext(summary) || !length(summary) || !istext(kind))
		return null
	summary = copytext(replacetext(ai_api_strip_control_chars(summary), "\n", " "), 1, AI_API_NEEDS_MAX_SUMMARY + 1)
	var/need_key = target ? "[kind]|[REF(target)]" : "[kind]|[summary]"
	var/datum/ai_api_need/need = find_by_key(need_key)
	if(!need)
		if(length(needs) >= AI_API_NEEDS_MAX_TOTAL || count_of_kind(kind) >= AI_API_NEEDS_MAX_PER_KIND && !external)
			return null
		need = new
		need.id = "N[next_number++]"
		need.key = need_key
		needs[need.id] = need
	need.kind = kind
	need.summary = summary
	need.place = target ? get_area_name(target, TRUE) : null
	need.target_ref = target ? WEAKREF(target) : null
	need.models = islist(models) ? models.Copy() : list()
	need.last_seen = rebuild_number
	if(external)
		need.external = TRUE
		need.expires_at = world.time + lifetime
	return need

/// Returns the need with this key, or null.
/datum/ai_api_needs_board/proc/find_by_key(need_key)
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.key == need_key)
			return need
	return null

/// Returns how many needs of the kind are on the board.
/datum/ai_api_needs_board/proc/count_of_kind(kind)
	var/count = 0
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.kind == kind)
			count++
	return count

/// Returns the need with this id, or null. The id is model text, so it is only ever used as a key.
/datum/ai_api_needs_board/proc/get_need(need_id)
	if(!istext(need_id) || length(need_id) > AI_API_HANDLE_MAX_TEXT_LENGTH)
		return null
	return needs[uppertext(trim(need_id))]

/// Removes a need from the board.
/datum/ai_api_needs_board/proc/remove_need(datum/ai_api_need/need)
	if(need)
		needs -= need.id

/**
 * Gives the need to the claimer. Returns FALSE if somebody else holds it. The claimer's other claims end first,
 * so a brain holds one need at a time.
 */
/datum/ai_api_needs_board/proc/claim(datum/ai_api_need/need, datum/ai_api_brain/claimer)
	if(!need || !claimer)
		return FALSE
	var/datum/ai_api_brain/holder = need.get_claimer()
	if(holder && holder != claimer)
		return FALSE
	release_all_for(claimer)
	need.claimed_by = WEAKREF(claimer)
	need.claimed_time = world.time
	return TRUE

/// Frees a need so anyone can take it.
/datum/ai_api_needs_board/proc/release(datum/ai_api_need/need)
	if(!need)
		return
	need.claimed_by = null
	need.claimed_time = 0

/// Frees every need this brain holds.
/datum/ai_api_needs_board/proc/release_all_for(datum/ai_api_brain/claimer)
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.get_claimer() == claimer)
			release(need)

/// Returns the need this brain holds, or null.
/datum/ai_api_needs_board/proc/get_claimed_by(datum/ai_api_brain/claimer)
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.get_claimer() == claimer)
			return need
	return null

/// Frees needs whose claimer is gone, cannot act, has been idle too long, or has held the need too long.
/datum/ai_api_needs_board/proc/expire_claims()
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.claimed_by && claim_is_stale(need))
			release(need)

/// Returns TRUE if the claim on the need should end.
/datum/ai_api_needs_board/proc/claim_is_stale(datum/ai_api_need/need)
	var/datum/ai_api_brain/claimer = need.get_claimer()
	if(!claimer || QDELETED(claimer) || !claimer.is_attached() || !claimer.can_act())
		return TRUE
	if(world.time - need.claimed_time > AI_API_NEEDS_CLAIM_MAX_TIME)
		return TRUE
	var/datum/ai_api_brain/cyborg/borg_brain = claimer
	return istype(borg_brain) && borg_brain.idle_since && world.time - borg_brain.idle_since > AI_API_NEEDS_CLAIM_IDLE_GRACE && world.time - need.claimed_time > AI_API_NEEDS_CLAIM_IDLE_GRACE

/// Drops external needs that expired and needs whose target is gone.
/datum/ai_api_needs_board/proc/drop_dead_needs()
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.external && need.expires_at && world.time > need.expires_at)
			remove_need(need)
		else if(need.target_ref && !need.get_target())
			remove_need(need)

/// Rebuilds the board from the station when it is due. Cheap to call often.
/datum/ai_api_needs_board/proc/refresh_if_due()
	if(last_rebuild && world.time - last_rebuild < AI_API_NEEDS_REFRESH_INTERVAL)
		expire_claims()
		return
	rebuild()

/// Scans the station for needs, keeps the claims of needs it still sees and drops the ones it does not.
/datum/ai_api_needs_board/proc/rebuild()
	last_rebuild = world.time
	rebuild_number++
	scan_station()
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(!need.external && need.last_seen != rebuild_number)
			remove_need(need)
	drop_dead_needs()
	expire_claims()

/**
 * Returns up to limit unclaimed needs that the model can do, nearest to the turf first. Needs another brain was asked for by name are left out for a while.
 * Needs on other levels come last. A need the brain holds itself is not listed.
 */
/datum/ai_api_needs_board/proc/get_open_needs(model_name, turf/origin, limit = AI_API_NEEDS_CONTEXT_LISTED, datum/ai_api_brain/asker)
	var/list/open = list()
	var/list/distances = list()
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(!need.is_unclaimed() || !need.fits_model(model_name) || !need.is_open_to(asker))
			continue
		open += need
		distances[need] = need.is_preferred_for(asker) ? -1 : need.get_distance_from(origin) // A request that names the asker comes first.
	var/list/sorted = list()
	while(length(open) && length(sorted) < limit)
		var/datum/ai_api_need/nearest = open[1]
		for(var/datum/ai_api_need/candidate as anything in open)
			if(distances[candidate] < distances[nearest])
				nearest = candidate
		sorted += nearest
		open -= nearest
	return sorted
