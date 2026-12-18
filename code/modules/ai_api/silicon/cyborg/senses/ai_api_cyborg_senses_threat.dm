/**
 * Tells a cyborg when an armed or violent player is near, once per person per cooldown.
 *
 * The brain looks around on its process tick every AI_API_CYBORG_THREAT_SCAN_INTERVAL, not every tick. A player in
 * view is reported if they hold a weapon (a gun, or an item with more force than AI_API_CYBORG_THREAT_MIN_FORCE) or
 * if they hit or shot a silicon recently. The event says plainly that this is no reason to attack.
 */

/// Players who hit or shot a silicon with a Claude cyborg watching, by ckey, to the world time of the last attack.
GLOBAL_LIST_EMPTY(ai_api_silicon_aggressors)

/// World time of the next look around.
/datum/ai_api_brain/cyborg/var/next_threat_scan = 0
/// World time until which a person, by ckey, is not reported again.
/datum/ai_api_brain/cyborg/var/list/threat_report_until = list()

/datum/ai_api_brain/cyborg/process(delta_time)
	. = ..()
	if(world.time < next_threat_scan)
		return
	next_threat_scan = world.time + AI_API_CYBORG_THREAT_SCAN_INTERVAL
	scan_for_threats()

/datum/ai_api_brain/cyborg/register_pawn_signals(mob/living/silicon/silicon_pawn)
	. = ..()
	RegisterSignal(silicon_pawn, COMSIG_ATOM_ATTACKBY, PROC_REF(on_pawn_hit_by_item))
	RegisterSignal(silicon_pawn, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_pawn_shot))

/datum/ai_api_brain/cyborg/unregister_pawn_signals(mob/living/silicon/silicon_pawn)
	. = ..()
	UnregisterSignal(silicon_pawn, list(COMSIG_ATOM_ATTACKBY, COMSIG_ATOM_BULLET_ACT))

/// Notes a player who hits the cyborg with a weapon on purpose. Repairs do not count: combat mode must be on.
/datum/ai_api_brain/cyborg/proc/on_pawn_hit_by_item(datum/source, obj/item/attacking_item, mob/living/user, list/modifiers)
	SIGNAL_HANDLER
	if(!istype(attacking_item) || !isliving(user) || !user.combat_mode || attacking_item.force <= 0)
		return
	note_aggressor(user)

/// Notes a player whose projectile hits the cyborg.
/datum/ai_api_brain/cyborg/proc/on_pawn_shot(datum/source, obj/projectile/shot, def_zone)
	SIGNAL_HANDLER
	if(!istype(shot) || shot.damage <= 0 || !ismob(shot.firer))
		return
	note_aggressor(shot.firer)

/// Remembers that this mob attacked a silicon, if it is a player's.
/datum/ai_api_brain/cyborg/proc/note_aggressor(mob/attacker)
	if(!attacker.ckey || attacker == pawn)
		return
	GLOB.ai_api_silicon_aggressors[attacker.ckey] = world.time

/// Returns TRUE if the player hit or shot a silicon within AI_API_CYBORG_THREAT_ATTACK_MEMORY.
/datum/ai_api_brain/cyborg/proc/attacked_silicons_recently(mob/living/candidate)
	var/last_attack = GLOB.ai_api_silicon_aggressors[candidate.ckey]
	return !isnull(last_attack) && world.time - last_attack <= AI_API_CYBORG_THREAT_ATTACK_MEMORY

/// Looks at every player in view and queues one event for each who is armed or attacked silicons and was not reported lately.
/datum/ai_api_brain/cyborg/proc/scan_for_threats()
	if(!pawn || !can_act())
		return
	forget_expired_reports()
	for(var/mob/living/candidate in view(AI_API_CYBORG_SIGHT_RANGE, pawn))
		if(candidate == pawn || candidate.stat == DEAD || !is_worth_hearing(candidate) || !candidate.ckey)
			continue
		if(threat_report_until[candidate.ckey])
			continue
		report_threat(candidate)

/// Queues the event for one person if they are a threat. Starts their report cooldown.
/datum/ai_api_brain/cyborg/proc/report_threat(mob/living/candidate)
	var/list/weapon_names = get_weapon_names(candidate)
	var/reason
	if(length(weapon_names))
		reason = AI_API_CYBORG_THREAT_ARMED
	else if(attacked_silicons_recently(candidate))
		reason = AI_API_CYBORG_THREAT_ATTACKED
	if(!reason)
		return
	threat_report_until[candidate.ckey] = world.time + AI_API_CYBORG_THREAT_REPORT_COOLDOWN
	var/person = escape_untrusted_text(candidate.name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/holding = length(weapon_names) ? weapon_names.Join(", ") : "nothing that looks like a weapon"
	var/area_text = escape_untrusted_text(get_area_name(candidate, TRUE), AI_API_SILICON_MAX_NAME_LENGTH)
	queue_event(AI_API_EVENT_SYSTEM, "<threat person=\"[person]\" reason=\"[reason]\" holding=\"[holding]\" area=\"[area_text]\">[AI_API_CYBORG_THREAT_HINT]</threat>")

/// Returns the escaped names of the weapons the mob holds, at most AI_API_CYBORG_THREAT_MAX_ITEMS of them.
/datum/ai_api_brain/cyborg/proc/get_weapon_names(mob/living/candidate)
	var/list/names = list()
	for(var/obj/item/held in candidate.held_items)
		if(length(names) >= AI_API_CYBORG_THREAT_MAX_ITEMS)
			break
		if(is_weapon(held))
			names += escape_untrusted_text(held.name, AI_API_CYBORG_THREAT_MAX_ITEM_LENGTH)
	return names

/// Returns TRUE if the item is a gun or hits hard.
/datum/ai_api_brain/cyborg/proc/is_weapon(obj/item/held)
	return istype(held, /obj/item/gun) || held.force > AI_API_CYBORG_THREAT_MIN_FORCE

/// Drops the report cooldowns that ran out, so the list stays short.
/datum/ai_api_brain/cyborg/proc/forget_expired_reports()
	for(var/person_key in threat_report_until.Copy())
		if(threat_report_until[person_key] <= world.time)
			threat_report_until -= person_key
