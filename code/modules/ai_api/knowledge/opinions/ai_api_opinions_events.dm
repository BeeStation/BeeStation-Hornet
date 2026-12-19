// Automatic entries: what people do to the AI's core or cyborgs is held against them, or for them, without the model having to notice.
// Speech is never parsed: the model judges kind and rude words itself and records them with person_opinion.

/// Starts listening for what people do to a silicon the brain plays.
/datum/ai_api_opinions/proc/watch(mob/living/silicon/pawn)
	RegisterSignal(pawn, COMSIG_ATOM_ATTACKBY, PROC_REF(on_attackby), TRUE)
	RegisterSignal(pawn, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_shot), TRUE)
	if(isAI(pawn))
		RegisterSignal(pawn, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved), TRUE)

/// Stops listening to everything watch() listens to.
/datum/ai_api_opinions/proc/unwatch(mob/living/silicon/pawn)
	UnregisterSignal(pawn, list(COMSIG_ATOM_ATTACKBY, COMSIG_ATOM_BULLET_ACT, COMSIG_MOVABLE_MOVED))

/// Holds it against a person who hits a silicon with a weapon on purpose, and credits one who repairs it. Combat mode tells them apart.
/datum/ai_api_opinions/proc/on_attackby(datum/source, obj/item/attacking_item, mob/living/user, list/modifiers)
	SIGNAL_HANDLER
	if(!istype(attacking_item) || !isliving(user))
		return
	if(!user.combat_mode)
		record_repair(source, attacking_item, user)
		return
	if(attacking_item.force > 0)
		record_attack(source, user)

/// Credits a person who mends a damaged silicon with a welder or cable, the tools that repair it.
/datum/ai_api_opinions/proc/record_repair(mob/living/silicon/victim, obj/item/tool, mob/user)
	if(!user.ckey || user == victim || !istype(victim))
		return
	var/mends_brute = tool.tool_behaviour == TOOL_WELDER && victim.getBruteLoss() > 0
	var/mends_burn = istype(tool, /obj/item/stack/cable_coil) && victim.getFireLoss() > 0
	if(!mends_brute && !mends_burn)
		return
	var/reason = isAI(victim) ? AI_API_OPINION_REPAIR_CORE : AI_API_OPINION_REPAIR_BORG
	add_automatic(ai_api_opinion_name_of(user), AI_API_OPINION_REPAIR_DELTA, reason)

/// Holds it against the person holding an intelliCard the AI has just been put into.
/datum/ai_api_opinions/proc/on_moved(atom/movable/source, atom/old_loc, dir, forced)
	SIGNAL_HANDLER
	var/obj/item/aicard/card = source.loc
	if(!istype(card))
		return
	record_forced_change(card.loc, AI_API_OPINION_CARD_DELTA, AI_API_OPINION_CARD)

/**
 * Holds it against a person who changed the laws of a silicon a Claude brain plays. Called from the law upload, which knows who did it.
 * The model can still say the change was welcome by adjusting the score with person_opinion.
 */
/datum/ai_api_opinions/proc/record_law_change(mob/living/silicon/victim, mob/uploader)
	if(!victim?.is_ai_api_controlled() || uploader == victim)
		return
	record_forced_change(uploader, AI_API_OPINION_LAW_DELTA, AI_API_OPINION_LAW)

/// Adds an entry for a person who did something to the AI against its will. Only players count, and only when they are shown by name.
/datum/ai_api_opinions/proc/record_forced_change(atom/culprit, delta, reason)
	if(!isliving(culprit))
		return
	var/mob/living/person = culprit
	if(!person.ckey)
		return
	add_automatic(ai_api_opinion_name_of(person), delta, reason)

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
	var/cooldown_key = "[LOWER_TEXT(name)]|[reason]"
	if(last_automatic[cooldown_key] && world.time < last_automatic[cooldown_key] + AI_API_OPINION_AUTO_COOLDOWN)
		return
	last_automatic[cooldown_key] = world.time
	adjust(name, delta, reason)
