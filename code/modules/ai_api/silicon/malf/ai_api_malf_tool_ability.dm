/// Uses an owned malf ability through its action, as a click on its button does.
/datum/ai_api_tool/malf/use_ability
	name = "malf_use_ability"
	description = "Malfunctioning AI only. Uses an ability you own (see malf_status), with the same uses and cooldowns as a player. \
		Targeted abilities (overload, override, emag...) need target: the name of a machine your camera eye can see now. \
		'Doomsday Device' starts a 7.5 minute countdown after which ALL organic life on the station is destroyed, and it cannot be undone."

/datum/ai_api_tool/malf/use_ability/build_input_schema()
	return make_schema(list(
		"name" = text_property("Name of an ability you own.", AI_API_MALF_MAX_NAME_LENGTH),
		"target" = text_property("For targeted abilities: name of a machine visible to your camera eye.", AI_API_MALF_MAX_NAME_LENGTH),
	), list("name"))

/datum/ai_api_tool/malf/use_ability/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	var/wanted = get_text_arg(input, "name", AI_API_MALF_MAX_NAME_LENGTH)
	if(!wanted)
		return error("name must be the name of an ability you own.")
	var/list/abilities = ai_api_get_owned_abilities(ai)
	var/list/names = ai_api_get_names(abilities)
	var/index = ai_api_match_name(names, wanted)
	if(!index)
		return error("No single ability matches \"[wanted]\". You own: [ai_api_name_suggestions(names)].")
	var/datum/action/innate/ai/ability = abilities[index]
	var/problem = get_ability_problem(ai, ability)
	if(problem)
		return error(problem)
	var/result
	if(istype(ability, /datum/action/innate/ai/nuke_station))
		result = start_doomsday(ai, ability)
	else if(istype(ability, /datum/action/innate/ai/ranged))
		result = use_ranged(ai, ability, get_text_arg(input, "target", AI_API_MALF_MAX_NAME_LENGTH))
	else
		result = use_instant(ai, ability)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "Malf ability [ability.name]: [result]")
	return success(result)

/// Returns why the ability cannot be used now, or null. Abilities that need a menu a bot cannot answer are refused here.
/datum/ai_api_tool/malf/use_ability/proc/get_ability_problem(mob/living/silicon/ai/ai, datum/action/innate/ai/ability)
	var/static/list/needs_menu = list(
		/datum/action/innate/ai/place_transformer,
		/datum/action/innate/ai/fake_alert,
		/datum/action/innate/ai/voice_changer,
		/datum/action/innate/ai/ranged/core_tilt,
		/datum/action/innate/ai/ranged/remote_vendor_tilt,
	)
	if(is_type_in_list(ability, needs_menu))
		return "[ability.name] needs an interactive menu, which you cannot operate yet."
	if(ai.stat != CONSCIOUS)
		return "You cannot use abilities now."
	var/cooldown = ai_api_get_malf_cooldown_seconds(ai)
	if(cooldown)
		return "Malf abilities are on cooldown for [cooldown] more seconds."
	if(!ability.is_available())
		return "[ability.name] is not available right now."
	return null

/// Uses an ability that needs no target.
/datum/ai_api_tool/malf/use_ability/proc/use_instant(mob/living/silicon/ai/ai, datum/action/innate/ai/ability)
	var/ability_name = ability.name
	var/uses_before = ability.uses
	ability.trigger()
	return describe_outcome(ai, ability, ability_name, uses_before, ai.malf_cooldown)

/// Uses a targeted ability on a visible machine, through the same intercept a click goes through.
/datum/ai_api_tool/malf/use_ability/proc/use_ranged(mob/living/silicon/ai/ai, datum/action/innate/ai/ranged/ability, target_name)
	if(!target_name)
		return "This ability needs a target: the name of a visible machine. Visible: [ai_api_name_suggestions(ai_api_get_visible_machine_names(ai))]."
	var/obj/machinery/target = ai_api_find_visible_machine(ai, target_name)
	if(!target)
		return "No single machine matching \"[target_name]\" is visible to your camera eye. Visible: [ai_api_name_suggestions(ai_api_get_visible_machine_names(ai))]."
	var/ability_name = ability.name
	var/uses_before = ability.uses
	var/cooldown_before = ai.malf_cooldown
	ability.InterceptClickOn(ai, "", target)
	return describe_outcome(ai, ability, ability_name, uses_before, cooldown_before, target.name)

/// Starts the doomsday device through the action's own countdown code, after the checks its activation makes.
/datum/ai_api_tool/malf/use_ability/proc/start_doomsday(mob/living/silicon/ai/ai, datum/action/innate/ai/nuke_station/ability)
	var/turf/core_turf = get_turf(ai)
	if(!istype(core_turf) || !is_station_level(core_turf.z))
		return "You cannot activate the doomsday device while off-station."
	if(ability.device_active || !isturf(ai.loc))
		return "The doomsday device is already active, or you are shunted or carded and cannot start it."
	ai.log_message("activated malf module [ability.name]", LOG_GAME)
	ability.device_active = TRUE
	ability.start_doomsday(ai)
	return "Doomsday device arming. The countdown begins in about half a minute."

/// Returns a sentence saying whether the ability seems to have fired, judged by its uses and cooldown.
/datum/ai_api_tool/malf/use_ability/proc/describe_outcome(mob/living/silicon/ai/ai, datum/action/innate/ai/ability, ability_name, uses_before, cooldown_before, target_name)
	var/fired = QDELETED(ability) || ability.uses != uses_before || ability.next_use_time > world.time || ai.malf_cooldown != cooldown_before
	var/target_text = target_name ? " on [target_name]" : ""
	if(!fired)
		return "[ability_name] was used[target_text] but may have been refused (for example an invalid target). Check malf_status."
	return "[ability_name] activated[target_text]."
