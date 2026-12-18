// What wakes a silicon brain up: speech from players, and damage to its own body.
// NPC chatter (Poly, newscasters, vending machines) is dropped, because every event costs a request.

/// Returns TRUE if the speaker is worth an event: a mob a player controls, or a silicon another brain plays.
/datum/ai_api_brain/silicon/proc/is_worth_hearing(atom/movable/speaker)
	var/mob/source = speaker.GetSource() || speaker // Radio speech arrives through a virtual speaker.
	if(!ismob(source))
		return FALSE
	return !!source.ckey || source.is_ai_api_controlled()

/// Returns TRUE if a Claude brain plays this mob.
/mob/proc/is_ai_api_controlled()
	return FALSE

/mob/living/silicon/ai/is_ai_api_controlled()
	return !!ai_api_brain

/mob/living/silicon/robot/is_ai_api_controlled()
	return !!ai_api_brain

/// Listens for damage to the body the brain plays.
/datum/ai_api_brain/silicon/proc/register_damage_signals(mob/living/silicon/silicon_pawn)
	RegisterSignals(silicon_pawn, COMSIG_LIVING_ADJUST_STANDARD_DAMAGE_TYPES, PROC_REF(on_pawn_damaged))

/// Stops listening for damage.
/datum/ai_api_brain/silicon/proc/unregister_damage_signals(mob/living/silicon/silicon_pawn)
	UnregisterSignal(silicon_pawn, COMSIG_LIVING_ADJUST_STANDARD_DAMAGE_TYPES)

/**
 * Queues a damage event so the model can look for the attacker.
 *
 * Damage often comes in many small hits, so at most one event is queued per AI_API_SILICON_DAMAGE_EVENT_COOLDOWN.
 * The signal is sent before the damage is applied, so the health shown is from just before this hit.
 */
/datum/ai_api_brain/silicon/proc/on_pawn_damaged(mob/living/silicon/source, damage_type, amount, forced)
	SIGNAL_HANDLER
	if(amount <= 0 || !COOLDOWN_FINISHED(src, damage_event_cooldown) || !can_act())
		return
	COOLDOWN_START(src, damage_event_cooldown, AI_API_SILICON_DAMAGE_EVENT_COOLDOWN)
	var/health_percent = source.maxHealth ? round(100 * source.health / source.maxHealth) : 0
	queue_event(AI_API_EVENT_DAMAGE, "<damage type=\"[damage_type]\" amount=\"[round(amount, 1)]\" health=\"[health_percent]%\">[get_damage_hint()]</damage>")

/// Returns what the model should do about damage. Each body overrides it with the tools it has.
/datum/ai_api_brain/silicon/proc/get_damage_hint()
	return "You are being damaged."

/datum/ai_api_brain/ai/get_damage_hint()
	return "Your core is being damaged. Use view_core and look to see who or what is doing it."

/datum/ai_api_brain/cyborg/get_damage_hint()
	return "Your body is being damaged. Use cyborg_look to see who or what is doing it."
