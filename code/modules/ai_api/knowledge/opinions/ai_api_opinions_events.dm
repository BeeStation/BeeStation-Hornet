// Automatic entries: people who attack the AI's core or cyborgs are held against them without the model having to notice.
// A law upload or change is not scored here, because it can be good or bad: the model judges those.

/// Starts listening for attacks on a silicon the brain plays.
/datum/ai_api_opinions/proc/watch(mob/living/silicon/pawn)
	RegisterSignal(pawn, COMSIG_ATOM_ATTACKBY, PROC_REF(on_attackby), TRUE)
	RegisterSignal(pawn, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_shot), TRUE)

/// Stops listening to everything watch() listens to.
/datum/ai_api_opinions/proc/unwatch(mob/living/silicon/pawn)
	UnregisterSignal(pawn, list(COMSIG_ATOM_ATTACKBY, COMSIG_ATOM_BULLET_ACT))

/// Holds it against a person who hits a silicon with a weapon on purpose. Repairs do not count: combat mode must be on.
/datum/ai_api_opinions/proc/on_attackby(datum/source, obj/item/attacking_item, mob/living/user, list/modifiers)
	SIGNAL_HANDLER
	if(!istype(attacking_item) || !isliving(user) || !user.combat_mode || attacking_item.force <= 0)
		return
	record_attack(source, user)

/// Holds it against a person whose projectile hits a silicon.
/datum/ai_api_opinions/proc/on_shot(datum/source, obj/projectile/shot, def_zone)
	SIGNAL_HANDLER
	if(!istype(shot) || shot.damage <= 0 || !ismob(shot.firer))
		return
	record_attack(source, shot.firer)

/// Adds the negative entry for an attack on victim by attacker.
/datum/ai_api_opinions/proc/record_attack(mob/living/silicon/victim, mob/attacker)
	if(attacker == victim || !attacker.ckey)
		return
	var/reason = istype(victim, /mob/living/silicon/ai) ? AI_API_OPINION_ATTACK_CORE : AI_API_OPINION_ATTACK_BORG
	add_automatic(ai_api_opinion_name_of(attacker), AI_API_OPINION_ATTACK_DELTA, reason)

/// Changes a score for an event, at most once per AI_API_OPINION_AUTO_COOLDOWN for the same person and reason.
/datum/ai_api_opinions/proc/add_automatic(name, delta, reason)
	if(!length(name))
		return
	var/cooldown_key = "[lowertext(name)]|[reason]"
	if(last_automatic[cooldown_key] && world.time < last_automatic[cooldown_key] + AI_API_OPINION_AUTO_COOLDOWN)
		return
	last_automatic[cooldown_key] = world.time
	adjust(name, delta, reason)
