/**
 * The Robotic Factory of a Claude-played malfunctioning AI.
 *
 * The game places it from a menu and a placement preview that need a player's client, so the tool checks the
 * same conditions itself. A human lying down who is dragged in from the east side comes out the west side as a
 * cyborg linked to the AI. When no player controls that cyborg, Claude plays it, as for any unplayed cyborg.
 */
/obj/machinery/transformer/ai_api

/obj/machinery/transformer/ai_api/unlock_new_robot(mob/living/silicon/robot/new_borg)
	. = ..() // Sleeps until the borg is released.
	ai_api_adopt_factory_borg(new_borg, master_ai)

/// Returns why a factory cannot be placed with its centre on the turf, or null if it can. The same tests as the game's placement check.
/proc/ai_api_get_factory_problem(mob/living/silicon/ai/ai, turf/middle)
	if(!isturf(ai.loc) || ai.incapacitated)
		return "You cannot place the factory while shunted, carded or incapacitated."
	if(!middle)
		return "That is not a tile."
	var/list/footprint = list(middle, get_step(middle, WEST), get_step(middle, EAST))
	for(var/turf/spot as anything in footprint)
		if(!isfloorturf(spot))
			return "The factory needs three floor tiles in a row from west to east, centred on [middle.x],[middle.y]. Pick open floor."
		var/datum/camerachunk/chunk = GLOB.cameranet.getCameraChunk(spot.x, spot.y, spot.z)
		if(!chunk.visibleTurfs[spot])
			return "You have no camera vision of all three tiles. Move your eye there with camera_goto and pick a tile with cameras around."
		for(var/atom/movable/blocker in spot.contents)
			if(blocker.density)
				return "The three tiles must be clear of objects. [blocker.name] is in the way."
	return null

/// Tells the AI about a cyborg the factory made and, when no player controls it, lets Claude play it.
/proc/ai_api_adopt_factory_borg(mob/living/silicon/robot/new_borg, mob/living/silicon/ai/ai)
	if(QDELETED(new_borg) || !ai?.ai_api_brain)
		return
	var/played_by_claude = FALSE
	if(!new_borg.client && !new_borg.ckey && !new_borg.ai_api_brain)
		var/datum/ai_api_brain/cyborg/brain = new
		brain.attach(new_borg)
		played_by_claude = TRUE
	ai.ai_api_brain.queue_event(AI_API_EVENT_SYSTEM, "New cyborg [new_borg.real_name] from the factory. [played_by_claude ? "You direct it: it has no player." : "A player controls it."]")
	SSai_api.log_activity(ai.ai_api_brain.source_name, AI_API_ACTIVITY_CONTROL, "The factory made the cyborg [new_borg.real_name].")
