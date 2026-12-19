/**
 * Keeps a person down, and optionally takes them somewhere on the way, as a player who stuns and drags at once does.
 */
/datum/ai_api_tool/borg_action/keep_down
	name = "cyborg_keep_down"
	description = "Re-stun, flash or sedate someone as it wears off; \"to\" drags them onto that tile. stop=true ends." + AI_API_BORG_HARM_WARNING
	/// Resolves the destination text exactly as cyborg_move_to does.
	var/datum/ai_api_tool/borg_action/move_to/destination_resolver

/datum/ai_api_tool/borg_action/keep_down/New()
	. = ..()
	destination_resolver = new

/datum/ai_api_tool/borg_action/keep_down/Destroy()
	QDEL_NULL(destination_resolver)
	return ..()

/datum/ai_api_tool/borg_action/keep_down/build_input_schema()
	return make_schema(list(
		"target" = text_property("A #handle or visible name of the person.", AI_API_BORG_MAX_QUERY_LENGTH),
		"method" = choice_property("auto (default), stun or sedate (hypospray).", list(AI_API_BORG_KEEPDOWN_AUTO, AI_API_BORG_KEEPDOWN_STUN, AI_API_BORG_KEEPDOWN_SEDATE)),
		"to" = text_property("\"x,y\" tile to leave them lying on.", AI_API_BORG_MAX_QUERY_LENGTH),
		"stop" = list("type" = "boolean", "description" = "True to end a running keep-down."),
	))

/datum/ai_api_tool/borg_action/keep_down/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/stop = get_bool_arg(input, "stop", FALSE)
	if(isnull(stop))
		return error(describe_bool_arg_problem(input, "stop"))
	if(stop)
		return stop_job(borg)
	if(borg.ai_api_keepdown_job)
		return error("You are already keeping someone down. End it with stop=true first.")
	var/list/resolved = resolve_named_target(borg, input, "target", "Say who to keep down.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	if(!isliving(resolved[1]))
		return error("[resolved[2]] is not a creature. Name a person you can see, by #handle or name.")
	var/mob/living/victim = resolved[1]
	var/method = get_choice_arg(input, "method", list(AI_API_BORG_KEEPDOWN_AUTO, AI_API_BORG_KEEPDOWN_STUN, AI_API_BORG_KEEPDOWN_SEDATE)) || AI_API_BORG_KEEPDOWN_AUTO
	var/list/destination = resolve_drag_destination(borg, input)
	if(istype(destination, /datum/ai_api_tool_result))
		return destination
	if(!destination)
		return start_job(borg, victim, resolved[2], method, destination)
	ai_api_cyborg_cancel_plans(borg)
	var/queued = ai_api_cyborg_plan_then(borg, get_turf(destination[1]), CALLBACK(src, PROC_REF(start_after_plan), borg, victim, resolved[2], method, destination))
	if(istext(queued))
		return error(queued)
	return success("Route search queued: once the way to [destination[2]] is planned you start keeping [resolved[2]] down. You are told if there is no way.")

/// Starts the keep-down once the way for the drag is planned. Returns what the cyborg is told.
/datum/ai_api_tool/borg_action/keep_down/proc/start_after_plan(mob/living/silicon/robot/borg, mob/living/victim, victim_name, method, list/destination, datum/ai_api_cyborg_route/plan)
	if(plan.refusal || plan.partial_to)
		return "Cannot drag anyone to [destination[2]]: [plan.refusal || "the way is blocked. [plan.describe_partial(TRUE)]"] Pick a destination you can reach."
	if(borg.ai_api_keepdown_job || QDELETED(victim))
		return "The keep-down of [victim_name] could not start: you are already keeping someone down, or they are gone."
	var/datum/ai_api_tool_result/started = start_job(borg, victim, victim_name, method, destination)
	return started.text

/// Returns list(atom, label) of the "to" argument, null if there is none, or an error result.
/datum/ai_api_tool/borg_action/keep_down/proc/resolve_drag_destination(mob/living/silicon/robot/borg, list/input)
	var/text = get_text_arg(input, "to", AI_API_BORG_MAX_QUERY_LENGTH)
	if(!text)
		return null
	var/list/destination = destination_resolver.resolve_destination(borg, text)
	if(istype(destination, /datum/ai_api_tool_result))
		return destination
	return destination

/// Ends the running keep-down.
/datum/ai_api_tool/borg_action/keep_down/proc/stop_job(mob/living/silicon/robot/borg)
	if(!borg.ai_api_keepdown_job)
		return success("You are not keeping anyone down.")
	borg.ai_api_keepdown_job.cancelled = TRUE
	return success("Ending it; you are told when it has stopped.")

/// Starts the job and returns the result for the model.
/datum/ai_api_tool/borg_action/keep_down/proc/start_job(mob/living/silicon/robot/borg, mob/living/victim, victim_name, method, list/destination)
	var/datum/ai_api_cyborg_keepdown_job/job = new(borg, victim, method, destination?[1], destination?[2])
	borg.ai_api_keepdown_job = job
	INVOKE_ASYNC(job, TYPE_PROC_REF(/datum/ai_api_cyborg_keepdown_job, start_work))
	var/drag_text = destination ? ", dragging them to [destination[2]] meanwhile" : ""
	return success("Keeping [victim_name] down ([method])[drag_text]. It ends after [round(AI_API_BORG_KEEPDOWN_TIMEOUT / (1 SECONDS))]s, when they die, are in crit, or with stop=true; you are told.")
