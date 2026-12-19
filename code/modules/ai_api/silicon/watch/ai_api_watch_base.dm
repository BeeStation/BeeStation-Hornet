/**
 * One thing a brain asked to be woken for. A subtype is one kind: it checks its input, listens (a signal where the game
 * sends one, else a check on the shared timer) and calls fire() when the thing happens. To add a kind, make a subtype
 * with a kind_name and a help line and override setup(); the tool picks it up on its own.
 */
/datum/ai_api_watch
	/// Name the model uses for the kind. Null on a type that is only a parent.
	var/kind_name
	/// One line of usage, shown in the error when the input is wrong.
	var/help
	/// Number the model cancels the watch with.
	var/id
	/// The set that holds the watch.
	var/datum/ai_api_watch_set/watch_set
	/// What the watch is about, as the state line and the events name it. Already escaped.
	var/label = ""
	/// world.time at which the watch ends by itself.
	var/expires_at = 0
	/// TRUE if the watch stays after it fired, until it is cancelled or expires.
	var/repeating = FALSE
	/// Passes of the shared timer between two checks, or 0 if the watch only listens to signals.
	var/check_every = 0
	/// The thing watched, if there is one. Its deletion ends the watch.
	var/atom/target
	/// world.time before which a repeating watch does not fire again.
	var/next_fire = 0
	/// Shortest time between two events of a repeating watch.
	var/cooldown = AI_API_WATCH_REPEAT_COOLDOWN
	/// TRUE if its events wake the brain at once, ahead of other events.
	var/urgent = FALSE
	/// The model's own reminder, echoed in every event. Already escaped.
	var/note = ""
	/// Events held back by the cooldown since the watch last fired.
	var/held_back = 0

/datum/ai_api_watch/Destroy()
	teardown()
	watch_set = null
	return ..()

/// Checks the input and starts listening. Returns null if the watch is on, or the reason it cannot be as text. input is the model's arguments: untrusted.
/datum/ai_api_watch/proc/setup(datum/ai_api_tool/watch/tool, list/input)
	return "This kind is not implemented."

/// Stops listening. Safe to call twice.
/datum/ai_api_watch/proc/teardown()
	if(target)
		UnregisterSignal(target, COMSIG_QDELETING)
	target = null

/// Called on the shared timer every check_every passes. A kind that polls overrides it.
/datum/ai_api_watch/proc/check()
	return

/// Starts watching a thing, so that its deletion ends the watch.
/datum/ai_api_watch/proc/set_target(atom/new_target)
	target = new_target
	RegisterSignal(target, COMSIG_QDELETING, PROC_REF(on_target_deleted))

/datum/ai_api_watch/proc/on_target_deleted(datum/source)
	SIGNAL_HANDLER
	target = null // It is going: nothing is left to unregister from.
	watch_set?.end(src, "[label] no longer exists, so this watch ended.")

/// Tells the brain the thing happened. A repeating watch holds back events inside its cooldown, one-shot watches end. priority is for one event; null uses the watch's own.
/datum/ai_api_watch/proc/fire(text, priority)
	if(!watch_set)
		return
	if(repeating && world.time < next_fire)
		held_back++
		return
	next_fire = world.time + cooldown
	if(held_back)
		text = "[text] ([held_back] more since the last report.)"
		held_back = 0
	watch_set.report(src, text, priority)

/// Returns the brain the watch belongs to.
/datum/ai_api_watch/proc/get_brain()
	RETURN_TYPE(/datum/ai_api_brain/silicon)
	return watch_set?.brain

/// Returns the body of the brain.
/datum/ai_api_watch/proc/get_viewer()
	return watch_set?.brain?.pawn

/// Returns the thing's name, safe to put in an event, with its handle when it gets one.
/datum/ai_api_watch/proc/name_of(atom/thing)
	var/datum/ai_api_brain/silicon/brain = get_brain()
	var/name = brain.escape_untrusted_text(thing.name, AI_API_WATCH_MAX_NAME_LENGTH)
	var/handle = ai_api_handle_tag(brain.get_handles(), thing)
	return handle ? "[name] [handle]" : name

/// Returns the area name and tile of a thing, safe to put in an event.
/datum/ai_api_watch/proc/place_of(atom/thing)
	var/datum/ai_api_brain/silicon/brain = get_brain()
	return "[brain.escape_untrusted_text(get_area_name(thing, TRUE), AI_API_WATCH_MAX_NAME_LENGTH)] [ai_api_coord_text(thing)]"

/// Returns TRUE if the body of the brain can see the creature now: the AI through the camera net, as its tracking does, a cyborg with its own eyes.
/datum/ai_api_watch/proc/can_see(mob/living/who)
	var/mob/living/silicon/viewer = get_viewer()
	if(QDELETED(who) || QDELETED(viewer))
		return FALSE
	if(isAI(viewer))
		return who.can_track(viewer)
	return who.invisibility <= viewer.see_invisible && (who in view(AI_API_CYBORG_SIGHT_RANGE, viewer))

/// Returns TRUE if the creature is inside a machine (a sleeper, a cryo tube, a scanner) that the cyborg's body sees, so its health can be read through the machine.
/datum/ai_api_watch/proc/is_occupant_in_view(mob/living/who)
	var/mob/living/silicon/viewer = get_viewer()
	if(QDELETED(who) || QDELETED(viewer) || !isobj(who.loc))
		return FALSE
	return who.loc in view(AI_API_CYBORG_SIGHT_RANGE, viewer)

/// Returns what the brain may read of the creature as a suit sensor level: SENSOR_OFF to SENSOR_COORDS. The AI reads crew suit sensors, a cyborg sees everything in view.
/datum/ai_api_watch/proc/sensor_level_of(mob/living/who)
	var/mob/living/silicon/viewer = get_viewer()
	if(QDELETED(who) || QDELETED(viewer))
		return SENSOR_OFF
	if(!isAI(viewer))
		return (can_see(who) || is_occupant_in_view(who)) ? SENSOR_COORDS : SENSOR_OFF
	var/datum/ai_api_brain/ai/ai_brain = get_brain()
	return ishuman(who) ? ai_brain.get_crew_sensor_level(who) : SENSOR_OFF

/// Returns TRUE if the brain may know where the creature is now: on camera or in view, or by suit sensor coordinates.
/datum/ai_api_watch/proc/can_locate(mob/living/who)
	return can_see(who) || sensor_level_of(who) >= SENSOR_COORDS
