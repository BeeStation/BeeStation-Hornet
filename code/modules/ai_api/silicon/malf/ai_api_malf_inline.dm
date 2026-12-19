// Two rare, critical moments are worth the tokens of a whole skill in the event itself: the first time the AI is malfunctioning,
// and the first time its core is damaged while it is. Later events only name the skill.

/// TRUE once the malfunction skill has been put into an event for this brain.
/datum/ai_api_brain/ai/var/malf_intro_sent = FALSE

/// TRUE once the self defense skill has been put into a damage event for this brain.
/datum/ai_api_brain/ai/var/malf_defense_sent = FALSE

/// Returns the skill text from the skill library wrapped as reference material, or "" if there is no such skill.
/datum/ai_api_brain/ai/proc/get_inline_skill(skill_name)
	var/body = GLOB.ai_api_skill_library.get_skill_body(skill_name)
	if(!body)
		return ""
	return "<skill name=\"[skill_name]\">\n[body]\n</skill>"

/// Queues the event that tells a new malf AI what it is, with the malfunction skill inline. Does nothing after the first time.
/datum/ai_api_brain/ai/proc/send_malf_intro()
	if(malf_intro_sent)
		return
	malf_intro_sent = TRUE
	queue_event(AI_API_EVENT_MALF_INTRO, "You are now a malfunctioning AI. Reference, read it now:\n[get_inline_skill(AI_API_MALF_INTRO_SKILL)]")

/// Returns the damage hint with the self defense skill inline, and remembers that it was given.
/datum/ai_api_brain/ai/proc/get_first_malf_defense_hint(hint)
	malf_defense_sent = TRUE
	return "[hint]. Reference, read it now:\n[get_inline_skill(AI_API_MALF_DEFENSE_SKILL)]"
