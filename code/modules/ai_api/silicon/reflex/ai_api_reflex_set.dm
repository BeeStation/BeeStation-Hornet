/**
 * The reflexes of one brain, and the record of who attacked the pawn last.
 *
 * The damage signal carries no attacker, so the set listens to the attacks themselves and remembers the last attacker
 * for a moment. A reflex that wants to know who hurt the pawn asks get_attacker().
 */
/datum/ai_api_reflex_set
	/// The brain whose reflexes these are.
	var/datum/ai_api_brain/silicon/brain
	/// The reflexes by name.
	var/list/datum/ai_api_reflex/reflexes = list()
	/// The body the reflexes listen to now.
	var/mob/living/bound_pawn
	/// The mob that attacked the pawn last.
	var/datum/weakref/last_attacker
	/// When that was.
	var/last_attack_time = 0

/datum/ai_api_reflex_set/New(datum/ai_api_brain/silicon/brain)
	. = ..()
	src.brain = brain
	var/audience = brain.get_reflex_audience()
	for(var/reflex_type in subtypesof(/datum/ai_api_reflex))
		var/datum/ai_api_reflex/sample = reflex_type
		if(!initial(sample.name) || initial(sample.audience) != audience)
			continue
		var/datum/ai_api_reflex/reflex = new reflex_type(src)
		reflexes[reflex.name] = reflex

/datum/ai_api_reflex_set/Destroy()
	unbind()
	QDEL_LIST_ASSOC_VAL(reflexes)
	brain = null
	return ..()

/// Listens for the reflexes' triggers on the pawn.
/datum/ai_api_reflex_set/proc/bind(mob/living/pawn)
	unbind()
	if(!istype(pawn))
		return
	bound_pawn = pawn
	RegisterSignal(pawn, COMSIG_ATOM_ATTACKBY, PROC_REF(on_item_attack))
	RegisterSignal(pawn, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_hand_attack))
	RegisterSignal(pawn, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_bullet))
	for(var/reflex_name in reflexes)
		var/datum/ai_api_reflex/reflex = reflexes[reflex_name]
		reflex.bind(pawn)

/// Stops listening.
/datum/ai_api_reflex_set/proc/unbind()
	if(!bound_pawn)
		return
	UnregisterSignal(bound_pawn, list(COMSIG_ATOM_ATTACKBY, COMSIG_ATOM_ATTACK_HAND, COMSIG_ATOM_BULLET_ACT))
	for(var/reflex_name in reflexes)
		var/datum/ai_api_reflex/reflex = reflexes[reflex_name]
		reflex.unbind(bound_pawn)
	bound_pawn = null

/// Moves the listening to the brain's pawn if it changed, as when a malfunctioning AI shunts.
/datum/ai_api_reflex_set/proc/sync_pawn()
	if(bound_pawn != brain.pawn && !QDELETED(brain.pawn))
		bind(brain.pawn)

/// Notes an attack with an item.
/datum/ai_api_reflex_set/proc/on_item_attack(datum/source, obj/item/attacking_item, mob/living/user)
	SIGNAL_HANDLER
	note_attacker(user)

/// Notes an attack with bare hands.
/datum/ai_api_reflex_set/proc/on_hand_attack(datum/source, mob/living/user)
	SIGNAL_HANDLER
	note_attacker(user)

/// Notes a shot.
/datum/ai_api_reflex_set/proc/on_bullet(datum/source, obj/projectile/shot)
	SIGNAL_HANDLER
	note_attacker(shot.firer)

/// Remembers a living mob that is not the pawn as the last attacker.
/datum/ai_api_reflex_set/proc/note_attacker(atom/who)
	if(!isliving(who) || who == bound_pawn)
		return
	last_attacker = WEAKREF(who)
	last_attack_time = world.time

/// Returns the mob that attacked the pawn within the attack window, or null.
/datum/ai_api_reflex_set/proc/get_attacker()
	if(!last_attacker || world.time - last_attack_time > AI_API_REFLEX_ATTACK_WINDOW)
		return null
	return last_attacker.resolve()

/// Returns the reflex of that name, or null.
/datum/ai_api_reflex_set/proc/find(reflex_name)
	RETURN_TYPE(/datum/ai_api_reflex)
	return reflexes[LOWER_TEXT("[reflex_name]")]

/// Returns the settings that differ from the start as one line, or "" when there are none.
/datum/ai_api_reflex_set/proc/get_state_line()
	var/list/changed = list()
	for(var/reflex_name in reflexes)
		var/datum/ai_api_reflex/reflex = reflexes[reflex_name]
		if(reflex.is_changed())
			changed += reflex.get_state_text()
	return length(changed) ? "Reflexes: [changed.Join(", ")]" : ""

/// Returns every reflex with its response, on one line.
/datum/ai_api_reflex_set/proc/get_settings_line()
	var/list/parts = list()
	for(var/reflex_name in reflexes)
		var/datum/ai_api_reflex/reflex = reflexes[reflex_name]
		parts += "[reflex.name] [reflex.enabled ? (reflex.response || "on") : "off"]"
	return parts.Join(", ")

/// The reflexes of the brain. Absolute var path so the brain file does not need editing. Made on first use.
/datum/ai_api_brain/silicon/var/datum/ai_api_reflex_set/reflex_set

/// Returns which reflexes the brain has, one of AI_API_REFLEX_AUDIENCE_*. Each body overrides it.
/datum/ai_api_brain/silicon/proc/get_reflex_audience()
	return null

/datum/ai_api_brain/ai/get_reflex_audience()
	return AI_API_REFLEX_AUDIENCE_AI

/datum/ai_api_brain/cyborg/get_reflex_audience()
	return AI_API_REFLEX_AUDIENCE_CYBORG

/// Returns the reflexes of this brain, making them on first use.
/datum/ai_api_brain/silicon/proc/get_reflexes()
	RETURN_TYPE(/datum/ai_api_reflex_set)
	if(!reflex_set)
		reflex_set = new(src)
	return reflex_set

/// Returns the state line of the reflexes for the context block: only the changed ones, or "" when all are as at the start. Add it to the context lists.
/datum/ai_api_brain/silicon/proc/get_reflex_section()
	var/datum/ai_api_reflex_set/reflexes = get_reflexes()
	reflexes.sync_pawn()
	return reflexes.get_state_line()

/// Starts the reflexes when the brain takes a body, and asks the model to check them against its laws.
/datum/ai_api_brain/silicon/attach(mob/living/new_pawn)
	. = ..()
	var/datum/ai_api_reflex_set/reflexes = get_reflexes()
	queue_event(AI_API_EVENT_SYSTEM, "Reflexes are on and instant: [reflexes.get_settings_line()]. [AI_API_REFLEX_CHECK_TEXT]")

/// Returns the sentence that asks the model to check its reflexes against new laws.
/datum/ai_api_brain/silicon/proc/get_reflex_reminder()
	return AI_API_REFLEX_CHECK_TEXT

/// Returns TRUE if a reflex reports or is about to report the damage being dealt, so the plain damage event is not needed.
/datum/ai_api_reflex_set/proc/covers_damage()
	if(!get_attacker())
		return FALSE
	for(var/reflex_name in reflexes)
		var/datum/ai_api_reflex/reflex = reflexes[reflex_name]
		if(reflex.reports_damage && reflex.enabled && (reflex.ready() || reflex.fired_recently()))
			return TRUE
	return FALSE
