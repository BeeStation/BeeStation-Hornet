/**
 * Keeps a Claude cyborg busy.
 *
 * Every brain tick it notes whether the cyborg has a task. An idle cyborg is reported once to its AI, a cyborg with no
 * orders for a while is told to find useful work itself, and a Default cyborg with no orders picks a model. An order
 * from the connected AI on binary ends self-directed work, so the cyborg never fights its AI.
 */
/datum/ai_api_brain/cyborg
	/// world.time of the brain's attach.
	var/attached_time = 0
	/// world.time of the last binary line from the connected AI, or 0 if there was none.
	var/last_order_time = 0
	/// world.time at which the current idle spell began, or 0 while the cyborg has a task.
	var/idle_since = 0
	/// TRUE once the AI was told about the current idle spell.
	var/idle_reported = FALSE
	/// TRUE while the cyborg works on its own initiative, until the AI gives an order.
	var/self_directed = FALSE
	/// world.time at which the cyborg was told to ask what module is needed, or 0 if it was not.
	var/asked_model_time = 0
	/// world.time of the last self-direction event, or 0 if none.
	var/last_self_direct_time = 0

/datum/ai_api_brain/cyborg/process(delta_time)
	refresh_ai_link()
	take_guide_from_ai()
	track_idle()
	return ..()

/// Notes whether the cyborg is idle and acts on it when it is.
/datum/ai_api_brain/cyborg/proc/track_idle()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(pawn)
	if(!controller || !can_act())
		idle_since = 0
		return
	ask_for_model()
	suggest_name_once()
	if(controller.task_kind)
		idle_since = 0
		idle_reported = FALSE
		return
	if(!idle_since)
		idle_since = world.time
	if(in_turn || pending_request || length(events))
		return // It is thinking, or has news to think about: that is not idle.
	report_idle_to_ai()
	maybe_choose_model()
	maybe_offer_need()
	maybe_self_direct()

/// Returns what the cyborg does now for the AI's state block: its task, or how long it has been idle.
/datum/ai_api_brain/cyborg/proc/get_activity_text()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(pawn)
	if(!controller?.task_kind)
		return idle_since ? "idle [round((world.time - idle_since) / (1 SECONDS))]s" : "idle"
	return copytext("[controller.blackboard[BB_API_BORG_TASK_STATUS]]", 1, AI_API_CYBORG_STATE_MAX_TASK_LENGTH + 1)

/// Tells the connected AI once per idle spell that this cyborg waits for work.
/datum/ai_api_brain/cyborg/proc/report_idle_to_ai()
	if(idle_reported || world.time - idle_since < AI_API_CYBORG_IDLE_REPORT_TIME)
		return
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/datum/ai_api_brain/ai/ai_brain = robot_pawn.connected_ai?.get_ai_api_brain()
	if(!ai_brain)
		return
	idle_reported = TRUE
	if(is_default_model() && ai_brain.planner)
		ai_brain.ask_planner_about_module(robot_pawn) // The planner chooses the module, with the counts and threats in front of it.
		return
	var/default_note = is_default_model() ? " It has no model yet. [get_existing_models_text()] Tell it which to choose." : ""
	var/borg_name = ai_brain.escape_untrusted_text(robot_pawn.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/area_name = ai_brain.escape_untrusted_text(get_area_name(robot_pawn, TRUE), AI_API_SILICON_MAX_NAME_LENGTH)
	ai_brain.queue_event(AI_API_EVENT_CYBORG_IDLE, "[borg_name] is idle in [area_name]. Give it work or a need, or leave it.[default_note]")

/// Returns TRUE while the cyborg has the Default model, which holds almost no tools.
/datum/ai_api_brain/cyborg/proc/is_default_model()
	var/mob/living/silicon/robot/robot_pawn = pawn
	return robot_pawn.model?.type == /obj/item/robot_model

/// Tells a Default cyborg once to ask what module is needed before it chooses.
/datum/ai_api_brain/cyborg/proc/ask_for_model()
	if(asked_model_time || !is_default_model())
		return
	asked_model_time = world.time
	queue_event(AI_API_EVENT_SYSTEM, replacetext(AI_API_CYBORG_ASK_MODEL_EVENT, "%s", get_existing_models_text()))

/// Returns which models the other cyborgs have, like "Engineering and Medical already exist."
/datum/ai_api_brain/cyborg/proc/get_existing_models_text()
	var/list/names = list()
	for(var/mob/living/silicon/robot/other as anything in GLOB.cyborg_list)
		if(other != pawn && other.model && other.model.type != /obj/item/robot_model)
			names |= other.model.name
	if(!length(names))
		return "No other cyborg has a model yet."
	return "[english_list(names)] already [length(names) == 1 ? "exists" : "exist"]."

/// A Default cyborg that is still without a model after the ask window picks the model the station needs most.
/datum/ai_api_brain/cyborg/proc/maybe_choose_model()
	if(!is_default_model() || !asked_model_time || world.time - asked_model_time < AI_API_CYBORG_MODEL_CHOICE_TIME)
		return
	var/chosen_name = ai_api_cyborg_pick_needed_model(pawn)
	if(chosen_name)
		queue_event(AI_API_EVENT_SYSTEM, "No answer came, so you picked the [chosen_name] model. See your new items with cyborg_status.")

/// An idle cyborg with no order for a while is told to find work for its model.
/datum/ai_api_brain/cyborg/proc/maybe_self_direct()
	var/last_direction = max(last_order_time, attached_time, last_self_direct_time)
	if(world.time - last_direction < AI_API_CYBORG_SELF_DIRECT_TIME)
		return
	last_self_direct_time = world.time
	self_directed = TRUE
	queue_event(AI_API_EVENT_SYSTEM, AI_API_CYBORG_SELF_DIRECT_EVENT)

/// Notes the AI's order, and ends the work the cyborg chose for itself.
/datum/ai_api_brain/cyborg/proc/note_order()
	last_order_time = world.time
	if(!self_directed)
		return
	self_directed = FALSE
	ai_api_get_cyborg_controller(pawn)?.stop_task()

/datum/ai_api_brain/cyborg/hear_binary(mob/living/speaker, raw_message)
	if(pawn && speaker && is_from_connected_ai(speaker))
		note_order()
	return ..()
