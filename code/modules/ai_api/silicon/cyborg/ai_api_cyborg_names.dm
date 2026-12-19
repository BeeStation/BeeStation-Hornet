/**
 * Claude cyborgs naming themselves.
 *
 * A cyborg may pick a name that fits its model and laws once it is connected, and again when its AI orders it, with a
 * cooldown between renames. The name goes through the same rules and the same procs as the game's cyborg
 * reclassification board: the chat filter, reject_bad_name(), and custom_name with updatename().
 */
/datum/ai_api_brain/cyborg
	/// world.time of the last rename, or 0 if the cyborg never renamed itself.
	var/last_rename_time = 0
	/// TRUE once the cyborg was asked to pick a name.
	var/name_suggested = FALSE
	/// world.time at which the cyborg was asked to pick a name.
	var/name_suggested_time = 0
	/// TRUE once the cyborg was reminded that it still has a default name.
	var/name_reminded = FALSE

/// Tells the cyborg once that it may pick a name, and once more if it still has a default name later. Waits until it has a model, so the name can fit it.
/datum/ai_api_brain/cyborg/proc/suggest_name_once()
	if(name_suggested)
		remind_name_once()
		return
	if(is_default_model())
		return
	name_suggested = TRUE
	name_suggested_time = world.time
	queue_event(AI_API_EVENT_SYSTEM, replacetext(AI_API_CYBORG_NAME_SUGGESTION_EVENT, "%s", "[AI_API_CYBORG_RENAME_COOLDOWN / (1 MINUTES)]"))

/// Reminds the cyborg once if it never renamed itself and still has a generic name a while after it was asked.
/datum/ai_api_brain/cyborg/proc/remind_name_once()
	if(name_reminded || last_rename_time || world.time - name_suggested_time < AI_API_CYBORG_NAME_REMINDER_TIME)
		return
	var/mob/living/silicon/robot/robot_pawn = pawn
	if(!ai_api_cyborg_name_is_generic(robot_pawn.real_name))
		return
	name_reminded = TRUE
	queue_event(AI_API_EVENT_SYSTEM, AI_API_CYBORG_NAME_REMINDER_EVENT)

/// Returns how many deciseconds must pass before the cyborg may rename itself again, or 0 if it may now.
/datum/ai_api_brain/cyborg/proc/get_rename_wait()
	if(!last_rename_time)
		return 0
	return max(0, last_rename_time + AI_API_CYBORG_RENAME_COOLDOWN - world.time)

/// Renames the cyborg with a name that passed ai_api_cyborg_get_name_problem(). Returns TRUE if the name changed.
/datum/ai_api_brain/cyborg/proc/apply_rename(clean_name)
	var/mob/living/silicon/robot/robot_pawn = pawn
	var/old_name = robot_pawn.real_name
	robot_pawn.custom_name = clean_name
	robot_pawn.updatename()
	last_rename_time = world.time
	source_name = robot_pawn.real_name
	return robot_pawn.real_name != old_name

/// Returns the name as the game stores it: filtered, validated and HTML-encoded. Returns "" if the game would refuse it or would change more than capital letters.
/proc/ai_api_cyborg_clean_name(raw_name)
	if(!istext(raw_name) || CHAT_FILTER_CHECK(raw_name))
		return ""
	var/valid_name = reject_bad_name(raw_name, allow_numbers = TRUE, max_length = AI_API_CYBORG_NAME_MAX_LENGTH, strict = TRUE)
	if(!valid_name || LOWER_TEXT(valid_name) != LOWER_TEXT(trim(raw_name))) // reject_bad_name() silently drops characters and cuts the name short.
		return ""
	return sanitize(valid_name)

/// Returns TRUE if another cyborg or AI already has the name, ignoring case.
/proc/ai_api_cyborg_name_is_taken(mob/living/silicon/robot/borg, clean_name)
	for(var/mob/living/silicon/other as anything in GLOB.cyborg_list + GLOB.ai_list)
		if(other != borg && LOWER_TEXT(other.real_name) == LOWER_TEXT(clean_name))
			return TRUE
	return FALSE

/// Returns TRUE if the name is a model or job word with digits, only digits, mostly digits or ends in a serial number.
/proc/ai_api_cyborg_name_is_generic(name)
	var/digit_count = 0
	var/letter_count = 0
	var/letters_only = ""
	for(var/index in 1 to length(name))
		var/char_code = text2ascii(name, index)
		if(char_code >= text2ascii("0") && char_code <= text2ascii("9"))
			digit_count++
			letters_only += " "
		else if((char_code >= text2ascii("a") && char_code <= text2ascii("z")) || (char_code >= text2ascii("A") && char_code <= text2ascii("Z")))
			letter_count++
			letters_only += ascii2text(char_code)
		else
			letters_only += " "
	if(digit_count * 2 > digit_count + letter_count)
		return TRUE
	var/static/regex/serial_number = regex("\\d{[AI_API_CYBORG_NAME_SERIAL_DIGITS],}$")
	if(serial_number.Find(name))
		return TRUE
	var/list/generic_words = AI_API_CYBORG_GENERIC_NAME_WORDS
	for(var/word in splittext(LOWER_TEXT(letters_only), " "))
		if(word && !(word in generic_words))
			return FALSE
	return TRUE

/// Returns why the cyborg cannot take the name, as a sentence for the model, or null if it can.
/proc/ai_api_cyborg_get_name_problem(mob/living/silicon/robot/borg, raw_name)
	if(borg.shell)
		return "An AI shell cannot be renamed."
	if(istext(raw_name) && CHAT_FILTER_CHECK(raw_name))
		return "That name has a word the server prohibits. Pick another."
	var/clean_name = ai_api_cyborg_clean_name(raw_name)
	if(!clean_name)
		return "That is not a valid name. Use only letters, digits, single spaces and - ' . characters, at most [AI_API_CYBORG_NAME_MAX_LENGTH] characters."
	if(clean_name == borg.real_name)
		return "You are already called that. Pick a different name."
	if(ai_api_cyborg_name_is_taken(borg, clean_name))
		return "Another silicon already has that name. Pick a different one. [AI_API_CYBORG_NAME_GUIDANCE]"
	if(ai_api_cyborg_name_is_generic(clean_name))
		return "That is a model name, a job name or a number, not a name. [AI_API_CYBORG_NAME_GUIDANCE]"
	return null

/// Lets a Claude cyborg rename itself under the game's naming rules.
/datum/ai_api_tool/borg_action/rename
	name = "cyborg_rename"
	description = "Rename yourself: short, unique, with personality, no model names or numbers. First rename free; later ones wait a few minutes."

/datum/ai_api_tool/borg_action/rename/build_input_schema()
	return make_schema(list("name" = text_property("Your new name, e.g. Bolt or Sir Wrenchalot.", AI_API_CYBORG_NAME_MAX_LENGTH)), list("name"))

/datum/ai_api_tool/borg_action/rename/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/datum/ai_api_brain/cyborg/borg_brain = brain
	var/wait = borg_brain.get_rename_wait()
	if(wait)
		return error("You renamed yourself recently. Wait [CEILING(wait / (1 SECONDS), 1)] more seconds before you call cyborg_rename again.")
	var/raw_name = get_text_arg(input, "name", AI_API_CYBORG_NAME_MAX_LENGTH)
	if(!raw_name)
		return error("[describe_text_arg_problem(input, "name", AI_API_CYBORG_NAME_MAX_LENGTH)] Call cyborg_rename with name set to the new name, at most [AI_API_CYBORG_NAME_MAX_LENGTH] characters.")
	var/problem = ai_api_cyborg_get_name_problem(borg, raw_name)
	if(problem)
		return error("[problem] You asked for [echo_text(raw_name)].")
	var/old_name = borg.real_name
	if(!borg_brain.apply_rename(ai_api_cyborg_clean_name(raw_name)))
		return error("The rename did not take. Try again in a moment.")
	return success("You were [strip_html_simple(old_name, AI_API_SILICON_MAX_NAME_LENGTH)] and are now [strip_html_simple(borg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)]. Your AI was told.")
