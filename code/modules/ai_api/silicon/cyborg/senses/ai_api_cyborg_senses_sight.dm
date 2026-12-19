/**
 * What a Claude-controlled cyborg sees. The same tools as the AI's look, search_view and examine, with the cyborg as the viewer:
 * its scan uses its own eyes (see ai_api_cyborg_senses_body.dm) and the problem checks are its body's.
 */

/// Describes what the cyborg sees.
/datum/ai_api_tool/awareness/sight/look/cyborg
	name = "cyborg_look"
	description = "Describe what you see now: creatures and state, machines, open doors, fire, plasma, nearest first."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/sight/look/cyborg/build_input_schema()
	return make_schema(list("range" = number_property("Tiles around you. Default [AI_API_AWARE_LOOK_DEFAULT_RANGE].", 1, AI_API_AWARE_LOOK_MAX_RANGE)))

/// Searches everything the cyborg sees by name or type.
/datum/ai_api_tool/awareness/sight/search_view/cyborg
	name = "cyborg_search"
	description = "Search everything you can see by name or type path, items and structures too, nearest first. Sight is limited to a player cyborg's screen."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/datum/ai_api_tool/awareness/sight/search_view/cyborg/get_empty_text(datum/ai_api_brain/brain, query, range)
	var/datum/ai_api_brain/cyborg/borg_brain = brain
	return "[..()] [istype(borg_brain) ? borg_brain.note_empty_search(query) : AI_API_SEARCH_ASK_AI_HINT]"

/// Gives the examine text of something the cyborg sees.
/datum/ai_api_tool/awareness/sight/examine/cyborg
	name = "cyborg_examine"
	description = "Examine a creature or object you can see, using its name from cyborg_look or cyborg_search. Gives the normal examine text."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
