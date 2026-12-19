/**
 * The rounds digest.
 *
 * Every few minutes the AI gets one low-priority event that says what changed since the last one: hurt crew, the
 * supermatter, new power and atmos alarms, idle cyborgs. It is built here at no API cost and skipped when nothing changed.
 */

/// Absolute var paths so the AI brain file does not need editing.
/// Time between digests, or 0 when the AI turned them off.
/datum/ai_api_brain/ai/var/rounds_interval = AI_API_ROUNDS_DEFAULT_INTERVAL
/// world.time of the next digest, or 0 until the first check schedules it.
/datum/ai_api_brain/ai/var/next_rounds_time = 0
/// What the last digest looked at, to compare the next one with.
/datum/ai_api_brain/ai/var/list/rounds_snapshot

/// Sends the digest when it is due. Called from the brain's process.
/datum/ai_api_brain/ai/proc/tick_rounds()
	if(!rounds_interval || !is_attached())
		return
	if(!next_rounds_time)
		next_rounds_time = world.time + rounds_interval
		return
	if(world.time < next_rounds_time)
		return
	next_rounds_time = world.time + rounds_interval
	queue_agent_check()
	send_rounds_digest()

/// Compares the station with the last snapshot and queues one event with the changes, or nothing if there are none.
/datum/ai_api_brain/ai/proc/send_rounds_digest()
	var/list/current = collect_rounds_snapshot()
	var/list/lines = ai_api_rounds_diff(rounds_snapshot, current)
	rounds_snapshot = current
	if(!length(lines))
		return
	for(var/datum/ai_api_event/old_digest as anything in events.Copy())
		if(old_digest.kind == AI_API_EVENT_ROUNDS_DIGEST)
			events -= old_digest // An unread digest is stale now.
	queue_event(AI_API_EVENT_ROUNDS_DIGEST, "<rounds>[lines.Join(" ")]</rounds>")

/// Sets the digest interval in deciseconds, or turns the digest off with 0. Restarts the wait.
/datum/ai_api_brain/ai/proc/set_rounds_interval(interval)
	rounds_interval = interval
	next_rounds_time = interval ? world.time + interval : 0

/// Returns one sentence about the digest for the tool result.
/datum/ai_api_brain/ai/proc/describe_rounds_setting()
	if(!rounds_interval)
		return "The rounds digest is off."
	return "The rounds digest comes every [round(rounds_interval / (1 SECONDS))] seconds, and only when something changed."
