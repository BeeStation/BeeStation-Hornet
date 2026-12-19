// Whether a cyborg takes a mission its laws may forbid.

/**
 * Returns why the cyborg refuses a mission against the person, or null if it takes it.
 *
 * A cyborg that syncs its laws with this AI shares them, so it obeys: the AI already judged what its laws allow, and a
 * malfunctioning AI's law 0 or a harmful ion law reaches the cyborg through them. Any other cyborg obeys if it has a law 0,
 * and otherwise refuses when one of its own laws forbids harming a human.
 */
/proc/ai_api_mission_refusal(mob/living/silicon/robot/cyborg, mob/living/silicon/ai/ai, mob/living/victim)
	if(cyborg.connected_ai == ai && cyborg.lawupdate)
		return null
	if(!ishuman(victim))
		return null
	cyborg.laws_sanity_check()
	if(cyborg.laws.zeroth)
		return null
	var/static/regex/harm_ban = regex(@"(may not|do not|don't|never|must not|cannot|can't).{0,60}(harm|injur|hurt|kill)", "i")
	for(var/law_text in ai_api_get_all_law_texts(cyborg.laws))
		if(harm_ban.Find(law_text))
			return "My own laws forbid it and they are not synced with yours: \"[copytext(strip_html_simple(law_text, AI_API_LAWS_MAX_QUOTED_LENGTH), 1, AI_API_LAWS_MAX_QUOTED_LENGTH + 1)]\". I will not go after [strip_html_simple(victim.name, AI_API_SILICON_MAX_NAME_LENGTH)]."
	return null
