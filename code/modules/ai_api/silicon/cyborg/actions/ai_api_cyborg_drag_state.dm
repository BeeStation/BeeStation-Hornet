/**
 * The state of a drag: pull a person, then walk them to a place.
 *
 * A drag is two ordinary tasks. The pull task ends in continue_drag(), which starts the ordinary move task
 * through start_task() without telling the model in between. Behaviours are shared between all cyborgs,
 * so everything that changes lives here.
 */
/datum/ai_controller/ai_api_cyborg
	/// Weak reference to where the running drag takes its person, or null if there is no drag.
	var/datum/weakref/drag_destination_ref
	/// Name of the place the drag goes to, for texts.
	var/drag_destination_label
	/// Name of the thing being dragged, for texts.
	var/drag_victim_name

/// Forgets the drag.
/datum/ai_controller/ai_api_cyborg/proc/reset_drag_state()
	drag_destination_ref = null
	drag_destination_label = null
	drag_victim_name = null

/// Remembers where the pull task that was just started must take its person. Call right after starting the pull task.
/datum/ai_controller/ai_api_cyborg/proc/begin_drag(atom/destination, label, victim_name)
	drag_destination_ref = WEAKREF(destination)
	drag_destination_label = label
	drag_victim_name = victim_name

/// Called when a pull task succeeded. If it belongs to a drag, starts the walk and returns TRUE. Returns FALSE for a plain pull.
/datum/ai_controller/ai_api_cyborg/proc/continue_drag()
	if(!drag_destination_ref)
		return FALSE
	var/atom/destination = drag_destination_ref.resolve()
	var/label = drag_destination_label
	var/victim_name = drag_victim_name
	if(QDELETED(destination))
		fail_task("The place you were taking [victim_name] to is gone. Choose a new destination and use cyborg_move_to to keep going; you still hold them.")
		return TRUE
	if(!start_task(AI_API_BORG_TASK_MOVE, destination, "Dragging [victim_name] to [label]", "Arrived at [label] with [victim_name].", AI_API_BORG_MOVE_TIMEOUT))
		fail_task("You cannot walk to [label] now. Choose a new destination with cyborg_move_to.")
		return TRUE
	drag_victim_name = victim_name // start_task cleared it
	plan_move_legs() // Ends the task with the reason if the way is blocked.
	return TRUE

/// Returns a sentence for the end of a move result saying whether the cyborg still pulls something, or an empty text.
/datum/ai_controller/ai_api_cyborg/proc/get_pull_note(kind)
	if(kind != AI_API_BORG_TASK_MOVE)
		return ""
	var/mob/living/silicon/robot/borg = get_borg()
	var/atom/movable/pulled = borg?.pulling
	if(pulled)
		return " You are still pulling [strip_html_simple(pulled.name, AI_API_BORG_MAX_QUERY_LENGTH)]. Let go with cyborg_stop_pulling."
	if(drag_victim_name)
		return " You are no longer pulling [drag_victim_name]: the grip broke on the way. Use cyborg_drag_to again."
	return ""
