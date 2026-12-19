/**
 * What the AI brain and the cyborg brain have in common.
 *
 * Both play a silicon mob: they have laws, hear through the same escaping rules, speak on the same radio
 * channels and use the same silicon policy. The shared procs live in the ai_api_silicon_* files; this type
 * is never created on its own.
 */
/datum/ai_api_brain/silicon
	/// Damage events are throttled with this. See on_pawn_damaged().
	COOLDOWN_DECLARE(damage_event_cooldown)
