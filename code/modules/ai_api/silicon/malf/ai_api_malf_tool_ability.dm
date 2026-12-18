/// Uses an owned malf ability through its action, as a click on its button does.
/datum/ai_api_tool/malf/use_ability
	name = "malf_use_ability"
	description = "Malfunctioning AI only. Use an owned ability (malf_status). target: machine in view, direction, event or x,y. Doomsday kills all organic life in 7.5 min."

/datum/ai_api_tool/malf/use_ability/build_input_schema()
	return make_schema(list(
		"name" = text_property("Owned ability name.", AI_API_MALF_MAX_NAME_LENGTH),
		"target" = text_property("Machine in view, direction, event name or \"x,y\" (factory).", AI_API_MALF_MAX_NAME_LENGTH),
		"confirm" = list("type" = "boolean", "description" = "Robotic Factory: true to accept losing shunting."),
	), list("name"))

/datum/ai_api_tool/malf/use_ability/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	var/wanted = get_text_arg(input, "name", AI_API_MALF_MAX_NAME_LENGTH)
	if(!wanted)
		return error("\"name\" is missing, empty or too long. Give the name of an ability you own; call malf_status to list them.")
	var/list/abilities = ai_api_get_owned_abilities(ai)
	var/list/names = ai_api_get_names(abilities)
	var/index = ai_api_match_name(names, wanted)
	if(!index)
		return error("No single ability matches \"[wanted]\": nothing matched or several did. You own: [ai_api_name_suggestions(names)]. Buy more with malf_buy_module.")
	var/datum/action/innate/ai/ability = abilities[index]
	var/problem = get_ability_problem(ai, ability)
	if(problem)
		return error(problem)
	var/datum/ai_api_tool_result/result
	if(istype(ability, /datum/action/innate/ai/nuke_station))
		result = start_doomsday(ai, ability)
	else if(istype(ability, /datum/action/innate/ai/place_transformer))
		result = use_factory(ai, ability, get_text_arg(input, "target", AI_API_MALF_MAX_NAME_LENGTH), get_bool_arg(input, "confirm", FALSE))
	else if(istype(ability, /datum/action/innate/ai/fake_alert))
		result = use_fake_alert(ai, ability, get_text_arg(input, "target", AI_API_MALF_MAX_NAME_LENGTH))
	else if(istype(ability, /datum/action/innate/ai/ranged/core_tilt))
		result = use_roll(ai, ability, get_text_arg(input, "target", AI_API_MALF_MAX_NAME_LENGTH))
	else if(istype(ability, /datum/action/innate/ai/ranged))
		result = use_ranged(ai, ability, get_text_arg(input, "target", AI_API_MALF_MAX_NAME_LENGTH))
	else
		result = use_instant(ai, ability)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "Malf ability [ability.name]: [result.text]")
	return result

/// Returns why the ability cannot be used now, or null. Abilities that need a menu a bot cannot answer are refused here.
/datum/ai_api_tool/malf/use_ability/proc/get_ability_problem(mob/living/silicon/ai/ai, datum/action/innate/ai/ability)
	var/static/list/needs_menu = list(
		/datum/action/innate/ai/voice_changer,
		/datum/action/innate/ai/ranged/remote_vendor_tilt,
	)
	if(is_type_in_list(ability, needs_menu))
		return "[ability.name] needs an interactive menu, which you cannot operate yet. Use another ability."
	if(ai.stat != CONSCIOUS)
		return "You cannot use abilities while unconscious or dead."
	var/cooldown = ai_api_get_malf_cooldown_seconds(ai)
	if(cooldown)
		return "Malf abilities are on cooldown for [cooldown] more seconds. Try again then."
	if(!ability.is_available())
		return "[ability.name] is not available right now: it may be out of uses. Check malf_status."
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
		return error("[ability.name] needs \"target\": the name of a machine your camera eye sees. Visible: [ai_api_name_suggestions(ai_api_get_visible_machine_names(ai))].")
	var/obj/machinery/target = ai_api_find_visible_machine(ai, target_name)
	if(!target)
		return error("No single machine matching \"[target_name]\" is visible to your camera eye: nothing matched or several did. Visible: [ai_api_name_suggestions(ai_api_get_visible_machine_names(ai))]. Move your eye with camera_goto if needed.")
	var/ability_name = ability.name
	var/uses_before = ability.uses
	var/cooldown_before = ai.malf_cooldown
	ability.InterceptClickOn(ai, "", target)
	return describe_outcome(ai, ability, ability_name, uses_before, cooldown_before, target.name)

/// Starts the doomsday device through the action's own countdown code, after the checks its activation makes.
/datum/ai_api_tool/malf/use_ability/proc/start_doomsday(mob/living/silicon/ai/ai, datum/action/innate/ai/nuke_station/ability)
	var/turf/core_turf = get_turf(ai)
	if(!istype(core_turf) || !is_station_level(core_turf.z))
		return error("You cannot activate the doomsday device while off-station. Return to a core on the station first.")
	if(ability.device_active || !isturf(ai.loc))
		return error("The doomsday device is already active, or you are shunted or carded and cannot start it.")
	ai.log_message("activated malf module [ability.name]", LOG_GAME)
	ability.device_active = TRUE
	ability.start_doomsday(ai)
	return success("Doomsday device arming. The countdown begins in about half a minute.")

/// Returns a sentence saying whether the ability seems to have fired, judged by its uses and cooldown.
/datum/ai_api_tool/malf/use_ability/proc/describe_outcome(mob/living/silicon/ai/ai, datum/action/innate/ai/ability, ability_name, uses_before, cooldown_before, target_name)
	var/fired = QDELETED(ability) || ability.uses != uses_before || ability.next_use_time > world.time || ai.malf_cooldown != cooldown_before
	var/target_text = target_name ? " on [target_name]" : ""
	if(!fired)
		return error("[ability_name] did not seem to take effect[target_text]: the target may be invalid for it. Check malf_status, then try another target.")
	return success("[ability_name] activated[target_text].")
