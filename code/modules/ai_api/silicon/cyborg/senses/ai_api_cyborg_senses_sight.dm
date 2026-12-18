/**
 * What a Claude-controlled cyborg sees. The same tools as the AI's look, search_view and examine, with the cyborg as the viewer:
 * its scan uses its own eyes (see ai_api_cyborg_senses_body.dm) and the problem checks are its body's.
 */

/// Describes what the cyborg sees.
/datum/ai_api_tool/awareness/sight/look/cyborg
	name = "cyborg_look"
	description = "Describe what you can see right now with your own eyes: creatures with their state, notable machines, open doors, fire and plasma. Nearest first. Use cyborg_examine for details."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/// Searches everything the cyborg sees by name or type.
/datum/ai_api_tool/awareness/sight/search_view/cyborg
	name = "cyborg_search"
	description = "Search everything you can see by name or type: items and structures too, not only what cyborg_look lists. Matches names (\"crowbar\", \"Captain\") and type paths (\"airlock\", \"/obj/item/gun\"). Nearest first. You see no further than a player cyborg's screen (a few tiles)."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"

/// Gives the examine text of something the cyborg sees.
/datum/ai_api_tool/awareness/sight/examine/cyborg
	name = "cyborg_examine"
	description = "Examine a creature or object you can see, using its name from cyborg_look or cyborg_search. Gives the normal examine text."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."
	location_prefix = "You are in"
