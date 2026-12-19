// Effort (output_config.effort). It is read from the config and never changes during a brain's life, because a different
// effort changes the rendered prompt and invalidates the prompt cache.

/// Returns the effort level of this brain's requests, or "" to send none.
/datum/ai_api_brain/proc/get_effort()
	return CONFIG_GET(string/ai_api_effort)

/// Cyborgs do short, simple tool work, so they have their own, lower effort.
/datum/ai_api_brain/cyborg/get_effort()
	return CONFIG_GET(string/ai_api_cyborg_effort)
