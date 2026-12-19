/**
 * An instant, event-driven response of a silicon body, with an urgent event to its brain.
 *
 * The response is done in code, with no model call, so the body reacts at once and the model has time to think.
 * The model can switch a reflex off, or change its response, with the reflexes tool. One subtype per reflex.
 * A response never harms a human by itself: fight_back and lockdown are never defaults.
 */
/datum/ai_api_reflex
	/// Name the model uses in the reflexes tool. Empty for the abstract types.
	var/name
	/// What the reflex does, in one short sentence, for the list.
	var/description
	/// Which brains have this reflex, one of AI_API_REFLEX_AUDIENCE_*.
	var/audience
	/// The signals on the pawn that may fire the reflex. Handled by on_signal().
	var/list/trigger_signals
	/// The responses the model may choose, the first being the default.
	var/list/response_options = list()
	/// What the reflex does when it fires.
	var/response
	/// TRUE if the reflex starts on.
	var/default_enabled = TRUE
	/// Whether the reflex is on now.
	var/enabled = TRUE
	/// TRUE if the reflex has a percentage the model can set.
	var/uses_threshold = FALSE
	/// The percentage at the start.
	var/default_threshold = 0
	/// The percentage now.
	var/threshold = 0
	/// Shortest time between two firings.
	var/cooldown = AI_API_REFLEX_COOLDOWN
	/// The set this reflex belongs to.
	var/datum/ai_api_reflex_set/owner
	/// When the reflex may fire again.
	COOLDOWN_DECLARE(next_fire)

/datum/ai_api_reflex/New(datum/ai_api_reflex_set/owner)
	. = ..()
	src.owner = owner
	response = get_default_response()
	enabled = default_enabled
	threshold = default_threshold

/datum/ai_api_reflex/Destroy()
	owner = null
	return ..()

/// Returns the response the reflex has at the start.
/datum/ai_api_reflex/proc/get_default_response()
	return length(response_options) ? response_options[1] : null

/// Starts listening to the signals on the pawn.
/datum/ai_api_reflex/proc/bind(mob/living/pawn)
	if(length(trigger_signals))
		RegisterSignals(pawn, trigger_signals, PROC_REF(on_signal))

/// Stops listening.
/datum/ai_api_reflex/proc/unbind(mob/living/pawn)
	if(length(trigger_signals))
		UnregisterSignal(pawn, trigger_signals)

/// Called by a trigger signal. Subtypes override it with the arguments of their signals.
/datum/ai_api_reflex/proc/on_signal(datum/source, arg1, arg2, arg3)
	SIGNAL_HANDLER
	return

/// Returns TRUE if the reflex is on, off cooldown and its brain can act now.
/datum/ai_api_reflex/proc/ready()
	if(!enabled || !COOLDOWN_FINISHED(src, next_fire))
		return FALSE
	var/datum/ai_api_brain/silicon/brain = owner?.brain
	return !QDELETED(brain) && brain.is_attached() && brain.can_act()

/// Starts the cooldown, so a burst of triggers is one firing.
/datum/ai_api_reflex/proc/start_cooldown()
	COOLDOWN_START(src, next_fire, cooldown)

/// Tells the brain what happened and what the reflex did. The event is urgent.
/datum/ai_api_reflex/proc/report(text)
	owner?.brain?.queue_event(AI_API_EVENT_REFLEX, "Reflex [name]: [text] Decide what to do.")

/// Returns the brain's tool of that name, or null.
/datum/ai_api_reflex/proc/get_tool(tool_name)
	return owner?.brain?.tools_by_name?[tool_name]

/// Returns a mob's name and handle as the model sees them, safe to put in an event.
/datum/ai_api_reflex/proc/describe_mob(mob/who)
	var/datum/ai_api_brain/silicon/brain = owner.brain
	return "[brain.escape_untrusted_text(who.real_name || who.name, AI_API_SILICON_MAX_NAME_LENGTH)] [ai_api_handle_tag(brain.get_handles(), who)]"

/// Returns TRUE if the settings differ from the start.
/datum/ai_api_reflex/proc/is_changed()
	return enabled != default_enabled || response != get_default_response() || threshold != default_threshold

/// Returns the reflex as a short phrase for the state line, like "on_attacked off" or "core_attacked=lockdown".
/datum/ai_api_reflex/proc/get_state_text()
	var/list/parts = list(name)
	if(!enabled)
		parts += "off"
	else if(!default_enabled)
		parts += "on"
	if(enabled && response != get_default_response())
		parts[1] = "[name]=[response]"
	if(enabled && uses_threshold)
		parts += "[threshold]%"
	return parts.Join(" ")

/// Returns the reflex as one line of the list.
/datum/ai_api_reflex/proc/get_list_line()
	var/threshold_text = uses_threshold ? ", at [threshold]%" : ""
	return "[name]: [enabled ? "on" : "off"], response [response] (options: [english_list(response_options)])[threshold_text]. [description]"

/// TRUE if this reflex reports damage from a mob, so the plain damage event would only repeat it.
/datum/ai_api_reflex/var/reports_damage = FALSE

/// Returns TRUE if the reflex fired within the attack window.
/datum/ai_api_reflex/proc/fired_recently()
	return cooldown && next_fire - cooldown + AI_API_REFLEX_ATTACK_WINDOW >= world.time
