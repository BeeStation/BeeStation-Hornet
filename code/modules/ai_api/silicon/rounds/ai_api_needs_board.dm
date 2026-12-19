/**
 * The station needs board: everything a idle cyborg could usefully do, in one shared list.
 *
 * The scan (ai_api_needs_scan.dm) is a job on the work subsystem that rebuilds the board on a slow tick. Other systems add their own needs with add_need(),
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
	/// The scan running on the AI API work subsystem, or null. The board holds one at a time.
	var/datum/ai_api_work/needs_scan/scan_job
	/// Assoc list of need key to world.time until which the scan may not put that need back, for needs cyborgs could not find.
	var/list/dismissed = list()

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
 * ai_order_only: TRUE marks dangerous work that cyborgs are never offered and cannot take (see /datum/ai_api_need/var/ai_order_only).
 */
/datum/ai_api_needs_board/proc/add_need(kind, summary, atom/target, list/models, external = FALSE, lifetime = AI_API_NEEDS_EXTERNAL_LIFETIME, ai_order_only = FALSE)
	if(!istext(summary) || !length(summary) || !istext(kind))
		return null
	summary = copytext(replacetext(ai_api_strip_control_chars(summary), "\n", " "), 1, AI_API_NEEDS_MAX_SUMMARY + 1)
	var/need_key = target ? "[kind]|[REF(target)]" : "[kind]|[summary]"
	if(!external && dismissed[need_key] > world.time)
		return null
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
	need.ai_order_only = ai_order_only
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

/// Starts a scan when one is due, and closes breaches that were sealed since. Cheap to call often.
/datum/ai_api_needs_board/proc/refresh_if_due()
	drop_closed_breaches()
	if(last_rebuild && world.time - last_rebuild < AI_API_NEEDS_REFRESH_INTERVAL)
		expire_claims()
		return
	rebuild()

/// Queues a scan of the station on the work subsystem, unless one is running. The needs change when it finishes.
/datum/ai_api_needs_board/proc/rebuild()
	if(scan_job)
		return
	var/datum/ai_api_work/needs_scan/job = new(src)
	job.on_done = CALLBACK(src, PROC_REF(finish_scan))
	if(SSai_api_work.queue_work(job) != TRUE)
		qdel(job)
		return
	scan_job = job
	last_rebuild = world.time

/// Called when the scan job ends. A finished scan replaces the scanned needs; one that was cancelled or broke changes nothing.
/datum/ai_api_needs_board/proc/finish_scan(datum/ai_api_work/needs_scan/job)
	if(scan_job == job)
		scan_job = null
	if(!job.error_text)
		apply_findings(job.findings)
	qdel(job)

/// Adds a need for each finding, keeps the claims of needs it sees again and drops the scanned needs that it does not.
/datum/ai_api_needs_board/proc/apply_findings(list/findings)
	rebuild_number++
	for(var/list/finding as anything in findings)
		var/atom/target = finding[3]
		if(QDELETED(target))
			continue
		var/datum/ai_api_need/need = add_need(finding[1], finding[2], target, finding[4])
		if(need)
			need.breach_place = finding[5]
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(!need.external && need.last_seen != rebuild_number)
			remove_need(need)
	drop_dead_needs()
	expire_claims()

/// Removes the breach needs whose hole has been sealed or has stopped leaking.
/datum/ai_api_needs_board/proc/drop_closed_breaches()
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(!need.is_breach_still_open())
			remove_need(need)

/// Handles a cyborg saying it could not find the need. Returns "closed" if the need is gone now, or "released" if it is free for others later.
/datum/ai_api_needs_board/proc/report_not_found(datum/ai_api_need/need)
	need.not_found_reports++
	var/closed = !need.is_breach_still_open() || need.not_found_reports >= AI_API_NEEDS_NOT_FOUND_LIMIT
	if(closed)
		dismissed[need.key] = world.time + AI_API_NEEDS_DISMISS_TIME
		remove_need(need)
		return "closed"
	need.skip_until = world.time + AI_API_NEEDS_NOT_FOUND_SKIP
	release(need)
	return "released"

/**
 * Returns up to limit unclaimed needs that the model can do, nearest to the turf first. Needs another brain was asked for by name are left out for a while.
 * Needs on other levels come last. A need the brain holds itself is not listed.
 */
/datum/ai_api_needs_board/proc/get_open_needs(model_name, turf/origin, limit = AI_API_NEEDS_CONTEXT_LISTED, datum/ai_api_brain/asker)
	var/list/open = list()
	var/list/distances = list()
	for(var/need_id in needs)
		var/datum/ai_api_need/need = needs[need_id]
		if(need.ai_order_only || !need.is_unclaimed() || need.skip_until > world.time || !need.fits_model(model_name) || !need.is_open_to(asker))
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
