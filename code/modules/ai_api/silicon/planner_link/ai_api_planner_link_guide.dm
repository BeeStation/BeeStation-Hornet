/**
 * The law guide: how to act under the current laws, written by the planner for its cyborgs and front desk.
 *
 * Each brain keeps the latest guide and its context block shows it until a newer one replaces it. A guide is tied to the
 * laws it was written for: when the brain's laws change and no longer match, the guide is marked out of date instead of
 * being followed. A brain with no planner to write one for it writes its own with set_law_guide.
 */
/datum/ai_api_law_guide
	/// What the guide says.
	var/text = ""
	/// world.time at which the guide was stored.
	var/stored_time = 0
	/// The fingerprint of the laws the guide was written for.
	var/law_hash = ""
	/// TRUE if the brain wrote the guide itself, because it had no planner or AI to do it.
	var/own = FALSE

/datum/ai_api_law_guide/New(text, law_hash, own = FALSE)
	. = ..()
	src.text = text
	src.law_hash = law_hash
	src.own = own
	stored_time = world.time

/// The latest law guide this brain holds, or null. An AI's front desk holds the guide for both of its minds.
/datum/ai_api_brain/silicon/var/datum/ai_api_law_guide/law_guide

/// Returns the brain that holds the guide for this one: the AI's front desk for the planner, the brain itself otherwise.
/datum/ai_api_brain/silicon/proc/get_law_guide_holder()
	return src

/datum/ai_api_brain/ai/get_law_guide_holder()
	return get_primary()

/// Stores a guide for the laws the brain has now, replacing the one it had. A guide from the planner replaces one the brain wrote itself.
/datum/ai_api_brain/silicon/proc/store_law_guide(text, law_hash, own = FALSE)
	var/datum/ai_api_brain/silicon/holder = get_law_guide_holder()
	holder.law_guide = new /datum/ai_api_law_guide(copytext(text, 1, AI_API_PLANNER_LINK_MAX_MESSAGE_LENGTH + 1), law_hash, own)
	return holder.law_guide

/// Returns TRUE if the stored guide was written for the laws this brain has now.
/datum/ai_api_brain/silicon/proc/is_law_guide_current()
	var/datum/ai_api_law_guide/guide = get_law_guide_holder().law_guide
	return guide && guide.law_hash == ai_api_planner_link_law_hash(pawn)

/// Returns the guide for the context block: its text, or a note that it is out of date. "" when there is none, and for the planner, which writes guides.
/datum/ai_api_brain/silicon/proc/get_law_guide_section()
	var/datum/ai_api_law_guide/guide = get_law_guide_holder().law_guide
	if(!guide)
		return ""
	if(!is_law_guide_current())
		return guide.own ? AI_API_PLANNER_LINK_STALE_OWN_TEXT : get_stale_guide_text()
	return "[AI_API_PLANNER_LINK_GUIDE_HEADING][guide.own ? " [AI_API_PLANNER_LINK_OWN_MARK]" : ""]: [escape_untrusted_text(guide.text, AI_API_PLANNER_LINK_MAX_MESSAGE_LENGTH)]"

/// Returns what a brain is told about a guide from its AI that its laws have outgrown, including whom to ask.
/datum/ai_api_brain/silicon/proc/get_stale_guide_text()
	return AI_API_PLANNER_LINK_STALE_TEXT

/datum/ai_api_brain/ai/get_stale_guide_text()
	return AI_API_PLANNER_LINK_STALE_FRONT_DESK_TEXT

/// The planner writes guides: it has none shown to it.
/datum/ai_api_brain/ai/planner/get_law_guide_section()
	return ""

/// Returns the line for the context blocks of the AI and of the cyborgs: the law guide, then the standing duties.
/datum/ai_api_brain/silicon/proc/get_planner_link_section()
	var/list/parts = list()
	for(var/part in list(get_law_guide_section(), get_duties_section()))
		if(part)
			parts += part
	return parts.Join("\n")

/// Returns TRUE if the brain has nobody to write its guide: a cyborg with no working AI, or an AI with no planner.
/datum/ai_api_brain/silicon/proc/must_write_own_guide()
	return FALSE

/datum/ai_api_brain/cyborg/must_write_own_guide()
	var/mob/living/silicon/robot/robot_pawn = pawn
	return !robot_pawn.connected_ai || !!ai_loss_reason || !robot_pawn.lawupdate

/datum/ai_api_brain/ai/must_write_own_guide()
	return !get_primary().planner

/// Returns the text the law change event ends with: for a brain with nobody to write its guide, to write its own. The planner's is below. "" otherwise.
/datum/ai_api_brain/silicon/proc/get_law_plan_text()
	return must_write_own_guide() ? AI_API_PLANNER_LINK_OWN_GUIDE_LINE : ""

/datum/ai_api_brain/ai/get_law_plan_text()
	if(must_write_own_guide())
		return AI_API_PLANNER_LINK_OWN_GUIDE_LINE
	return "[AI_API_PLANNER_LINK_PLAN_TEXT][length(get_synced_cyborgs()) ? AI_API_PLANNER_LINK_GUIDE_LINE : ""]"

/// Returns the Claude cyborgs the AI can give orders to now: linked, lawsynced and with its laws.
/datum/ai_api_brain/ai/proc/get_synced_cyborgs()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/list/synced = list()
	for(var/mob/living/silicon/robot/cyborg as anything in get_nameable_cyborgs())
		if(!ai_api_planner_link_get_refusal(ai_pawn, cyborg))
			synced += cyborg
	return synced
