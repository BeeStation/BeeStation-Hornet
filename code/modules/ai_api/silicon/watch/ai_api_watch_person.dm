// Watches about one person, named by visible name or #handle. The AI sees through the camera net and suit sensors, a cyborg with its own eyes.

/// Base of the watches that follow one person. Reads target and sets the person as the thing watched.
/datum/ai_api_watch/person
	/// Passes of the shared timer between checks.
	check_every = AI_API_WATCH_PERSON_TICKS

/// Finds the person the input names and starts watching them. Returns the person, or error text.
/datum/ai_api_watch/person/proc/pick_person(datum/ai_api_tool/watch/tool, list/input)
	var/query = tool.get_text_arg(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	if(!query)
		return tool.describe_text_arg_problem(input, "target", AI_API_WATCH_MAX_TARGET_LENGTH)
	var/found = find_person(tool, query)
	if(istext(found))
		return found
	label = label_for(query, found)
	set_target(found)
	return found

/// Fires once when the person becomes visible.
/datum/ai_api_watch/person/seen
	kind_name = "person_seen"
	help = "target = a person's name or #handle. One event when they become visible on cameras (cyborg: in view)."

/datum/ai_api_watch/person/seen/setup(datum/ai_api_tool/watch/tool, list/input)
	var/mob/living/person = pick_person(tool, input)
	if(istext(person))
		return person
	if(can_see(person))
		return "[label] is visible now. Use camera_track or look instead of a watch."
	return null

/datum/ai_api_watch/person/seen/check()
	var/mob/living/person = target
	if(can_see(person))
		fire("[name_of(person)] is visible now in [place_of(person)].")

/// Fires once when a visible person drops out of sight.
/datum/ai_api_watch/person/lost
	kind_name = "person_lost"
	help = "target = a person's name or #handle, visible now. One event when they leave camera view (cyborg: your view)."
	/// Where the person was last seen, as text.
	var/last_place = "unknown"

/datum/ai_api_watch/person/lost/setup(datum/ai_api_tool/watch/tool, list/input)
	var/mob/living/person = pick_person(tool, input)
	if(istext(person))
		return person
	if(!can_see(person))
		return "[label] is not visible now. Use person_seen to wait for them."
	last_place = place_of(person)
	return null

/datum/ai_api_watch/person/lost/check()
	var/mob/living/person = target
	if(can_see(person))
		last_place = place_of(person)
		return
	fire("[name_of(person)] is out of sight. Last seen in [last_place].")

/// Fires once when the person dies, goes critical or drops below a health percentage, as far as the brain can read it.
/datum/ai_api_watch/person/health
	kind_name = "person_health"
	help = "target = a person's name or #handle; threshold = health % (default 50; 0 = crit, down to -100). One event on death or falling below it; crit counts if threshold >= 0. Needs suit sensors on (cyborg: in view)."
	check_every = AI_API_WATCH_THRESHOLD_TICKS
	/// Health percentage below which the watch fires.
	var/threshold = AI_API_WATCH_DEFAULT_HEALTH

/datum/ai_api_watch/person/health/setup(datum/ai_api_tool/watch/tool, list/input)
	var/mob/living/person = pick_person(tool, input)
	if(istext(person))
		return person
	if(!isnull(input["threshold"]))
		threshold = tool.get_number_arg(input, "threshold", AI_API_WATCH_MIN_HEALTH_THRESHOLD, 100)
		if(isnull(threshold))
			return tool.describe_number_arg_problem(input, "threshold", AI_API_WATCH_MIN_HEALTH_THRESHOLD, 100)
	if(sensor_level_of(person) < SENSOR_LIVING)
		return "You cannot read [label]'s health: their suit sensors are off or missing, or they are out of view."
	if(evaluate())
		return "That is already true: [evaluate()]"
	RegisterSignals(person, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_LIVING_DEATH), PROC_REF(on_health_change))
	return null

/datum/ai_api_watch/person/health/teardown()
	if(target)
		UnregisterSignal(target, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_LIVING_DEATH))
	return ..()

/datum/ai_api_watch/person/health/proc/on_health_change(datum/source)
	SIGNAL_HANDLER
	check()

/datum/ai_api_watch/person/health/check()
	var/report = evaluate()
	if(report)
		fire(report)

/// Returns what the brain can read about the person's state and finds worth waking for, or null.
/datum/ai_api_watch/person/health/proc/evaluate()
	var/mob/living/person = target
	var/level = sensor_level_of(person)
	if(level < SENSOR_LIVING)
		return null
	var/problem
	if(person.stat == DEAD)
		problem = "has died"
	else if(level >= SENSOR_VITALS)
		problem = describe_decline(person)
	if(!problem)
		return null
	return "[name_of(person)] [problem][level >= SENSOR_COORDS ? " in [place_of(person)]" : ""]."

/// Returns how the person is doing if it is critical or under the threshold, or null.
/datum/ai_api_watch/person/health/proc/describe_decline(mob/living/person)
	var/percent = person.maxHealth ? round(100 * person.health / person.maxHealth) : 0
	var/in_crit = person.stat == SOFT_CRIT || person.stat == HARD_CRIT || person.health <= HEALTH_THRESHOLD_CRIT
	if(in_crit && threshold >= 0)
		return "is in critical condition, health [percent]%"
	if(percent < threshold)
		return "health fell to [percent]%, below [threshold]%"
	return null

/// Fires once when a visible person goes down (stunned, knocked down, asleep, cuffed, in crit or dead), or with recover when they get up.
/datum/ai_api_watch/person/down
	kind_name = "person_down"
	help = "target = a person's name or #handle, visible now; recover = true to fire when they get up instead of when they go down (cuffed counts as down)."
	/// TRUE to fire on recovery.
	var/wait_for_recovery = FALSE

/datum/ai_api_watch/person/down/setup(datum/ai_api_tool/watch/tool, list/input)
	var/mob/living/person = pick_person(tool, input)
	if(istext(person))
		return person
	wait_for_recovery = tool.get_bool_arg(input, "recover", FALSE)
	if(isnull(wait_for_recovery))
		return tool.describe_bool_arg_problem(input, "recover")
	if(!can_see(person))
		return "[label] is out of sight, so you could not tell. Use person_seen first."
	var/reason = describe_down(person)
	if(wait_for_recovery && !reason)
		return "[label] is not down now. Leave recover out to wait for them to go down."
	if(!wait_for_recovery && reason)
		return "[label] is already [reason]. Set recover true to wait for them to get up."
	return null

/datum/ai_api_watch/person/down/check()
	var/mob/living/person = target
	if(!can_see(person))
		return
	var/reason = describe_down(person)
	if(wait_for_recovery && !reason)
		fire("[name_of(person)] is back on their feet in [place_of(person)].")
	else if(!wait_for_recovery && reason)
		fire("[name_of(person)] is [reason] in [place_of(person)].")

/// Returns why the person cannot act, or null if they can.
/datum/ai_api_watch/person/down/proc/describe_down(mob/living/person)
	if(person.stat == DEAD)
		return "dead"
	if(person.stat == SOFT_CRIT || person.stat == HARD_CRIT)
		return "in crit"
	if(person.stat == UNCONSCIOUS || person.IsSleeping() || person.IsUnconscious())
		return "asleep"
	if(person.IsStun() || person.IsParalyzed())
		return "stunned"
	if(person.IsKnockdown())
		return "knocked down"
	if(iscarbon(person))
		var/mob/living/carbon/carbon_person = person
		if(carbon_person.handcuffed)
			return "cuffed"
	return null
