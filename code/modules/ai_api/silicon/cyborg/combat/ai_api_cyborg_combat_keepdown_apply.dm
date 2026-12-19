/**
 * How the keep-down job stuns: when the person needs it, which item to use, and the click itself. Everything goes
 * through the cyborg's own item and click, so the item's cooldown, charge and protection checks all apply.
 */

/// Returns how many deciseconds of stun, knockdown, paralysis or sleep the person has left, the longest of them.
/datum/ai_api_cyborg_keepdown_job/proc/get_time_left()
	var/left = max(victim.AmountStun(), victim.AmountKnockdown(), victim.AmountParalyzed(), victim.AmountUnconscious(), victim.AmountSleeping())
	if(victim.has_status_effect(/datum/status_effect/incapacitating/stamcrit) && world.time - last_applied < AI_API_BORG_KEEPDOWN_STAMCRIT_INTERVAL)
		left = max(left, AI_API_BORG_KEEPDOWN_MARGIN + 1)
	return left

/// Returns TRUE if the person is about to get up (or has been given no sedative yet), and the pause since the last application is over.
/datum/ai_api_cyborg_keepdown_job/proc/needs_reapply()
	if(world.time - last_applied < AI_API_BORG_KEEPDOWN_MIN_INTERVAL)
		return FALSE
	if(method == AI_API_BORG_KEEPDOWN_SEDATE)
		return victim.AmountSleeping() < AI_API_BORG_KEEPDOWN_MARGIN && get_sedative_amount() < AI_API_BORG_KEEPDOWN_SEDATIVE_MAX
	return get_time_left() < AI_API_BORG_KEEPDOWN_MARGIN

/// Returns how many units of sedatives the person holds.
/datum/ai_api_cyborg_keepdown_job/proc/get_sedative_amount()
	var/total = 0
	for(var/reagent_type in AI_API_BORG_SEDATIVES)
		total += victim.reagents?.get_reagent_amount(reagent_type) || 0
	return total

/// Stuns or injects the person again if they need it and the cyborg is beside them. Returns an end reason, or null.
/datum/ai_api_cyborg_keepdown_job/proc/apply_if_needed()
	if(get_dist(borg, victim) > 1 || !needs_reapply())
		return null
	var/obj/item/tool = pick_tool()
	if(!tool)
		return tool_problem
	var/static/datum/ai_api_tool/borg_action/select_tool/equipper = new
	if(!equipper.equip_and_select(borg, tool))
		return "you could not equip your [strip_html_simple(tool.name, AI_API_BORG_MAX_QUERY_LENGTH)]."
	var/before = get_time_left() + get_sedative_amount()
	last_applied = world.time
	applications++
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(borg)
	controller.ai_interact(victim, TRUE)
	return check_effect(tool, before)

/// Counts applications that did nothing, and returns an end reason after a few in a row, or null.
/datum/ai_api_cyborg_keepdown_job/proc/check_effect(obj/item/tool, before)
	if(get_time_left() + get_sedative_amount() > before)
		failures = 0
		return null
	failures++
	if(failures < AI_API_BORG_KEEPDOWN_MAX_FAILURES)
		return null
	return "your [strip_html_simple(tool.name, AI_API_BORG_MAX_QUERY_LENGTH)] has no effect on them (protection, armour or an empty tool)."

/// Returns the item to use now, ready and set up, or null with tool_problem saying why not.
/datum/ai_api_cyborg_keepdown_job/proc/pick_tool()
	tool_problem = null
	var/obj/item/tool
	if(method != AI_API_BORG_KEEPDOWN_SEDATE)
		tool = find_stun_arm() || find_stun_gun() || find_flash()
	if(!tool && method != AI_API_BORG_KEEPDOWN_STUN)
		tool = find_hypospray()
	if(!tool)
		tool_problem = get_no_tool_text()
	return tool

/// Returns what to tell when no tool can keep the person down.
/datum/ai_api_cyborg_keepdown_job/proc/get_no_tool_text()
	if(method == AI_API_BORG_KEEPDOWN_SEDATE)
		return "you have no hypospray with a sedative (morphine, chloral hydrate or thiopental) or it is empty."
	var/flash_note = victim.get_eye_protection() >= FLASH_PROTECTION_FLASH ? " Their eyes are protected, so a flash fails." : ""
	return "you have no ready stun arm, disabler or flash that works on them.[flash_note] Another borg with a stun weapon must take over."

/// Returns the stun arm if it is ready and charged.
/datum/ai_api_cyborg_keepdown_job/proc/find_stun_arm()
	for(var/obj/item/borg/stun/arm in borg.model?.modules)
		if(COOLDOWN_FINISHED(arm, stun_cooldown) && borg.cell.charge > arm.charge_cost)
			return arm
	return null

/// Returns an energy gun that has a stun mode and can fire, switched to that mode.
/datum/ai_api_cyborg_keepdown_job/proc/find_stun_gun()
	for(var/obj/item/gun/energy/gun in borg.model?.modules)
		for(var/mode in 1 to length(gun.ammo_type))
			if(ai_api_cyborg_gun_mode_is_stun(gun))
				break
			gun.select_fire(borg)
		if(ai_api_cyborg_gun_mode_is_stun(gun) && gun.can_shoot())
			return gun
	return null

/// Returns a flash that is not burnt out, if the person's eyes are not protected.
/datum/ai_api_cyborg_keepdown_job/proc/find_flash()
	if(victim.get_eye_protection() >= FLASH_PROTECTION_FLASH)
		return null
	for(var/obj/item/assembly/flash/flash in borg.model?.modules)
		if(!flash.burnt_out)
			return flash
	return null

/// Returns the hypospray, with a sedative it holds selected, or null.
/datum/ai_api_cyborg_keepdown_job/proc/find_hypospray()
	for(var/obj/item/reagent_containers/borghypo/hypo in borg.model?.modules)
		for(var/index in 1 to length(hypo.reagent_ids))
			var/datum/reagents/stored = hypo.reagent_list[index]
			if((hypo.reagent_ids[index] in AI_API_BORG_SEDATIVES) && stored.total_volume > 0)
				hypo.mode = index
				return hypo
	return null

/// Returns TRUE if the energy gun is set to a mode that stuns with stamina damage.
/proc/ai_api_cyborg_gun_mode_is_stun(obj/item/gun/energy/gun)
	var/obj/item/ammo_casing/energy/casing = gun.ammo_type[gun.select]
	var/obj/projectile/shot = istype(casing) ? casing.projectile_type : null
	return ispath(shot) && initial(shot.damage_type) == STAMINA
